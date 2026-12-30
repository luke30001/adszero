import 'package:adszero/adapters/ui/WizardPage.dart';
import 'package:adszero/core/Fondazione/AppSettings/AppSettings.dart';
import 'package:adszero/core/Fondazione/BrandProfile/Brand.dart';
import 'package:adszero/core/Fondazione/SocialAccount/AccountPage.dart';
import 'package:adszero/core/Fondazione/SocialAccount/MetaOAuthSession.dart';
import 'package:adszero/core/Fondazione/SocialAccount/Social.dart';
import 'package:adszero/core/Fondazione/SocialAccount/SocialPlatform.dart';
import 'package:adszero/ports/inbound/ListAccountPagesInputPort.dart';
import 'package:adszero/ports/inbound/LoadAppSettingsInputPort.dart';
import 'package:adszero/ports/inbound/MetaOAuthInputPort.dart';
import 'package:adszero/ports/inbound/RefreshSocialPostsInputPort.dart';
import 'package:adszero/ports/inbound/SaveAppSettingsInputPort.dart';
import 'package:adszero/ports/inbound/SaveBrandInputPort.dart';
import 'package:adszero/ports/inbound/TestOpenRouterKeyInputPort.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeSaveBrand implements SaveBrandInputPort {
  Brand? saved;

  @override
  Future<bool> saveBrand(Brand brand, {String? hash}) async {
    saved = brand;
    return true;
  }
}

class _FakeAccountPages implements ListAccountPagesInputPort {
  @override
  Future<List<AccountPage>> listAccountPages({
    required SocialPlatform platform,
    required String accessToken,
    String? graphApiVersion,
  }) async => const <AccountPage>[];
}

class _FakeOAuth implements MetaOAuthInputPort {
  @override
  Future<MetaOAuthSession> authorize() async =>
      const MetaOAuthSession(accessToken: 'token');

  @override
  Future<MetaOAuthSession> authorizeInstagram() async =>
      const MetaOAuthSession(accessToken: 'token');
}

class _FakeRefresh implements RefreshSocialPostsInputPort {
  @override
  Future<Social> refresh(Social social) async => social;
}

class _FakeLoadSettings implements LoadAppSettingsInputPort {
  _FakeLoadSettings(this.settings);

  AppSettings settings;

  @override
  Future<AppSettings> load() async => settings;
}

class _FakeSaveSettings implements SaveAppSettingsInputPort {
  AppSettings? saved;

  @override
  Future<void> save(AppSettings settings) async {
    saved = settings;
  }
}

class _FakeTestKey implements TestOpenRouterKeyInputPort {
  int calls = 0;

  @override
  Future<bool> test(String apiKey) async {
    calls++;
    return apiKey.trim() == 'valid-key';
  }
}

void main() {
  testWidgets('Wizard BPMN verifica la chiave prima di salvare', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final _FakeSaveBrand saveBrand = _FakeSaveBrand();
    final _FakeSaveSettings saveSettings = _FakeSaveSettings();
    final _FakeTestKey testKey = _FakeTestKey();
    final _FakeLoadSettings loadSettings = _FakeLoadSettings(
      const AppSettings(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Wizard(
          saveBrand: saveBrand,
          listAccountPages: _FakeAccountPages(),
          metaOAuth: _FakeOAuth(),
          refreshSocialPosts: _FakeRefresh(),
          loadSettings: loadSettings,
          saveSettings: saveSettings,
          testOpenRouterKey: testKey,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Configura AdsSystem'), findsOneWidget);
    expect(find.text('Passo 1 di 6'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Acme Studio');
    await tester.tap(find.text('Avanti'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'Studio creativo di design sostenibile.',
    );
    await tester.tap(find.text('Avanti'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 3 di 6'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'invalid-key');
    await tester.tap(find.text('Verifica e continua'));
    await tester.pumpAndSettle();
    expect(testKey.calls, 1);
    expect(
      find.text(
        'Chiave non valida o servizio non raggiungibile. Controllala e riprova.',
      ),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).first, 'valid-key');
    await tester.tap(find.text('Verifica e continua'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 4 di 6'), findsOneWidget);

    await tester.tap(find.text('Avanti'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 5 di 6'), findsOneWidget);
    expect(find.text('Auto-sync (consigliato)'), findsOneWidget);
    await tester.tap(find.text('Avanti'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 6 di 6'), findsOneWidget);
    // Seleziona un colore facoltativo.
    await tester.tap(find.bySemanticsLabel('Colore #0EA5E9'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Completa'));
    await tester.pumpAndSettle();

    expect(saveSettings.saved, isNotNull);
    expect(saveSettings.saved!.openRouterApiKey, 'valid-key');
    expect(saveSettings.saved!.openRouterKeyVerified, isTrue);
    expect(saveBrand.saved, isNotNull);
    expect(saveBrand.saved!.name, 'Acme Studio');
    expect(saveBrand.saved!.colors, <String>['#0EA5E9']);
  });
}
