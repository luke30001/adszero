/// Errore durante il recupero di account/pagine associati a un token.
class AccountPageSelectionException implements Exception {
  const AccountPageSelectionException(this.message);

  final String message;

  @override
  String toString() => 'AccountPageSelectionException: $message';
}
