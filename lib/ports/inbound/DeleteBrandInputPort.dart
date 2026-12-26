/// Contratto del caso d'uso di eliminazione di un brand.
abstract interface class DeleteBrandInputPort {
  Future<void> deleteBrand(String hash);
}
