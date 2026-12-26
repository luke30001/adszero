import 'dart:typed_data';

import '../../AnalisiCrescita/ReputationRisk/CyberRisk.dart';
import '../../shared_domain/ImageData.dart';
import '../SocialAccount/Social.dart';
import '../SocialAccount/SocialPlatform.dart';

/// Post pubblicabile su un [Social].
class Post {
  Post({
    required this.social,
    required this.caption,
    required this.image,
    String? imageUrl,
    this.hide = false,
    this.cyberRiskAnalysis,
  }) : imageUrl = _nonEmpty(imageUrl) {
    _validate();
  }

  /// Crea un [Post] a partire dai byte dell'immagine.
  factory Post.fromBytes({
    required Social social,
    required String caption,
    required List<int> imageBytes,
    String? imageUrl,
    bool hide = false,
    CyberRiskAnalysis? cyberRiskAnalysis,
  }) {
    return Post(
      social: social,
      caption: caption,
      image: ImageData.fromBytes(imageBytes),
      imageUrl: imageUrl,
      hide: hide,
      cyberRiskAnalysis: cyberRiskAnalysis,
    );
  }

  final Social social;
  final String caption;
  final ImageData image;
  final String? imageUrl;
  final bool hide;

  /// Analisi dei rischi cyber del post, con l'eventuale accettazione dei
  /// singoli rischi.
  final CyberRiskAnalysis? cyberRiskAnalysis;

  Uint8List get imageBytes => image.bytes;
  String get imageHash => image.hash;
  String get imageBase64 => image.base64;
  bool get hasImage => image.hash.isNotEmpty;

  Post withImage(ImageData image) {
    return Post(
      social: social,
      caption: caption,
      image: image,
      imageUrl: imageUrl,
      hide: hide,
      cyberRiskAnalysis: cyberRiskAnalysis,
    );
  }

  Post withSocial(Social social) {
    return Post(
      social: social,
      caption: caption,
      image: image,
      imageUrl: imageUrl,
      hide: hide,
      cyberRiskAnalysis: cyberRiskAnalysis,
    );
  }

  Post withHide(bool hide) {
    return Post(
      social: social,
      caption: caption,
      image: image,
      imageUrl: imageUrl,
      hide: hide,
      cyberRiskAnalysis: cyberRiskAnalysis,
    );
  }

  Post withCyberRiskAnalysis(CyberRiskAnalysis analysis) {
    return Post(
      social: social,
      caption: caption,
      image: image,
      imageUrl: imageUrl,
      hide: hide,
      cyberRiskAnalysis: analysis,
    );
  }

  /// Restituisce una copia del post con il rischio [index] accettato o meno.
  Post withRiskAccepted(int index, bool accepted) {
    final CyberRiskAnalysis? analysis = cyberRiskAnalysis;
    if (analysis == null) {
      return this;
    }
    return withCyberRiskAnalysis(analysis.acceptRisk(index, accepted));
  }

  /// Restituisce una copia del post con il rischio generico (senza dettagli)
  /// accettato o meno.
  Post withGenericRiskAccepted(bool accepted) {
    final CyberRiskAnalysis? analysis = cyberRiskAnalysis;
    if (analysis == null) {
      return this;
    }
    return withCyberRiskAnalysis(analysis.withGenericAccepted(accepted));
  }

  SocialPlatform? get platform => social.platform;

  void _validate() {
    final SocialPlatform? resolved = social.platform;
    if (resolved == null) {
      throw UnsupportedError(
        'Piattaforma social non supportata: ${social.name}.',
      );
    }
    if (caption.runes.length > resolved.maxCaptionLength) {
      throw ArgumentError.value(
        caption.length,
        'caption',
        'La caption supera il limite di ${resolved.maxCaptionLength} '
            'caratteri per ${resolved.label}.',
      );
    }
  }

  static String? _nonEmpty(String? value) {
    if (value == null) {
      return null;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
