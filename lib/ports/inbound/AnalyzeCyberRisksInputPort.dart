import '../../core/Fondazione/SocialCollection/Post.dart';

/// Contratto del caso d'uso di analisi dei rischi cyber dei post.
abstract interface class AnalyzeCyberRisksInputPort {
  Future<List<Post>> analyze(List<Post> posts);
}
