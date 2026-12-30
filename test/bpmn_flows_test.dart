import 'dart:convert';
import 'dart:io';

import 'package:adszero/adapters/persistence/FileAppSettingsRepositoryAdapter.dart';
import 'package:adszero/adapters/persistence/FileCreationDraftRepositoryAdapter.dart';
import 'package:adszero/adapters/persistence/Memory.dart';
import 'package:adszero/adapters/persistence/mappers/BrandJsonMapper.dart';
import 'package:adszero/adapters/persistence/mappers/PostJsonMapper.dart';
import 'package:adszero/adapters/persistence/mappers/SocialJsonMapper.dart';
import 'package:adszero/core/AnalisiCrescita/ReputationRisk/AcceptReputationRisksUseCase.dart';
import 'package:adszero/core/AnalisiCrescita/ReputationRisk/ReputationRisk.dart';
import 'package:adszero/core/AnalisiCrescita/ReputationRisk/ReputationRiskAnalyzer.dart';
import 'package:adszero/core/AnalisiCrescita/ReputationRisk/ReputationRiskFixer.dart';
import 'package:adszero/core/Fondazione/AppSettings/AppSettings.dart';
import 'package:adszero/core/Fondazione/BrandProfile/Brand.dart';
import 'package:adszero/core/Fondazione/BrandProfile/Logo.dart';
import 'package:adszero/core/Fondazione/SocialAccount/Social.dart';
import 'package:adszero/core/Fondazione/SocialCollection/Post.dart';
import 'package:adszero/core/shared_domain/ImageData.dart';
import 'package:adszero/core/ProduzioneInvio/Creation/CreationDraft.dart';
import 'package:adszero/core/ProduzioneInvio/Creation/CreativeChatAgent.dart';
import 'package:adszero/core/ProduzioneInvio/Creation/CreativeContentGenerator.dart';
import 'package:adszero/core/ProduzioneInvio/Creation/CreativeFormat.dart';
import 'package:adszero/core/ProduzioneInvio/Creation/PromptIdeasGenerator.dart';
import 'package:adszero/core/ProduzioneInvio/Creation/PromptIdeasResult.dart';
import 'package:adszero/core/shared_domain/LLMMessage.dart';
import 'package:adszero/core/shared_domain/LLMRequest.dart';
import 'package:adszero/core/shared_domain/StructuredLLMResult.dart';
import 'package:adszero/ports/ai_media/ImageGenerationPort.dart';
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
    model: ReputationRiskAnalyzer.defaultModel,
  );
}

Post _post(
  String caption, {
  int? reactions,
  bool draft = false,
  List<ReputationRisk> risks = const <ReputationRisk>[],
}) {
  return Post.fromBytes(
    social: Social('instagram', <String, dynamic>{
      'accessToken': 'token',
      'instagramBusinessAccountId': '123',
    }),
    caption: caption,
    imageBytes: <int>[1, 2, 3],
    reactionCount: reactions,
    isDraft: draft,
    reputationRisks: risks,
  );
}

const Brand _brand = Brand(
  'Acme Studio',
  'Studio creativo di design sostenibile.',
  null,
  <Social>[],
  <String>['#0EA5E9', '#4F46E5'],
);

void main() {
  group('Process_Rischi', () {
    test('analizza in batch con schema risk_report e riprova il batch', () async {
      int calls = 0;
      final _FakeLlm llm = _FakeLlm((LLMRequest request) async {
        calls++;
        if (calls == 1) {
          throw Exception('Errore temporaneo');
        }
        return _structured(<String, dynamic>{
          'analyses': <Map<String, dynamic>>[
            <String, dynamic>{
              'postIndex': 0,
              'risks': <Map<String, dynamic>>[
                <String, dynamic>{
                  'riskId': 'R1',
                  'problem': 'Claim non verificato',
                  'severity': 'high',
                  'motivation': 'Il claim promette risultati assoluti.',
                  'impact': 'Perdita di credibilità del brand.',
                  'missingData': 'Dati di laboratorio',
                  'element': 'text',
                  'fixSuggestions': <String>[
                    'Riformulare il claim',
                    'Aggiungere una fonte',
                  ],
                },
              ],
            },
          ],
        });
      });
      final ReputationRiskAnalyzer analyzer = ReputationRiskAnalyzer(
        llm: llm,
        batchSize: 10,
      );

      final List<Post> analyzed = await analyzer.analyze(_brand, <Post>[
        _post('Il prodotto elimina il 100% dei batteri'),
      ]);

      expect(llm.requests, hasLength(2));
      final LLMRequest request = llm.requests.first;
      expect(request.model, 'deepseek/deepseek-v4.1-flash-1214');
      expect(request.responseFormat!.name, 'risk_report');
      expect(request.responseFormat!.strict, isTrue);
      expect(request.messages.last.content, contains('Acme Studio'));
      final List<ReputationRisk> risks = analyzed.single.reputationRisks;
      expect(risks, hasLength(1));
      expect(risks.single.id, 'R1');
      expect(risks.single.severity, ReputationRiskSeverity.high);
      expect(risks.single.element, ReputationRiskElement.text);
      expect(risks.single.status, ReputationRiskStatus.open);
      expect(risks.single.fixSuggestions, hasLength(2));
    });

    test('divide i post in batch senza spezzarli', () async {
      final _FakeLlm llm = _FakeLlm((LLMRequest request) async {
        return _structured(<String, dynamic>{
          'analyses': <Map<String, dynamic>>[
            <String, dynamic>{
              'postIndex': 0,
              'risks': <Map<String, dynamic>>[],
            },
          ],
        });
      });
      final ReputationRiskAnalyzer analyzer = ReputationRiskAnalyzer(
        llm: llm,
        batchSize: 1,
      );

      final List<Post> analyzed = await analyzer.analyze(_brand, <Post>[
        _post('primo'),
        _post('secondo'),
      ]);

      expect(llm.requests, hasLength(2));
      expect(llm.requests[0].messages.last.content, contains('primo'));
      expect(llm.requests[0].messages.last.content, isNot(contains('secondo')));
      expect(analyzed, hasLength(2));
      expect(analyzed.every((Post post) => post.reputationRisks.isEmpty), isTrue);
    });

    test('accetta i rischi selezionati', () async {
      const ReputationRisk risk = ReputationRisk(
        id: 'R1',
        problem: 'Problema',
        severity: ReputationRiskSeverity.medium,
        motivation: 'Motivazione',
        impact: 'Impatto',
        element: ReputationRiskElement.text,
        fixSuggestions: <String>['Fix'],
      );
      final Post post = _post('testo', risks: const <ReputationRisk>[risk]);
      final Post accepted = await const AcceptReputationRisksUseCase().accept(
        post,
        <String>['R1'],
      );
      expect(accepted.reputationRisks.single.status, ReputationRiskStatus.accepted);
      expect(post.reputationRisks.single.status, ReputationRiskStatus.open);
    });

    test('fixer genera nuova caption e nuova immagine', () async {
      final _FakeLlm llm = _FakeLlm((LLMRequest request) async {
        return _structured(<String, dynamic>{
          'caption': 'Claim corretto e trasparente.',
          'imagePrompt': 'Packaging minimal su sfondo chiaro',
          'needsNewImage': true,
          'riskResolutions': <Map<String, dynamic>>[
            <String, dynamic>{
              'riskId': 'R1',
              'resolution': 'Claim riformulato',
            },
          ],
        });
      });
      final ReputationRiskFixer fixer = ReputationRiskFixer(
        llm: llm,
        imageGenerator: _FakeImageGenerator(),
      );
      const ReputationRisk risk = ReputationRisk(
        id: 'R1',
        problem: 'Claim assoluto',
        severity: ReputationRiskSeverity.high,
        motivation: 'Segnale',
        impact: 'Impatto',
        element: ReputationRiskElement.image,
        fixSuggestions: <String>['Rimuovere claim'],
      );
      final result = await fixer.fix(
        brand: _brand,
        post: _post('claim', risks: const <ReputationRisk>[risk]),
        risks: const <ReputationRisk>[risk],
      );
      expect(result.caption, 'Claim corretto e trasparente.');
      expect(result.image, isNotNull);
      expect(result.image!.bytes, <int>[9, 8, 7]);
      expect(result.resolutions, hasLength(1));
      expect(llm.requests.single.responseFormat!.name, 'emit_fix');
    });
  });

  group('Persistenza BPMN', () {
    test('Post serializza rischi reputazionali, bozza e reazioni', () {
      const ReputationRisk risk = ReputationRisk(
        id: 'R1',
        problem: 'Problema',
        severity: ReputationRiskSeverity.critical,
        motivation: 'Motivazione',
        impact: 'Impatto',
        element: ReputationRiskElement.video,
        fixSuggestions: <String>['Fix 1', 'Fix 2'],
        missingData: 'Contesto',
        status: ReputationRiskStatus.fixed,
      );
      final Post post = _post(
        'caption',
        reactions: 42,
        draft: true,
        risks: const <ReputationRisk>[risk],
      );
      final Post decoded = PostJsonMapper.fromWritable(
        PostJsonMapper.toWritable(post),
      );
      expect(decoded.isDraft, isTrue);
      expect(decoded.reactionCount, 42);
      expect(decoded.reputationRisks, hasLength(1));
      expect(decoded.reputationRisks.single.element, ReputationRiskElement.video);
      expect(decoded.reputationRisks.single.status, ReputationRiskStatus.fixed);
      expect(decoded.reputationRisks.single.fixSuggestions, hasLength(2));
      expect(decoded.reputationRisks.single.missingData, 'Contesto');
    });

    test('Brand serializza colori e autoSync del social', () {
      final Social social = Social(
        'linkedin',
        <String, dynamic>{'accessToken': 'token', 'authorUrn': 'urn:li:person:1'},
        const <Post>[],
        true,
      );
      final Brand brand = Brand(
        'Acme',
        'Descrizione',
        Logo(<int>[1, 2, 3], fileName: 'logo.png'),
        <Social>[social],
        <String>['#0EA5E9'],
      );
      final Brand decoded = BrandJsonMapper.fromWritable(
        BrandJsonMapper.toWritable(brand),
      );
      expect(decoded.colors, <String>['#0EA5E9']);
      expect(decoded.social.single.autoSync, isTrue);
      expect(
        SocialJsonMapper.fromWritable(SocialJsonMapper.toWritable(social))
            .autoSync,
        isTrue,
      );
    });

    test('AppSettings salva openRouterKeyVerified', () async {
      final String suffix = DateTime.now().microsecondsSinceEpoch.toString();
      final Memory memory = Memory('SettingsTest_$suffix');
      final FileAppSettingsRepositoryAdapter adapter =
          FileAppSettingsRepositoryAdapter(memory: memory);
      try {
        await adapter.save(
          const AppSettings(
            openRouterApiKey: 'sk-test-key',
            openRouterKeyVerified: true,
          ),
        );
        final AppSettings loaded = await adapter.load();
        expect(loaded.openRouterApiKey, 'sk-test-key');
        expect(loaded.openRouterKeyVerified, isTrue);
      } finally {
        final Directory dir = Directory('assets/SettingsTest_$suffix');
        if (await dir.exists()) {
          await dir.delete(recursive: true);
        }
      }
    });

    test('CreationDraftRepository salva, elenca ed elimina bozze', () async {
      final String suffix = DateTime.now().microsecondsSinceEpoch.toString();
      final Memory memory = Memory('DraftsTest_$suffix');
      final FileCreationDraftRepositoryAdapter repository =
          FileCreationDraftRepositoryAdapter(memory: memory);
      try {
        final DateTime now = DateTime(2026, 12, 30, 12);
        final CreationDraft draft = CreationDraft(
          id: 'd1',
          brandName: 'Acme',
          prompt: 'Post estivo',
          format: CreativeFormat.image,
          caption: 'Ciao estate',
          tags: const <String>['estate', 'sole'],
          image: ImageDataFactory.png(),
          scenes: const <String>['Scena 1'],
          platforms: const <String>['instagram'],
          createdAt: now,
        );
        await repository.save(draft);
        final List<CreationDraft> listed = await repository.listAll();
        expect(listed, hasLength(1));
        expect(listed.single.caption, 'Ciao estate');
        expect(listed.single.tags, <String>['estate', 'sole']);
        expect(listed.single.image, isNotNull);
        await repository.save(draft.copyWith(published: true));
        expect((await repository.listAll()).single.published, isTrue);
        await repository.delete('d1');
        expect(await repository.listAll(), isEmpty);
      } finally {
        final Directory dir = Directory('assets/DraftsTest_$suffix');
        if (await dir.exists()) {
          await dir.delete(recursive: true);
        }
      }
    });
  });

  group('Process_Idee e Creazione', () {
    test('chat agent chiede chiarimenti e poi approva il brief', () async {
      final _FakeLlm llm = _FakeLlm((LLMRequest request) async {
        return _structured(<String, dynamic>{
          'needsClarification': true,
          'questions': <String>['Per quale canale?'],
          'format': 'image',
          'briefSummary': 'Post lancio estate',
        });
      });
      final CreativeChatAgent agent = CreativeChatAgent(llm: llm);
      final decision = await agent.evaluate(_brand, <LLMMessage>[
        const LLMMessage.user('Crea un post per l\'estate'),
      ]);
      expect(decision.needsClarification, isTrue);
      expect(decision.questions, <String>['Per quale canale?']);
      expect(llm.requests.single.responseFormat!.name, 'creative_brief');
    });

    test('content generator crea caption, tag e storyboard', () async {
      final _FakeLlm llm = _FakeLlm((LLMRequest request) async {
        return _structured(<String, dynamic>{
          'caption': 'Nuova collezione estiva',
          'tags': <String>['#estate', 'moda'],
          'imagePrompt': 'Foto prodotto al mare',
          'scenes': <String>['Apertura', 'Dettaglio', 'Chiusura'],
        });
      });
      final CreativeContentGenerator generator = CreativeContentGenerator(
        llm: llm,
      );
      final content = await generator.generate(
        _brand,
        'Post collezione estiva',
        CreativeFormat.video,
      );
      expect(content.caption, 'Nuova collezione estiva');
      expect(content.tags, <String>['estate', 'moda']);
      expect(content.scenes, hasLength(3));
      expect(llm.requests.single.responseFormat!.name, 'creative_content');
    });

    test('prompt ideas segnala dati reazioni mancanti', () async {
      final _FakeLlm llm = _FakeLlm((LLMRequest request) async {
        throw StateError('non deve essere chiamato');
      });
      final PromptIdeasResult result = await PromptIdeasGenerator(
        llm: llm,
      ).generate(_brand, <Post>[_post('senza reazioni')]);
      expect(result.hasReactionData, isFalse);
      expect(result.ideas, isEmpty);
      expect(llm.requests, isEmpty);
    });

    test('prompt ideas ordina per reazioni e mappa i riferimenti', () async {
      final _FakeLlm llm = _FakeLlm((LLMRequest request) async {
        final String prompt = request.messages.last.content;
        expect(prompt.indexOf('Molto apprezzato'), lessThan(prompt.indexOf('Poco apprezzato')));
        return _structured(<String, dynamic>{
          'ideas': <Map<String, dynamic>>[
            <String, dynamic>{
              'prompt': 'Racconta il dietro le quinte',
              'inspiredPostIndexes': <int>[0],
              'features': <String>['Dietro le quinte', 'Tono fresco'],
            },
          ],
        });
      });
      final PromptIdeasResult result = await PromptIdeasGenerator(
        llm: llm,
      ).generate(_brand, <Post>[
        _post('Poco apprezzato', reactions: 2),
        _post('Molto apprezzato', reactions: 50),
      ]);
      expect(result.hasReactionData, isTrue);
      expect(result.ideas, hasLength(1));
      expect(result.ideas.single.inspiredPosts, <String>['Molto apprezzato']);
      expect(result.ideas.single.features, hasLength(2));
      expect(llm.requests.single.responseFormat!.name, 'prompt_ideas');
    });
  });
}

class _FakeImageGenerator implements ImageGenerationPort {
  @override
  Future<List<int>> generateImage(String prompt, {String? size}) async {
    return <int>[9, 8, 7];
  }
}

class ImageDataFactory {
  static ImageData png() {
    return ImageData.fromBase64(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwAD'
      'hgGAWjR9awAAAABJRU5ErkJggg==',
    );
  }
}
