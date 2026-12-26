import 'SocialPlatform.dart';

/// Account o pagina selezionabile dopo aver inserito il token.
class AccountPage {
  const AccountPage({
    required this.platform,
    required this.pageId,
    required this.pageName,
    this.accountId,
    this.accountName,
    this.accountUsername,
    this.accessToken,
  });

  final SocialPlatform platform;

  /// ID della Pagina Facebook.
  final String pageId;

  /// Nome della Pagina Facebook.
  final String pageName;

  /// ID dell'account Instagram Business, se presente.
  final String? accountId;

  /// Nome dell'account Instagram Business, se presente.
  final String? accountName;

  /// Username dell'account Instagram Business, se presente.
  final String? accountUsername;

  /// Token della Pagina, se restituito dalla Graph API.
  final String? accessToken;

  /// Chiave univoca della voce nella lista di selezione.
  String get key => '${platform.name}|$pageId|${accountId ?? ''}';
}
