# adszero

A new Flutter project.

**Open source** con licenza [MIT](LICENSE).

Nessun segreto è incluso nel repository: `OPENROUTER_API_KEY` va fornita tramite variabile d'ambiente o `--dart-define`; il `META_APP_SECRET` resta solo sul server PHP che espone il proxy OAuth.

## OAuth Meta

App Meta **AdsZero** (ID `1059230896429348`), portfolio business **Cleffini**.

Configurazione già presente nella dashboard dell'app:

- Dominio app: `sofiaprints.com`
- Valid OAuth Redirect URI: `https://www.sofiaprints.com/oauth/meta/callback`
- Accesso OAuth al browser incorporato: attivo
- Configurazione **API Instagram (accesso unificato)**: `config_id=1173415095599528` con permessi `instagram_basic` e `instagram_content_publish`
- Permessi aggiunti ai casi d'uso: `pages_show_list`, `pages_read_engagement`, `pages_manage_posts`, `instagram_basic`, `instagram_content_publish`, `business_management`
- `META_APP_ID` e `META_CONFIG_ID` hanno come default i valori dell'app in `lib/main.dart`.

Lo scambio del `code` OAuth avviene tramite il proxy PHP server-side `https://chatto.altervista.org/adszero/meta_oauth.php` (sorgente in `server/meta_oauth.php`, senza segreti nel repo). Il `META_APP_SECRET` è configurato solo sul server in `adszero/meta_config.php` (ignorato da Git). L'app non contiene né richiede il secret Meta.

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
