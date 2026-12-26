/// Errore esplicito quando la risposta LLM non contiene un'analisi valida.
class CyberRiskAnalysisException implements Exception {
  const CyberRiskAnalysisException(this.message);

  final String message;

  @override
  String toString() => 'CyberRiskAnalysisException: $message';
}
