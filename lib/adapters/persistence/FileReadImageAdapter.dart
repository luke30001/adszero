import 'dart:typed_data';

import '../../core/shared_domain/ImageData.dart';
import '../../ports/storage/ReadImagePort.dart';
import 'Memory.dart';

/// Adapter su asset della porta [ReadImagePort].
///
/// Legge le immagini dalla cartella `assets/Image` usando come nome il loro
/// hash SHA-256.
class FileReadImageAdapter implements ReadImagePort {
  const FileReadImageAdapter({this.memory = const Memory('Image')});

  /// Memoria della cartella asset delle immagini.
  final Memory memory;

  @override
  Future<Uint8List?> read(String hash) async {
    final String normalized = ImageData.normalizeHash(hash);
    if (!await memory.exists(normalized)) {
      return null;
    }
    return Uint8List.fromList(await memory.read(normalized));
  }
}
