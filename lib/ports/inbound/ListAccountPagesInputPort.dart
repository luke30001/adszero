import '../../core/Fondazione/SocialAccount/AccountPage.dart';
import '../../core/Fondazione/SocialAccount/SocialPlatform.dart';

/// Contratto del caso d'uso di elenco di account/pagine social.
abstract interface class ListAccountPagesInputPort {
  Future<List<AccountPage>> listAccountPages({
    required SocialPlatform platform,
    required String accessToken,
    String? graphApiVersion,
  });
}
