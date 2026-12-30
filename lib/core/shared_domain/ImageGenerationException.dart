/// Errore durante la generazione di un'immagine tramite un servizio AI.
class ImageGenerationException implements Exception {
  const ImageGenerationException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'ImageGenerationException: $message';
}
