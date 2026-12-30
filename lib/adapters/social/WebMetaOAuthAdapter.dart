import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/Fondazione/SocialAccount/AccountPage.dart';
import '../../core/Fondazione/SocialAccount/MetaOAuthException.dart';
import '../../core/Fondazione/SocialAccount/MetaOAuthSession.dart';
import '../../core/Fondazione/SocialAccount/SocialPlatform.dart';
import '../../core/shared_domain/Credential.dart';
import '../../core/shared_domain/CredentialRef.dart';
import '../../core/shared_domain/SecretVaultException.dart';
import '../../ports/social/MetaOAuthPort.dart';
import '../../ports/storage/SecretVaultPort.dart';
import '../ai_media/Web.dart';

/// Adapter della porta [MetaOAuthPort] basato su WebView e login OAuth Meta.
///
/// Apre il dialog di login di Meta in una WebView e intercetta il redirect
/// registrato nell'app (`redirectUri`), da cui legge il token di accesso dal
/// fragment (flusso OAuth per app desktop documentato da Meta).
class WebMetaOAuthAdapter implements MetaOAuthPort {
  const WebMetaOAuthAdapter({
    required this.navigatorKey,
    this.vault,
    this.appId = '',
    this.appSecret = '',
    this.configId = '',
    this.graphApiVersion = 'v21.0',
    this.scopes = const <String>[
      'public_profile',
      'pages_show_list',
      'pages_read_engagement',
      'pages_manage_posts',
      'instagram_basic',
      'instagram_content_publish',
      'business_management',
    ],
  });

  /// Redirect URI registrato nella dashboard dell'app Meta.
  ///
  /// La WebView intercetta questo URL prima di caricarlo e legge il token dal
  /// fragment, quindi la pagina non deve esistere realmente.
  static const String redirectUri =
      'https://www.sofiaprints.com/oauth/meta/callback';

  /// Chiave del navigatore dell'app usata per mostrare la WebView di login.
  final GlobalKey<NavigatorState> navigatorKey;

  /// Vault da cui leggere le chiavi Meta aggiornate nelle impostazioni.
  final SecretVaultPort? vault;

  /// App ID dell'app Meta di fallback se [vault] non è configurato.
  final String appId;

  /// Chiave segreta dell'app Meta di fallback se [vault] non è configurato.
  final String appSecret;

  /// ID della configurazione Facebook Login for Business di fallback.
  final String configId;

  /// Versione della Graph API usata per il dialog OAuth.
  final String graphApiVersion;

  /// Permessi richiesti durante il login Meta.
  final List<String> scopes;

  Future<String> _resolveKey(String id, String fallback) async {
    final SecretVaultPort? vault = this.vault;
    if (vault == null) {
      return fallback.trim();
    }
    try {
      final Credential credential = await vault.resolve(CredentialRef(id));
      return credential.apiKey.trim();
    } on SecretVaultException {
      return '';
    }
  }

  @override
  Future<MetaOAuthSession> authorize() async {
    final String clientId = await _resolveKey('META_APP_ID', appId);
    if (clientId.isEmpty) {
      throw const MetaOAuthException(
        'META_APP_ID non configurato. Imposta la chiave nelle impostazioni '
        'dell\'app.',
      );
    }
    final NavigatorState? navigator = navigatorKey.currentState;
    if (navigator == null) {
      throw const MetaOAuthException(
        'Navigazione non disponibile per il login Meta.',
      );
    }

    final String state = _randomState();
    final Uri authorizationUri = Uri.https(
      'www.facebook.com',
      '/$graphApiVersion/dialog/oauth',
      <String, String>{
        'client_id': clientId,
        'redirect_uri': redirectUri,
        'state': state,
        'response_type': 'token',
        'scope': scopes.join(','),
      },
    );

    final _MetaOAuthResponse? response = await navigator
        .push<_MetaOAuthResponse>(
          MaterialPageRoute<_MetaOAuthResponse>(
            fullscreenDialog: true,
            builder: (BuildContext context) => _MetaOAuthPage(
              authorizationUri: authorizationUri,
              redirectUri: redirectUri,
              expectedState: state,
            ),
          ),
        );

    if (response == null) {
      throw const MetaOAuthException('Accesso con Meta annullato.');
    }
    final String? error = response.error;
    if (error != null) {
      throw MetaOAuthException(error);
    }
    final String? accessToken = response.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw const MetaOAuthException('Meta non ha restituito un access token.');
    }
    return MetaOAuthSession(accessToken: accessToken);
  }

  /// Avvia il flusso Instagram API with Unified Login tramite `config_id`.
  ///
  /// Il dialog Facebook Login for Business permette di accedere con Instagram
  /// o Facebook, selezionare il portfolio business e l'account Instagram.
  /// Il `code` restituito viene scambiato con un token SUAT e l'elenco degli
  /// account Instagram assegnati viene letto da Graph API.
  @override
  Future<MetaOAuthSession> authorizeInstagram() async {
    final String clientId = await _resolveKey('META_APP_ID', appId);
    if (clientId.isEmpty) {
      throw const MetaOAuthException(
        'META_APP_ID non configurato. Imposta la chiave nelle impostazioni '
        'dell\'app.',
      );
    }
    final String configurationId = await _resolveKey(
      'META_CONFIG_ID',
      configId,
    );
    if (configurationId.isEmpty) {
      throw const MetaOAuthException(
        'META_CONFIG_ID non configurato per il login Instagram. Imposta la '
        'chiave nelle impostazioni dell\'app.',
      );
    }
    final String secret = await _resolveKey('META_APP_SECRET', appSecret);
    if (secret.isEmpty) {
      throw const MetaOAuthException(
        'META_APP_SECRET non configurato. Imposta la chiave nelle '
        'impostazioni dell\'app.',
      );
    }
    final NavigatorState? navigator = navigatorKey.currentState;
    if (navigator == null) {
      throw const MetaOAuthException(
        'Navigazione non disponibile per il login Meta.',
      );
    }

    final String state = _randomState();
    final Uri authorizationUri = Uri.https(
      'www.facebook.com',
      '/dialog/oauth',
      <String, String>{
        'client_id': clientId,
        'config_id': configurationId,
        'display': 'popup',
        'override_default_response_type': 'true',
        'redirect_uri': redirectUri,
        'response_type': 'code',
        'state': state,
        'prompt': 'login',
      },
    );

    final _MetaOAuthResponse? response = await navigator
        .push<_MetaOAuthResponse>(
          MaterialPageRoute<_MetaOAuthResponse>(
            fullscreenDialog: true,
            builder: (BuildContext context) => _MetaOAuthPage(
              authorizationUri: authorizationUri,
              redirectUri: redirectUri,
              expectedState: state,
              acceptAuthorizationCode: true,
            ),
          ),
        );

    if (response == null) {
      throw const MetaOAuthException('Accesso con Instagram annullato.');
    }
    final String? error = response.error;
    if (error != null) {
      throw MetaOAuthException(error);
    }
    final String? code = response.authorizationCode;
    if (code == null || code.isEmpty) {
      throw const MetaOAuthException(
        'Meta non ha restituito un codice di autorizzazione.',
      );
    }

    final String accessToken = await _exchangeCodeForToken(
      clientId: clientId,
      secret: secret,
      code: code,
    );
    final List<AccountPage> accounts = await _fetchInstagramAccounts(
      accessToken,
    );
    return MetaOAuthSession(
      accessToken: accessToken,
      instagramAccounts: accounts,
    );
  }

  Future<String> _exchangeCodeForToken({
    required String clientId,
    required String secret,
    required String code,
  }) async {
    final Uri uri = Uri.https(
      'graph.facebook.com',
      '/$graphApiVersion/oauth/access_token',
      <String, String>{
        'client_id': clientId,
        'client_secret': secret,
        'redirect_uri': redirectUri,
        'code': code,
      },
    );
    final WebResponse response;
    try {
      response = await Web(uri.toString()).get();
    } catch (_) {
      throw const MetaOAuthException(
        'Scambio del codice Meta fallito. Verifica la connessione di rete.',
      );
    }
    final Map<String, dynamic>? body = _jsonMap(response);
    if (!response.isSuccess) {
      throw MetaOAuthException(
        'Scambio del codice Meta fallito: ${_errorMessage(response)}.',
      );
    }
    final String? token = body?['access_token']?.toString().trim();
    if (token == null || token.isEmpty) {
      throw const MetaOAuthException('Meta non ha restituito un access token.');
    }
    return token;
  }

  Future<List<AccountPage>> _fetchInstagramAccounts(String accessToken) async {
    final Uri uri = Uri.https(
      'graph.facebook.com',
      '/$graphApiVersion/me/assigned_instagram_accounts',
      <String, String>{'fields': 'id,username', 'access_token': accessToken},
    );
    final WebResponse response;
    try {
      response = await Web(uri.toString()).get();
    } catch (_) {
      throw const MetaOAuthException(
        'Recupero account Instagram fallito. Verifica la connessione di rete.',
      );
    }
    if (!response.isSuccess) {
      throw MetaOAuthException(
        'Recupero account Instagram fallito: ${_errorMessage(response)}.',
      );
    }
    final Map<String, dynamic>? body = _jsonMap(response);
    final Object? data = body?['data'];
    final List<AccountPage> accounts = <AccountPage>[];
    if (data is List) {
      for (final Object? item in data) {
        if (item is! Map) {
          continue;
        }
        final String? id = item['id']?.toString().trim();
        if (id == null || id.isEmpty) {
          continue;
        }
        final String? username = item['username']?.toString().trim();
        accounts.add(
          AccountPage(
            platform: SocialPlatform.instagram,
            pageId: '',
            pageName: username ?? '',
            accountId: id,
            accountName: username,
            accountUsername: username,
            accessToken: accessToken,
          ),
        );
      }
    }
    return accounts;
  }

  static String _errorMessage(WebResponse response) {
    try {
      final Object? decoded = response.jsonBody;
      if (decoded is Map) {
        final Object? error = decoded['error'];
        if (error is Map) {
          final String? message = error['message']?.toString().trim();
          if (message != null && message.isNotEmpty) {
            return message;
          }
        }
      }
    } on FormatException {
      // Usa il codice HTTP come fallback.
    }
    return 'HTTP ${response.statusCode}';
  }

  static Map<String, dynamic>? _jsonMap(WebResponse response) {
    try {
      final Object? decoded = response.jsonBody;
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  static String _randomState() {
    final Random random = Random.secure();
    final List<int> bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return bytes
        .map((int byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
  }
}

/// Esito del login Meta: token/codice di accesso oppure messaggio di errore.
class _MetaOAuthResponse {
  const _MetaOAuthResponse.token(String token)
    : accessToken = token,
      authorizationCode = null,
      error = null;

  const _MetaOAuthResponse.code(String code)
    : accessToken = null,
      authorizationCode = code,
      error = null;

  const _MetaOAuthResponse.error(String message)
    : accessToken = null,
      authorizationCode = null,
      error = message;

  final String? accessToken;
  final String? authorizationCode;
  final String? error;
}

/// Pagina con la WebView che ospita il dialog di login Meta.
class _MetaOAuthPage extends StatefulWidget {
  const _MetaOAuthPage({
    required this.authorizationUri,
    required this.redirectUri,
    required this.expectedState,
    this.acceptAuthorizationCode = false,
  });

  final Uri authorizationUri;
  final String redirectUri;
  final String expectedState;
  final bool acceptAuthorizationCode;

  @override
  State<_MetaOAuthPage> createState() => _MetaOAuthPageState();
}

class _MetaOAuthPageState extends State<_MetaOAuthPage> {
  late final WebViewController _controller;
  bool _completed = false;
  bool _loading = true;
  int _progress = 0;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigationRequest,
          onPageStarted: (String url) {
            if (mounted) {
              setState(() {
                _loading = true;
                _progress = 0;
              });
            }
          },
          onPageFinished: (String url) {
            if (mounted) {
              setState(() => _loading = false);
            }
          },
          onProgress: (int progress) {
            if (mounted) {
              setState(() => _progress = progress);
            }
          },
        ),
      )
      ..loadRequest(widget.authorizationUri);
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final Uri? uri = Uri.tryParse(request.url);
    if (uri != null && _matchesRedirect(uri)) {
      _completeFromRedirect(uri);
      return NavigationDecision.prevent;
    }
    return NavigationDecision.navigate;
  }

  bool _matchesRedirect(Uri uri) {
    final Uri redirect = Uri.parse(widget.redirectUri);
    return uri.scheme.toLowerCase() == redirect.scheme.toLowerCase() &&
        uri.host.toLowerCase() == redirect.host.toLowerCase() &&
        uri.path == redirect.path;
  }

  void _completeFromRedirect(Uri uri) {
    if (_completed) {
      return;
    }
    _completed = true;
    final Map<String, String> params = <String, String>{
      ...uri.queryParameters,
      if (uri.fragment.isNotEmpty) ..._parseFragment(uri.fragment),
    };
    final String? error = params['error']?.trim();
    if (error != null && error.isNotEmpty) {
      final String? description = params['error_description']?.trim();
      _finish(
        _MetaOAuthResponse.error(
          description != null && description.isNotEmpty
              ? description
              : 'Accesso con Meta non riuscito: $error.',
        ),
      );
      return;
    }
    if (params['state'] != widget.expectedState) {
      _finish(
        const _MetaOAuthResponse.error('Stato OAuth Meta non valido. Riprova.'),
      );
      return;
    }
    if (widget.acceptAuthorizationCode) {
      final String? code = params['code']?.trim();
      if (code == null || code.isEmpty) {
        _finish(
          const _MetaOAuthResponse.error(
            'Meta non ha restituito un codice di autorizzazione.',
          ),
        );
        return;
      }
      _finish(_MetaOAuthResponse.code(code));
      return;
    }
    final String? token = params['access_token']?.trim();
    if (token == null || token.isEmpty) {
      _finish(
        const _MetaOAuthResponse.error(
          'Meta non ha restituito un access token.',
        ),
      );
      return;
    }
    _finish(_MetaOAuthResponse.token(token));
  }

  static Map<String, String> _parseFragment(String fragment) {
    try {
      return Uri.splitQueryString(fragment);
    } on FormatException {
      return const <String, String>{};
    } on ArgumentError {
      return const <String, String>{};
    }
  }

  void _finish(_MetaOAuthResponse response) {
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(response);
  }

  void _close() {
    if (_completed) {
      return;
    }
    _completed = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Connetti con Meta'),
        leading: IconButton(
          tooltip: 'Chiudi',
          icon: const Icon(Icons.close_rounded),
          onPressed: _close,
        ),
        bottom: _loading
            ? PreferredSize(
                preferredSize: const Size.fromHeight(2),
                child: LinearProgressIndicator(
                  value: _progress > 0 && _progress < 100
                      ? _progress / 100
                      : null,
                ),
              )
            : null,
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
