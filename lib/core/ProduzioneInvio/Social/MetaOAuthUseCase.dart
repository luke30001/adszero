import '../../../ports/inbound/MetaOAuthInputPort.dart';
import '../../../ports/social/MetaOAuthPort.dart';
import '../../Fondazione/SocialAccount/MetaOAuthSession.dart';

/// Caso d'uso che avvia il flusso OAuth Meta tramite la porta dedicata.
class MetaOAuthUseCase implements MetaOAuthInputPort {
  const MetaOAuthUseCase({required this.port});

  final MetaOAuthPort port;

  @override
  Future<MetaOAuthSession> authorize() => port.authorize();

  @override
  Future<MetaOAuthSession> authorizeInstagram() => port.authorizeInstagram();
}
