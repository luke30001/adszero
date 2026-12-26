/// Porta per salvare un'immagine nell'archivio degli asset.
abstract interface class SaveImagePort {
  /// Salva i [bytes] dell'immagine identificata da [hash].
  ///
  /// Se l'immagine con lo stesso [hash] esiste già non viene riscritta.
  Future<void> save(String hash, List<int> bytes);
}
