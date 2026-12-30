import 'dart:convert';

import '../../../core/AnalisiCrescita/ReputationRisk/CyberRisk.dart';
import '../../../core/Fondazione/SocialAccount/Social.dart';
import '../../../core/Fondazione/SocialCollection/Post.dart';
import '../../../core/shared_domain/ImageData.dart';
import 'CyberRiskJsonMapper.dart';
import 'ReputationRiskJsonMapper.dart';
import 'SocialJsonMapper.dart';

/// Mappa i post tra dominio e JSON, incluso il formato legacy base64.
class PostJsonMapper {
  const PostJsonMapper._();

  static Post fromJson(Map<String, dynamic> source) {
    final Object? socialRaw = source['social'];
    final Object? caption = source['caption'] ?? source['Caption'];
    final Object? imageHashRaw = source['imageHash'] ?? source['ImageHash'];
    final Object? imageBase64Raw =
        source['imageBase64'] ?? source['image'] ?? source['ImageB64'];
    final Object? imageUrlRaw = source['imageUrl'] ?? source['ImageUrl'];
    final Object? hideRaw = source['hide'] ?? source['Hide'];
    final Object? riskAcceptedRaw =
        source['riskAccepted'] ?? source['RiskAccepted'];
    final Object? cyberRiskRaw =
        source['cyberRiskAnalysis'] ?? source['CyberRiskAnalysis'];
    final Object? reputationRisksRaw =
        source['reputationRisks'] ?? source['ReputationRisks'];
    final Object? isDraftRaw = source['isDraft'] ?? source['IsDraft'];
    final Object? reactionCountRaw =
        source['reactionCount'] ?? source['ReactionCount'];
    if (caption is! String ||
        (imageHashRaw != null && imageHashRaw is! String) ||
        (imageBase64Raw != null && imageBase64Raw is! String) ||
        (imageHashRaw == null && imageBase64Raw == null) ||
        (imageUrlRaw != null && imageUrlRaw is! String) ||
        (hideRaw != null && hideRaw is! bool) ||
        (riskAcceptedRaw != null && riskAcceptedRaw is! bool) ||
        (cyberRiskRaw != null && cyberRiskRaw is! Map) ||
        (reputationRisksRaw != null && reputationRisksRaw is! List) ||
        (isDraftRaw != null && isDraftRaw is! bool) ||
        (reactionCountRaw != null && reactionCountRaw is! int)) {
      throw const FormatException('Post JSON non valido.');
    }

    final Social social;
    if (socialRaw is String) {
      social = SocialJsonMapper.fromWritable(socialRaw);
    } else if (socialRaw is Map) {
      social = SocialJsonMapper.fromJson(Map<String, dynamic>.from(socialRaw));
    } else {
      throw const FormatException('Social del post non valido.');
    }

    final ImageData image;
    if (imageHashRaw is String) {
      try {
        image = ImageData.reference(imageHashRaw);
      } on FormatException {
        throw const FormatException('Immagine del post non valida.');
      }
    } else {
      try {
        image = ImageData.fromBase64(imageBase64Raw as String);
      } on FormatException {
        throw const FormatException('Immagine base64 non valida.');
      }
    }
    CyberRiskAnalysis? analysis = cyberRiskRaw == null
        ? null
        : CyberRiskJsonMapper.fromJson(
            Map<String, dynamic>.from(cyberRiskRaw as Map),
          );
    // Compatibilità con il formato precedente: l'accettazione a livello di
    // post equivaleva ad accettare tutti i suoi rischi.
    if (riskAcceptedRaw == true && analysis != null) {
      analysis = analysis.acceptAllRisks(true);
    }
    return Post(
      social: social,
      caption: caption,
      image: image,
      imageUrl: imageUrlRaw as String?,
      hide: hideRaw as bool? ?? false,
      cyberRiskAnalysis: analysis,
      reputationRisks: ReputationRiskJsonMapper.listFromJson(
        reputationRisksRaw,
      ),
      isDraft: isDraftRaw as bool? ?? false,
      reactionCount: reactionCountRaw as int?,
    );
  }

  static Post fromWritable(String source) {
    final Object? decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw const FormatException('Post JSON non valido.');
    }
    return fromJson(Map<String, dynamic>.from(decoded));
  }

  static Map<String, dynamic> toJson(Post post) {
    return <String, dynamic>{
      'social': SocialJsonMapper.toWritable(post.social, includePosts: false),
      'caption': post.caption,
      'imageHash': post.image.hash,
      'imageUrl': post.imageUrl,
      'hide': post.hide,
      'isDraft': post.isDraft,
      'reactionCount': post.reactionCount,
      'cyberRiskAnalysis': post.cyberRiskAnalysis == null
          ? null
          : CyberRiskJsonMapper.toJson(post.cyberRiskAnalysis!),
      'reputationRisks': ReputationRiskJsonMapper.listToJson(
        post.reputationRisks,
      ),
    };
  }

  static String toWritable(Post post) => jsonEncode(toJson(post));
}
