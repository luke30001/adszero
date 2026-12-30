import '../../core/Fondazione/AppSettings/AppSettings.dart';

/// Porta di persistenza delle impostazioni e delle chiavi API.
abstract interface class AppSettingsRepository {
  /// Legge le impostazioni salvate, oppure i valori predefiniti se assenti.
  Future<AppSettings> load();

  /// Salva [settings] in modo cifrato.
  Future<void> save(AppSettings settings);
}
