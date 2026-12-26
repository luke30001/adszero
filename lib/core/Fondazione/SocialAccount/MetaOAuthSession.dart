import 'AccountPage.dart';

/// Sessione OAuth ottenuta da Meta con il token di accesso dell'utente.
class MetaOAuthSession {
  const MetaOAuthSession({
    required this.accessToken,
    this.instagramAccounts = const <AccountPage>[],
  });

  /// Access token restituito dal login Meta.
  final String accessToken;

  /// Account Instagram restituiti dal flusso Unified Login, se disponibili.
  final List<AccountPage> instagramAccounts;
}
