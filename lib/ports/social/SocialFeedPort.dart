import '../../core/Fondazione/SocialAccount/Social.dart';
import '../../core/Fondazione/SocialCollection/FetchedPost.dart';

/// Porta per recuperare i post pubblicati su una piattaforma social.
abstract interface class SocialFeedPort {
  /// Recupera i post remoti di [social] e le relative immagini.
  ///
  /// Lancia SocialRefreshException se il recupero fallisce.
  Future<List<FetchedPost>> fetchPosts(Social social);
}
