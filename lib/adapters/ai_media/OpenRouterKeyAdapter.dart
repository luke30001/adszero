import 'dart:async';

import '../../ports/ai_media/LLMKeyTestPort.dart';
import 'Web.dart';

/// Adapter di [LLMKeyTestPort] che verifica la chiave su OpenRouter.
class OpenRouterKeyAdapter implements LLMKeyTestPort {
  const OpenRouterKeyAdapter({
    this.endpoint = defaultEndpoint,
    this.timeout = const Duration(seconds: 15),
  });

  static const String defaultEndpoint = 'https://openrouter.ai/api/v1/key';

  final String endpoint;
  final Duration timeout;

  @override
  Future<bool> testKey(String apiKey) async {
    final String key = apiKey.replaceAll(RegExp(r'\s+'), '');
    if (key.isEmpty) {
      return false;
    }
    final WebResponse response;
    try {
      response = await Web(endpoint, null, <String, String>{
        'Authorization': 'Bearer $key',
        'Accept': 'application/json',
      }).get().timeout(timeout);
    } on TimeoutException {
      return false;
    } catch (error) {
      if (error is Exception) {
        return false;
      }
      return false;
    }
    return response.isSuccess;
  }
}
