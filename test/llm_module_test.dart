import 'dart:convert';
import 'dart:io';

import 'package:adszero/adapters/ai_media/OpenRouterAdapter.dart';
import 'package:adszero/core/shared_domain/Credential.dart';
import 'package:adszero/core/shared_domain/CredentialRef.dart';
import 'package:adszero/core/shared_domain/LLMException.dart';
import 'package:adszero/core/shared_domain/LLMMessage.dart';
import 'package:adszero/core/shared_domain/LLMRequest.dart';
import 'package:adszero/ports/storage/SecretVaultPort.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeVault implements SecretVaultPort {
  const _FakeVault([this.apiKey = 'sk-test']);

  final String apiKey;

  @override
  Future<Credential> resolve(CredentialRef ref) async {
    return Credential(apiKey: apiKey);
  }
}

void main() {
  late HttpServer server;
  late String endpoint;
  late List<Map<String, dynamic>> received;
  late int statusCode;
  late Map<String, dynamic> responseBody;
  late Duration responseDelay;

  setUp(() async {
    received = <Map<String, dynamic>>[];
    statusCode = 200;
    responseDelay = Duration.zero;
    responseBody = <String, dynamic>{
      'model': 'openai/gpt-4o-mini',
      'choices': <Map<String, dynamic>>[
        <String, dynamic>{
          'message': <String, dynamic>{
            'role': 'assistant',
            'content': '```json\n{"caption":"Ciao","tags":["a"]}\n```',
          },
          'finish_reason': 'stop',
        },
      ],
      'usage': <String, dynamic>{
        'prompt_tokens': 10,
        'completion_tokens': 5,
        'total_tokens': 15,
      },
    };
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    endpoint =
        'http://${server.address.host}:${server.port}/api/v1/chat/completions';
    server.listen((HttpRequest request) async {
      try {
        final String bodyText = await utf8.decoder.bind(request).join();
        received.add(<String, dynamic>{
          'path': request.uri.path,
          'authorization': request.headers.value('authorization'),
          'body': jsonDecode(bodyText),
        });
        if (responseDelay > Duration.zero) {
          await Future<void>.delayed(responseDelay);
        }
        request.response.statusCode = statusCode;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(responseBody));
        await request.response.close();
      } catch (_) {
        // Il client può aver già chiuso la connessione (test di timeout).
      }
    });
  });

  tearDown(() async {
    await server.close(force: true);
  });

  OpenRouterAdapter createApi({
    Duration timeout = const Duration(seconds: 5),
  }) {
    return OpenRouterAdapter(
      vault: const _FakeVault(),
      endpoint: endpoint,
      siteUrl: 'https://example.com',
      appName: 'AdsZero',
      timeout: timeout,
    );
  }

  test('invia messaggi, header e analizza il JSON strutturato', () async {
    final OpenRouterAdapter api = createApi();
    final result = await api.complete(
      LLMRequest(
        messages: <LLMMessage>[
          const LLMMessage.system('Sei un copywriter.'),
          const LLMMessage.user('Scrivi una caption.'),
        ],
        temperature: 0.4,
        maxTokens: 128,
        responseFormat: const LLMResponseFormat.jsonObject(),
      ),
    );

    expect(result.content, contains('"caption"'));
    expect(result.json['caption'], 'Ciao');
    expect(result.model, 'openai/gpt-4o-mini');
    expect(result.finishReason, 'stop');
    expect(result.usage.promptTokens, 10);
    expect(result.usage.completionTokens, 5);
    expect(result.usage.totalTokens, 15);

    expect(received.single['path'], '/api/v1/chat/completions');
    expect(received.single['authorization'], 'Bearer sk-test');
    final Map<String, dynamic> body =
        received.single['body'] as Map<String, dynamic>;
    expect(body['model'], OpenRouterAdapter.defaultModel);
    expect(body['temperature'], 0.4);
    expect(body['max_tokens'], 128);
    expect(body['response_format'], <String, dynamic>{'type': 'json_object'});
    expect((body['messages'] as List<dynamic>).length, 2);
  });

  test('propaga il messaggio di errore HTTP di OpenRouter', () async {
    statusCode = 401;
    responseBody = <String, dynamic>{
      'error': <String, dynamic>{'code': 401, 'message': 'Invalid API key'},
    };
    final OpenRouterAdapter api = createApi();
    await expectLater(
      api.complete(LLMRequest.prompt('ciao')),
      throwsA(
        isA<LLMException>().having(
          (LLMException error) => error.message,
          'message',
          contains('Invalid API key'),
        ),
      ),
    );
  });

  test('rifiuta una risposta non JSON quando è richiesto un formato', () async {
    responseBody['choices'] = <Map<String, dynamic>>[
      <String, dynamic>{
        'message': <String, dynamic>{
          'role': 'assistant',
          'content': 'Non è JSON',
        },
        'finish_reason': 'stop',
      },
    ];
    final OpenRouterAdapter api = createApi();
    await expectLater(
      api.complete(
        LLMRequest.prompt(
          'ciao',
          responseFormat: const LLMResponseFormat.jsonObject(),
        ),
      ),
      throwsA(isA<LLMException>()),
    );
  });

  test('propaga esplicitamente il timeout', () async {
    responseDelay = const Duration(milliseconds: 300);
    final OpenRouterAdapter api = createApi(
      timeout: const Duration(milliseconds: 50),
    );
    await expectLater(
      api.complete(LLMRequest.prompt('ciao')),
      throwsA(isA<LLMTimeoutException>()),
    );
  });

  test('valida i parametri di richiesta e configurazione', () async {
    await expectLater(
      OpenRouterAdapter(
        vault: const _FakeVault('  '),
        endpoint: endpoint,
      ).complete(LLMRequest.prompt('ciao')),
      throwsArgumentError,
    );
    expect(
      () => LLMRequest(messages: const <LLMMessage>[]),
      throwsArgumentError,
    );
    expect(
      () => const LLMResponseFormat.jsonSchema(
        name: '',
        schema: <String, dynamic>{},
      ).toJson(),
      throwsArgumentError,
    );
    expect(LLMRequest.prompt('ciao').model, isNull);
    const LLMResponseFormat schema = LLMResponseFormat.jsonSchema(
      name: 'caption',
      schema: <String, dynamic>{'type': 'object'},
    );
    expect(schema.toJson()['json_schema'], <String, dynamic>{
      'name': 'caption',
      'strict': true,
      'schema': <String, dynamic>{'type': 'object'},
    });
  });
}
