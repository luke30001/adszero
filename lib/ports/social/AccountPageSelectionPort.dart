import '../../core/Fondazione/SocialAccount/AccountPage.dart';
import '../../core/Fondazione/SocialAccount/SocialPlatform.dart';

/// Porta per scoprire gli account/pagine associati a un access token.
abstract interface class AccountPageSelectionPort {
  /// Restituisce gli account/pagine selezionabili per [platform] usando
  /// [accessToken].
  Future<List<AccountPage>> listAccountPages({
    required SocialPlatform platform,
    required String accessToken,
    String? graphApiVersion,
  });
}
