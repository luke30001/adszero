import '../../core/Fondazione/SocialAccount/AccountPage.dart';
import '../../core/Fondazione/SocialAccount/AccountPageSelectionException.dart';
import '../../core/Fondazione/SocialAccount/SocialPlatform.dart';
import '../../ports/social/AccountPageSelectionPort.dart';
import '../ai_media/Web.dart';

/// Adapter della porta [AccountPageSelectionPort] basato sulla Graph API di Meta.
///
/// Risolve le Pagine Facebook collegate al token e gli eventuali account
/// Instagram Business associati.
class WebAccountPageSelectionAdapter implements AccountPageSelectionPort {
  const WebAccountPageSelectionAdapter({this.maxPages = 20});

  static const String _defaultGraphVersion = 'v21.0';

  /// Numero massimo di pagine richieste alla Graph API.
  final int maxPages;

  @override
  Future<List<AccountPage>> listAccountPages({
    required SocialPlatform platform,
    required String accessToken,
    String? graphApiVersion,
  }) async {
    final String token = _normalizeToken(accessToken);
    if (token.isEmpty) {
      throw const AccountPageSelectionException('Access token mancante.');
    }
    final String version = _withDefault(graphApiVersion, _defaultGraphVersion);
    switch (platform) {
      case SocialPlatform.instagram:
        return _listInstagram(version, token);
      case SocialPlatform.facebook:
        return _listFacebook(version, token);
      case SocialPlatform.linkedin:
      case SocialPlatform.x:
        throw UnsupportedError(
          'Selezione account non supportata per ${platform.label}.',
        );
    }
  }

  Future<List<AccountPage>> _listInstagram(String version, String token) async {
    const String fields =
        'id,name,access_token,instagram_business_account{id,username}';
    List<Map<String, dynamic>> pages;
    AccountPageSelectionException? pagesError;
    try {
      pages = await _fetchPages(version, token, fields);
    } on AccountPageSelectionException catch (error) {
      pages = const <Map<String, dynamic>>[];
      pagesError = error;
    }

    final List<AccountPage> accounts = <AccountPage>[];
    for (final Map<String, dynamic> page in pages) {
      final Map<String, dynamic>? instagram = _asMap(
        page['instagram_business_account'],
      );
      if (instagram == null) {
        continue;
      }
      final String? accountId = _nonEmpty(instagram['id']);
      if (accountId == null) {
        continue;
      }
      accounts.add(
        AccountPage(
          platform: SocialPlatform.instagram,
          pageId: _text(page['id']) ?? '',
          pageName: _text(page['name']) ?? '',
          accountId: accountId,
          accountUsername: _text(instagram['username']),
          accessToken: _nonEmpty(page['access_token']) ?? token,
        ),
      );
    }
    if (accounts.isNotEmpty) {
      return accounts;
    }

    try {
      final Map<String, dynamic> me = await _getJson(
        'https://graph.facebook.com/$version/me',
        <String, String>{
          'fields': 'id,name,instagram_business_account{id,username}',
          'access_token': token,
        },
      );
      final Map<String, dynamic>? instagram = _asMap(
        me['instagram_business_account'],
      );
      final String? accountId = _nonEmpty(instagram?['id']);
      if (accountId != null) {
        return <AccountPage>[
          AccountPage(
            platform: SocialPlatform.instagram,
            pageId: _text(me['id']) ?? '',
            pageName: _text(me['name']) ?? '',
            accountId: accountId,
            accountUsername: _text(instagram?['username']),
            accessToken: token,
          ),
        ];
      }
    } on AccountPageSelectionException {
      if (pagesError != null) {
        throw pagesError;
      }
      await _throwIfNoInstagramAccount(version, token);
    }
    if (pagesError != null) {
      throw pagesError;
    }
    await _throwIfNoInstagramAccount(version, token);
    return const <AccountPage>[];
  }

  Future<void> _throwIfNoInstagramAccount(String version, String token) async {
    final List<String> missing = await _missingPermissions(
      version,
      token,
      const <String>[
        'instagram_basic',
        'pages_show_list',
        'pages_read_engagement',
      ],
    );
    if (missing.isNotEmpty) {
      throw AccountPageSelectionException(
        'Permessi mancanti nel token: ${missing.join(', ')}. '
        'Genera un nuovo token con questi permessi.',
      );
    }
    throw const AccountPageSelectionException(
      'Nessun account Instagram Business collegato a una Pagina Facebook. '
      'Verifica che l\'account Instagram sia Business/Creator e collegato a '
      'una Pagina Facebook.',
    );
  }

  Future<List<AccountPage>> _listFacebook(String version, String token) async {
    List<Map<String, dynamic>> pages;
    AccountPageSelectionException? pagesError;
    try {
      pages = await _fetchPages(version, token, 'id,name,access_token');
    } on AccountPageSelectionException catch (error) {
      pages = const <Map<String, dynamic>>[];
      pagesError = error;
    }

    final List<AccountPage> result = <AccountPage>[];
    for (final Map<String, dynamic> page in pages) {
      final String? pageId = _nonEmpty(page['id']);
      if (pageId == null) {
        continue;
      }
      result.add(
        AccountPage(
          platform: SocialPlatform.facebook,
          pageId: pageId,
          pageName: _text(page['name']) ?? '',
          accessToken: _nonEmpty(page['access_token']) ?? token,
        ),
      );
    }
    if (result.isNotEmpty) {
      return result;
    }

    try {
      final Map<String, dynamic> me = await _getJson(
        'https://graph.facebook.com/$version/me',
        <String, String>{'fields': 'id,name,category', 'access_token': token},
      );
      final String? pageId = _nonEmpty(me['id']);
      final String? category = _nonEmpty(me['category']);
      if (pageId != null && category != null) {
        return <AccountPage>[
          AccountPage(
            platform: SocialPlatform.facebook,
            pageId: pageId,
            pageName: _text(me['name']) ?? '',
            accessToken: token,
          ),
        ];
      }
    } on AccountPageSelectionException {
      if (pagesError != null) {
        throw pagesError;
      }
      await _throwIfNoFacebookPage(version, token);
    }
    if (pagesError != null) {
      throw pagesError;
    }
    await _throwIfNoFacebookPage(version, token);
    return const <AccountPage>[];
  }

  Future<void> _throwIfNoFacebookPage(String version, String token) async {
    final List<String> missing = await _missingPermissions(
      version,
      token,
      const <String>['pages_show_list'],
    );
    if (missing.isNotEmpty) {
      throw AccountPageSelectionException(
        'Permessi mancanti nel token: ${missing.join(', ')}. '
        'Genera un nuovo token con questi permessi.',
      );
    }
    throw const AccountPageSelectionException(
      'Nessuna Pagina Facebook trovata per questo token.',
    );
  }

  Future<List<String>> _missingPermissions(
    String version,
    String token,
    List<String> required,
  ) async {
    final Set<String> granted = <String>{};
    try {
      final Map<String, dynamic> body = await _getJson(
        'https://graph.facebook.com/$version/me/permissions',
        <String, String>{'access_token': token},
      );
      final Object? data = body['data'];
      if (data is List) {
        for (final Object? item in data) {
          if (item is Map && item['status']?.toString() == 'granted') {
            final String? permission = _nonEmpty(item['permission']);
            if (permission != null) {
              granted.add(permission);
            }
          }
        }
      }
    } on AccountPageSelectionException {
      rethrow;
    }
    return <String>[
      for (final String permission in required)
        if (!granted.contains(permission)) permission,
    ];
  }

  Future<List<Map<String, dynamic>>> _fetchPages(
    String version,
    String token,
    String fields,
  ) async {
    final List<Map<String, dynamic>> pages = <Map<String, dynamic>>[];
    String? nextUrl;
    final Set<String> visited = <String>{};
    for (int page = 0; page < maxPages; page++) {
      final Map<String, dynamic> body;
      if (nextUrl == null) {
        body = await _getJson(
          'https://graph.facebook.com/$version/me/accounts',
          <String, String>{
            'fields': fields,
            'access_token': token,
            'limit': '100',
          },
        );
      } else {
        body = await _getJson(nextUrl, const <String, String>{});
      }
      final Object? data = body['data'];
      if (data is List) {
        for (final Object? item in data) {
          if (item is Map) {
            pages.add(Map<String, dynamic>.from(item));
          }
        }
      }
      final Object? paging = body['paging'];
      String? next;
      if (paging is Map) {
        final Object? nextRaw = paging['next'];
        if (nextRaw is String && nextRaw.trim().isNotEmpty) {
          next = nextRaw.trim();
        }
      }
      if (next == null || !visited.add(next)) {
        break;
      }
      nextUrl = next;
    }
    return pages;
  }

  Future<Map<String, dynamic>> _getJson(
    String url,
    Map<String, String> query,
  ) async {
    final WebResponse response;
    try {
      response = await Web(url, <String, dynamic>{
        for (final MapEntry<String, String> entry in query.entries)
          entry.key: entry.value,
      }).get();
    } catch (_) {
      throw const AccountPageSelectionException(
        'Connessione alla Graph API fallita. Verifica la connessione di rete.',
      );
    }
    if (!response.isSuccess) {
      throw AccountPageSelectionException(
        'Recupero account/pagine fallito: ${_errorMessage(response)}.',
      );
    }
    final Map<String, dynamic>? body = _jsonMap(response);
    if (body == null) {
      throw const AccountPageSelectionException(
        'Risposta account/pagine non valida.',
      );
    }
    return body;
  }

  static String _errorMessage(WebResponse response) {
    try {
      final Object? decoded = response.jsonBody;
      if (decoded is Map) {
        final Object? error = decoded['error'];
        if (error is Map) {
          final String? message = error['message']?.toString().trim();
          if (message != null && message.isNotEmpty) {
            final String code = _nonEmpty(error['code']) ?? '';
            final String subcode = _nonEmpty(error['error_subcode']) ?? '';
            if (code.isEmpty) {
              return message;
            }
            final String details = subcode.isEmpty ? code : '$code/$subcode';
            return '$message (codice $details)';
          }
        }
      }
    } on FormatException {
      // Usa il codice HTTP come fallback.
    }
    return 'HTTP ${response.statusCode}';
  }

  /// Rimuove qualunque whitespace: un token Meta non contiene spazi e un
  /// incolla andato a capo renderebbe la richiesta non valida.
  static String _normalizeToken(String value) {
    return value.replaceAll(RegExp(r'\s+'), '').trim();
  }

  static Map<String, dynamic>? _asMap(Object? value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return null;
  }

  static String? _text(Object? value) {
    if (value == null) {
      return null;
    }
    return value.toString().trim();
  }

  static String? _nonEmpty(Object? value) {
    final String? text = _text(value);
    if (text == null || text.isEmpty) {
      return null;
    }
    return text;
  }

  static String _withDefault(String? value, String fallback) {
    if (value == null) {
      return fallback;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? fallback : trimmed;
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
}
