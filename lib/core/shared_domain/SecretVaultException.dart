/// Errore di accesso o assenza di un segreto nel vault.
class SecretVaultException implements Exception {
  const SecretVaultException(this.message);

  final String message;

  @override
  String toString() => 'SecretVaultException: $message';
}
