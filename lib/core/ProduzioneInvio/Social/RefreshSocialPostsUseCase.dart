import '../../../ports/inbound/RefreshSocialPostsInputPort.dart';
import '../../../ports/social/SocialFeedPort.dart';
import '../../AnalisiCrescita/ReputationRisk/CyberRiskAnalyzer.dart';
import '../../Fondazione/SocialAccount/Social.dart';
import '../../Fondazione/SocialAccount/SocialPlatform.dart';
import '../../Fondazione/SocialCollection/FetchedPost.dart';
import '../../Fondazione/SocialCollection/Post.dart';
import '../../Fondazione/SocialCollection/PostDeduplication.dart';
import '../../shared_domain/ImageData.dart';
import '../../shared_domain/ImageStore.dart';

/// Caso d'uso di sincronizzazione dei post di un social.
class RefreshSocialPostsUseCase implements RefreshSocialPostsInputPort {
  const RefreshSocialPostsUseCase({
    required this.feed,
    required this.images,
    this.analyzer,
  });

  final SocialFeedPort feed;
  final ImageStore images;
  final CyberRiskAnalyzer? analyzer;

  @override
  Future<Social> refresh(Social social) async {
    final SocialPlatform? platform = social.platform;
    if (platform == null) {
      throw UnsupportedError(
        'Piattaforma social non supportata: ${social.name}.',
      );
    }
    final List<String> missing = Social.missingCredentialsFor(
      platform.name,
      social.credentials,
    );
    if (missing.isNotEmpty) {
      throw FormatException(
        'Credenziali ${platform.label} mancanti o non valide: '
        '${missing.join(', ')}.',
      );
    }
    final List<FetchedPost> fetched = await feed.fetchPosts(social);
    final Social shell = Social(social.name, social.credentials);
    final List<Post> builtPosts = <Post>[];
    for (final FetchedPost item in fetched) {
      if (item.imageUrl == null || item.imageBytes.isEmpty) {
        throw FormatException(
          'Post remoto di ${platform.label} privo di immagine valida.',
        );
      }
      final ImageData image = await images.init(item.imageBytes);
      builtPosts.add(
        Post(
          social: shell,
          caption: item.caption,
          image: image,
          imageUrl: item.imageUrl,
        ),
      );
    }
    final List<Post> newPosts = missingPosts(social, builtPosts);
    if (newPosts.isEmpty) {
      return social;
    }
    final CyberRiskAnalyzer? riskAnalyzer = analyzer;
    final List<Post> analyzed = riskAnalyzer == null
        ? newPosts
        : await riskAnalyzer.analyze(newPosts);
    return addMissingPosts(social, analyzed);
  }
}
