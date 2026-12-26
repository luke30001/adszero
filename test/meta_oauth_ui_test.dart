import 'package:adszero/adapters/ui/SocialFormDialog.dart';
import 'package:adszero/core/Fondazione/SocialAccount/AccountPage.dart';
import 'package:adszero/core/Fondazione/SocialAccount/MetaOAuthSession.dart';
import 'package:adszero/core/Fondazione/SocialAccount/Social.dart';
import 'package:adszero/core/Fondazione/SocialAccount/SocialPlatform.dart';
import 'package:adszero/ports/inbound/ListAccountPagesInputPort.dart';
import 'package:adszero/ports/inbound/MetaOAuthInputPort.dart';
import 'package:adszero/ports/inbound/RefreshSocialPostsInputPort.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeMetaOAuth implements MetaOAuthInputPort {
  _FakeMetaOAuth(this.token, {this.instagramAccounts = const <AccountPage>[]});

  final String token;
  final List<AccountPage> instagramAccounts;
  int calls = 0;
  int instagramCalls = 0;

  @override
  Future<MetaOAuthSession> authorize() async {
    calls++;
    return MetaOAuthSession(accessToken: token);
  }

  @override
  Future<MetaOAuthSession> authorizeInstagram() async {
    instagramCalls++;
    return MetaOAuthSession(
      accessToken: token,
      instagramAccounts: instagramAccounts,
    );
  }
}

class _FakeAccountPages implements ListAccountPagesInputPort {
  _FakeAccountPages(this.pages);

  final List<AccountPage> pages;
  SocialPlatform? lastPlatform;
  String? lastToken;

  @override
  Future<List<AccountPage>> listAccountPages({
    required SocialPlatform platform,
    required String accessToken,
    String? graphApiVersion,
  }) async {
    lastPlatform = platform;
    lastToken = accessToken;
    return pages;
  }
}

class _FakeRefreshSocialPosts implements RefreshSocialPostsInputPort {
  @override
  Future<Social> refresh(Social social) async => social;
}

void main() {
  testWidgets(
    'Instagram usa il login Instagram e compila le credenziali dall\'account',
    (WidgetTester tester) async {
      final _FakeMetaOAuth oauth = _FakeMetaOAuth(
        'user-token',
        instagramAccounts: <AccountPage>[
          AccountPage(
            platform: SocialPlatform.instagram,
            pageId: '',
            pageName: 'prezzimatti',
            accountId: 'ig-1',
            accountUsername: 'prezzimatti',
            accessToken: 'user-token',
          ),
        ],
      );
      final _FakeAccountPages accountPages = _FakeAccountPages(
        const <AccountPage>[],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SocialFormDialog(
              accountPageSelection: accountPages,
              metaOAuth: oauth,
              refreshSocialPosts: _FakeRefreshSocialPosts(),
            ),
          ),
        ),
      );

      expect(find.text('Connetti con Instagram'), findsOneWidget);
      expect(find.text('Seleziona account Instagram'), findsNothing);

      await tester.tap(find.text('Connetti con Instagram'));
      await tester.pumpAndSettle();

      expect(oauth.instagramCalls, 1);
      expect(oauth.calls, 0);
      expect(accountPages.lastToken, isNull);
      expect(find.text('Account Instagram'), findsOneWidget);
      expect(find.text('prezzimatti · @prezzimatti · (ig-1)'), findsOneWidget);
      expect(find.text('user-token'), findsOneWidget);
      expect(find.text('ig-1'), findsOneWidget);
    },
  );

  testWidgets('Facebook usa Meta OAuth e carica le Pagine', (
    WidgetTester tester,
  ) async {
    final _FakeMetaOAuth oauth = _FakeMetaOAuth('user-token');
    final _FakeAccountPages accountPages = _FakeAccountPages(<AccountPage>[
      AccountPage(
        platform: SocialPlatform.facebook,
        pageId: 'page-1',
        pageName: 'Pagina',
        accessToken: 'page-token',
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SocialFormDialog(
            initial: Social('facebook', <String, dynamic>{}),
            accountPageSelection: accountPages,
            metaOAuth: oauth,
            refreshSocialPosts: _FakeRefreshSocialPosts(),
          ),
        ),
      ),
    );

    expect(find.text('Connetti con Meta'), findsOneWidget);
    expect(find.text('Seleziona pagina Facebook'), findsNothing);

    await tester.tap(find.text('Connetti con Meta'));
    await tester.pumpAndSettle();

    expect(oauth.calls, 1);
    expect(oauth.instagramCalls, 0);
    expect(accountPages.lastPlatform, SocialPlatform.facebook);
    expect(find.text('Pagina Facebook'), findsOneWidget);
    expect(find.text('Pagina · (page-1)'), findsOneWidget);
  });

  testWidgets('LinkedIn e X non mostrano OAuth Meta', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SocialFormDialog(
            initial: Social('x', <String, dynamic>{}),
            accountPageSelection: _FakeAccountPages(const <AccountPage>[]),
            metaOAuth: _FakeMetaOAuth('user-token'),
            refreshSocialPosts: _FakeRefreshSocialPosts(),
          ),
        ),
      ),
    );

    expect(find.text('Connetti con Meta'), findsNothing);
    expect(find.text('Connetti con Instagram'), findsNothing);
  });
}
