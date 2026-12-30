import '../../../core/shared_domain/ImageData.dart';
import '../../../core/shared_domain/ImageStore.dart';
import '../../../ports/ai_media/ImageGenerationPort.dart';
import '../../../ports/inbound/GenerateCreativeImageInputPort.dart';

/// Caso d'uso che genera un'immagine e la salva nell'archivio locale.
class GenerateCreativeImageUseCase implements GenerateCreativeImageInputPort {
  const GenerateCreativeImageUseCase({
    required this.generator,
    required this.images,
  });

  final ImageGenerationPort generator;
  final ImageStore images;

  @override
  Future<ImageData> generate(String prompt, {String? size}) async {
    final List<int> bytes = await generator.generateImage(prompt, size: size);
    return images.init(bytes);
  }
}
