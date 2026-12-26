import 'dart:typed_data';

/// Post grezzo recuperato da una piattaforma social, pronto per il dominio.
class FetchedPost {
  const FetchedPost({
    required this.caption,
    required this.imageUrl,
    required this.imageBytes,
  });

  final String caption;
  final String? imageUrl;
  final Uint8List imageBytes;
}
