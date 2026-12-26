import 'dart:typed_data';

/// Porta per leggere un'immagine dall'archivio degli asset.
abstract interface class ReadImagePort {
  /// Legge i byte dell'immagine identificata da [hash].
  ///
  /// Restituisce `null` se l'immagine non esiste e lancia [FormatException]
  /// se [hash] non è valido.
  Future<Uint8List?> read(String hash);
}
