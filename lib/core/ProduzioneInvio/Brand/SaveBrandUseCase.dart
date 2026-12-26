import '../../../ports/inbound/SaveBrandInputPort.dart';
import '../../../ports/persistence/BrandRepository.dart';
import '../../Fondazione/BrandProfile/Brand.dart';

/// Caso d'uso di salvataggio di un brand.
class SaveBrandUseCase implements SaveBrandInputPort {
  const SaveBrandUseCase({required this.repository});

  final BrandRepository repository;

  @override
  Future<bool> saveBrand(Brand brand, {String? hash}) {
    return repository.save(brand, hash: hash);
  }
}
