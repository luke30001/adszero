import '../../core/Fondazione/AppSettings/AppSettings.dart';

/// Contratto del caso d'uso di lettura delle impostazioni.
abstract interface class LoadAppSettingsInputPort {
  Future<AppSettings> load();
}
