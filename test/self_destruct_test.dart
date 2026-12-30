import 'dart:io';

import 'package:adszero/adapters/persistence/FileSelfDestructAdapter.dart';
import 'package:adszero/adapters/ui/HomePage.dart';
import 'package:adszero/core/Fondazione/AppSettings/AppSettings.dart';
import 'package:adszero/core/Fondazione/BrandProfile/Brand.dart';
import 'package:adszero/core/Fondazione/BrandProfile/StoredBrand.dart';
import 'package:adszero/core/Fondazione/SocialAccount/AccountPage.dart';
import 'package:adszero/core/Fondazione/SocialAccount/MetaOAuthSession.dart';
import 'package:adszero/core/Fondazione/SocialAccount/Social.dart';
import 'package:adszero/core/Fondazione/SocialAccount/SocialPlatform.dart';
import 'package:adszero/ports/inbound/DeleteBrandInputPort.dart';
import 'package:adszero/ports/inbound/DestroyAllDataInputPort.dart';
import 'package:adszero/ports/inbound/ListAccountPagesInputPort.dart';
import 'package:adszero/ports/inbound/ListBrandsInputPort.dart';
import 'package:adszero/ports/inbound/LoadAppSettingsInputPort.dart';
import 'package:adszero/ports/inbound/MetaOAuthInputPort.dart';
import 'package:adszero/ports/inbound/RefreshSocialPostsInputPort.dart';
import 'package:adszero/ports/inbound/SaveAppSettingsInputPort.dart';
import 'package:adszero/ports/inbound/SaveBrandInputPort.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeDestroyAllData implements DestroyAllDataInputPort {
  int calls = 0;
  Object? error;

  @override
  Future<void> destroyAll() async {
    calls++;
    if (error != null) {
      throw error!;
    }
  }
}

class _FakeListBrands implements ListBrandsInputPort {
  _FakeListBrands(this.entries);

  final List<StoredBrand> entries;

  @override
  Future<List<StoredBrand>> listBrands() async => entries;
}

class _FakeSaveBrand implements SaveBrandInputPort {
  @override
  Future<bool> saveBrand(Brand brand, {String? hash}) async => false;
}

class _FakeDeleteBrand implements DeleteBrandInputPort {
  @override
  Future<void> deleteBrand(String hash) async {}
}

class _FakeListAccountPages implements ListAccountPagesInputPort {
  @override
  Future<List<AccountPage>> listAccountPages({
    required SocialPlatform platform,
    required String accessToken,
    String? graphApiVersion,
  }) async => const <AccountPage>[];
}

class _FakeMetaOAuth implements MetaOAuthInputPort {
  @override
  Future<MetaOAuthSession> authorize() async =>
      const MetaOAuthSession(accessToken: 'token');

  @override
  Future<MetaOAuthSession> authorizeInstagram() async =>
      const MetaOAuthSession(accessToken: 'token');
}

class _FakeRefreshSocialPosts implements RefreshSocialPostsInputPort {
  @override
  Future<Social> refresh(Social social) async => social;
}

class _FakeLoadAppSettings implements LoadAppSettingsInputPort {
  @override
  Future<AppSettings> load() async => const AppSettings();
}

class _FakeSaveAppSettings implements SaveAppSettingsInputPort {
  @override
  Future<void> save(AppSettings settings) async {}
}

Home _buildHome({
  required _FakeDestroyAllData destroyer,
  required List<StoredBrand> entries,
  VoidCallback? onIndexChanged,
  List<StoredBrand>? initialBrands,
}) {
  return Home(
    listBrands: _FakeListBrands(entries),
    saveBrand: _FakeSaveBrand(),
    deleteBrand: _FakeDeleteBrand(),
    destroyAllData: destroyer,
    listAccountPages: _FakeListAccountPages(),
    metaOAuth: _FakeMetaOAuth(),
    refreshSocialPosts: _FakeRefreshSocialPosts(),
    loadSettings: _FakeLoadAppSettings(),
    saveSettings: _FakeSaveAppSettings(),
    initialBrands: initialBrands,
    onIndexChanged: onIndexChanged,
  );
}

void main() {
  group('FileSelfDestructAdapter', () {
    test('elimina ricorsivamente la radice ed è idempotente', () async {
      final Directory root = await Directory.systemTemp.createTemp(
        'adszero_self_destruct',
      );
      addTearDown(() async {
        if (await root.exists()) {
          await root.delete(recursive: true);
        }
      });
      await Directory('${root.path}${Platform.pathSeparator}Brand')
          .create(recursive: true);
      await File(
        '${root.path}${Platform.pathSeparator}Brand${Platform.pathSeparator}a.json',
      ).writeAsString('{}');
      await File('${root.path}${Platform.pathSeparator}Index.json')
          .writeAsString('[]');

      final FileSelfDestructAdapter destroyer = FileSelfDestructAdapter(
        root: root.path,
      );
      await destroyer.destroy();

      expect(await root.exists(), isFalse);
      await expectLater(destroyer.destroy(), completes);
    });
  });

  group('Home autodistruzione', () {
    testWidgets('annulla senza chiamare la porta', (WidgetTester tester) async {
      final _FakeDestroyAllData destroyer = _FakeDestroyAllData();
      final List<StoredBrand> entries = <StoredBrand>[
        (hash: 'hash', brand: const Brand('Brand test', 'Descrizione')),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: _buildHome(
            destroyer: destroyer,
            entries: entries,
            initialBrands: entries,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Distruggi tutti i dati'));
      await tester.pumpAndSettle();
      expect(find.text('Distruggere tutti i dati?'), findsOneWidget);

      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();

      expect(destroyer.calls, 0);
      expect(find.text('Brand test'), findsOneWidget);
    });

    testWidgets('conferma e distrugge i dati chiamando la porta', (
      WidgetTester tester,
    ) async {
      final _FakeDestroyAllData destroyer = _FakeDestroyAllData();
      int indexChanges = 0;
      final List<StoredBrand> entries = <StoredBrand>[
        (hash: 'hash', brand: const Brand('Brand test', 'Descrizione')),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: _buildHome(
            destroyer: destroyer,
            entries: entries,
            initialBrands: entries,
            onIndexChanged: () => indexChanges++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Distruggi tutti i dati'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Distruggi'));
      await tester.pumpAndSettle();

      expect(destroyer.calls, 1);
      expect(indexChanges, 1);
      expect(find.text('Nessun brand salvato.'), findsOneWidget);
      expect(find.text('Tutti i dati sono stati eliminati.'), findsOneWidget);
    });
  });
}
