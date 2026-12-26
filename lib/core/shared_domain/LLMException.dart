/// Errore durante una richiesta a un modello LLM.
class LLMException implements Exception {
  const LLMException(this.message, {this.statusCode, this.cause});

  final String message;

  /// Codice HTTP della risposta, se la richiesta ha ricevuto una risposta.
  final int? statusCode;

  /// Errore originale che ha causato l'eccezione, se disponibile.
  final Object? cause;

  @override
  String toString() => 'LLMException: $message';
}

/// Timeout durante una richiesta a un modello LLM.
class LLMTimeoutException extends LLMException {
  const LLMTimeoutException(super.message, {this.timeout});

  /// Timeout applicato alla richiesta.
  final Duration? timeout;

  @override
  String toString() => 'LLMTimeoutException: $message';
}
