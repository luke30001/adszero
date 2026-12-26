import 'dart:io';

import '../../core/shared_domain/Credential.dart';
import '../../core/shared_domain/CredentialRef.dart';
import '../../core/shared_domain/SecretVaultException.dart';
import '../../ports/storage/SecretVaultPort.dart';

/// Adapter di [SecretVaultPort] che legge i segreti dalle variabili
/// d'ambiente.
class EnvironmentSecretVaultAdapter implements SecretVaultPort {
  const EnvironmentSecretVaultAdapter({this.environment});

  /// Mappa opzionale iniettata nei test; se assente usa l'ambiente di sistema.
  final Map<String, String>? environment;

  @override
  Future<Credential> resolve(CredentialRef ref) async {
    final String id = ref.id.trim();
    if (id.isEmpty) {
      throw const SecretVaultException('Riferimento credenziale vuoto.');
    }
    final String? value = (environment ?? Platform.environment)[id];
    if (value == null || value.trim().isEmpty) {
      throw SecretVaultException(
        'Credenziale "$id" non configurata nel vault.',
      );
    }
    return Credential(apiKey: value.trim());
  }
}
