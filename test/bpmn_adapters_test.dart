import 'dart:convert';
import 'dart:io';

import 'package:adszero/adapters/ai_media/OpenRouterImageAdapter.dart';
import 'package:adszero/adapters/ai_media/OpenRouterKeyAdapter.dart';
import 'package:adszero/core/shared_domain/Credential.dart';
import 'package:adszero/core/shared_domain/CredentialRef.dart';
import 'package:adszero/ports/storage/SecretVaultPort.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeVault implements SecretVaultPort {
  const _FakeVault(this.key);

  final String key;

  @override
  Future<Credential> resolve(CredentialRef ref) async {
    return Credential(apiKey: key);
  }
}

void main() {
  test('OpenRouterKeyAdapter verifica la chiave e l\'header', () async {
    final HttpServer server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    addTearDown(() => server.close(force: true));
    String? auth;
    server.listen((HttpRequest request) async {
      auth = request.headers.value('authorization');
      request.response.statusCode = auth == 'Bearer valid-key' ? 200 : 401;
      request.response.headers.contentType = ContentType.json;
      request.response.write('{}');
      await request.response.close();
    });
    final OpenRouterKeyAdapter adapter = OpenRouterKeyAdapter(
      endpoint: 'http://${server.address.host}:${server.port}/key',
    );
    expect(await adapter.testKey('valid-key'), isTrue);
    expect(auth, 'Bearer valid-key');
    expect(await adapter.testKey('bad-key'), isFalse);
    expect(await adapter.testKey('  '), isFalse);
  });

  test('OpenRouterImageAdapter genera immagine da b64_json', () async {
    final HttpServer server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    addTearDown(() => server.close(force: true));
    Map<String, dynamic>? received;
    server.listen((HttpRequest request) async {
      final String body = await utf8.decoder.bind(request).join();
      received = Map<String, dynamic>.from(jsonDecode(body) as Map);
      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode(<String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'b64_json': base64Encode(<int>[1, 2, 3, 4]),
            },
          ],
        }),
      );
      await request.response.close();
    });
    final OpenRouterImageAdapter adapter = OpenRouterImageAdapter(
      vault: const _FakeVault('sk-test'),
      endpoint: 'http://${server.address.host}:${server.port}/images',
    );
    final List<int> bytes = await adapter.generateImage(
      'Un tramonto sul mare',
    );
    expect(bytes, <int>[1, 2, 3, 4]);
    expect(received!['model'], 'openai/gpt-image-1');
    expect(received!['prompt'], 'Un tramonto sul mare');
    expect(received!['response_format'], 'b64_json');
  });
}
