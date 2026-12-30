/// Porta per verificare una chiave API OpenAI-compatibile (OpenRouter).
abstract interface class LLMKeyTestPort {
  /// Restituisce `true` se [apiKey] è accettata dal servizio.
  Future<bool> testKey(String apiKey);
}
