import '../../core/shared_domain/Credential.dart';
import '../../core/shared_domain/CredentialRef.dart';

/// Porta per risolvere credenziali segrete custodite in un vault.
abstract interface class SecretVaultPort {
  /// Risolve la credenziale referenziata da [ref].
  ///
  /// Lancia SecretVaultException se il segreto non esiste o non è leggibile.
  Future<Credential> resolve(CredentialRef ref);
}
