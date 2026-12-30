import '../SocialCollection/Post.dart';
import 'SocialPlatform.dart';

/// Profilo social di un brand con le credenziali API e i post associati.
class Social {
  Social(
    this.name,
    Map<String, dynamic> credentials, [
    List<Post> posts = const <Post>[],
    this.autoSync = false,
  ]) : credentials = Map<String, dynamic>.unmodifiable(credentials),
       posts = List<Post>.unmodifiable(posts) {
    final SocialPlatform? resolved = platform;
    if (resolved == null) {
      throw UnsupportedError('Piattaforma social non supportata: $name.');
    }
  }

  /// Nome della piattaforma (es. `instagram`, `facebook`, `linkedin`, `x`).
  final String name;

  /// Credenziali JSON necessarie per le API della piattaforma.
  final Map<String, dynamic> credentials;

  /// Post del social.
  final List<Post> posts;

  /// Indica se il canale è configurato per la sincronizzazione automatica.
  final bool autoSync;

  /// Restituisce una copia del social con il flag di auto-sync indicato.
  Social withAutoSync(bool autoSync) {
    return Social(name, credentials, posts, autoSync);
  }

  /// Restituisce una copia del social con i [posts] indicati.
  Social withPosts(List<Post> posts) {
    return Social(name, credentials, posts, autoSync);
  }

  /// Piattaforma riconosciuta, oppure `null` se il nome non è supportato.
  SocialPlatform? get platform => SocialPlatform.fromName(name);

  /// Chiavi richieste dalla piattaforma corrente.
  List<String> get requiredCredentials =>
      platform?.requiredCredentials ?? const <String>[];

  /// Legge una credenziale come stringa non vuota, oppure `null`.
  String? credential(String key) {
    final Object? value = credentials[key];
    if (value == null) {
      return null;
    }
    final String text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  /// Identificativo pubblico dell'account rilevante per la piattaforma.
  String? get accountIdentifier {
    final SocialPlatform? resolved = platform;
    if (resolved == null) {
      return null;
    }
    return accountIdentifierFor(resolved, credentials);
  }

  /// Chiave della credenziale che identifica l'account per [platform].
  static String accountIdentifierKeyFor(SocialPlatform platform) {
    switch (platform) {
      case SocialPlatform.instagram:
        return 'instagramBusinessAccountId';
      case SocialPlatform.facebook:
        return 'pageId';
      case SocialPlatform.linkedin:
        return 'authorUrn';
      case SocialPlatform.x:
        return 'accessToken';
    }
  }

  /// Identificativo pubblico dell'account per [platform] e [credentials].
  static String? accountIdentifierFor(
    SocialPlatform platform,
    Map<String, dynamic> credentials,
  ) {
    final Object? value = credentials[accountIdentifierKeyFor(platform)];
    if (value == null) {
      return null;
    }
    final String text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  /// Calcola le credenziali richieste mancanti per [platformName].
  static List<String> missingCredentialsFor(
    String platformName,
    Map<String, dynamic> credentials,
  ) {
    final SocialPlatform? resolved = SocialPlatform.fromName(platformName);
    if (resolved == null) {
      return const <String>['platform'];
    }
    return <String>[
      for (final String key in resolved.requiredCredentials)
        if (!_hasValue(credentials[key])) key,
    ];
  }

  /// `true` se [credentials] contiene tutte le chiavi richieste.
  static bool hasAllRequiredCredentials(
    SocialPlatform platform,
    Map<String, dynamic> credentials,
  ) {
    return missingCredentialsFor(platform.name, credentials).isEmpty;
  }

  @override
  String toString() => 'Social($name)';

  static bool _hasValue(Object? value) {
    if (value == null) {
      return false;
    }
    if (value is String) {
      return value.trim().isNotEmpty;
    }
    return true;
  }
}
