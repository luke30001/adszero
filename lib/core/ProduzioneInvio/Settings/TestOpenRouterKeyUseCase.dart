import '../../../ports/ai_media/LLMKeyTestPort.dart';
import '../../../ports/inbound/TestOpenRouterKeyInputPort.dart';

/// Caso d'uso di verifica di una chiave OpenRouter prima di salvarla.
class TestOpenRouterKeyUseCase implements TestOpenRouterKeyInputPort {
  const TestOpenRouterKeyUseCase({required this.port});

  final LLMKeyTestPort port;

  @override
  Future<bool> test(String apiKey) async {
    final String trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    return port.testKey(trimmed);
  }
}
