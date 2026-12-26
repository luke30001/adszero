/// Errore durante il recupero dei post di un social.
class SocialRefreshException implements Exception {
  const SocialRefreshException(this.message);

  final String message;

  @override
  String toString() => 'SocialRefreshException: $message';
}
