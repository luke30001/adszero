/// Errore quando la risposta del modello non contiene un report rischi valido.
class ReputationRiskAnalysisException implements Exception {
  const ReputationRiskAnalysisException(this.message);

  final String message;

  @override
  String toString() => 'ReputationRiskAnalysisException: $message';
}
