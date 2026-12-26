# adszero

A new Flutter project.

**Open source** con licenza [MIT](LICENSE).

Nessun segreto è incluso nel repository: `META_APP_SECRET` e `OPENROUTER_API_KEY` vanno forniti tramite variabili d'ambiente, `--dart-define` o file locali ignorati da Git (vedi sotto).

## OAuth Meta

App Meta **AdsZero** (ID `1059230896429348`), portfolio business **Cleffini**.

Configurazione già presente nella dashboard dell'app:

- Dominio app: `sofiaprints.com`
- Valid OAuth Redirect URI: `https://www.sofiaprints.com/oauth/meta/callback`
- Accesso OAuth al browser incorporato: attivo
- Configurazione **API Instagram (accesso unificato)**: `config_id=1173415095599528` con permessi `instagram_basic` e `instagram_content_publish`
- Permessi aggiunti ai casi d'uso: `pages_show_list`, `pages_read_engagement`, `pages_manage_posts`, `instagram_basic`, `instagram_content_publish`, `business_management`
- `META_APP_ID` e `META_CONFIG_ID` hanno come default i valori dell'app in `lib/main.dart`.

Per il login Instagram serve `META_APP_SECRET` (chiave segreta dell'app Meta): può essere impostato con la variabile d'ambiente `META_APP_SECRET`, con `--dart-define=META_APP_SECRET=...`, oppure salvato in `~/Library/Containers/com.example.adszero/Data/Library/Application Support/adszero/meta_app_secret` (sandbox macOS) o `~/.config/adszero/meta_app_secret` (esecuzione non sandboxed).

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
