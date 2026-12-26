import 'dart:typed_data';

import '../../ports/storage/ReadImagePort.dart';
import '../../ports/storage/SaveImagePort.dart';
import 'ImageData.dart';

/// Servizio di dominio per salvare e rileggere immagini per hash.
class ImageStore {
  const ImageStore({required this.saveImage, required this.readImage});

  /// Porta usata per salvare le immagini nell'archivio asset.
  final SaveImagePort saveImage;

  /// Porta usata per leggere le immagini dall'archivio asset.
  final ReadImagePort readImage;

  /// Inizializza un'immagine dai [bytes] e la salva se non esiste già.
  Future<ImageData> init(List<int> bytes) async {
    final ImageData image = ImageData.fromBytes(bytes);
    await save(image);
    return image;
  }

  /// Salva [image] tramite [saveImage]; l'adapter salta l'hash già presente.
  Future<void> save(ImageData image) async {
    if (!image.isLoaded) {
      return;
    }
    await saveImage.save(image.hash, image.bytes);
  }

  /// Legge in memoria l'immagine identificata da [hash].
  ///
  /// Restituisce `null` se l'immagine non esiste e lancia [FormatException]
  /// se [hash] non è valido.
  Future<ImageData?> read(String hash) async {
    final String normalized = ImageData.normalizeHash(hash);
    final Uint8List? bytes = await readImage.read(normalized);
    if (bytes == null) {
      return null;
    }
    return ImageData.fromHash(normalized, bytes);
  }
}
