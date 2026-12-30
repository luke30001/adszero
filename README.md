# adszero

A new Flutter project.

**Open source** con licenza [MIT](LICENSE).

Le chiavi locali possono essere inserite in `lib/cred.dart`, copiato da `lib/cred.example.dart` e ignorato da Git, oppure tramite variabili d'ambiente o `--dart-define`. In alternativa sono modificabili a runtime dalla Home dell'app tramite l'icona **Impostazioni**: i valori vengono salvati in `assets/Settings/settings.json` con cifratura AES-256-GCM, come gli altri dati persistenti, e hanno precedenza sui valori di default.

## Credenziali locali

Copia il template e inserisci le chiavi hardcoded:

```bash
cp lib/cred.example.dart lib/cred.dart
```

```dart
class Cred {
  static const String metaAppId = '...';
  static const String metaConfigId = '...';
  static const String metaAppSecret = '...';
  static const String openRouterApiKey = '...';
}
```

`lib/cred.dart` è ignorato da Git: non committarlo. L'app chiama direttamente le API di Meta Graph e OpenRouter.

## OAuth Meta

App Meta **AdsZero** (ID `1059230896429348`), portfolio business **Cleffini**.

Configurazione già presente nella dashboard dell'app:

- Dominio app: `sofiaprints.com`
- Valid OAuth Redirect URI: `https://www.sofiaprints.com/oauth/meta/callback`
- Accesso OAuth al browser incorporato: attivo
- Configurazione **API Instagram (accesso unificato)**: `config_id=1173415095599528` con permessi `instagram_basic` e `instagram_content_publish`
- Permessi aggiunti ai casi d'uso: `pages_show_list`, `pages_read_engagement`, `pages_manage_posts`, `instagram_basic`, `instagram_content_publish`, `business_management`
- `META_APP_ID` e `META_CONFIG_ID` hanno come default i valori dell'app in `lib/main.dart`.

Lo scambio del `code` OAuth avviene direttamente da `graph.facebook.com` usando `Cred.metaAppSecret` (oppure `META_APP_SECRET` da ambiente/`--dart-define`). Le chiamate a Meta Graph API e OpenRouter sono dirette, senza proxy PHP.

GitHub Pages: https://luke30001.github.io/adszero/

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
