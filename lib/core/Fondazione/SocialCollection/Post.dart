import 'dart:typed_data';

import '../../AnalisiCrescita/ReputationRisk/CyberRisk.dart';
import '../../AnalisiCrescita/ReputationRisk/ReputationRisk.dart';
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
    this.reputationRisks = const <ReputationRisk>[],
    this.isDraft = false,
    this.reactionCount,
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
    List<ReputationRisk> reputationRisks = const <ReputationRisk>[],
    bool isDraft = false,
    int? reactionCount,
  }) {
    return Post(
      social: social,
      caption: caption,
      image: ImageData.fromBytes(imageBytes),
      imageUrl: imageUrl,
      hide: hide,
      cyberRiskAnalysis: cyberRiskAnalysis,
      reputationRisks: reputationRisks,
      isDraft: isDraft,
      reactionCount: reactionCount,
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

  /// Rischi reputazionali individuati dal flusso BPMN di analisi rischi.
  final List<ReputationRisk> reputationRisks;

  /// Indica che il post è una bozza non ancora pubblicata.
  final bool isDraft;

  /// Numero di reazioni note, se disponibile.
  final int? reactionCount;

  Uint8List get imageBytes => image.bytes;
  String get imageHash => image.hash;
  String get imageBase64 => image.base64;
  bool get hasImage => image.hash.isNotEmpty;

  Post _copy({
    Social? social,
    String? caption,
    ImageData? image,
    String? imageUrl,
    bool? hide,
    CyberRiskAnalysis? cyberRiskAnalysis,
    List<ReputationRisk>? reputationRisks,
    bool? isDraft,
    int? reactionCount,
    bool clearReactionCount = false,
  }) {
    return Post(
      social: social ?? this.social,
      caption: caption ?? this.caption,
      image: image ?? this.image,
      imageUrl: imageUrl ?? this.imageUrl,
      hide: hide ?? this.hide,
      cyberRiskAnalysis: cyberRiskAnalysis ?? this.cyberRiskAnalysis,
      reputationRisks: reputationRisks ?? this.reputationRisks,
      isDraft: isDraft ?? this.isDraft,
      reactionCount: clearReactionCount
          ? null
          : (reactionCount ?? this.reactionCount),
    );
  }

  Post withImage(ImageData image) {
    return _copy(image: image);
  }

  Post withCaption(String caption) {
    return _copy(caption: caption);
  }

  Post withSocial(Social social) {
    return _copy(social: social);
  }

  Post withHide(bool hide) {
    return _copy(hide: hide);
  }

  Post withCyberRiskAnalysis(CyberRiskAnalysis analysis) {
    return _copy(cyberRiskAnalysis: analysis);
  }

  Post withReputationRisks(List<ReputationRisk> risks) {
    return Post(
      social: social,
      caption: caption,
      image: image,
      imageUrl: imageUrl,
      hide: hide,
      cyberRiskAnalysis: cyberRiskAnalysis,
      reputationRisks: List<ReputationRisk>.unmodifiable(risks),
      isDraft: isDraft,
      reactionCount: reactionCount,
    );
  }

  Post withReputationRiskStatus(String riskId, ReputationRiskStatus status) {
    return withReputationRisks(<ReputationRisk>[
      for (final ReputationRisk risk in reputationRisks)
        risk.id == riskId ? risk.withStatus(status) : risk,
    ]);
  }

  Post withDraft(bool isDraft) {
    return _copy(isDraft: isDraft);
  }

  Post withReactionCount(int? reactionCount) {
    return _copy(
      reactionCount: reactionCount,
      clearReactionCount: reactionCount == null,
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
