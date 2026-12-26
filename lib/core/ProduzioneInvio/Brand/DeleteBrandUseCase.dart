import '../../../ports/inbound/DeleteBrandInputPort.dart';
import '../../../ports/persistence/BrandRepository.dart';

/// Caso d'uso di eliminazione di un brand.
class DeleteBrandUseCase implements DeleteBrandInputPort {
  const DeleteBrandUseCase({required this.repository});

  final BrandRepository repository;

  @override
  Future<void> deleteBrand(String hash) => repository.delete(hash);
}
