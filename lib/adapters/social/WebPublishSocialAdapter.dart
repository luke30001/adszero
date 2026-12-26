import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import '../../core/Fondazione/SocialAccount/SocialPlatform.dart';
import '../../core/ProduzioneInvio/Publishing/SocialPostRequest.dart';
import '../../ports/social/SocialPublishPort.dart';
import '../ai_media/Web.dart';
import 'OAuth1.dart';

/// Adapter della porta [SocialPublishPort] basato su richieste HTTP ([Web]).
///
/// Traduce la richiesta nelle API delle piattaforme supportate:
/// Instagram Graph API, Facebook Graph API, LinkedIn REST API e X API.
class WebPublishSocialAdapter implements SocialPublishPort {
  const WebPublishSocialAdapter();

  static const String _defaultGraphVersion = 'v21.0';
  static const String _defaultLinkedInVersion = '202401';

  @override
  Future<bool> publish(SocialPostRequest request) {
    return switch (request.platform) {
      SocialPlatform.instagram => _publishInstagram(request),
      SocialPlatform.facebook => _publishFacebook(request),
      SocialPlatform.linkedin => _publishLinkedin(request),
      SocialPlatform.x => _publishX(request),
    };
  }

  /// Crea un container media e lo pubblica tramite Instagram Graph API.
  Future<bool> _publishInstagram(SocialPostRequest request) async {
    final String version = _withDefault(
      request.credentials['graphApiVersion'],
      _defaultGraphVersion,
    );
    final String accessToken = request.credentials['accessToken']!;
    final String userId = request.credentials['instagramBusinessAccountId']!;
    final String? imageUrl = request.imageUrl;
    if (imageUrl == null) {
      throw ArgumentError.value(
        imageUrl,
        'imageUrl',
        'Instagram richiede un URL pubblico dell\'immagine.',
      );
    }

    final WebResponse created = await Web(
      'https://graph.facebook.com/$version/$userId/media',
      <String, dynamic>{
        'image_url': imageUrl,
        'caption': request.caption,
        'access_token': accessToken,
      },
    ).post();
    if (!created.isSuccess) {
      return false;
    }
    final String? creationId = _jsonMap(created)?['id']?.toString();
    if (creationId == null || creationId.isEmpty) {
      return false;
    }

    final WebResponse published = await Web(
      'https://graph.facebook.com/$version/$userId/media_publish',
      <String, dynamic>{'creation_id': creationId, 'access_token': accessToken},
    ).post();
    return published.isSuccess;
  }

  /// Pubblica una foto sulla pagina Facebook tramite Graph API.
  Future<bool> _publishFacebook(SocialPostRequest request) async {
    final String version = _withDefault(
      request.credentials['graphApiVersion'],
      _defaultGraphVersion,
    );
    final String accessToken = request.credentials['accessToken']!;
    final String pageId = request.credentials['pageId']!;
    final String endpoint =
        'https://graph.facebook.com/$version/$pageId/photos';
    final String? imageUrl = request.imageUrl;

    if (imageUrl != null) {
      final WebResponse response = await Web(endpoint, <String, dynamic>{
        'url': imageUrl,
        'caption': request.caption,
        'access_token': accessToken,
      }).post();
      return response.isSuccess;
    }

    final String boundary = _boundary();
    final List<int> body = _multipartBody(
      boundary,
      fields: <String, String>{
        'caption': request.caption,
        'access_token': accessToken,
      },
      fileField: 'source',
      filename: 'image',
      bytes: request.imageBytes,
    );
    final WebResponse response = await Web.raw(
      endpoint,
      body,
      header: <String, dynamic>{
        'Content-Type': 'multipart/form-data; boundary=$boundary',
      },
    ).post();
    return response.isSuccess;
  }

  /// Carica l'immagine e crea il post tramite LinkedIn REST API.
  Future<bool> _publishLinkedin(SocialPostRequest request) async {
    final String accessToken = request.credentials['accessToken']!;
    final String authorUrn = request.credentials['authorUrn']!;
    final String version = _withDefault(
      request.credentials['linkedinVersion'],
      _defaultLinkedInVersion,
    );
    final Map<String, String> headers = <String, String>{
      'Authorization': 'Bearer $accessToken',
      'LinkedIn-Version': version,
      'X-Restli-Protocol-Version': '2.0.0',
    };

    final WebResponse initialize = await Web(
      'https://api.linkedin.com/rest/images?action=initializeUpload',
      <String, dynamic>{
        'initializeUploadRequest': <String, dynamic>{'owner': authorUrn},
      },
      headers,
    ).post();
    if (!initialize.isSuccess) {
      return false;
    }
    final Object? valueRaw = _jsonMap(initialize)?['value'];
    if (valueRaw is! Map) {
      return false;
    }
    final Map<String, dynamic> value = Map<String, dynamic>.from(valueRaw);
    final String? uploadUrl = value['uploadUrl']?.toString();
    final String? imageUrn = value['image']?.toString();
    if (uploadUrl == null ||
        uploadUrl.isEmpty ||
        imageUrn == null ||
        imageUrn.isEmpty) {
      return false;
    }

    final WebResponse upload = await Web.raw(
      uploadUrl,
      request.imageBytes,
      header: <String, dynamic>{'Authorization': 'Bearer $accessToken'},
    ).put();
    if (!upload.isSuccess) {
      return false;
    }

    final WebResponse post = await Web(
      'https://api.linkedin.com/rest/posts',
      <String, dynamic>{
        'author': authorUrn,
        'commentary': request.caption,
        'visibility': 'PUBLIC',
        'distribution': <String, dynamic>{
          'feedDistribution': 'MAIN_FEED',
          'targetEntities': <Object?>[],
          'thirdPartyDistributionChannels': <Object?>[],
        },
        'content': <String, dynamic>{
          'media': <String, dynamic>{'id': imageUrn},
        },
        'lifecycleState': 'PUBLISHED',
        'isReshareDisabledByAuthor': false,
      },
      headers,
    ).post();
    return post.isSuccess;
  }

  /// Carica il media e pubblica il tweet tramite X API con OAuth 1.0a.
  Future<bool> _publishX(SocialPostRequest request) async {
    final Uri uploadUri = Uri.parse(
      'https://upload.twitter.com/1.1/media/upload.json',
    );
    final Map<String, String> formParams = <String, String>{
      'media_data': base64Encode(request.imageBytes),
      'media_category': 'tweet_image',
    };
    final String uploadAuthorization = oauth1Authorization(
      method: 'POST',
      uri: uploadUri,
      credentials: request.credentials,
      formParams: formParams,
    );
    final String encodedForm = formParams.entries
        .map(
          (MapEntry<String, String> entry) =>
              '${oauth1PercentEncode(entry.key)}='
              '${oauth1PercentEncode(entry.value)}',
        )
        .join('&');
    final WebResponse uploaded = await Web.raw(
      uploadUri.toString(),
      utf8.encode(encodedForm),
      header: <String, dynamic>{
        'Authorization': uploadAuthorization,
        'Content-Type': 'application/x-www-form-urlencoded',
      },
    ).post();
    if (!uploaded.isSuccess) {
      return false;
    }
    final Map<String, dynamic>? uploadBody = _jsonMap(uploaded);
    final String? mediaId =
        uploadBody?['media_id_string']?.toString() ??
        uploadBody?['media_id']?.toString();
    if (mediaId == null || mediaId.isEmpty) {
      return false;
    }

    final Uri tweetUri = Uri.parse('https://api.x.com/2/tweets');
    final String tweetAuthorization = oauth1Authorization(
      method: 'POST',
      uri: tweetUri,
      credentials: request.credentials,
    );
    final WebResponse tweeted = await Web(
      tweetUri.toString(),
      <String, dynamic>{
        'text': request.caption,
        'media': <String, dynamic>{
          'media_ids': <String>[mediaId],
        },
      },
      <String, dynamic>{'Authorization': tweetAuthorization},
    ).post();
    return tweeted.isSuccess;
  }

  static String _withDefault(String? value, String fallback) {
    if (value == null) {
      return fallback;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? fallback : trimmed;
  }

  static String _boundary() {
    final Random random = Random.secure();
    final String suffix = List<String>.generate(
      12,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return '----adszero$suffix';
  }

  static List<int> _multipartBody(
    String boundary, {
    required Map<String, String> fields,
    required String fileField,
    required String filename,
    required Uint8List bytes,
  }) {
    final List<int> body = <int>[];
    void addText(String text) => body.addAll(utf8.encode(text));

    for (final MapEntry<String, String> entry in fields.entries) {
      addText('--$boundary\r\n');
      addText('Content-Disposition: form-data; name="${entry.key}"\r\n\r\n');
      addText('${entry.value}\r\n');
    }
    addText('--$boundary\r\n');
    addText(
      'Content-Disposition: form-data; name="$fileField"; '
      'filename="$filename"\r\n',
    );
    addText('Content-Type: application/octet-stream\r\n\r\n');
    body.addAll(bytes);
    addText('\r\n--$boundary--\r\n');
    return body;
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
