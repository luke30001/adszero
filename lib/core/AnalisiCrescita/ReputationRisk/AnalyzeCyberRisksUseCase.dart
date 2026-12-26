import '../../../ports/inbound/AnalyzeCyberRisksInputPort.dart';
import '../../Fondazione/SocialCollection/Post.dart';
import 'CyberRiskAnalyzer.dart';

/// Caso d'uso di analisi dei rischi cyber di un elenco di post.
class AnalyzeCyberRisksUseCase implements AnalyzeCyberRisksInputPort {
  const AnalyzeCyberRisksUseCase({required this.analyzer});

  final CyberRiskAnalyzer analyzer;

  @override
  Future<List<Post>> analyze(List<Post> posts) => analyzer.analyze(posts);
}
