import '../../../ports/inbound/PublishSocialPostInputPort.dart';
import '../../../ports/social/SocialPublishPort.dart';
import '../../Fondazione/SocialAccount/Social.dart';
import '../Publishing/SocialPostRequest.dart';

/// Caso d'uso di pubblicazione di un post su una piattaforma social.
class PublishSocialPostUseCase implements PublishSocialPostInputPort {
  const PublishSocialPostUseCase({required this.port});

  final SocialPublishPort port;

  @override
  Future<bool> publish(
    Social social,
    String imageBase64,
    String caption, {
    String? imageUrl,
  }) {
    final SocialPostRequest request = SocialPostRequest.from(
      social: social,
      imageBase64: imageBase64,
      caption: caption,
      imageUrl: imageUrl,
    );
    return port.publish(request);
  }
}
