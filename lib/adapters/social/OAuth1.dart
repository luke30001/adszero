import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;

/// Codifica [value] secondo RFC 3986 (percent-encoding OAuth 1.0a).
String oauth1PercentEncode(String value) {
  const String unreserved =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
  final StringBuffer buffer = StringBuffer();
  for (final int byte in utf8.encode(value)) {
    final String char = byte < 128 ? String.fromCharCode(byte) : '';
    if (char.isNotEmpty && unreserved.contains(char)) {
      buffer.write(char);
    } else {
      buffer.write('%');
      buffer.write(byte.toRadixString(16).padLeft(2, '0').toUpperCase());
    }
  }
  return buffer.toString();
}

/// Genera un nonce casuale per OAuth 1.0a.
String oauth1Nonce() {
  final Random random = Random.secure();
  return List<String>.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

/// Costruisce l'header `Authorization: OAuth ...` per una richiesta OAuth 1.0a
/// firmata con HMAC-SHA1.
String oauth1Authorization({
  required String method,
  required Uri uri,
  required Map<String, String> credentials,
  Map<String, String> formParams = const <String, String>{},
}) {
  final String apiKey = credentials['apiKey']!;
  final String apiKeySecret = credentials['apiKeySecret']!;
  final String accessToken = credentials['accessToken']!;
  final String accessTokenSecret = credentials['accessTokenSecret']!;

  final Map<String, String> oauthParams = <String, String>{
    'oauth_consumer_key': apiKey,
    'oauth_nonce': oauth1Nonce(),
    'oauth_signature_method': 'HMAC-SHA1',
    'oauth_timestamp': (DateTime.now().millisecondsSinceEpoch ~/ 1000)
        .toString(),
    'oauth_token': accessToken,
    'oauth_version': '1.0',
  };
  final Map<String, String> allParams = <String, String>{
    ...oauthParams,
    for (final MapEntry<String, String> entry in uri.queryParameters.entries)
      entry.key: entry.value,
    ...formParams,
  };
  final List<String> parameterPairs =
      allParams.entries
          .map(
            (MapEntry<String, String> entry) =>
                '${oauth1PercentEncode(entry.key)}='
                '${oauth1PercentEncode(entry.value)}',
          )
          .toList()
        ..sort();
  final String baseString = <String>[
    method.toUpperCase(),
    oauth1PercentEncode('${uri.origin}${uri.path}'),
    oauth1PercentEncode(parameterPairs.join('&')),
  ].join('&');
  final String signingKey =
      '${oauth1PercentEncode(apiKeySecret)}&'
      '${oauth1PercentEncode(accessTokenSecret)}';
  final List<int> digest = crypto.Hmac(
    crypto.sha1,
    utf8.encode(signingKey),
  ).convert(utf8.encode(baseString)).bytes;
  final Map<String, String> signedParams = <String, String>{
    ...oauthParams,
    'oauth_signature': base64.encode(digest),
  };
  final List<String> headerPairs =
      signedParams.entries
          .map(
            (MapEntry<String, String> entry) =>
                '${oauth1PercentEncode(entry.key)}="'
                '${oauth1PercentEncode(entry.value)}"',
          )
          .toList()
        ..sort();
  return 'OAuth ${headerPairs.join(', ')}';
}
