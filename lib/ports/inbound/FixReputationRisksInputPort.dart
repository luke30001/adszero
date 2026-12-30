import '../../core/AnalisiCrescita/ReputationRisk/ReputationFixResult.dart';
import '../../core/AnalisiCrescita/ReputationRisk/ReputationRisk.dart';
import '../../core/Fondazione/BrandProfile/Brand.dart';
import '../../core/Fondazione/SocialCollection/Post.dart';

/// Contratto del caso d'uso di correzione automatica dei rischi selezionati.
abstract interface class FixReputationRisksInputPort {
  /// Corregge [post] applicando i consigli dei [risks] selezionati.
  Future<ReputationFixResult> fix(
    Brand brand,
    Post post,
    List<ReputationRisk> risks,
  );
}
