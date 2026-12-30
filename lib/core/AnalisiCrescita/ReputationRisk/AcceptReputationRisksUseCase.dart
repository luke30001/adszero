import '../../../ports/inbound/AcceptReputationRisksInputPort.dart';
import '../../Fondazione/SocialCollection/Post.dart';
import 'ReputationRisk.dart';

/// Caso d'uso di accettazione esplicita dei rischi reputazionali.
class AcceptReputationRisksUseCase
    implements AcceptReputationRisksInputPort {
  const AcceptReputationRisksUseCase();

  @override
  Future<Post> accept(Post post, List<String> riskIds) async {
    final Set<String> ids = riskIds.toSet();
    if (ids.isEmpty) {
      return post;
    }
    return post.withReputationRisks(<ReputationRisk>[
      for (final ReputationRisk risk in post.reputationRisks)
        ids.contains(risk.id)
            ? risk.withStatus(ReputationRiskStatus.accepted)
            : risk,
    ]);
  }
}
