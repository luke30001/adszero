import 'dart:convert';
import 'dart:typed_data';

import 'package:adszero/adapters/ui/CyberRiskPage.dart';
import 'package:adszero/adapters/ui/SocialPostsPage.dart';
import 'package:adszero/core/AnalisiCrescita/ReputationRisk/CyberRisk.dart';
import 'package:adszero/core/Fondazione/SocialAccount/Social.dart';
import 'package:adszero/core/Fondazione/SocialCollection/Post.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final Uint8List _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwAD'
  'hgGAWjR9awAAAABJRU5ErkJggg==',
);

Post _post(String caption, {bool hide = false, CyberRiskAnalysis? analysis}) {
  final Post post = Post.fromBytes(
    social: Social('instagram', <String, dynamic>{}),
    caption: caption,
    imageBytes: _pngBytes,
    hide: hide,
  );
  return analysis == null ? post : post.withCyberRiskAnalysis(analysis);
}

const CyberRiskAnalysis _criticalAnalysis = CyberRiskAnalysis(
  riskLevel: CyberRiskSeverity.critical,
  summary: 'Credenziale esposta.',
  risks: <CyberRisk>[
    CyberRisk(
      category: CyberRiskCategory.credentials,
      severity: CyberRiskSeverity.critical,
      description: 'Password in chiaro nel testo.',
      evidence: 'password admin123',
      recommendation: 'Rimuovere il post e cambiare la password.',
    ),
  ],
);

const CyberRiskAnalysis _twoRisksAnalysis = CyberRiskAnalysis(
  riskLevel: CyberRiskSeverity.critical,
  summary: 'Credenziale e posizione esposte.',
  risks: <CyberRisk>[
    CyberRisk(
      category: CyberRiskCategory.credentials,
      severity: CyberRiskSeverity.critical,
      description: 'Password in chiaro nel testo.',
      evidence: 'password admin123',
      recommendation: 'Rimuovere il post e cambiare la password.',
    ),
    CyberRisk(
      category: CyberRiskCategory.geolocation,
      severity: CyberRiskSeverity.low,
      description: 'Citta visibile nella foto.',
      evidence: 'Milano',
      recommendation: 'Rimuovere la citta dalla caption.',
    ),
  ],
);

const CyberRiskAnalysis _safeAnalysis = CyberRiskAnalysis(
  riskLevel: CyberRiskSeverity.none,
  summary: 'Nessun rischio rilevato.',
  risks: <CyberRisk>[],
);

void main() {
  testWidgets(
    'CyberRiskPage nasconde i rischi accettati e li mostra su richiesta',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: CyberRiskPage(
            platformLabel: 'Instagram',
            posts: <Post>[
              _post('Password in chiaro', analysis: _criticalAnalysis),
              _post('Foto del team', analysis: _safeAnalysis),
            ],
          ),
        ),
      );

      expect(find.text('Post a rischio'), findsOneWidget);
      expect(find.byTooltip('Accetta rischio'), findsOneWidget);
      expect(find.byTooltip('Mostra rischi accettati'), findsNothing);

      await tester.tap(find.byTooltip('Accetta rischio'));
      await tester.pumpAndSettle();

      expect(find.text('Post a rischio'), findsNothing);
      expect(find.byTooltip('Accetta rischio'), findsNothing);
      expect(find.text('Rischio accettato'), findsNothing);
      expect(find.text('Password in chiaro'), findsNothing);
      expect(
        find.text('Nessun rischio cyber attivo: 1 rischio accettato.'),
        findsOneWidget,
      );
      expect(find.byTooltip('Mostra rischi accettati'), findsOneWidget);

      await tester.tap(find.byTooltip('Mostra rischi accettati'));
      await tester.pumpAndSettle();

      expect(find.text('Rischi accettati'), findsOneWidget);
      expect(find.text('Rischio accettato'), findsOneWidget);
      expect(find.text('Password in chiaro'), findsOneWidget);
      expect(find.byTooltip('Nascondi rischi accettati'), findsOneWidget);
      expect(find.byTooltip('Revoca accettazione'), findsNothing);

      await tester.tap(find.text('Password in chiaro'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Revoca accettazione'), findsOneWidget);

      await tester.tap(find.byTooltip('Revoca accettazione'));
      await tester.pumpAndSettle();

      expect(find.text('Post a rischio'), findsOneWidget);
      expect(find.text('Rischi accettati'), findsNothing);
      expect(find.byTooltip('Accetta rischio'), findsOneWidget);
      expect(find.byTooltip('Mostra rischi accettati'), findsNothing);
    },
  );

  testWidgets('ogni rischio può essere accettato singolarmente', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: CyberRiskPage(
          platformLabel: 'Instagram',
          posts: <Post>[
            _post('Post con due rischi', analysis: _twoRisksAnalysis),
          ],
        ),
      ),
    );

    expect(find.text('Post a rischio'), findsOneWidget);
    expect(find.byTooltip('Accetta rischio'), findsNWidgets(2));
    expect(find.text('Citta visibile nella foto.'), findsOneWidget);
    expect(find.text('Password in chiaro nel testo.'), findsOneWidget);

    // Accetta solo il rischio basso (secondo nell'elenco).
    await tester.tap(find.byTooltip('Accetta rischio').last);
    await tester.pumpAndSettle();

    expect(find.text('Post a rischio'), findsOneWidget);
    expect(find.text('Password in chiaro nel testo.'), findsOneWidget);
    expect(find.text('Citta visibile nella foto.'), findsNothing);
    expect(find.text('Rischio accettato'), findsNothing);
    expect(find.byTooltip('Accetta rischio'), findsOneWidget);
    expect(find.textContaining('1 accettato'), findsOneWidget);
    expect(find.text('Accettati '), findsOneWidget);
    expect(find.byTooltip('Mostra rischi accettati'), findsOneWidget);

    await tester.tap(find.byTooltip('Mostra rischi accettati'));
    await tester.pumpAndSettle();

    expect(find.text('Citta visibile nella foto.'), findsOneWidget);
    expect(find.text('Rischio accettato'), findsOneWidget);
    expect(find.byTooltip('Revoca accettazione'), findsOneWidget);
    expect(find.byTooltip('Accetta rischio'), findsOneWidget);
    expect(find.text('Rischi accettati'), findsNothing);

    // Accetta anche il rischio critico: il post passa tra gli accettati.
    await tester.tap(find.byTooltip('Accetta rischio'));
    await tester.pumpAndSettle();

    expect(find.text('Post a rischio'), findsNothing);
    expect(find.text('Rischi accettati'), findsOneWidget);
    expect(find.byTooltip('Accetta rischio'), findsNothing);
    expect(
      find.text('Nessun rischio cyber attivo: 2 rischi accettati.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'l\'accettazione del rischio aggiorna i post e il badge dei rischi',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final Social social = Social('instagram', <String, dynamic>{}, <Post>[
        _post('Password in chiaro', analysis: _criticalAnalysis),
        _post('Foto del team', analysis: _safeAnalysis),
      ]);
      Social? popped;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              return Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      popped = await Navigator.of(context).push<Social>(
                        MaterialPageRoute<Social>(
                          builder: (BuildContext context) =>
                              SocialPostsPage(social: social),
                        ),
                      );
                    },
                    child: const Text('Apri post'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Apri post'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Rischi cyber: 1 post a rischio'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.shield_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Accetta rischio'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byTooltip('Rischi cyber'), findsOneWidget);
      expect(find.byTooltip('Rischi cyber: 1 post a rischio'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(popped, isNotNull);
      expect(
        popped!.posts.first.cyberRiskAnalysis!.risks.single.accepted,
        isTrue,
      );
      expect(popped!.posts.last.cyberRiskAnalysis!.hasRisks, isFalse);
      expect(popped!.posts.last.cyberRiskAnalysis!.accepted, isFalse);
    },
  );

  testWidgets('CyberRiskPage mostra riepilogo e dettagli dei rischi', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: CyberRiskPage(
          platformLabel: 'Instagram',
          accountLabel: '17841400000000000',
          posts: <Post>[
            _post('Password in chiaro', analysis: _criticalAnalysis),
            _post('Foto del team', analysis: _safeAnalysis),
            _post('Post non analizzato'),
          ],
        ),
      ),
    );

    expect(find.text('Rischi cyber'), findsOneWidget);
    expect(find.text('Instagram · 17841400000000000'), findsOneWidget);
    expect(find.text('Rischio complessivo'), findsOneWidget);
    expect(find.text('Critico'), findsWidgets);
    expect(find.text('1 post a rischio su 3'), findsOneWidget);
    expect(find.text('Categorie rilevate'), findsOneWidget);
    expect(find.text('Credenziali e segreti'), findsWidgets);
    expect(find.text('Post a rischio'), findsOneWidget);
    expect(find.text('Password in chiaro'), findsWidgets);
    expect(find.text('Credenziale esposta.'), findsOneWidget);
    expect(find.text('Password in chiaro nel testo.'), findsOneWidget);
    expect(find.text('Evidenza: '), findsOneWidget);
    expect(find.text('password admin123'), findsOneWidget);
    expect(find.text('Consiglio: '), findsOneWidget);
    expect(
      find.text('Rimuovere il post e cambiare la password.'),
      findsOneWidget,
    );
    expect(find.text('Post senza rischi'), findsOneWidget);
    expect(find.text('Nessun rischio'), findsOneWidget);
    expect(find.textContaining('1 post non ancora analizzato'), findsOneWidget);
  });

  testWidgets('CyberRiskPage segnala l\'assenza di post analizzati', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CyberRiskPage(
          platformLabel: 'Instagram',
          posts: <Post>[_post('Post non analizzato')],
        ),
      ),
    );

    expect(find.text('Nessun post analizzato.'), findsOneWidget);
    expect(find.textContaining('sincronizzati dal social'), findsOneWidget);
  });

  testWidgets(
    'lo scudo in alto a destra nei post apre la UI dei rischi cyber',
    (WidgetTester tester) async {
      final Social social = Social('instagram', <String, dynamic>{}, <Post>[
        _post('Password in chiaro', analysis: _criticalAnalysis),
        _post('Foto del team', analysis: _safeAnalysis),
      ]);

      await tester.pumpWidget(
        MaterialApp(home: SocialPostsPage(social: social)),
      );
      await tester.pumpAndSettle();

      final Finder shield = find.byIcon(Icons.shield_outlined);
      expect(shield, findsOneWidget);
      expect(find.byTooltip('Rischi cyber: 1 post a rischio'), findsOneWidget);

      final Size screenSize =
          tester.view.physicalSize / tester.view.devicePixelRatio;
      final Offset shieldCenter = tester.getCenter(shield);
      expect(shieldCenter.dx, greaterThan(screenSize.width * 0.8));
      expect(shieldCenter.dy, lessThan(100));

      await tester.tap(shield);
      await tester.pumpAndSettle();

      expect(find.text('Rischi cyber'), findsOneWidget);
      expect(find.text('Rischio complessivo'), findsOneWidget);
      expect(find.text('Password in chiaro nel testo.'), findsOneWidget);
    },
  );
}
