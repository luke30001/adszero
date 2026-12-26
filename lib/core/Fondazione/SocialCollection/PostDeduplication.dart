import '../SocialAccount/Social.dart';
import 'Post.dart';

/// Restituisce i post di [posts] assenti da [Social.posts], mantenendo
/// l'ordine di arrivo e scartando eventuali duplicati.
List<Post> missingPosts(Social social, Iterable<Post> posts) {
  final List<Post> missing = <Post>[];
  for (final Post post in posts) {
    final bool exists =
        social.posts.any((Post existing) => _samePost(existing, post)) ||
        missing.any((Post existing) => _samePost(existing, post));
    if (!exists) {
      missing.add(post);
    }
  }
  return missing;
}

/// Restituisce [social] con i [posts] non già presenti aggiunti in coda.
Social addMissingPosts(Social social, Iterable<Post> posts) {
  final List<Post> missing = missingPosts(social, posts);
  if (missing.isEmpty) {
    return social;
  }
  return Social(social.name, social.credentials, <Post>[
    ...social.posts,
    ...missing,
  ]);
}

bool _samePost(Post a, Post b) {
  if (a.caption.trim() != b.caption.trim()) {
    return false;
  }
  return a.imageHash == b.imageHash;
}
