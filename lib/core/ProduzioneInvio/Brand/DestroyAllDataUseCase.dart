import '../../../ports/inbound/DestroyAllDataInputPort.dart';
import '../../../ports/persistence/SelfDestructPort.dart';

/// Caso d'uso di distruzione di tutti i dati dell'applicazione.
class DestroyAllDataUseCase implements DestroyAllDataInputPort {
  const DestroyAllDataUseCase({required this.destructor});

  final SelfDestructPort destructor;

  @override
  Future<void> destroyAll() => destructor.destroy();
}
