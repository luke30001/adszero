import '../../core/Fondazione/BrandProfile/Brand.dart';

/// Contratto del caso d'uso di salvataggio di un brand.
abstract interface class SaveBrandInputPort {
  Future<bool> saveBrand(Brand brand, {String? hash});
}
