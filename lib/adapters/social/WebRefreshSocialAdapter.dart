import 'dart:typed_data';

import '../../core/Fondazione/SocialAccount/Social.dart';
import '../../core/Fondazione/SocialAccount/SocialPlatform.dart';
import '../../core/Fondazione/SocialAccount/SocialRefreshException.dart';
import '../../core/Fondazione/SocialCollection/FetchedPost.dart';
import '../../ports/social/SocialFeedPort.dart';
import '../ai_media/Web.dart';
import 'OAuth1.dart';

/// Adapter della porta [SocialFeedPort] basato su richieste HTTP ([Web]).
///
/// Recupera i post pubblicati dalle piattaforme supportate e ne scarica le
/// immagini, traducendoli in [FetchedPost] per il dominio.
class WebRefreshSocialAdapter implements SocialFeedPort {
  const WebRefreshSocialAdapter({this.maxPages = 100});

  static const String _defaultGraphVersion = 'v21.0';
  static const String _defaultLinkedInVersion = '202401';

  /// Numero massimo di pagine richieste per ciascuna piattaforma.
  final int maxPages;

  @override
  Future<List<FetchedPost>> fetchPosts(Social social) async {
    final SocialPlatform? platform = social.platform;
    if (platform == null) {
      throw UnsupportedError(
        'Piattaforma social non supportata: ${social.name}.',
      );
    }
    return switch (platform) {
      SocialPlatform.instagram => _fetchInstagram(social),
      SocialPlatform.facebook => _fetchFacebook(social),
      SocialPlatform.linkedin => _fetchLinkedin(social),
      SocialPlatform.x => _fetchX(social),
    };
  }

  Future<List<FetchedPost>> _fetchInstagram(Social social) async {
    final String version = _withDefault(
      social.credential('graphApiVersion'),
      _defaultGraphVersion,
    );
    final String accessToken = social.credential('accessToken')!;
    final String userId = social.credential('instagramBusinessAccountId')!;
    final List<Map<String, dynamic>> items = await _fetchGraphPages(
      'https://graph.facebook.com/$version/$userId/media',
      <String, dynamic>{
        'fields':
            'id,caption,media_type,media_url,thumbnail_url,permalink,timestamp',
        'access_token': accessToken,
        'limit': '100',
      },
      'Instagram',
    );
    final List<FetchedPost> posts = <FetchedPost>[];
    for (final Map<String, dynamic> item in items) {
      final String caption = item['caption']?.toString() ?? '';
      final String? imageUrl = item['media_type']?.toString() == 'VIDEO'
          ? _firstNonEmpty(<Object?>[item['thumbnail_url'], item['media_url']])
          : _firstNonEmpty(<Object?>[item['media_url'], item['thumbnail_url']]);
      final FetchedPost? post = await _buildFetchedPost(
        caption: caption,
        imageUrl: imageUrl,
      );
      if (post != null) {
        posts.add(post);
      }
    }
    return posts;
  }

  Future<List<FetchedPost>> _fetchFacebook(Social social) async {
    final String version = _withDefault(
      social.credential('graphApiVersion'),
      _defaultGraphVersion,
    );
    final String accessToken = social.credential('accessToken')!;
    final String pageId = social.credential('pageId')!;
    final List<Map<String, dynamic>> items = await _fetchGraphPages(
      'https://graph.facebook.com/$version/$pageId/posts',
      <String, dynamic>{
        'fields': 'id,message,story,created_time,full_picture',
        'access_token': accessToken,
        'limit': '100',
      },
      'Facebook',
    );
    final List<FetchedPost> posts = <FetchedPost>[];
    for (final Map<String, dynamic> item in items) {
      final String caption =
          item['message']?.toString() ?? item['story']?.toString() ?? '';
      final FetchedPost? post = await _buildFetchedPost(
        caption: caption,
        imageUrl: _firstNonEmpty(<Object?>[item['full_picture']]),
      );
      if (post != null) {
        posts.add(post);
      }
    }
    return posts;
  }

  Future<List<FetchedPost>> _fetchLinkedin(Social social) async {
    final String accessToken = social.credential('accessToken')!;
    final String authorUrn = social.credential('authorUrn')!;
    final String version = _withDefault(
      social.credential('linkedinVersion'),
      _defaultLinkedInVersion,
    );
    final Map<String, String> headers = <String, String>{
      'Authorization': 'Bearer $accessToken',
      'LinkedIn-Version': version,
      'X-Restli-Protocol-Version': '2.0.0',
    };

    const int pageSize = 100;
    final List<Map<String, dynamic>> elements = <Map<String, dynamic>>[];
    for (int page = 0; page < maxPages; page++) {
      final String url = Uri(
        scheme: 'https',
        host: 'api.linkedin.com',
        path: '/rest/posts',
        queryParameters: <String, String>{
          'q': 'author',
          'author': authorUrn,
          'count': '$pageSize',
          'start': '${page * pageSize}',
        },
      ).toString();
      final WebResponse response = await Web(url, null, headers).get();
      if (!response.isSuccess) {
        throw SocialRefreshException(
          'Recupero post LinkedIn fallito '
          '(HTTP ${response.statusCode}).',
        );
      }
      final Map<String, dynamic>? body = _jsonMap(response);
      final Object? rawElements = body?['elements'];
      if (rawElements is! List || rawElements.isEmpty) {
        break;
      }
      for (final Object? item in rawElements) {
        if (item is Map) {
          elements.add(Map<String, dynamic>.from(item));
        }
      }
      if (rawElements.length < pageSize) {
        break;
      }
    }

    final List<FetchedPost> posts = <FetchedPost>[];
    for (final Map<String, dynamic> element in elements) {
      final String caption = element['commentary']?.toString() ?? '';
      String? imageUrl;
      final Object? content = element['content'];
      if (content is Map) {
        final Object? media = content['media'];
        if (media is Map) {
          final String? mediaId = _firstNonEmpty(<Object?>[media['id']]);
          if (mediaId != null) {
            imageUrl = await _resolveLinkedinImage(mediaId, headers);
          }
        }
      }
      final FetchedPost? post = await _buildFetchedPost(
        caption: caption,
        imageUrl: imageUrl,
      );
      if (post != null) {
        posts.add(post);
      }
    }
    return posts;
  }

  Future<String> _resolveLinkedinImage(
    String imageUrn,
    Map<String, String> headers,
  ) async {
    final String encoded = Uri.encodeComponent(imageUrn);
    final WebResponse response = await Web(
      'https://api.linkedin.com/rest/images/$encoded',
      null,
      headers,
    ).get();
    if (!response.isSuccess) {
      throw SocialRefreshException(
        'Recupero immagine LinkedIn fallito '
        '(HTTP ${response.statusCode}).',
      );
    }
    final Map<String, dynamic>? body = _jsonMap(response);
    final String? url = body == null
        ? null
        : _firstNonEmpty(<Object?>[
            body['downloadUrl'],
            body['url'],
            body['imageUrl'],
          ]);
    if (url == null) {
      throw const SocialRefreshException(
        'Immagine LinkedIn senza URL scaricabile.',
      );
    }
    return url;
  }

  Future<List<FetchedPost>> _fetchX(Social social) async {
    final Map<String, String> credentials = <String, String>{
      for (final MapEntry<String, dynamic> entry in social.credentials.entries)
        entry.key: entry.value.toString(),
    };

    final WebResponse meResponse = await _oauthGet(
      'https://api.x.com/2/users/me',
      const <String, String>{},
      credentials,
    );
    if (!meResponse.isSuccess) {
      throw SocialRefreshException(
        'Recupero account X fallito (HTTP ${meResponse.statusCode}).',
      );
    }
    final Object? meData = _jsonMap(meResponse)?['data'];
    final String? userId = meData is Map ? meData['id']?.toString() : null;
    if (userId == null || userId.isEmpty) {
      throw const SocialRefreshException('Account X non valido.');
    }

    final List<Map<String, dynamic>> tweets = <Map<String, dynamic>>[];
    final Map<String, Map<String, dynamic>> media =
        <String, Map<String, dynamic>>{};
    String? nextToken;
    for (int page = 0; page < maxPages; page++) {
      final WebResponse response = await _oauthGet(
        'https://api.x.com/2/users/$userId/tweets',
        <String, String>{
          'max_results': '100',
          'tweet.fields': 'created_at,text',
          'expansions': 'attachments.media_keys',
          'media.fields': 'url,preview_image_url,type',
          'pagination_token': ?nextToken,
        },
        credentials,
      );
      if (!response.isSuccess) {
        throw SocialRefreshException(
          'Recupero post X fallito (HTTP ${response.statusCode}).',
        );
      }
      final Map<String, dynamic>? body = _jsonMap(response);
      if (body == null) {
        throw const SocialRefreshException('Risposta post X non valida.');
      }
      final Object? data = body['data'];
      if (data is List) {
        for (final Object? item in data) {
          if (item is Map) {
            tweets.add(Map<String, dynamic>.from(item));
          }
        }
      }
      final Object? includes = body['includes'];
      if (includes is Map) {
        final Object? rawMedia = includes['media'];
        if (rawMedia is List) {
          for (final Object? item in rawMedia) {
            if (item is Map) {
              final Map<String, dynamic> mediaItem = Map<String, dynamic>.from(
                item,
              );
              final String? key = mediaItem['media_key']?.toString();
              if (key != null && key.isNotEmpty) {
                media[key] = mediaItem;
              }
            }
          }
        }
      }
      final Object? meta = body['meta'];
      final String? token = meta is Map ? meta['next_token']?.toString() : null;
      if (token == null || token.isEmpty) {
        break;
      }
      nextToken = token;
    }

    final List<FetchedPost> posts = <FetchedPost>[];
    for (final Map<String, dynamic> tweet in tweets) {
      String? imageUrl;
      final Object? attachments = tweet['attachments'];
      if (attachments is Map) {
        final Object? keys = attachments['media_keys'];
        if (keys is List) {
          for (final Object? key in keys) {
            final Map<String, dynamic>? mediaItem = media[key.toString()];
            if (mediaItem == null) {
              continue;
            }
            final String? candidate = _firstNonEmpty(<Object?>[
              mediaItem['url'],
              mediaItem['preview_image_url'],
            ]);
            if (candidate != null) {
              imageUrl = candidate;
              break;
            }
          }
        }
      }
      final FetchedPost? post = await _buildFetchedPost(
        caption: tweet['text']?.toString() ?? '',
        imageUrl: imageUrl,
      );
      if (post != null) {
        posts.add(post);
      }
    }
    return posts;
  }

  Future<WebResponse> _oauthGet(
    String url,
    Map<String, String> query,
    Map<String, String> credentials,
  ) {
    final Uri base = Uri.parse(url);
    final Uri uri = base.replace(
      queryParameters: <String, String>{...base.queryParameters, ...query},
    );
    final String authorization = oauth1Authorization(
      method: 'GET',
      uri: uri,
      credentials: credentials,
    );
    return Web(uri.toString(), null, <String, dynamic>{
      'Authorization': authorization,
    }).get();
  }

  Future<List<Map<String, dynamic>>> _fetchGraphPages(
    String url,
    Map<String, dynamic> query,
    String platformLabel,
  ) async {
    final List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
    String? nextUrl;
    final Set<String> visited = <String>{};
    for (int page = 0; page < maxPages; page++) {
      final WebResponse response = nextUrl == null
          ? await Web(url, query).get()
          : await Web(nextUrl).get();
      if (!response.isSuccess) {
        throw SocialRefreshException(
          'Recupero post $platformLabel fallito '
          '(HTTP ${response.statusCode}).',
        );
      }
      final Map<String, dynamic>? body = _jsonMap(response);
      if (body == null) {
        throw SocialRefreshException(
          'Risposta post $platformLabel non valida.',
        );
      }
      final Object? data = body['data'];
      if (data is List) {
        for (final Object? item in data) {
          if (item is Map) {
            items.add(Map<String, dynamic>.from(item));
          }
        }
      }
      final Object? pagingRaw = body['paging'];
      String? next;
      if (pagingRaw is Map) {
        final Object? nextRaw = pagingRaw['next'];
        if (nextRaw is String && nextRaw.trim().isNotEmpty) {
          next = nextRaw.trim();
        }
      }
      if (next == null || !visited.add(next)) {
        break;
      }
      nextUrl = next;
    }
    return items;
  }

  Future<FetchedPost?> _buildFetchedPost({
    required String caption,
    required String? imageUrl,
  }) async {
    final String? url = _firstNonEmpty(<Object?>[imageUrl]);
    if (url == null) {
      return null;
    }
    final Uint8List bytes = await _downloadImage(url);
    return FetchedPost(caption: caption, imageUrl: url, imageBytes: bytes);
  }

  Future<Uint8List> _downloadImage(String url) async {
    final Uri? uri = Uri.tryParse(url);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      throw SocialRefreshException('URL immagine non valido: $url.');
    }
    final WebResponse response = await Web(url).get();
    if (!response.isSuccess || response.bodyBytes.isEmpty) {
      throw SocialRefreshException(
        'Download immagine fallito (HTTP ${response.statusCode}).',
      );
    }
    return Uint8List.fromList(response.bodyBytes);
  }

  static String _withDefault(String? value, String fallback) {
    if (value == null) {
      return fallback;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? fallback : trimmed;
  }

  static String? _firstNonEmpty(List<Object?> values) {
    for (final Object? value in values) {
      if (value == null) {
        continue;
      }
      final String text = value.toString().trim();
      if (text.isNotEmpty) {
        return text;
      }
    }
    return null;
  }

  static Map<String, dynamic>? _jsonMap(WebResponse response) {
    try {
      final Object? decoded = response.jsonBody;
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}
