import 'dart:typed_data';

import '../../Fondazione/SocialAccount/Social.dart';
import '../../Fondazione/SocialAccount/SocialPlatform.dart';
import '../../shared_domain/ImageData.dart';

/// Richiesta di pubblicazione validata pronta per una piattaforma social.
class SocialPostRequest {
  const SocialPostRequest({
    required this.platform,
    required this.caption,
    required this.imageBytes,
    required this.credentials,
    this.imageUrl,
  });

  /// Valida [social], [imageBase64] e [caption] e costruisce la richiesta.
  factory SocialPostRequest.from({
    required Social social,
    required String imageBase64,
    required String caption,
    String? imageUrl,
  }) {
    final SocialPlatform? resolved = social.platform;
    if (resolved == null) {
      throw UnsupportedError(
        'Piattaforma social non supportata: ${social.name}.',
      );
    }
    final String trimmedCaption = caption.trim();
    final String? trimmedUrl = _nonEmpty(imageUrl);
    if (trimmedCaption.runes.length > resolved.maxCaptionLength) {
      throw ArgumentError.value(
        caption.length,
        'caption',
        'La caption supera il limite di ${resolved.maxCaptionLength} '
            'caratteri per ${resolved.label}.',
      );
    }
    final List<String> missing = Social.missingCredentialsFor(
      resolved.name,
      social.credentials,
    );
    if (missing.isNotEmpty) {
      throw FormatException(
        'Credenziali ${resolved.label} mancanti o non valide: '
        '${missing.join(', ')}.',
      );
    }
    final ImageData image = ImageData.fromBase64(imageBase64);
    final String? effectiveImageUrl = trimmedUrl ?? social.credential('imageUrl');
    if (resolved.requiresPublicImageUrl && effectiveImageUrl == null) {
      throw ArgumentError.value(
        imageUrl,
        'imageUrl',
        '${resolved.label} richiede un URL pubblico dell\'immagine.',
      );
    }
    final Map<String, String> stringCredentials = <String, String>{
      for (final MapEntry<String, dynamic> entry in social.credentials.entries)
        entry.key: entry.value.toString(),
    };
    return SocialPostRequest(
      platform: resolved,
      caption: trimmedCaption,
      imageBytes: image.bytes,
      credentials: Map<String, String>.unmodifiable(stringCredentials),
      imageUrl: effectiveImageUrl,
    );
  }

  final SocialPlatform platform;
  final String caption;
  final Uint8List imageBytes;
  final Map<String, String> credentials;
  final String? imageUrl;

  static String? _nonEmpty(String? value) {
    if (value == null) {
      return null;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
