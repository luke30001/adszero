import '../../core/Fondazione/AppSettings/AppSettings.dart';

/// Contratto del caso d'uso di salvataggio delle impostazioni.
abstract interface class SaveAppSettingsInputPort {
  Future<void> save(AppSettings settings);
}
