import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Risposta HTTP restituita da [Web].
class WebResponse {
  const WebResponse({
    required this.statusCode,
    required this.body,
    required this.headers,
    this.bodyBytes = const <int>[],
  });

  final int statusCode;
  final String body;
  final Map<String, String> headers;

  /// Byte grezzi del body, utili per contenuti binari come le immagini.
  final List<int> bodyBytes;

  /// `true` se lo status HTTP è 2xx.
  bool get isSuccess => statusCode >= 200 && statusCode < 300;

  /// Body decodificato come JSON, oppure `null` se il body è vuoto.
  ///
  /// Lancia [FormatException] se il body non è un JSON valido.
  Object? get jsonBody => body.isEmpty ? null : jsonDecode(body);
}

/// Adapter per richieste HTTP con payload JSON oppure body grezzo.
///
/// Esempio:
/// ```dart
/// final Web web = Web(
///   'https://api.example.com/posts',
///   <String, dynamic>{'title': 'Ciao'},
///   <String, String>{'Authorization': 'Bearer ...'},
/// );
/// final WebResponse response = await web.post();
/// ```
class Web {
  Web(this.url, [Map<String, dynamic>? data, Map<String, dynamic>? header])
    : data = Map<String, dynamic>.unmodifiable(
        data ?? const <String, dynamic>{},
      ),
      header = Map<String, String>.unmodifiable(
        (header ?? const <String, dynamic>{}).map(
          (String key, dynamic value) =>
              MapEntry<String, String>(key, value.toString()),
        ),
      ),
      _rawBody = null;

  /// Crea una richiesta con body grezzo (es. binario o form-urlencoded).
  Web.raw(
    this.url,
    List<int> body, {
    Map<String, dynamic>? header,
    String contentType = 'application/octet-stream',
  }) : data = const <String, dynamic>{},
       header = Map<String, String>.unmodifiable(<String, String>{
         'Content-Type': contentType,
         for (final MapEntry<String, dynamic> entry
             in (header ?? const <String, dynamic>{}).entries)
           entry.key: entry.value.toString(),
       }),
       _rawBody = Uint8List.fromList(body);

  /// URL completo della richiesta.
  final String url;

  /// Payload JSON; per `GET` viene aggiunto come query string.
  final Map<String, dynamic> data;

  /// Header HTTP; i valori vengono convertiti in stringa.
  final Map<String, String> header;

  /// Body grezzo opzionale, inviato al posto di [data] se presente.
  final Uint8List? _rawBody;

  /// Esegue una richiesta `GET`.
  Future<WebResponse> get() => send('GET');

  /// Esegue una richiesta `POST`.
  Future<WebResponse> post() => send('POST');

  /// Esegue una richiesta `PUT`.
  Future<WebResponse> put() => send('PUT');

  /// Esegue una richiesta `DELETE`.
  Future<WebResponse> delete() => send('DELETE');

  /// Esegue una richiesta HTTP con il [method] indicato (default `POST`).
  ///
  /// Per i metodi diversi da `GET` invia il body grezzo se presente, altrimenti
  /// [data] come body JSON impostando `Content-Type:
  /// application/json; charset=utf-8` se non già presente.
  Future<WebResponse> send([String method = 'POST']) async {
    final String normalizedMethod = method.trim().toUpperCase();
    if (normalizedMethod.isEmpty) {
      throw ArgumentError.value(method, 'method', 'Metodo HTTP vuoto.');
    }

    final http.Request request = http.Request(
      normalizedMethod,
      _buildUri(normalizedMethod),
    );
    request.headers.addAll(header);
    final Uint8List? rawBody = _rawBody;
    if (normalizedMethod != 'GET' && rawBody != null) {
      request.bodyBytes = rawBody;
    } else if (normalizedMethod != 'GET' && data.isNotEmpty) {
      request.headers.putIfAbsent(
        'Content-Type',
        () => 'application/json; charset=utf-8',
      );
      request.body = jsonEncode(data);
    }

    final http.StreamedResponse streamed = await request.send();
    final http.Response response = await http.Response.fromStream(streamed);
    return WebResponse(
      statusCode: response.statusCode,
      body: response.body,
      headers: response.headers,
      bodyBytes: response.bodyBytes,
    );
  }

  /// Alias di [send].
  Future<WebResponse> fetch([String method = 'POST']) => send(method);

  Uri _buildUri(String method) {
    final Uri base = Uri.parse(url);
    if (method != 'GET' || data.isEmpty) {
      return base;
    }
    return base.replace(
      queryParameters: <String, String>{
        ...base.queryParameters,
        for (final MapEntry<String, dynamic> entry in data.entries)
          entry.key: entry.value.toString(),
      },
    );
  }
}
