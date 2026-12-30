import '../../../ports/ai_media/ImageGenerationPort.dart';
import '../../../ports/ai_media/LLMPort.dart';
import '../../../ports/inbound/FixReputationRisksInputPort.dart';
import '../../Fondazione/BrandProfile/Brand.dart';
import '../../Fondazione/SocialCollection/Post.dart';
import 'ReputationFixResult.dart';
import 'ReputationRisk.dart';
import 'ReputationRiskFixer.dart';

/// Caso d'uso di correzione automatizzata dei rischi reputazionali.
class FixReputationRisksUseCase implements FixReputationRisksInputPort {
  FixReputationRisksUseCase({
    required LLMPort llm,
    ImageGenerationPort? imageGenerator,
    String? model,
  }) : _fixer = ReputationRiskFixer(
         llm: llm,
         imageGenerator: imageGenerator,
         model: model ?? ReputationRiskFixer.defaultModel,
       );

  final ReputationRiskFixer _fixer;

  @override
  Future<ReputationFixResult> fix(
    Brand brand,
    Post post,
    List<ReputationRisk> risks,
  ) {
    return _fixer.fix(brand: brand, post: post, risks: risks);
  }
}
