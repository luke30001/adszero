import '../../core/Fondazione/AppSettings/AppSettings.dart';
import '../../core/shared_domain/Credential.dart';
import '../../core/shared_domain/CredentialRef.dart';
import '../../core/shared_domain/SecretVaultException.dart';
import '../../ports/persistence/AppSettingsRepository.dart';
import '../../ports/storage/SecretVaultPort.dart';
import 'Memory.dart';

/// Adapter su file cifrato della porta [AppSettingsRepository].
///
/// Salva le chiavi in `assets/Settings/settings.json` tramite
/// [Memory.writeJsonEnc] (AES-256-GCM), con gli stessi meccanismi degli altri
/// dati persistenti. Implementa anche [SecretVaultPort] così Meta OAuth e
/// OpenRouter leggono ogni volta i valori aggiornati dalle impostazioni.
class FileAppSettingsRepositoryAdapter
    implements AppSettingsRepository, SecretVaultPort {
  FileAppSettingsRepositoryAdapter({
    Memory? memory,
    this.defaults = const AppSettings(),
  }) : memory = memory ?? const Memory('Settings');

  /// Memoria cifrata in cui salvare il file delle impostazioni.
  final Memory memory;

  /// Valori usati finché l'utente non salva delle impostazioni personalizzate.
  final AppSettings defaults;

  static const String _settingsFile = 'settings.json';

  static const String metaAppIdRef = 'META_APP_ID';
  static const String metaConfigIdRef = 'META_CONFIG_ID';
  static const String metaAppSecretRef = 'META_APP_SECRET';
  static const String openRouterApiKeyRef = 'OPENROUTER_API_KEY';

  @override
  Future<AppSettings> load() async {
    final Object? decoded = await memory.readJsonEnc(
      _settingsFile,
      fallback: null,
    );
    if (decoded == null) {
      return defaults;
    }
    if (decoded is! Map) {
      throw const FormatException('Impostazioni non valide.');
    }
    return AppSettings(
      metaAppId: _readString(decoded, 'metaAppId', defaults.metaAppId),
      metaConfigId: _readString(decoded, 'metaConfigId', defaults.metaConfigId),
      metaAppSecret: _readString(
        decoded,
        'metaAppSecret',
        defaults.metaAppSecret,
      ),
      openRouterApiKey: _readString(
        decoded,
        'openRouterApiKey',
        defaults.openRouterApiKey,
      ),
      openRouterKeyVerified: _readBool(
        decoded,
        'openRouterKeyVerified',
        defaults.openRouterKeyVerified,
      ),
    );
  }

  @override
  Future<void> save(AppSettings settings) {
    return memory.writeJsonEnc(_settingsFile, <String, Object?>{
      'metaAppId': settings.metaAppId.trim(),
      'metaConfigId': settings.metaConfigId.trim(),
      'metaAppSecret': settings.metaAppSecret.trim(),
      'openRouterApiKey': settings.openRouterApiKey.trim(),
      'openRouterKeyVerified': settings.openRouterKeyVerified,
    });
  }

  @override
  Future<Credential> resolve(CredentialRef ref) async {
    final String id = ref.id.trim();
    if (id.isEmpty) {
      throw const SecretVaultException('Riferimento credenziale vuoto.');
    }
    final AppSettings settings = await load();
    final String value = switch (id) {
      metaAppIdRef => settings.metaAppId,
      metaConfigIdRef => settings.metaConfigId,
      metaAppSecretRef => settings.metaAppSecret,
      openRouterApiKeyRef => settings.openRouterApiKey,
      _ => '',
    }.trim();
    if (value.isEmpty) {
      throw SecretVaultException(
        'Credenziale "$id" non configurata nelle impostazioni.',
      );
    }
    return Credential(apiKey: value);
  }

  static String _readString(
    Map<dynamic, dynamic> source,
    String key,
    String fallback,
  ) {
    final Object? value = source[key];
    return value is String ? value : fallback;
  }

  static bool _readBool(
    Map<dynamic, dynamic> source,
    String key,
    bool fallback,
  ) {
    final Object? value = source[key];
    return value is bool ? value : fallback;
  }
}
