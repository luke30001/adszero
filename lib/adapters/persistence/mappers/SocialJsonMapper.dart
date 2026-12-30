import 'dart:convert';

import '../../../core/Fondazione/SocialAccount/Social.dart';
import '../../../core/Fondazione/SocialCollection/Post.dart';
import 'PostJsonMapper.dart';

/// Mappa i profili social tra dominio e JSON.
class SocialJsonMapper {
  const SocialJsonMapper._();

  static Social fromJson(Map<String, dynamic> source) {
    final Object? name = source['name'];
    final Object? credentials =
        source['credentials'] ?? source['json'] ?? const <String, dynamic>{};
    final Object? postsRaw = source['posts'] ?? source['Posts'];
    final Object? autoSyncRaw = source['autoSync'] ?? source['AutoSync'];
    if (name is! String ||
        credentials is! Map ||
        (autoSyncRaw != null && autoSyncRaw is! bool) ||
        (postsRaw != null && postsRaw is! List)) {
      throw const FormatException('Social JSON non valido.');
    }
    final List<Post> posts = <Post>[];
    if (postsRaw is List) {
      for (final Object? item in postsRaw) {
        if (item is String) {
          posts.add(PostJsonMapper.fromWritable(item));
        } else if (item is Map) {
          posts.add(PostJsonMapper.fromJson(Map<String, dynamic>.from(item)));
        } else {
          throw const FormatException('Post del social non valido.');
        }
      }
    }
    return Social(
      name,
      Map<String, dynamic>.from(credentials),
      posts,
      autoSyncRaw == true,
    );
  }

  static Social fromWritable(String source) {
    final Object? decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw const FormatException('Social JSON non valido.');
    }
    return fromJson(Map<String, dynamic>.from(decoded));
  }

  static Map<String, dynamic> toJson(
    Social social, {
    bool includePosts = true,
  }) {
    return <String, dynamic>{
      'name': social.name,
      'credentials': social.credentials,
      if (social.autoSync) 'autoSync': true,
      if (includePosts)
        'posts': <String>[
          for (final Post post in social.posts) PostJsonMapper.toWritable(post),
        ],
    };
  }

  static String toWritable(Social social, {bool includePosts = true}) {
    return jsonEncode(toJson(social, includePosts: includePosts));
  }
}
