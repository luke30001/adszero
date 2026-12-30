/// Impostazioni e chiavi API configurabili dall'utente.
///
/// I valori sono modificabili dalla schermata Impostazioni della Home e
/// vengono salvati in un JSON cifrato come gli altri dati dell'app.
class AppSettings {
  const AppSettings({
    this.metaAppId = '',
    this.metaConfigId = '',
    this.metaAppSecret = '',
    this.openRouterApiKey = '',
    this.openRouterKeyVerified = false,
  });

  /// Meta App ID usato per il login OAuth.
  final String metaAppId;

  /// Config ID per Facebook Login for Business / Instagram Unified Login.
  final String metaConfigId;

  /// Meta App Secret usato per scambiare il codice OAuth.
  final String metaAppSecret;

  /// API key di OpenRouter.
  final String openRouterApiKey;

  /// Indica che la chiave OpenRouter ha superato la verifica.
  final bool openRouterKeyVerified;

  AppSettings copyWith({
    String? metaAppId,
    String? metaConfigId,
    String? metaAppSecret,
    String? openRouterApiKey,
    bool? openRouterKeyVerified,
  }) {
    return AppSettings(
      metaAppId: metaAppId ?? this.metaAppId,
      metaConfigId: metaConfigId ?? this.metaConfigId,
      metaAppSecret: metaAppSecret ?? this.metaAppSecret,
      openRouterApiKey: openRouterApiKey ?? this.openRouterApiKey,
      openRouterKeyVerified:
          openRouterKeyVerified ?? this.openRouterKeyVerified,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AppSettings &&
        other.metaAppId == metaAppId &&
        other.metaConfigId == metaConfigId &&
        other.metaAppSecret == metaAppSecret &&
        other.openRouterApiKey == openRouterApiKey &&
        other.openRouterKeyVerified == openRouterKeyVerified;
  }

  @override
  int get hashCode => Object.hash(
    metaAppId,
    metaConfigId,
    metaAppSecret,
    openRouterApiKey,
    openRouterKeyVerified,
  );

  @override
  String toString() {
    return 'AppSettings(metaAppId: $metaAppId, metaConfigId: $metaConfigId, '
        'metaAppSecret: ***, openRouterApiKey: ***, '
        'openRouterKeyVerified: $openRouterKeyVerified)';
  }
}
