import 'dart:convert';

import '../../AnalisiCrescita/ReputationRisk/CyberRisk.dart';
import '../../AnalisiCrescita/ReputationRisk/ReputationRisk.dart';
import '../../shared_domain/Sha256.dart';
import '../SocialAccount/Social.dart';
import '../SocialCollection/Post.dart';
import 'Logo.dart';

/// Modello di dominio di un brand.
class Brand {
  const Brand(
    this.name,
    this.description, [
    this.logo,
    this.social = const <Social>[],
    this.colors = const <String>[],
  ]);

  final String name;
  final String description;

  /// Logo del brand, facoltativo.
  final Logo? logo;

  /// Profili social del brand.
  final List<Social> social;

  /// Colori del brand (es. `#0EA5E9`), facoltativi.
  final List<String> colors;

  /// Restituisce l'hash SHA-256 esadecimale del brand.
  String sha256() {
    final Logo? logo = this.logo;
    final Map<String, Object?> payload = <String, Object?>{
      'name': name,
      'description': description,
      'logo': logo?.hash,
    };
    if (colors.isNotEmpty) {
      payload['colors'] = colors;
    }
    if (social.isNotEmpty) {
      payload['social'] = <String>[
        for (final Social social in social) _socialCanonical(social),
      ];
    }
    return sha256Hex(utf8.encode(jsonEncode(payload)));
  }

  static String _socialCanonical(Social social) {
    return jsonEncode(<String, Object?>{
      'name': social.name,
      'autoSync': social.autoSync,
      'credentials': social.credentials,
      'posts': <String>[
        for (final Post post in social.posts) _postCanonical(post),
      ],
    });
  }

  static String _postCanonical(Post post) {
    return jsonEncode(<String, Object?>{
      'social': jsonEncode(<String, Object?>{
        'name': post.social.name,
        'credentials': post.social.credentials,
      }),
      'caption': post.caption,
      'imageHash': post.image.hash,
      'imageUrl': post.imageUrl,
      'hide': post.hide,
      'isDraft': post.isDraft,
      'reactionCount': post.reactionCount,
      'cyberRiskAnalysis': _analysisCanonical(post.cyberRiskAnalysis),
      'reputationRisks': <String>[
        for (final ReputationRisk risk in post.reputationRisks)
          jsonEncode(<String, Object?>{
            'id': risk.id,
            'problem': risk.problem,
            'severity': risk.severity.wireName,
            'motivation': risk.motivation,
            'impact': risk.impact,
            'missingData': risk.missingData,
            'element': risk.element.wireName,
            'fixSuggestions': risk.fixSuggestions,
            'status': risk.status.wireName,
          }),
      ],
    });
  }

  static Map<String, Object?>? _analysisCanonical(CyberRiskAnalysis? analysis) {
    if (analysis == null) {
      return null;
    }
    return <String, Object?>{
      'riskLevel': analysis.riskLevel.wireName,
      'summary': analysis.summary,
      'accepted': analysis.accepted,
      'risks': <Map<String, Object?>>[
        for (final CyberRisk risk in analysis.risks)
          <String, Object?>{
            'category': risk.category.wireName,
            'severity': risk.severity.wireName,
            'description': risk.description,
            'evidence': risk.evidence,
            'recommendation': risk.recommendation,
            'accepted': risk.accepted,
          },
      ],
    };
  }
}
