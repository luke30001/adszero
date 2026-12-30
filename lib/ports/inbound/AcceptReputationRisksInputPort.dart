import '../../core/Fondazione/SocialCollection/Post.dart';

/// Contratto del caso d'uso di accettazione dei rischi reputazionali.
abstract interface class AcceptReputationRisksInputPort {
  /// Segna come accettati i rischi [riskIds] del [post].
  Future<Post> accept(Post post, List<String> riskIds);
}
