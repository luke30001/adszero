/// Errore durante il flusso OAuth con Meta.
class MetaOAuthException implements Exception {
  const MetaOAuthException(this.message);

  final String message;

  @override
  String toString() => 'MetaOAuthException: $message';
}
