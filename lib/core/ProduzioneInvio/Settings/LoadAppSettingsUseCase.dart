import '../../../ports/inbound/LoadAppSettingsInputPort.dart';
import '../../../ports/persistence/AppSettingsRepository.dart';
import '../../Fondazione/AppSettings/AppSettings.dart';

/// Caso d'uso di lettura delle impostazioni.
class LoadAppSettingsUseCase implements LoadAppSettingsInputPort {
  const LoadAppSettingsUseCase({required this.repository});

  final AppSettingsRepository repository;

  @override
  Future<AppSettings> load() => repository.load();
}
