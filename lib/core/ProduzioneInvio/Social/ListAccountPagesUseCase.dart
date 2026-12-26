import '../../../ports/inbound/ListAccountPagesInputPort.dart';
import '../../../ports/social/AccountPageSelectionPort.dart';
import '../../Fondazione/SocialAccount/AccountPage.dart';
import '../../Fondazione/SocialAccount/SocialPlatform.dart';

/// Caso d'uso di elenco degli account/pagine associati a un token.
class ListAccountPagesUseCase implements ListAccountPagesInputPort {
  const ListAccountPagesUseCase({required this.port});

  final AccountPageSelectionPort port;

  @override
  Future<List<AccountPage>> listAccountPages({
    required SocialPlatform platform,
    required String accessToken,
    String? graphApiVersion,
  }) {
    return port.listAccountPages(
      platform: platform,
      accessToken: accessToken,
      graphApiVersion: graphApiVersion,
    );
  }
}
