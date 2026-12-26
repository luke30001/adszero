import '../../core/shared_domain/LLMRequest.dart';
import '../../core/shared_domain/StructuredLLMResult.dart';

/// Porta per inviare richieste a un modello LLM e ricevere risposte
/// strutturate.
abstract interface class LLMPort {
  /// Invia [request] al modello e restituisce la risposta strutturata.
  ///
  /// Lancia LLMTimeoutException se la richiesta supera il timeout e
  /// LLMException se la richiesta fallisce o la risposta non è valida.
  Future<StructuredLLMResult> complete(LLMRequest request);
}
