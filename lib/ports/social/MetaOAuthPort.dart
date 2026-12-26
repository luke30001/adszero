import '../../core/Fondazione/SocialAccount/MetaOAuthSession.dart';

/// Porta per avviare il flusso OAuth di Meta e ottenere una sessione.
abstract interface class MetaOAuthPort {
  Future<MetaOAuthSession> authorize();

  /// Avvia il flusso Unified Login per collegare un account Instagram.
  Future<MetaOAuthSession> authorizeInstagram();
}
