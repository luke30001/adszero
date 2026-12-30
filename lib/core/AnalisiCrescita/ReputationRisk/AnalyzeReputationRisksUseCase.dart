import '../../../ports/inbound/AnalyzeReputationRisksInputPort.dart';
import '../../Fondazione/BrandProfile/Brand.dart';
import '../../Fondazione/SocialCollection/Post.dart';
import 'ReputationRiskAnalyzer.dart';

/// Caso d'uso di analisi dei rischi reputazionali dei post.
class AnalyzeReputationRisksUseCase
    implements AnalyzeReputationRisksInputPort {
  const AnalyzeReputationRisksUseCase({required this.analyzer});

  final ReputationRiskAnalyzer analyzer;

  @override
  Future<List<Post>> analyze(Brand brand, List<Post> posts) {
    return analyzer.analyze(brand, posts);
  }
}
