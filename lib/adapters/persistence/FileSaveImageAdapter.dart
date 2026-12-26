import '../../core/shared_domain/ImageData.dart';
import '../../ports/storage/SaveImagePort.dart';
import 'Memory.dart';

/// Adapter su asset della porta [SaveImagePort].
///
/// Le immagini sono salvate nella cartella `assets/Image` con nome pari
/// all'hash SHA-256 del contenuto. Se il file esiste già non viene riscritto.
class FileSaveImageAdapter implements SaveImagePort {
  const FileSaveImageAdapter({this.memory = const Memory('Image')});

  /// Memoria della cartella asset delle immagini.
  final Memory memory;

  @override
  Future<void> save(String hash, List<int> bytes) async {
    final String normalized = ImageData.normalizeHash(hash);
    if (await memory.exists(normalized)) {
      return;
    }
    await memory.write(normalized, bytes);
  }
}
