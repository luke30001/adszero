/// Contratto del caso d'uso di verifica di una chiave OpenRouter.
abstract interface class TestOpenRouterKeyInputPort {
  /// Verifica [apiKey] e restituisce `true` se è valida.
  Future<bool> test(String apiKey);
}
