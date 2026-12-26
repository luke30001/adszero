import '../../../ports/inbound/ListBrandsInputPort.dart';
import '../../../ports/persistence/BrandRepository.dart';
import '../../Fondazione/BrandProfile/StoredBrand.dart';

/// Caso d'uso di elenco dei brand salvati.
class ListBrandsUseCase implements ListBrandsInputPort {
  const ListBrandsUseCase({required this.repository});

  final BrandRepository repository;

  @override
  Future<List<StoredBrand>> listBrands() => repository.listAll();
}
