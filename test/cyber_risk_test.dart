import 'dart:convert';

import 'package:adszero/adapters/persistence/mappers/PostJsonMapper.dart';
import 'package:adszero/core/AnalisiCrescita/ReputationRisk/CyberRisk.dart';
import 'package:adszero/core/AnalisiCrescita/ReputationRisk/CyberRiskAnalysisParser.dart';
import 'package:adszero/core/AnalisiCrescita/ReputationRisk/CyberRiskAnalyzer.dart';
import 'package:adszero/core/AnalisiCrescita/ReputationRisk/CyberRiskSummary.dart';
import 'package:adszero/core/Fondazione/BrandProfile/Brand.dart';
import 'package:adszero/core/Fondazione/SocialAccount/Social.dart';
import 'package:adszero/core/Fondazione/SocialCollection/Post.dart';
import 'package:adszero/core/Fondazione/SocialCollection/PostDeduplication.dart';
import 'package:adszero/core/shared_domain/LLMException.dart';
import 'package:adszero/core/shared_domain/LLMMessage.dart';
import 'package:adszero/core/shared_domain/LLMRequest.dart';
import 'package:adszero/core/shared_domain/StructuredLLMResult.dart';
import 'package:adszero/ports/ai_media/LLMPort.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeLlm implements LLMPort {
  _FakeLlm(this.handler);

  final Future<StructuredLLMResult> Function(LLMRequest request) handler;
  final List<LLMRequest> requests = <LLMRequest>[];

  @override
  Future<StructuredLLMResult> complete(LLMRequest request) {
    requests.add(request);
    return handler(request);
  }
}

StructuredLLMResult _structured(Map<String, dynamic> data) {
  return StructuredLLMResult(
    content: jsonEncode(data),
    data: data,
    model: CyberRiskAnalyzer.defaultModel,
  );
}

Post _post(String caption, {String? imageUrl}) {
  return Post.fromBytes(
    social: Social('instagram', <String, dynamic>{
      'accessToken': 'token',
      'instagramBusinessAccountId': '17841400000000000',
    }),
    caption: caption,
    imageBytes: <int>[1, 2, 3],
    imageUrl: imageUrl,
  );
}

void main() {
  test('missingPosts restituisce solo i post nuovi senza duplicati', () {
    final Social social = Social(
      'instagram',
      <String, dynamic>{
        'accessToken': 'token',
        'instagramBusinessAccountId': '17841400000000000',
      },
      <Post>[_post('gia presente')],
    );
    final List<Post> fetched = <Post>[
      _post('gia presente'),
      _post('nuovo', imageUrl: 'https://example.com/a.jpg'),
      _post('nuovo', imageUrl: 'https://example.com/a.jpg'),
    ];

    final List<Post> missing = missingPosts(social, fetched);

    expect(missing, hasLength(1));
    expect(missing.single.caption, 'nuovo');
  });

  test('Post serializza e ricostruisce analisi dei rischi cyber', () {
    const CyberRiskAnalysis analysis = CyberRiskAnalysis(
      riskLevel: CyberRiskSeverity.high,
      summary: 'Espone una credenziale.',
      risks: <CyberRisk>[
        CyberRisk(
          category: CyberRiskCategory.credentials,
          severity: CyberRiskSeverity.critical,
          description: 'Password in chiaro.',
          evidence: 'password admin123',
          recommendation: 'Rimuovere il post.',
        ),
      ],
    );
    final Post post = _post('password admin123')
        .withCyberRiskAnalysis(analysis);

    final Post decoded = PostJsonMapper.fromWritable(
      PostJsonMapper.toWritable(post),
    );

    expect(decoded.cyberRiskAnalysis, isNotNull);
    expect(decoded.cyberRiskAnalysis!.riskLevel, CyberRiskSeverity.high);
    expect(decoded.cyberRiskAnalysis!.summary, 'Espone una credenziale.');
    expect(decoded.cyberRiskAnalysis!.risks, hasLength(1));
    expect(
      decoded.cyberRiskAnalysis!.risks.single.category,
      CyberRiskCategory.credentials,
    );
    expect(
      decoded.cyberRiskAnalysis!.risks.single.severity,
      CyberRiskSeverity.critical,
    );

    final Map<String, dynamic> legacy = PostJsonMapper.toJson(post)
      ..remove('cyberRiskAnalysis');
    expect(
      PostJsonMapper.fromWritable(jsonEncode(legacy)).cyberRiskAnalysis,
      isNull,
    );
  });

  test('CyberRiskAnalysis normalizza severità e categoria sconosciute', () {
    final CyberRiskAnalysis analysis = CyberRiskAnalysisParser.parse(
      <String, dynamic>{
        'summary': 'Analisi parziale',
        'risks': <Map<String, dynamic>>[
          <String, dynamic>{
            'category': 'sconosciuta',
            'severity': 'sconosciuta',
            'description': 'Descrizione',
          },
          <String, dynamic>{
            'category': 'personal_data',
            'severity': 'critical',
            'description': 'Email esposta',
          },
        ],
      },
    );

    expect(analysis.riskLevel, CyberRiskSeverity.critical);
    expect(analysis.risks, hasLength(2));
    expect(analysis.risks.first.category, CyberRiskCategory.other);
    expect(analysis.risks.first.severity, CyberRiskSeverity.medium);
    expect(analysis.risks.last.category, CyberRiskCategory.personalData);
  });

  test('Post serializza e ricostruisce l\'accettazione dei singoli rischi', () {
    const CyberRiskAnalysis analysis = CyberRiskAnalysis(
      riskLevel: CyberRiskSeverity.critical,
      summary: 'Credenziale e posizione esposte.',
      risks: <CyberRisk>[
        CyberRisk(
          category: CyberRiskCategory.credentials,
          severity: CyberRiskSeverity.critical,
          description: 'Password in chiaro.',
          evidence: 'password admin123',
          recommendation: 'Rimuovere il post.',
        ),
        CyberRisk(
          category: CyberRiskCategory.geolocation,
          severity: CyberRiskSeverity.low,
          description: 'Citta visibile.',
          evidence: 'Milano',
          recommendation: 'Rimuovere la citta.',
        ),
      ],
    );
    final Post post = _post('password admin123')
        .withCyberRiskAnalysis(analysis)
        .withRiskAccepted(0, true);

    expect(post.cyberRiskAnalysis!.risks.first.accepted, isTrue);
    expect(post.cyberRiskAnalysis!.risks.last.accepted, isFalse);
    expect(post.cyberRiskAnalysis!.acceptedRisks, hasLength(1));
    expect(post.cyberRiskAnalysis!.activeRisks, hasLength(1));
    expect(post.cyberRiskAnalysis!.activeSeverity, CyberRiskSeverity.low);
    expect(post.withHide(true).cyberRiskAnalysis!.risks.first.accepted, isTrue);
    expect(
      post.withRiskAccepted(0, false).cyberRiskAnalysis!.risks.first.accepted,
      isFalse,
    );
    expect(
      post.withRiskAccepted(9, true).cyberRiskAnalysis!.risks.first.accepted,
      isTrue,
    );

    final Map<String, dynamic> json = PostJsonMapper.toJson(post);
    expect(json.containsKey('riskAccepted'), isFalse);
    final Map<String, dynamic> analysisJson = Map<String, dynamic>.from(
      json['cyberRiskAnalysis'] as Map,
    );
    final List<dynamic> risksJson = analysisJson['risks'] as List<dynamic>;
    expect((risksJson[0] as Map)['accepted'], isTrue);
    expect((risksJson[1] as Map)['accepted'], isFalse);

    final Post decoded = PostJsonMapper.fromWritable(jsonEncode(json));
    expect(decoded.cyberRiskAnalysis!.risks.first.accepted, isTrue);
    expect(decoded.cyberRiskAnalysis!.risks.last.accepted, isFalse);

    final Map<String, dynamic> legacy = Map<String, dynamic>.of(json)
      ..['riskAccepted'] = true;
    final Post migrated = PostJsonMapper.fromWritable(jsonEncode(legacy));
    expect(
      migrated.cyberRiskAnalysis!.risks.every(
        (CyberRisk risk) => risk.accepted,
      ),
      isTrue,
    );
    expect(migrated.cyberRiskAnalysis!.isFullyAccepted, isTrue);

    final Map<String, dynamic> invalid = Map<String, dynamic>.of(json)
      ..['riskAccepted'] = 'si';
    expect(
      () => PostJsonMapper.fromJson(invalid),
      throwsA(isA<FormatException>()),
    );
  });

  test('l\'accettazione del rischio modifica l\'hash del brand', () {
    Social socialWith(Post post) {
      return Social(
        'instagram',
        <String, dynamic>{'accessToken': 'token'},
        <Post>[post],
      );
    }

    final Post risky = _post('password admin123').withCyberRiskAnalysis(
      const CyberRiskAnalysis(
        riskLevel: CyberRiskSeverity.critical,
        summary: 'Credenziale esposta.',
        risks: <CyberRisk>[
          CyberRisk(
            category: CyberRiskCategory.credentials,
            severity: CyberRiskSeverity.critical,
            description: 'Password in chiaro.',
            evidence: 'password admin123',
            recommendation: 'Rimuovere il post.',
          ),
        ],
      ),
    );
    final Brand active = Brand('Brand', 'Descrizione', null, <Social>[
      socialWith(risky),
    ]);
    final Brand accepted = Brand('Brand', 'Descrizione', null, <Social>[
      socialWith(risky.withRiskAccepted(0, true)),
    ]);

    expect(active.sha256(), isNot(accepted.sha256()));
  });

  test('CyberRiskSummary esclude i singoli rischi accettati', () {
    const CyberRiskAnalysis mixed = CyberRiskAnalysis(
      riskLevel: CyberRiskSeverity.critical,
      summary: 'Credenziale e posizione esposte.',
      risks: <CyberRisk>[
        CyberRisk(
          category: CyberRiskCategory.credentials,
          severity: CyberRiskSeverity.critical,
          description: 'Password in chiaro.',
          evidence: 'password admin123',
          recommendation: 'Rimuovere il post.',
        ),
        CyberRisk(
          category: CyberRiskCategory.geolocation,
          severity: CyberRiskSeverity.low,
          description: 'Citta visibile.',
          evidence: 'Milano',
          recommendation: 'Rimuovere la citta.',
        ),
      ],
    );
    const CyberRiskAnalysis low = CyberRiskAnalysis(
      riskLevel: CyberRiskSeverity.low,
      summary: 'Posizione generica.',
      risks: <CyberRisk>[
        CyberRisk(
          category: CyberRiskCategory.geolocation,
          severity: CyberRiskSeverity.low,
          description: 'Citta visibile.',
          evidence: 'Milano',
          recommendation: 'Rimuovere la citta.',
        ),
      ],
    );
    const CyberRiskAnalysis safe = CyberRiskAnalysis(
      riskLevel: CyberRiskSeverity.none,
      summary: 'Nessun rischio.',
      risks: <CyberRisk>[],
    );
    final Post partiallyAccepted = _post('parziale')
        .withCyberRiskAnalysis(mixed)
        .withRiskAccepted(0, true);
    final Post fullyAccepted = _post('accettato')
        .withCyberRiskAnalysis(low)
        .withRiskAccepted(0, true);
    final Post safePost = _post('sicuro').withCyberRiskAnalysis(safe);
    final Post unanalyzed = _post('non analizzato');
    final List<Post> posts = <Post>[
      partiallyAccepted,
      fullyAccepted,
      safePost,
      unanalyzed,
    ];

    expect(CyberRiskSummary.riskyPostCount(posts), 1);
    expect(CyberRiskSummary.acceptedPostCount(posts), 1);

    final CyberRiskSummary summary = CyberRiskSummary.fromPosts(posts);
    expect(summary.analyzedCount, 3);
    expect(summary.unanalyzedCount, 1);
    expect(summary.overall, CyberRiskSeverity.low);
    expect(summary.riskyPosts, <Post>[partiallyAccepted]);
    expect(summary.acceptedPosts, <Post>[fullyAccepted]);
    expect(summary.safePosts, <Post>[safePost]);
    expect(summary.riskCount, 1);
    expect(summary.acceptedRiskCount, 2);
    expect(summary.hasAcceptedRisks, isTrue);
    expect(summary.severityCounts, <CyberRiskSeverity, int>{
      CyberRiskSeverity.low: 1,
    });
    expect(summary.categoryCounts, <CyberRiskCategory, int>{
      CyberRiskCategory.geolocation: 1,
    });
  });

  test('CyberRiskAnalysis gestisce il rischio generico senza dettagli', () {
    const CyberRiskAnalysis generic = CyberRiskAnalysis(
      riskLevel: CyberRiskSeverity.high,
      summary: 'Rischio non dettagliato.',
      risks: <CyberRisk>[],
    );
    expect(generic.hasGenericRisk, isTrue);
    expect(generic.hasActiveRisks, isTrue);
    expect(generic.isFullyAccepted, isFalse);
    expect(generic.activeSeverity, CyberRiskSeverity.high);

    final Post post = _post('generico')
        .withCyberRiskAnalysis(generic)
        .withGenericRiskAccepted(true);
    expect(post.cyberRiskAnalysis!.isFullyAccepted, isTrue);
    expect(post.cyberRiskAnalysis!.hasActiveRisks, isFalse);
    expect(post.cyberRiskAnalysis!.activeSeverity, CyberRiskSeverity.none);
    expect(CyberRiskSummary.riskyPostCount(<Post>[post]), 0);
    expect(CyberRiskSummary.acceptedPostCount(<Post>[post]), 1);
    final CyberRiskSummary summary = CyberRiskSummary.fromPosts(<Post>[post]);
    expect(summary.acceptedRiskCount, 1);
    expect(summary.overall, CyberRiskSeverity.none);
  });

  test('CyberRiskAnalyzer invia batch con schema strutturato', () async {
    final List<Post> posts = <Post>[
      _post('password admin123'),
      _post('foto in ufficio'),
    ];
    final _FakeLlm llm = _FakeLlm((LLMRequest request) async {
      return _structured(<String, dynamic>{
        'analyses': <Map<String, dynamic>>[
          <String, dynamic>{
            'postIndex': 1,
            'riskLevel': 'medium',
            'summary': 'Rivela la posizione.',
            'risks': <Map<String, dynamic>>[
              <String, dynamic>{
                'category': 'geolocation',
                'severity': 'medium',
                'description': 'Foto scattata in ufficio.',
                'evidence': 'foto in ufficio',
                'recommendation': 'Rimuovere riferimenti alla sede.',
              },
            ],
          },
          <String, dynamic>{
            'postIndex': 0,
            'riskLevel': 'critical',
            'summary': 'Credenziale esposta.',
            'risks': <Map<String, dynamic>>[
              <String, dynamic>{
                'category': 'credentials',
                'severity': 'critical',
                'description': 'Password in chiaro.',
                'evidence': 'password admin123',
                'recommendation': 'Rimuovere il post e cambiare password.',
              },
            ],
          },
          <String, dynamic>{
            'postIndex': 99,
            'riskLevel': 'none',
            'summary': 'Fuori intervallo.',
            'risks': <Map<String, dynamic>>[],
          },
        ],
      });
    });
    final CyberRiskAnalyzer analyzer = CyberRiskAnalyzer(llm: llm);

    final List<Post> analyzed = await analyzer.analyze(posts);

    expect(llm.requests, hasLength(1));
    final LLMRequest request = llm.requests.single;
    expect(request.model, CyberRiskAnalyzer.defaultModel);
    expect(request.model, 'deepseek/deepseek-v4.1-flash');
    expect(request.temperature, 0);
    expect(request.messages, hasLength(2));
    expect(request.messages.first.role, LLMRole.system);
    expect(request.messages.last.content, contains('password admin123'));
    expect(request.messages.last.content, contains('foto in ufficio'));
    expect(request.messages.last.content, contains('"postIndex":0'));
    expect(request.responseFormat, isNotNull);
    expect(request.responseFormat!.type, LLMResponseFormatType.jsonSchema);
    expect(request.responseFormat!.name, CyberRiskAnalyzer.schemaName);
    expect(request.responseFormat!.strict, isTrue);
    expect(request.responseFormat!.schema!['additionalProperties'], isFalse);

    expect(analyzed, hasLength(2));
    final CyberRiskAnalysis? first = analyzed[0].cyberRiskAnalysis;
    final CyberRiskAnalysis? second = analyzed[1].cyberRiskAnalysis;
    expect(first, isNotNull);
    expect(first!.riskLevel, CyberRiskSeverity.critical);
    expect(first.risks.single.category, CyberRiskCategory.credentials);
    expect(second, isNotNull);
    expect(second!.riskLevel, CyberRiskSeverity.medium);
    expect(second.risks.single.category, CyberRiskCategory.geolocation);
  });

  test('CyberRiskAnalyzer divide i post in batch da batchSize', () async {
    final _FakeLlm llm = _FakeLlm((LLMRequest request) async {
      return _structured(<String, dynamic>{
        'analyses': <Map<String, dynamic>>[
          <String, dynamic>{
            'postIndex': 0,
            'riskLevel': 'none',
            'summary': 'Nessun rischio.',
            'risks': <Map<String, dynamic>>[],
          },
        ],
      });
    });
    final CyberRiskAnalyzer analyzer = CyberRiskAnalyzer(
      llm: llm,
      batchSize: 1,
    );

    final List<Post> analyzed = await analyzer.analyze(<Post>[
      _post('primo'),
      _post('secondo'),
    ]);

    expect(llm.requests, hasLength(2));
    expect(llm.requests[0].messages.last.content, contains('primo'));
    expect(llm.requests[0].messages.last.content, isNot(contains('secondo')));
    expect(llm.requests[1].messages.last.content, contains('secondo'));
    expect(analyzed[0].cyberRiskAnalysis!.riskLevel, CyberRiskSeverity.none);
    expect(analyzed[1].cyberRiskAnalysis!.riskLevel, CyberRiskSeverity.none);
  });

  test('CyberRiskAnalyzer propaga l\'errore del modello', () async {
    final _FakeLlm llm = _FakeLlm((LLMRequest request) async {
      throw const LLMException('Modello non disponibile.');
    });
    final CyberRiskAnalyzer analyzer = CyberRiskAnalyzer(llm: llm);
    final List<Post> posts = <Post>[_post('testo')];

    await expectLater(analyzer.analyze(posts), throwsA(isA<LLMException>()));
  });
}
