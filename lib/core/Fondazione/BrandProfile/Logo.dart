import 'dart:typed_data';

import '../../shared_domain/ImageData.dart';

/// Logo di un brand, memorizzato come immagine identificata dall'hash.
class Logo {
  /// Crea un logo a partire dai byte dell'immagine.
  Logo(List<int> src, {this.fileName}) : image = ImageData.fromBytes(src);

  /// Crea un logo da un'immagine già inizializzata.
  const Logo.fromImage(this.image, {this.fileName});

  /// Immagine del logo (hash e byte in memoria).
  final ImageData image;

  /// Nome originale del file, se disponibile.
  final String? fileName;

  /// Contenuto binario del logo in memoria.
  Uint8List get src => image.bytes;

  /// Hash SHA-256 del contenuto del logo.
  String get hash => image.hash;
}
