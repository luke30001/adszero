import 'dart:async';
import 'dart:convert';

import '../../core/shared_domain/Credential.dart';
import '../../core/shared_domain/CredentialRef.dart';
import '../../core/shared_domain/ImageGenerationException.dart';
import '../../ports/ai_media/ImageGenerationPort.dart';
import '../../ports/storage/SecretVaultPort.dart';
import 'Web.dart';

/// Adapter di [ImageGenerationPort] basato sull'endpoint immagini di
/// OpenRouter (GPT Image).
class OpenRouterImageAdapter implements ImageGenerationPort {
  OpenRouterImageAdapter({
    required this.vault,
    this.credentialRef = const CredentialRef('OPENROUTER_API_KEY'),
    this.model = defaultModel,
    this.endpoint = defaultEndpoint,
    String? siteUrl,
    String? appName,
    this.timeout = const Duration(seconds: 120),
  }) : _siteUrl = _nonEmpty(siteUrl),
       _appName = _nonEmpty(appName);

  static const String defaultModel = 'openai/gpt-image-1';
  static const String defaultEndpoint =
      'https://openrouter.ai/api/v1/images/generations';

  final SecretVaultPort vault;
  final CredentialRef credentialRef;
  final String model;
  final String endpoint;
  final String? _siteUrl;
  final String? _appName;
  final Duration timeout;

  @override
  Future<List<int>> generateImage(String prompt, {String? size}) async {
    final String cleanPrompt = prompt.trim();
    if (cleanPrompt.isEmpty) {
      throw ArgumentError.value(prompt, 'prompt', 'Prompt vuoto.');
    }
    final Credential credential = await vault.resolve(credentialRef);
    final String apiKey = credential.apiKey.replaceAll(RegExp(r'\s+'), '');
    if (apiKey.isEmpty) {
      throw const ImageGenerationException('API key OpenRouter mancante.');
    }
    final WebResponse response;
    try {
      response = await Web(
        endpoint,
        <String, dynamic>{
          'model': model,
          'prompt': cleanPrompt,
          'size': size ?? '1024x1024',
          'n': 1,
          'response_format': 'b64_json',
        },
        <String, String>{
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'HTTP-Referer': ?_siteUrl,
          'X-Title': ?_appName,
        },
      ).post().timeout(timeout);
    } on TimeoutException {
      throw const ImageGenerationException(
        'Timeout durante la generazione dell\'immagine.',
      );
    } catch (error) {
      throw ImageGenerationException(
        'Richiesta di generazione immagine fallita: $error',
        cause: error,
      );
    }
    if (!response.isSuccess) {
      throw ImageGenerationException(
        'Generazione immagine fallita (HTTP ${response.statusCode}).',
      );
    }
    final Object? decoded;
    try {
      decoded = response.jsonBody;
    } on FormatException {
      throw const ImageGenerationException(
        'Risposta di generazione immagine non valida.',
      );
    }
    if (decoded is! Map) {
      throw const ImageGenerationException(
        'Risposta di generazione immagine non valida.',
      );
    }
    final Object? dataRaw = decoded['data'];
    if (dataRaw is! List || dataRaw.isEmpty || dataRaw.first is! Map) {
      throw const ImageGenerationException(
        'Risposta di generazione immagine priva di dati.',
      );
    }
    final Map<dynamic, dynamic> item = dataRaw.first as Map;
    final Object? b64 = item['b64_json'] ?? item['b64Json'];
    if (b64 is String && b64.isNotEmpty) {
      try {
        final List<int> bytes = base64Decode(b64);
        if (bytes.isNotEmpty) {
          return bytes;
        }
      } on FormatException {
        throw const ImageGenerationException('Immagine base64 non valida.');
      }
    }
    final Object? url = item['url'];
    if (url is String && url.trim().isNotEmpty) {
      final WebResponse image = await Web(url.trim(), null).get().timeout(
        timeout,
      );
      if (image.isSuccess && image.bodyBytes.isNotEmpty) {
        return image.bodyBytes;
      }
      throw const ImageGenerationException(
        'Download dell\'immagine generata non riuscito.',
      );
    }
    throw const ImageGenerationException(
      'Risposta di generazione immagine senza contenuto.',
    );
  }

  static String? _nonEmpty(String? value) {
    if (value == null) {
      return null;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
