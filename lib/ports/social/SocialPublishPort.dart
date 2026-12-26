import '../../core/ProduzioneInvio/Publishing/SocialPostRequest.dart';

/// Porta per pubblicare un post su una piattaforma social.
abstract interface class SocialPublishPort {
  /// Traduce [request] nelle API della piattaforma e restituisce `true` se
  /// la pubblicazione è andata a buon fine.
  Future<bool> publish(SocialPostRequest request);
}
