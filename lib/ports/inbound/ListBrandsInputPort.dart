import '../../core/Fondazione/BrandProfile/StoredBrand.dart';

/// Contratto del caso d'uso di elenco dei brand salvati.
abstract interface class ListBrandsInputPort {
  Future<List<StoredBrand>> listBrands();
}
