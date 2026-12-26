import '../../core/Fondazione/BrandProfile/Brand.dart';
import '../../core/Fondazione/BrandProfile/StoredBrand.dart';

/// Porta di persistenza dei brand.
abstract interface class BrandRepository {
  /// Salva [brand].
  ///
  /// Se [hash] è fornito aggiorna il brand esistente con quel hash; se è
  /// nullo o vuoto crea un nuovo brand. Restituisce `true` se creato.
  Future<bool> save(Brand brand, {String? hash});

  /// Restituisce tutti i brand salvati con il relativo hash.
  Future<List<StoredBrand>> listAll();

  /// Elimina il brand identificato da [hash].
  Future<void> delete(String hash);
}
