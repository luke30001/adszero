import '../../core/Fondazione/SocialAccount/Social.dart';

/// Contratto del caso d'uso di pubblicazione di un post social.
abstract interface class PublishSocialPostInputPort {
  Future<bool> publish(
    Social social,
    String imageBase64,
    String caption, {
    String? imageUrl,
  });
}
