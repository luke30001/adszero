import '../../core/Fondazione/BrandProfile/Brand.dart';
import '../../core/Fondazione/SocialCollection/Post.dart';

/// Contratto del caso d'uso di analisi dei rischi reputazionali dei post.
abstract interface class AnalyzeReputationRisksInputPort {
  /// Analizza [posts] nel contesto di [brand] e restituisce i post aggiornati.
  Future<List<Post>> analyze(Brand brand, List<Post> posts);
}
