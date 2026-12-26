import '../../core/Fondazione/SocialAccount/MetaOAuthSession.dart';

/// Contratto del caso d'uso di autenticazione OAuth con Meta.
abstract interface class MetaOAuthInputPort {
  Future<MetaOAuthSession> authorize();

  /// Autentica un account Instagram tramite Unified Login.
  Future<MetaOAuthSession> authorizeInstagram();
}
