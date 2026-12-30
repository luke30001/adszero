import '../../../ports/inbound/SaveAppSettingsInputPort.dart';
import '../../../ports/persistence/AppSettingsRepository.dart';
import '../../Fondazione/AppSettings/AppSettings.dart';

/// Caso d'uso di salvataggio delle impostazioni.
class SaveAppSettingsUseCase implements SaveAppSettingsInputPort {
  const SaveAppSettingsUseCase({required this.repository});

  final AppSettingsRepository repository;

  @override
  Future<void> save(AppSettings settings) => repository.save(settings);
}
