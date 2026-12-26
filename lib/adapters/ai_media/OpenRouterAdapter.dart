import 'dart:async';
import 'dart:convert';

import '../../core/shared_domain/Credential.dart';
import '../../core/shared_domain/CredentialRef.dart';
import '../../core/shared_domain/LLMException.dart';
import '../../core/shared_domain/LLMMessage.dart';
import '../../core/shared_domain/LLMRequest.dart';
import '../../core/shared_domain/StructuredLLMResult.dart';
import '../../ports/ai_media/LLMPort.dart';
import '../../ports/storage/SecretVaultPort.dart';
import 'Web.dart';

/// Adapter della porta [LLMPort] basato sull'API di OpenRouter.
///
/// Invia le richieste a `https://openrouter.ai/api/v1/chat/completions`
/// autenticandosi con una API key OpenRouter e converte la risposta nel
/// modello [StructuredLLMResult].
///
/// La API key viene risolta soltanto tramite [SecretVaultPort] e
/// [CredentialRef].
class OpenRouterAdapter implements LLMPort {
  OpenRouterAdapter({
    required this.vault,
    this.credentialRef = const CredentialRef('OPENROUTER_API_KEY'),
    String model = defaultModel,
    String endpoint = defaultEndpoint,
    String? siteUrl,
    String? appName,
    this.temperature,
    this.maxTokens,
    this.timeout = const Duration(seconds: 60),
  }) : model = _normalizeRequired(model, 'model'),
       endpoint = _normalizeEndpoint(endpoint),
       siteUrl = _nonEmpty(siteUrl),
       appName = _nonEmpty(appName) {
    final double? temperature = this.temperature;
    if (temperature != null && (temperature < 0 || temperature > 2)) {
      throw ArgumentError.value(
        temperature,
        'temperature',
        'La temperatura deve essere compresa tra 0 e 2.',
      );
    }
    final int? maxTokens = this.maxTokens;
    if (maxTokens != null && maxTokens <= 0) {
      throw ArgumentError.value(
        maxTokens,
        'maxTokens',
        'maxTokens deve essere maggiore di zero.',
      );
    }
    if (timeout <= Duration.zero) {
      throw ArgumentError.value(
        timeout,
        'timeout',
        'Il timeout deve essere maggiore di zero.',
      );
    }
  }

  /// Modello OpenRouter predefinito.
  static const String defaultModel = 'openai/gpt-4o-mini';

  /// Endpoint delle chat completions di OpenRouter.
  static const String defaultEndpoint =
      'https://openrouter.ai/api/v1/chat/completions';

  /// Vault da cui risolvere la API key OpenRouter.
  final SecretVaultPort vault;

  /// Riferimento alla credenziale OpenRouter nel vault.
  final CredentialRef credentialRef;

  /// Modello OpenRouter usato se la richiesta non ne indica uno.
  final String model;

  /// Endpoint completo delle chat completions.
  final String endpoint;

  /// URL pubblico del sito, inviato come header `HTTP-Referer`.
  final String? siteUrl;

  /// Nome dell'applicazione, inviato come header `X-Title`.
  final String? appName;

  /// Temperatura predefinita, se la richiesta non la indica.
  final double? temperature;

  /// Numero massimo predefinito di token, se la richiesta non lo indica.
  final int? maxTokens;

  /// Timeout predefinito delle richieste.
  final Duration timeout;

  @override
  Future<StructuredLLMResult> complete(LLMRequest request) async {
    final String effectiveModel = _nonEmpty(request.model) ?? model;
    final double? effectiveTemperature = request.temperature ?? temperature;
    final int? effectiveMaxTokens = request.maxTokens ?? maxTokens;
    final LLMResponseFormat? responseFormat = request.responseFormat;
    final Duration effectiveTimeout = request.timeout ?? timeout;

    final Map<String, dynamic> body = <String, dynamic>{
      'model': effectiveModel,
      'messages': <Map<String, dynamic>>[
        for (final LLMMessage message in request.messages) message.toJson(),
      ],
      'temperature': ?effectiveTemperature,
      'max_tokens': ?effectiveMaxTokens,
      if (responseFormat != null) 'response_format': responseFormat.toJson(),
    };

    final Credential credential = await vault.resolve(credentialRef);
    final String apiKey = _normalizeApiKey(credential.apiKey);
    final Map<String, String> headers = <String, String>{
      'Authorization': 'Bearer $apiKey',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'HTTP-Referer': ?siteUrl,
      'X-Title': ?appName,
    };

    final WebResponse response;
    try {
      response = await Web(
        endpoint,
        body,
        headers,
      ).post().timeout(effectiveTimeout);
    } on TimeoutException {
      throw LLMTimeoutException(
        'Timeout della richiesta OpenRouter dopo '
        '${effectiveTimeout.inMilliseconds} ms.',
        timeout: effectiveTimeout,
      );
    } catch (error) {
      throw LLMException('Richiesta OpenRouter fallita: $error', cause: error);
    }

    if (!response.isSuccess) {
      throw LLMException(
        'Richiesta OpenRouter fallita: ${_errorMessage(response)}.',
        statusCode: response.statusCode,
      );
    }

    final Map<String, dynamic> payload = _payload(response);
    final Object? error = payload['error'];
    if (error != null) {
      throw LLMException(
        'Richiesta OpenRouter fallita: ${_errorMessageFrom(error)}.',
        statusCode: response.statusCode,
      );
    }

    final Object? choicesRaw = payload['choices'];
    if (choicesRaw is! List || choicesRaw.isEmpty) {
      throw LLMException(
        'Risposta OpenRouter non valida: scelte mancanti.',
        statusCode: response.statusCode,
      );
    }
    final Object? firstChoice = choicesRaw.first;
    if (firstChoice is! Map) {
      throw LLMException(
        'Risposta OpenRouter non valida: scelta malformata.',
        statusCode: response.statusCode,
      );
    }
    final Map<String, dynamic> choice = Map<String, dynamic>.from(firstChoice);
    final Object? messageRaw = choice['message'];
    if (messageRaw is! Map) {
      throw LLMException(
        'Risposta OpenRouter non valida: messaggio malformato.',
        statusCode: response.statusCode,
      );
    }

    final String content = _extractContent(messageRaw['content']).trim();
    if (content.isEmpty) {
      throw LLMException(
        'Risposta OpenRouter non valida: contenuto vuoto.',
        statusCode: response.statusCode,
      );
    }

    final Map<String, dynamic>? data = _parseStructuredContent(content);
    if (responseFormat != null && data == null) {
      throw LLMException(
        'Risposta OpenRouter non valida: contenuto non conforme al formato '
        'JSON richiesto.',
        statusCode: response.statusCode,
      );
    }

    return StructuredLLMResult(
      content: content,
      data: data,
      model: _nonEmpty(payload['model']) ?? effectiveModel,
      finishReason: _nonEmpty(choice['finish_reason']),
      usage: LLMUsage.fromJson(payload['usage']),
    );
  }

  static Map<String, dynamic> _payload(WebResponse response) {
    Object? decoded;
    try {
      decoded = response.jsonBody;
    } on FormatException {
      throw LLMException(
        'Risposta OpenRouter non valida: body non JSON.',
        statusCode: response.statusCode,
      );
    }
    if (decoded is! Map) {
      throw LLMException(
        'Risposta OpenRouter non valida.',
        statusCode: response.statusCode,
      );
    }
    return Map<String, dynamic>.from(decoded);
  }

  static String _extractContent(Object? raw) {
    if (raw is String) {
      return raw;
    }
    if (raw is List) {
      final StringBuffer buffer = StringBuffer();
      for (final Object? part in raw) {
        if (part is String) {
          buffer.write(part);
        } else if (part is Map) {
          final String? text = _nonEmpty(part['text']);
          if (text != null) {
            buffer.write(text);
          }
        }
      }
      return buffer.toString();
    }
    return '';
  }

  static final RegExp _codeFencePattern = RegExp(
    r'^```[A-Za-z0-9_-]*\s*([\s\S]*?)\s*```$',
  );

  static Map<String, dynamic>? _parseStructuredContent(String content) {
    final String trimmed = content.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final Object? direct = _tryDecode(trimmed);
    if (direct is Map) {
      return Map<String, dynamic>.from(direct);
    }

    final RegExpMatch? fence = _codeFencePattern.firstMatch(trimmed);
    if (fence != null) {
      final Object? unfenced = _tryDecode(fence.group(1) ?? '');
      if (unfenced is Map) {
        return Map<String, dynamic>.from(unfenced);
      }
    }

    final int start = trimmed.indexOf('{');
    final int end = trimmed.lastIndexOf('}');
    if (start != -1 && end > start) {
      final Object? sliced = _tryDecode(trimmed.substring(start, end + 1));
      if (sliced is Map) {
        return Map<String, dynamic>.from(sliced);
      }
    }
    return null;
  }

  static Object? _tryDecode(String source) {
    final String trimmed = source.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(trimmed);
    } on FormatException {
      return null;
    }
  }

  static String _errorMessage(WebResponse response) {
    try {
      final Object? decoded = response.jsonBody;
      if (decoded is Map) {
        final Object? error = decoded['error'];
        if (error != null) {
          return _errorMessageFrom(error);
        }
      }
    } on FormatException {
      // Usa il codice HTTP come fallback.
    }
    return 'HTTP ${response.statusCode}';
  }

  static String _errorMessageFrom(Object? error) {
    if (error is String) {
      final String trimmed = error.trim();
      if (trimmed.isNotEmpty) {
        return trimmed;
      }
    }
    if (error is Map) {
      final String? message = _nonEmpty(error['message']);
      final Object? code = error['code'];
      if (message != null) {
        return code == null ? message : '$message (codice $code)';
      }
      if (code != null) {
        return 'codice $code';
      }
    }
    return 'errore sconosciuto';
  }

  static String _normalizeApiKey(String value) {
    final String normalized = value.replaceAll(RegExp(r'\s+'), '');
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        value,
        'apiKey',
        'API key OpenRouter mancante.',
      );
    }
    return normalized;
  }

  static String _normalizeRequired(String value, String name) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(value, name, '$name mancante.');
    }
    return trimmed;
  }

  static String _normalizeEndpoint(String value) {
    final String trimmed = value.trim();
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      throw ArgumentError.value(
        value,
        'endpoint',
        'Endpoint OpenRouter non valido.',
      );
    }
    return trimmed;
  }

  static String? _nonEmpty(Object? value) {
    if (value == null) {
      return null;
    }
    final String text = value.toString().trim();
    return text.isEmpty ? null : text;
  }
}
