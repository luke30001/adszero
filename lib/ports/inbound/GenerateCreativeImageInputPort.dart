import '../../core/shared_domain/ImageData.dart';

/// Contratto del caso d'uso di generazione di un'immagine creativa.
abstract interface class GenerateCreativeImageInputPort {
  /// Genera e salva un'immagine dal [prompt].
  Future<ImageData> generate(String prompt, {String? size});
}
