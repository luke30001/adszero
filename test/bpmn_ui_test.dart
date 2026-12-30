import 'dart:convert';
import 'dart:typed_data';

import 'package:adszero/adapters/ui/CreationPage.dart';
import 'package:adszero/adapters/ui/ReputationRiskPage.dart';
import 'package:adszero/core/AnalisiCrescita/ReputationRisk/AcceptReputationRisksUseCase.dart';
import 'package:adszero/core/AnalisiCrescita/ReputationRisk/ReputationFixResult.dart';
import 'package:adszero/core/AnalisiCrescita/ReputationRisk/ReputationRisk.dart';
import 'package:adszero/core/Fondazione/BrandProfile/Brand.dart';
import 'package:adszero/core/Fondazione/SocialAccount/Social.dart';
import 'package:adszero/core/Fondazione/SocialCollection/Post.dart';
import 'package:adszero/core/ProduzioneInvio/Creation/CreationDraft.dart';
import 'package:adszero/core/ProduzioneInvio/Creation/CreativeChatAgent.dart';
import 'package:adszero/core/ProduzioneInvio/Creation/CreativeContentGenerator.dart';
import 'package:adszero/core/ProduzioneInvio/Creation/PromptIdeasGenerator.dart';
import 'package:adszero/core/shared_domain/ImageData.dart';
import 'package:adszero/core/shared_domain/LLMRequest.dart';
import 'package:adszero/core/shared_domain/StructuredLLMResult.dart';
import 'package:adszero/ports/ai_media/LLMPort.dart';
import 'package:adszero/ports/inbound/AcceptReputationRisksInputPort.dart';
import 'package:adszero/ports/inbound/AnalyzeReputationRisksInputPort.dart';
import 'package:adszero/ports/inbound/CreationDraftsInputPort.dart';
import 'package:adszero/ports/inbound/FixReputationRisksInputPort.dart';
import 'package:adszero/ports/inbound/GenerateCreativeImageInputPort.dart';
import 'package:adszero/ports/inbound/PublishSocialPostInputPort.dart';
import 'package:adszero/ports/inbound/SaveBrandInputPort.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final Uint8List _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwAD'
  'hgGAWjR9awAAAABJRU5ErkJggg==',
);

Post _post(String caption) {
  return Post.fromBytes(
    social: Social('instagram', <String, dynamic>{}),
    caption: caption,
    imageBytes: _pngBytes,
  );
}

const ReputationRisk _risk = ReputationRisk(
  id: 'R1',
  problem: 'Claim non verificato',
  severity: ReputationRiskSeverity.high,
  motivation: 'Promette risultati assoluti',
  impact: 'Perdita di credibilità',
  element: ReputationRiskElement.text,
  fixSuggestions: <String>['Riformulare il claim'],
);

class _FakeSaveBrand implements SaveBrandInputPort {
  Brand? saved;

  @override
  Future<bool> saveBrand(Brand brand, {String? hash}) async {
    saved = brand;
    return false;
  }
}

class _FakeAnalyze implements AnalyzeReputationRisksInputPort {
  @override
  Future<List<Post>> analyze(Brand brand, List<Post> posts) async {
    return <Post>[
      for (final Post post in posts)
        post.withReputationRisks(const <ReputationRisk>[_risk]),
    ];
  }
}

class _FakeAccept implements AcceptReputationRisksInputPort {
  int calls = 0;

  @override
  Future<Post> accept(Post post, List<String> riskIds) async {
    calls++;
    return const AcceptReputationRisksUseCase().accept(post, riskIds);
  }
}

class _FakeFix implements FixReputationRisksInputPort {
  int calls = 0;

  @override
  Future<ReputationFixResult> fix(
    Brand brand,
    Post post,
    List<ReputationRisk> risks,
  ) async {
    calls++;
    return const ReputationFixResult(
      caption: 'Claim corretto',
      resolutions: <String>['R1: claim riformulato'],
    );
  }
}

class _FakeLlm implements LLMPort {
  @override
  Future<StructuredLLMResult> complete(LLMRequest request) async {
    final String schema = request.responseFormat?.name ?? '';
    final Map<String, dynamic> data;
    if (schema == 'creative_brief') {
      data = <String, dynamic>{
        'needsClarification': false,
        'questions': <String>[],
        'format': 'image',
        'briefSummary': 'Post lancio collezione estiva',
      };
    } else {
      data = <String, dynamic>{
        'caption': 'Lancio estate',
        'tags': <String>['estate'],
        'imagePrompt': 'Sole e mare',
        'scenes': <String>[],
      };
    }
    return StructuredLLMResult(
      content: jsonEncode(data),
      data: data,
      model: CreativeChatAgent.defaultModel,
    );
  }
}

class _FakeImage implements GenerateCreativeImageInputPort {
  @override
  Future<ImageData> generate(String prompt, {String? size}) async {
    return ImageData.fromBytes(_pngBytes);
  }
}

class _FakeDrafts implements CreationDraftsInputPort {
  final List<CreationDraft> drafts = <CreationDraft>[];

  @override
  Future<void> delete(String id) async {
    drafts.removeWhere((CreationDraft draft) => draft.id == id);
  }

  @override
  Future<List<CreationDraft>> list() async => List<CreationDraft>.of(drafts);

  @override
  Future<void> save(CreationDraft draft) async {
    drafts.removeWhere((CreationDraft item) => item.id == draft.id);
    drafts.add(draft);
  }
}

class _FakePublish implements PublishSocialPostInputPort {
  int calls = 0;

  @override
  Future<bool> publish(
    Social social,
    String imageBase64,
    String caption, {
    String? imageUrl,
  }) async {
    calls++;
    return true;
  }
}

void main() {
  testWidgets('ReputationRiskPage analizza, accetta e salva i rischi', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final _FakeSaveBrand saveBrand = _FakeSaveBrand();
    final _FakeAnalyze analyze = _FakeAnalyze();
    final _FakeAccept accept = _FakeAccept();
    final _FakeFix fix = _FakeFix();
    final Brand brand = Brand(
      'Acme',
      'Studio creativo',
      null,
      <Social>[
        Social('instagram', <String, dynamic>{}, <Post>[_post('Post di prova')]),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ReputationRiskPage(
          brand: brand,
          brandHash: 'hash',
          saveBrand: saveBrand,
          analyzeRisks: analyze,
          acceptRisks: accept,
          fixRisks: fix,
        ),
      ),
    );

    expect(find.text('Analisi rischi'), findsOneWidget);
    expect(find.text('Post di prova'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.check_box_outline_blank_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Analizza 1 post'));
    await tester.pumpAndSettle();

    expect(find.text('Claim non verificato'), findsOneWidget);
    expect(find.text('Alta'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.check_box_outline_blank_rounded).last);
    await tester.pumpAndSettle();
    expect(find.text('1 rischio selezionato'), findsOneWidget);

    await tester.tap(find.text('Accetta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accetta selezionati'));
    await tester.pumpAndSettle();

    expect(accept.calls, 1);
    expect(find.text('Accettato'), findsOneWidget);
    expect(saveBrand.saved, isNotNull);
    final Post savedPost = saveBrand.saved!.social.single.posts.single;
    expect(savedPost.reputationRisks.single.status, ReputationRiskStatus.accepted);
  });

  testWidgets('ReputationRiskPage corregge i rischi e salva una bozza', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final _FakeSaveBrand saveBrand = _FakeSaveBrand();
    final _FakeFix fix = _FakeFix();
    final Brand brand = Brand(
      'Acme',
      'Studio creativo',
      null,
      <Social>[
        Social('instagram', <String, dynamic>{}, <Post>[
          _post('Post di prova').withReputationRisks(
            const <ReputationRisk>[_risk],
          ),
        ]),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ReputationRiskPage(
          brand: brand,
          brandHash: 'hash',
          saveBrand: saveBrand,
          analyzeRisks: _FakeAnalyze(),
          acceptRisks: _FakeAccept(),
          fixRisks: fix,
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.check_box_outline_blank_rounded).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Correggi selezionati'));
    await tester.pumpAndSettle();

    expect(fix.calls, 1);
    expect(find.text('Esito correzioni'), findsOneWidget);
    final Post draft = saveBrand.saved!.social.single.posts.last;
    expect(draft.isDraft, isTrue);
    expect(draft.caption, 'Claim corretto');
  });

  testWidgets('CreationPage crea bozza, pubblica e salva nello storico', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final _FakeDrafts drafts = _FakeDrafts();
    final _FakePublish publish = _FakePublish();
    final Social instagram = Social('instagram', <String, dynamic>{
      'accessToken': 'token',
      'instagramBusinessAccountId': '123',
    });
    final Brand brand = Brand('Acme', 'Studio creativo', null, <Social>[
      instagram,
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: CreationPage(
          brand: brand,
          chatAgent: CreativeChatAgent(llm: _FakeLlm()),
          contentGenerator: CreativeContentGenerator(llm: _FakeLlm()),
          ideasGenerator: PromptIdeasGenerator(llm: _FakeLlm()),
          generateImage: _FakeImage(),
          publishPost: publish,
          drafts: drafts,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Crea con AI'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField).first,
      'Crea un post per la collezione estiva',
    );
    await tester.tap(find.text('Invia'));
    await tester.pumpAndSettle();

    expect(find.text('Revisione bozza'), findsOneWidget);
    expect(find.text('Lancio estate'), findsOneWidget);
    await tester.tap(find.text('Pubblica'));
    await tester.pumpAndSettle();

    expect(publish.calls, 1);
    expect(find.text('Esito pubblicazione'), findsOneWidget);
    expect(drafts.drafts, hasLength(1));
    expect(drafts.drafts.single.published, isTrue);
  });
}
