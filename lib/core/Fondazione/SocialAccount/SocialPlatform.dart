/// Piattaforme social supportate e credenziali richieste dalle relative API.
enum SocialPlatform {
  /// Instagram Graph API (Content Publishing).
  instagram(
    label: 'Instagram',
    requiredCredentials: <String>['accessToken', 'instagramBusinessAccountId'],
    optionalCredentials: <String>['graphApiVersion'],
    maxCaptionLength: 2200,
    requiresPublicImageUrl: true,
  ),

  /// Facebook Graph API (Page Photos).
  facebook(
    label: 'Facebook',
    requiredCredentials: <String>['accessToken', 'pageId'],
    optionalCredentials: <String>['graphApiVersion'],
    maxCaptionLength: 63206,
    requiresPublicImageUrl: false,
  ),

  /// LinkedIn REST API (post con immagine).
  linkedin(
    label: 'LinkedIn',
    requiredCredentials: <String>['accessToken', 'authorUrn'],
    optionalCredentials: <String>['linkedinVersion'],
    maxCaptionLength: 3000,
    requiresPublicImageUrl: false,
  ),

  /// X API (post con media), autenticazione OAuth 1.0a user context.
  x(
    label: 'X',
    requiredCredentials: <String>[
      'apiKey',
      'apiKeySecret',
      'accessToken',
      'accessTokenSecret',
    ],
    optionalCredentials: <String>['bearerToken'],
    maxCaptionLength: 280,
    requiresPublicImageUrl: false,
  );

  const SocialPlatform({
    required this.label,
    required this.requiredCredentials,
    required this.optionalCredentials,
    required this.maxCaptionLength,
    required this.requiresPublicImageUrl,
  });

  final String label;
  final List<String> requiredCredentials;
  final List<String> optionalCredentials;
  final int maxCaptionLength;
  final bool requiresPublicImageUrl;

  /// Riconosce la piattaforma da nome o alias (es. `ig`, `fb`, `twitter`).
  static SocialPlatform? fromName(String name) {
    switch (name.trim().toLowerCase()) {
      case 'ig':
      case 'insta':
      case 'instagram':
        return SocialPlatform.instagram;
      case 'fb':
      case 'facebook':
      case 'meta':
        return SocialPlatform.facebook;
      case 'li':
      case 'linkedin':
        return SocialPlatform.linkedin;
      case 'x':
      case 'twitter':
        return SocialPlatform.x;
      default:
        return null;
    }
  }
}
