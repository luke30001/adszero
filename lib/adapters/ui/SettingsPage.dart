import 'package:material_ui/material_ui.dart';

import '../../core/Fondazione/AppSettings/AppSettings.dart';
import '../../ports/inbound/LoadAppSettingsInputPort.dart';
import '../../ports/inbound/SaveAppSettingsInputPort.dart';
import 'LiquidGlass.dart';

/// Pagina delle impostazioni della Home per modificare le chiavi API.
///
/// I valori vengono salvati nel JSON cifrato tramite
/// [SaveAppSettingsInputPort] e riletti all'apertura tramite
/// [LoadAppSettingsInputPort].
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.loadSettings,
    required this.saveSettings,
  });

  final LoadAppSettingsInputPort loadSettings;
  final SaveAppSettingsInputPort saveSettings;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final TextEditingController _metaAppIdController = TextEditingController();
  final TextEditingController _metaConfigIdController = TextEditingController();
  final TextEditingController _metaAppSecretController =
      TextEditingController();
  final TextEditingController _openRouterApiKeyController =
      TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _obscureMetaAppSecret = true;
  bool _obscureOpenRouterApiKey = true;
  bool _loadedOpenRouterKeyVerified = false;
  String _loadedOpenRouterApiKey = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _metaAppIdController.dispose();
    _metaConfigIdController.dispose();
    _metaAppSecretController.dispose();
    _openRouterApiKeyController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final AppSettings settings = await widget.loadSettings.load();
      if (!mounted) {
        return;
      }
      _metaAppIdController.text = settings.metaAppId;
      _metaConfigIdController.text = settings.metaConfigId;
      _metaAppSecretController.text = settings.metaAppSecret;
      _openRouterApiKeyController.text = settings.openRouterApiKey;
      _loadedOpenRouterApiKey = settings.openRouterApiKey;
      _loadedOpenRouterKeyVerified = settings.openRouterKeyVerified;
      setState(() {
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'Impossibile caricare le impostazioni.';
      });
    }
  }

  Future<void> _save() async {
    if (_saving || _loading) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final String apiKey = _openRouterApiKeyController.text.trim();
      final bool verified =
          _loadedOpenRouterKeyVerified &&
          apiKey.isNotEmpty &&
          apiKey == _loadedOpenRouterApiKey.trim();
      await widget.saveSettings.save(
        AppSettings(
          metaAppId: _metaAppIdController.text.trim(),
          metaConfigId: _metaConfigIdController.text.trim(),
          metaAppSecret: _metaAppSecretController.text.trim(),
          openRouterApiKey: apiKey,
          openRouterKeyVerified: verified,
        ),
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = 'Impossibile salvare le impostazioni.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LiquidBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: LiquidHeader(
                        leading: const GlassBackButton(),
                        title: 'Impostazioni',
                        subtitle: 'Chiavi API salvate in forma cifrata',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(child: _buildBody(theme)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlassCard(
            radius: 32,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Chiavi API',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: LiquidColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Modifica le chiavi usate per Meta OAuth, Instagram e '
                  'OpenRouter. Le modifiche sono salvate nel file JSON '
                  'cifrato dell\'app.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: LiquidColors.ink.withValues(alpha: 0.62),
                    fontSize: 13,
                    height: 1.38,
                  ),
                ),
                const SizedBox(height: 18),
                _buildField(
                  label: 'Meta App ID',
                  controller: _metaAppIdController,
                  helper: 'App ID dell\'app Meta.',
                ),
                const SizedBox(height: 14),
                _buildField(
                  label: 'Meta Config ID',
                  controller: _metaConfigIdController,
                  helper: 'Config ID per Login for Business / Unified Login.',
                ),
                const SizedBox(height: 14),
                _buildField(
                  label: 'Meta App Secret',
                  controller: _metaAppSecretController,
                  helper: 'Usato per lo scambio del codice OAuth Meta.',
                  obscure: _obscureMetaAppSecret,
                  onToggleObscure: () {
                    setState(
                      () => _obscureMetaAppSecret = !_obscureMetaAppSecret,
                    );
                  },
                ),
                const SizedBox(height: 14),
                _buildField(
                  label: 'OpenRouter API Key',
                  controller: _openRouterApiKeyController,
                  helper: 'Chiave usata per l\'analisi dei rischi cyber.',
                  obscure: _obscureOpenRouterApiKey,
                  onToggleObscure: () {
                    setState(
                      () =>
                          _obscureOpenRouterApiKey = !_obscureOpenRouterApiKey,
                    );
                  },
                ),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.error_outline,
                        size: 18,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                GradientPillButton(
                  onPressed: _saving ? null : _save,
                  icon: _saving ? null : Icons.save_outlined,
                  label: _saving ? 'Salvataggio...' : 'Salva impostazioni',
                  height: 48,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required String helper,
    bool obscure = false,
    VoidCallback? onToggleObscure,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      enableSuggestions: !obscure,
      autocorrect: !obscure,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 2,
        suffixIcon: onToggleObscure == null
            ? null
            : IconButton(
                tooltip: obscure ? 'Mostra' : 'Nascondi',
                onPressed: onToggleObscure,
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
      ),
    );
  }
}
