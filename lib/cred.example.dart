/// Credenziali locali di AdsZero.
///
/// Copia questo file in `lib/cred.dart` (ignorato da Git) e inserisci qui le
/// chiavi. Non committare mai `lib/cred.dart`.
class Cred {
  const Cred._();

  /// Meta App ID (default dell'app AdsZero).
  static const String metaAppId = '1059230896429348';

  /// Config ID per Facebook Login for Business / Instagram Unified Login.
  static const String metaConfigId = '1173415095599528';

  /// Meta App Secret (developers.facebook.com > Impostazioni > Base).
  static const String metaAppSecret = '';

  /// API key di OpenRouter (https://openrouter.ai/keys).
  static const String openRouterApiKey = '';
}
