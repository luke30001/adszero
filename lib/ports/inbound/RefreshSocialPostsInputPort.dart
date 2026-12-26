import '../../core/Fondazione/SocialAccount/Social.dart';

/// Contratto del caso d'uso di sincronizzazione dei post di un social.
abstract interface class RefreshSocialPostsInputPort {
  Future<Social> refresh(Social social);
}
