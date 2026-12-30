import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/Fondazione/AppSettings/AppSettings.dart';
import '../../core/Fondazione/BrandProfile/Brand.dart';
import '../../core/Fondazione/BrandProfile/Logo.dart';
import '../../core/Fondazione/SocialAccount/Social.dart';
import '../../ports/inbound/ListAccountPagesInputPort.dart';
import '../../ports/inbound/LoadAppSettingsInputPort.dart';
import '../../ports/inbound/MetaOAuthInputPort.dart';
import '../../ports/inbound/RefreshSocialPostsInputPort.dart';
import '../../ports/inbound/SaveAppSettingsInputPort.dart';
import '../../ports/inbound/SaveBrandInputPort.dart';
import '../../ports/inbound/TestOpenRouterKeyInputPort.dart';
import 'LiquidGlass.dart';
import 'SocialFormDialog.dart';
import 'SocialListEditor.dart';
import 'SocialPostsPage.dart';

/// Wizard per la configurazione di un brand.
///
/// Raccoglie nome, descrizione e logo facoltativo in tre passi e, al
/// completamento, salva il brand tramite [saveBrand]. Se [onCompleted] è
/// fornito viene invocato dopo il salvataggio; altrimenti chiude la route
/// restituendo [Brand].
class Wizard extends StatefulWidget {
  const Wizard({
    super.key,
    required this.saveBrand,
    required this.listAccountPages,
    required this.metaOAuth,
    required this.refreshSocialPosts,
    this.onCompleted,
    this.initialBrand,
    this.editHash,
    this.loadSettings,
    this.saveSettings,
    this.testOpenRouterKey,
  });

  final SaveBrandInputPort saveBrand;
  final ListAccountPagesInputPort listAccountPages;
  final MetaOAuthInputPort metaOAuth;
  final RefreshSocialPostsInputPort refreshSocialPosts;
  final ValueChanged<Brand>? onCompleted;

  /// Brand da modificare; se `null` il wizard ne crea uno nuovo.
  final Brand? initialBrand;

  /// Hash del brand esistente da aggiornare; `null` per un nuovo brand.
  final String? editHash;

  /// Porte per il flusso BPMN di onboarding (chiave OpenRouter, dati).
  final LoadAppSettingsInputPort? loadSettings;
  final SaveAppSettingsInputPort? saveSettings;
  final TestOpenRouterKeyInputPort? testOpenRouterKey;

  @override
  State<Wizard> createState() => _WizardState();
}

class _WizardState extends State<Wizard> {
  static const int _maxDescriptionLength = 280;
  static const int _maxLogoSizeInBytes = 5 * 1024 * 1024;

  static const List<_StepInfo> _legacySteps = <_StepInfo>[
    _StepInfo(
      title: 'Nome del brand',
      subtitle: 'Scegli il nome con cui vuoi presentare il tuo brand.',
      icon: Icons.storefront_outlined,
    ),
    _StepInfo(
      title: 'Descrizione',
      subtitle: 'Racconta in poche parole di cosa si occupa il brand.',
      icon: Icons.notes_outlined,
    ),
    _StepInfo(
      title: 'Social',
      subtitle: 'Aggiungi i profili social del brand (facoltativo).',
      icon: Icons.link_outlined,
    ),
    _StepInfo(
      title: 'Logo del brand',
      subtitle: 'Aggiungi il logo che identifica il tuo brand (facoltativo).',
      icon: Icons.image_outlined,
    ),
  ];

  static const List<_StepInfo> _bpmnSteps = <_StepInfo>[
    _StepInfo(
      title: 'Azienda',
      subtitle: 'Inserisci il nome della tua azienda o del tuo brand.',
      icon: Icons.storefront_outlined,
    ),
    _StepInfo(
      title: 'Brand',
      subtitle: 'Descrivi il brand e scegli eventuali colori identificativi.',
      icon: Icons.notes_outlined,
    ),
    _StepInfo(
      title: 'Chiave OpenRouter',
      subtitle: 'Una sola chiave per DeepSeek e GPT Image, verificata prima di salvarla.',
      icon: Icons.key_outlined,
    ),
    _StepInfo(
      title: 'Canali social',
      subtitle: 'Autorizza Instagram, LinkedIn, Facebook e gli altri canali.',
      icon: Icons.link_outlined,
    ),
    _StepInfo(
      title: 'Dati',
      subtitle: 'Scegli come raccogliere post, commenti e reazioni.',
      icon: Icons.sync_rounded,
    ),
    _StepInfo(
      title: 'Logo e colori',
      subtitle: 'Aggiungi logo e colori del brand (facoltativi).',
      icon: Icons.palette_outlined,
    ),
  ];

  static const List<String> _colorPalette = <String>[
    '#0EA5E9',
    '#4F46E5',
    '#BC0B3B',
    '#10B981',
    '#F59E0B',
    '#EC4899',
    '#0E1220',
    '#6E7881',
  ];

  final GlobalKey<FormState> _nameFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _descriptionFormKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _apiKeyController = TextEditingController();
  List<Social> _socials = <Social>[];
  final ImagePicker _imagePicker = ImagePicker();

  int _currentStep = 0;
  Uint8List? _logoBytes;
  String? _logoFileName;
  String? _logoError;
  String? _saveError;
  bool _isPickingLogo = false;
  bool _isSaving = false;
  bool _obscureApiKey = true;
  bool _apiKeyVerified = false;
  bool _testingApiKey = false;
  String? _apiKeyError;
  String _verifiedKey = '';
  String? _apiKeyFromSettings;
  AppSettings _settings = const AppSettings();
  bool _autoSync = true;
  final Set<String> _selectedColors = <String>{};

  bool get _bpmnOnboarding =>
      widget.loadSettings != null &&
      widget.saveSettings != null &&
      widget.testOpenRouterKey != null;

  List<_StepInfo> get _steps => _bpmnOnboarding ? _bpmnSteps : _legacySteps;

  bool get _isLastStep => _currentStep == _steps.length - 1;

  @override
  void initState() {
    super.initState();
    final Brand? initialBrand = widget.initialBrand;
    if (initialBrand != null) {
      _nameController.text = initialBrand.name;
      _descriptionController.text = initialBrand.description;
      final Logo? logo = initialBrand.logo;
      _logoBytes = logo?.src;
      _logoFileName = logo?.fileName;
      _socials = List<Social>.of(initialBrand.social);
      _selectedColors.addAll(initialBrand.colors);
      if (initialBrand.social.isNotEmpty) {
        _autoSync = initialBrand.social.any((Social social) => social.autoSync);
      }
    }
    if (_bpmnOnboarding) {
      _loadBpmnSettings();
    }
  }

  Future<void> _loadBpmnSettings() async {
    final LoadAppSettingsInputPort? port = widget.loadSettings;
    if (port == null) {
      return;
    }
    try {
      final AppSettings settings = await port.load();
      if (!mounted) {
        return;
      }
      setState(() {
        _settings = settings;
        _apiKeyFromSettings = settings.openRouterApiKey;
        if (_apiKeyController.text.trim().isEmpty) {
          _apiKeyController.text = settings.openRouterApiKey;
        }
        _apiKeyVerified =
            settings.openRouterKeyVerified &&
            settings.openRouterApiKey.trim().isNotEmpty;
        if (_apiKeyVerified) {
          _verifiedKey = settings.openRouterApiKey.trim();
        }
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _apiKeyError = 'Impossibile leggere le impostazioni salvate.';
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_isSaving || _testingApiKey) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();

    if (_bpmnOnboarding) {
      switch (_currentStep) {
        case 0:
          if (!(_nameFormKey.currentState?.validate() ?? false)) {
            return;
          }
          setState(() => _currentStep = 1);
          return;
        case 1:
          if (!(_descriptionFormKey.currentState?.validate() ?? false)) {
            return;
          }
          setState(() => _currentStep = 2);
          return;
        case 2:
          await _verifyApiKeyAndContinue();
          return;
        case 3:
          setState(() => _currentStep = 4);
          return;
        case 4:
          setState(() => _currentStep = 5);
          return;
        default:
          await _complete();
          return;
      }
    }

    if (_currentStep == 0) {
      if (!(_nameFormKey.currentState?.validate() ?? false)) {
        return;
      }
      setState(() => _currentStep = 1);
      return;
    }

    if (_currentStep == 1) {
      if (!(_descriptionFormKey.currentState?.validate() ?? false)) {
        return;
      }
      setState(() => _currentStep = 2);
      return;
    }

    if (_currentStep == 2) {
      setState(() => _currentStep = 3);
      return;
    }

    await _complete();
  }

  Future<void> _verifyApiKeyAndContinue() async {
    final TestOpenRouterKeyInputPort? tester = widget.testOpenRouterKey;
    if (tester == null) {
      setState(() => _currentStep = 3);
      return;
    }
    final String key = _apiKeyController.text.trim();
    if (key.isEmpty) {
      setState(() {
        _apiKeyError = 'Inserisci la tua chiave OpenRouter.';
      });
      return;
    }
    if (_apiKeyVerified && _verifiedKey == key) {
      setState(() {
        _apiKeyError = null;
        _currentStep = 3;
      });
      return;
    }
    setState(() {
      _testingApiKey = true;
      _apiKeyError = null;
    });
    bool valid = false;
    try {
      valid = await tester.test(key);
    } catch (_) {
      valid = false;
    }
    if (!mounted) {
      return;
    }
    if (valid) {
      setState(() {
        _apiKeyVerified = true;
        _verifiedKey = key;
        _testingApiKey = false;
        _apiKeyError = null;
        _currentStep = 3;
      });
    } else {
      setState(() {
        _apiKeyVerified = false;
        _verifiedKey = '';
        _testingApiKey = false;
        _apiKeyError =
            'Chiave non valida o servizio non raggiungibile. Controllala e riprova.';
      });
    }
  }

  void _back() {
    if (_isSaving || _testingApiKey) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    if (_currentStep == 0) {
      return;
    }
    setState(() {
      _currentStep -= 1;
      _logoError = null;
      _saveError = null;
      _apiKeyError = null;
    });
  }

  Future<void> _pickLogo() async {
    if (_isPickingLogo) {
      return;
    }

    setState(() {
      _isPickingLogo = true;
      _logoError = null;
    });

    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 90,
      );
      if (picked == null) {
        return;
      }

      final Uint8List bytes = await picked.readAsBytes();
      if (bytes.lengthInBytes > _maxLogoSizeInBytes) {
        if (mounted) {
          setState(() {
            _logoError = 'Il logo non può superare 5 MB.';
          });
        }
        return;
      }

      if (!mounted) {
        return;
      }
      setState(() {
        _logoBytes = bytes;
        _logoFileName = picked.name;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _logoError = 'Impossibile caricare l\'immagine. Riprova.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingLogo = false);
      }
    }
  }

  void _removeLogo() {
    setState(() {
      _logoBytes = null;
      _logoFileName = null;
      _logoError = null;
    });
  }

  Future<void> _addSocial() async {
    final Social? social = await showSocialFormDialog(
      context,
      accountPageSelection: widget.listAccountPages,
      metaOAuth: widget.metaOAuth,
      refreshSocialPosts: widget.refreshSocialPosts,
    );
    if (social == null || !mounted) {
      return;
    }
    setState(() {
      _socials = <Social>[
        ..._socials,
        _bpmnOnboarding ? social.withAutoSync(_autoSync) : social,
      ];
    });
  }

  Future<void> _editSocial(int index) async {
    if (index < 0 || index >= _socials.length) {
      return;
    }
    final Social? social = await showSocialFormDialog(
      context,
      accountPageSelection: widget.listAccountPages,
      metaOAuth: widget.metaOAuth,
      refreshSocialPosts: widget.refreshSocialPosts,
      initial: _socials[index],
    );
    if (social == null || !mounted) {
      return;
    }
    setState(() {
      final List<Social> updated = List<Social>.of(_socials);
      updated[index] = _bpmnOnboarding
          ? social.withAutoSync(_socials[index].autoSync)
          : social;
      _socials = updated;
    });
  }

  void _removeSocial(int index) {
    if (index < 0 || index >= _socials.length) {
      return;
    }
    setState(() {
      final List<Social> updated = List<Social>.of(_socials)..removeAt(index);
      _socials = updated;
    });
  }

  Future<void> _managePosts(int index) async {
    if (index < 0 || index >= _socials.length) {
      return;
    }
    final Social? updated = await Navigator.of(context).push<Social>(
      MaterialPageRoute<Social>(
        builder: (BuildContext context) =>
            SocialPostsPage(social: _socials[index]),
      ),
    );
    if (updated == null || !mounted) {
      return;
    }
    setState(() {
      final List<Social> socials = List<Social>.of(_socials);
      socials[index] = updated;
      _socials = socials;
    });
  }

  Future<void> _complete() async {
    if (_isSaving) {
      return;
    }

    final Uint8List? logoBytes = _logoBytes;
    final Brand brand;

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      if (_bpmnOnboarding) {
        final SaveAppSettingsInputPort? saveSettings = widget.saveSettings;
        final String key = _apiKeyController.text.trim();
        if (saveSettings != null && key.isNotEmpty) {
          final AppSettings nextSettings = _settings.copyWith(
            openRouterApiKey: key,
            openRouterKeyVerified: _apiKeyVerified || _verifiedKey == key,
          );
          await saveSettings.save(nextSettings);
          _settings = nextSettings;
        }
        final List<Social> socials = <Social>[
          for (final Social social in _socials)
            social.withAutoSync(_autoSync),
        ];
        final List<Social> resolved = <Social>[];
        for (final Social social in socials) {
          if (!social.autoSync) {
            resolved.add(social);
            continue;
          }
          try {
            resolved.add(await widget.refreshSocialPosts.refresh(social));
          } catch (_) {
            // Se l'auto-sync non è disponibile si prosegue in modalità manuale.
            resolved.add(social.withAutoSync(false));
          }
        }
        brand = Brand(
          _nameController.text.trim(),
          _descriptionController.text.trim(),
          logoBytes == null
              ? null
              : Logo(logoBytes, fileName: _logoFileName),
          resolved,
          List<String>.unmodifiable(_selectedColors.toList()),
        );
      } else {
        brand = Brand(
          _nameController.text.trim(),
          _descriptionController.text.trim(),
          logoBytes == null
              ? null
              : Logo(logoBytes, fileName: _logoFileName),
          List<Social>.of(_socials),
        );
      }
      await widget.saveBrand.saveBrand(brand, hash: widget.editHash);
      if (!mounted) {
        return;
      }
      if (widget.onCompleted != null) {
        widget.onCompleted!(brand);
      } else {
        Navigator.of(context).maybePop(brand);
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saveError = 'Impossibile salvare il brand. Riprova.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final _StepInfo info = _steps[_currentStep];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LiquidBackdrop(
        variant: LiquidBackdropVariant.wizard,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: <Widget>[
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _buildTopBar(theme),
                            const SizedBox(height: 24),
                            _buildIntro(theme, info),
                            const SizedBox(height: 24),
                            _buildProgress(theme),
                            const SizedBox(height: 24),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder:
                                  (
                                    Widget child,
                                    Animation<double> animation,
                                  ) {
                                    final Animation<Offset> offset =
                                        Tween<Offset>(
                                          begin: const Offset(0.06, 0),
                                          end: Offset.zero,
                                        ).animate(animation);
                                    return FadeTransition(
                                      opacity: animation,
                                      child: SlideTransition(
                                        position: offset,
                                        child: child,
                                      ),
                                    );
                                  },
                              child: KeyedSubtree(
                                key: ValueKey<int>(_currentStep),
                                child: _buildStep(theme, info),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      child: _buildActions(theme),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(ThemeData theme) {
    return Row(
      children: <Widget>[
        GlassIconButton(
          tooltip: 'Chiudi',
          onPressed: _isSaving
              ? null
              : () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).maybePop();
                  }
                },
          icon: const Icon(Icons.close_rounded, size: 20),
        ),
        const Spacer(),
        GlassPill(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          fillAlpha: 0.6,
          child: Text(
            'AdsZero',
            style: theme.textTheme.labelMedium?.copyWith(
              color: LiquidColors.ink,
              fontWeight: FontWeight.w700,
              fontSize: 13,
              letterSpacing: -0.1,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIntro(ThemeData theme, _StepInfo info) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                LiquidColors.cyan.withValues(alpha: 0.2),
                LiquidColors.indigo.withValues(alpha: 0.2),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.55),
              width: 1,
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x140E1220),
                blurRadius: 24,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Icon(
            info.icon,
            color: LiquidColors.secondary,
            size: 32,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          widget.editHash == null
              ? (_bpmnOnboarding ? 'Configura AdsSystem' : 'Configura il tuo brand')
              : 'Modifica brand',
          style: theme.textTheme.headlineLarge?.copyWith(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: LiquidColors.ink,
            letterSpacing: -0.56,
            height: 1.21,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          children: <Widget>[
            Text(
              'Passo ${_currentStep + 1} di ${_steps.length}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: LiquidColors.ink.withValues(alpha: 0.62),
                fontWeight: FontWeight.w500,
                fontSize: 15,
              ),
            ),
            Text(
              ' · ${info.title}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: LiquidColors.ink.withValues(alpha: 0.62),
                fontWeight: FontWeight.w500,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProgress(ThemeData theme) {
    return GlassPill(
      padding: const EdgeInsets.all(6),
      fillAlpha: 0.56,
      child: Row(
        children: List<Widget>.generate(_steps.length, (int index) {
          final bool isActive = index <= _currentStep;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: index == _steps.length - 1 ? 0 : 6,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 8,
                decoration: BoxDecoration(
                  color: isActive
                      ? null
                      : Colors.white.withValues(alpha: 0.55),
                  gradient: isActive ? LiquidColors.accentGradient : null,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: isActive
                      ? const <BoxShadow>[
                          BoxShadow(
                            color: Color(0x2E0EA5E9),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStep(ThemeData theme, _StepInfo info) {
    final Widget content;
    if (_bpmnOnboarding) {
      content = switch (_currentStep) {
        0 => _buildNameStep(theme, info),
        1 => _buildDescriptionStep(theme, info),
        2 => _buildApiKeyStep(theme),
        3 => _buildSocialStep(theme),
        4 => _buildDataStep(theme),
        _ => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildLogoStep(theme, info),
            const SizedBox(height: 20),
            _buildColorsSelector(theme),
          ],
        ),
      };
    } else {
      content = switch (_currentStep) {
        0 => _buildNameStep(theme, info),
        1 => _buildDescriptionStep(theme, info),
        2 => _buildSocialStep(theme),
        _ => _buildLogoStep(theme, info),
      };
    }
    final String? hint = _currentStep == 0
        ? (_bpmnOnboarding
              ? 'Azienda, brand, chiave OpenRouter, canali e raccolta dati in un unico flusso.'
              : 'Potrai aggiungere descrizione, social e logo nei passi successivi.')
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GlassCard(
          radius: 32,
          fillAlpha: 0.54,
          padding: const EdgeInsets.all(20),
          child: content,
        ),
        if (hint != null) ...<Widget>[
          const SizedBox(height: 16),
          _buildHintPill(theme, hint),
        ],
      ],
    );
  }

  Widget _buildColorsSelector(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildFieldLabel(theme, 'Colori del brand (facoltativi)'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            for (final String colorHex in _colorPalette)
              _ColorSwatch(
                hex: colorHex,
                selected: _selectedColors.contains(colorHex),
                onTap: () {
                  setState(() {
                    if (!_selectedColors.add(colorHex)) {
                      _selectedColors.remove(colorHex);
                    }
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Scegli uno o più colori identificativi. Puoi cambiarli in seguito.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: LiquidColors.ink.withValues(alpha: 0.6),
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildApiKeyStep(ThemeData theme) {
    final String key = _apiKeyController.text.trim();
    final bool verified = _apiKeyVerified && _verifiedKey == key;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildFieldLabel(theme, 'Chiave OpenRouter'),
        const SizedBox(height: 14),
        TextField(
          controller: _apiKeyController,
          obscureText: _obscureApiKey,
          enableSuggestions: false,
          autocorrect: false,
          autofocus: _apiKeyFromSettings == null || _apiKeyFromSettings!.isEmpty,
          onChanged: (String value) {
            if (_apiKeyVerified && value.trim() != _verifiedKey) {
              setState(() {
                _apiKeyVerified = false;
                _apiKeyError = null;
              });
            } else if (_apiKeyError != null) {
              setState(() => _apiKeyError = null);
            } else {
              setState(() {});
            }
          },
          decoration: InputDecoration(
            hintText: 'Inserisci la tua chiave OpenRouter',
            prefixIcon: const Icon(Icons.key_outlined, size: 20),
            suffixIcon: IconButton(
              tooltip: _obscureApiKey ? 'Mostra chiave' : 'Nascondi chiave',
              onPressed: () {
                setState(() => _obscureApiKey = !_obscureApiKey);
              },
              icon: Icon(
                _obscureApiKey
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Icon(
              verified
                  ? Icons.verified_rounded
                  : Icons.lock_outline_rounded,
              size: 16,
              color: verified ? LiquidColors.mint : LiquidColors.inkMuted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                verified
                    ? 'Chiave verificata · salvata in locale con AES-256'
                    : 'La chiave viene salvata solo dopo una verifica riuscita.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: verified
                      ? LiquidColors.mint
                      : LiquidColors.ink.withValues(alpha: 0.62),
                  fontSize: 12.5,
                  fontWeight: verified ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        if (_apiKeyError != null) ...<Widget>[
          const SizedBox(height: 12),
          GlassPill(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.error_outline,
                  size: 18,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _apiKeyError!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        Text(
          'La stessa chiave serve per DeepSeek e GPT Image tramite OpenRouter. '
          'Non viene mai scritta nei log, nei prompt o nel codice delle scene.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: LiquidColors.ink.withValues(alpha: 0.6),
            fontSize: 13,
            height: 1.38,
          ),
        ),
      ],
    );
  }

  Widget _buildDataStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildFieldLabel(theme, 'Come raccogliere i dati?'),
        const SizedBox(height: 12),
        _ModeOptionCard(
          title: 'Auto-sync (consigliato)',
          subtitle:
              'Importa automaticamente i post disponibili via API e aggiorna i dati nei passaggi successivi.',
          icon: Icons.sync_rounded,
          selected: _autoSync,
          onTap: () => setState(() => _autoSync = true),
        ),
        const SizedBox(height: 10),
        _ModeOptionCard(
          title: 'Solo manuale',
          subtitle:
              'Inserisci a mano post pubblicati, commenti e reazioni. Puoi sempre aggiungerli anche in seguito.',
          icon: Icons.edit_note_rounded,
          selected: !_autoSync,
          onTap: () => setState(() => _autoSync = false),
        ),
        const SizedBox(height: 12),
        Text(
          _socials.isEmpty
              ? 'Nessun canale collegato: potrai aggiungere i dati manualmente in seguito.'
              : 'La scelta verrà applicata ai ${_socials.length} canali collegati.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: LiquidColors.ink.withValues(alpha: 0.62),
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildHintPill(ThemeData theme, String text) {
    return GlassPill(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      fillAlpha: 0.6,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          const Icon(
            Icons.auto_awesome_rounded,
            size: 18,
            color: LiquidColors.secondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LiquidColors.ink.withValues(alpha: 0.68),
                fontSize: 13,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(ThemeData theme, String label) {
    return Text(
      label,
      style: theme.textTheme.labelLarge?.copyWith(
        color: LiquidColors.ink,
        fontWeight: FontWeight.w700,
        fontSize: 15,
      ),
    );
  }

  Widget _buildHelperRow(
    ThemeData theme,
    TextEditingController controller, {
    required int maxLength,
    required String helper,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (BuildContext context, TextEditingValue value, Widget? child) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  helper,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: LiquidColors.ink.withValues(alpha: 0.62),
                    fontSize: 13,
                    height: 1.38,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(
                  '${value.text.length}/$maxLength',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: LiquidColors.ink.withValues(alpha: 0.62),
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildNameStep(ThemeData theme, _StepInfo info) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildFieldLabel(theme, info.title),
        const SizedBox(height: 14),
        Form(
          key: _nameFormKey,
          child: TextFormField(
            controller: _nameController,
            autofocus: true,
            maxLength: 60,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'Es. Acme Studio',
              prefixIcon: Icon(Icons.badge_outlined, size: 20),
              counterText: '',
            ),
            validator: (String? value) {
              final String name = value?.trim() ?? '';
              if (name.isEmpty) {
                return 'Inserisci il nome del brand.';
              }
              if (name.length < 2) {
                return 'Il nome deve contenere almeno 2 caratteri.';
              }
              return null;
            },
            onFieldSubmitted: (_) => _next(),
          ),
        ),
        _buildHelperRow(
          theme,
          _nameController,
          maxLength: 60,
          helper: info.subtitle,
        ),
      ],
    );
  }

  Widget _buildDescriptionStep(ThemeData theme, _StepInfo info) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildFieldLabel(theme, info.title),
        const SizedBox(height: 14),
        Form(
          key: _descriptionFormKey,
          child: TextFormField(
            controller: _descriptionController,
            autofocus: true,
            minLines: 4,
            maxLines: 6,
            maxLength: _maxDescriptionLength,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Descrivi il tuo brand in poche parole...',
              counterText: '',
            ),
            validator: (String? value) {
              final String description = value?.trim() ?? '';
              if (description.isEmpty) {
                return 'Inserisci una descrizione del brand.';
              }
              if (description.length < 10) {
                return 'La descrizione deve contenere almeno 10 caratteri.';
              }
              return null;
            },
          ),
        ),
        _buildHelperRow(
          theme,
          _descriptionController,
          maxLength: _maxDescriptionLength,
          helper: info.subtitle,
        ),
      ],
    );
  }

  Widget _buildSocialStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildFieldLabel(theme, 'Social'),
        const SizedBox(height: 12),
        SocialListEditor(
          socials: _socials,
          onAdd: _addSocial,
          onEdit: _editSocial,
          onRemove: _removeSocial,
          onManagePosts: _managePosts,
          emptyMessage: 'Nessun social aggiunto.',
        ),
        const SizedBox(height: 12),
        Text(
          'I social sono facoltativi. Aggiungi piattaforma e credenziali del profilo.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: LiquidColors.ink.withValues(alpha: 0.62),
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildLogoStep(ThemeData theme, _StepInfo info) {
    final Uint8List? logoBytes = _logoBytes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildFieldLabel(theme, info.title),
        const SizedBox(height: 14),
        if (logoBytes == null)
          _LogoDropArea(
            onTap: _isPickingLogo ? null : _pickLogo,
            isPicking: _isPickingLogo,
          )
        else
          _LogoPreview(
            bytes: logoBytes,
            fileName: _logoFileName,
            onChange: _isPickingLogo ? null : _pickLogo,
            onRemove: _removeLogo,
          ),
        if (_logoError != null) ...<Widget>[
          const SizedBox(height: 12),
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
                  _logoError!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        Text(
          'Il logo è facoltativo. Formati consigliati: PNG o JPG, fino a 5 MB. Un\'immagine quadrata offre un risultato migliore.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: LiquidColors.ink.withValues(alpha: 0.6),
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildActions(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_saveError != null) ...<Widget>[
          GlassPill(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.error_outline,
                  size: 18,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _saveError!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: <Widget>[
            if (_currentStep > 0) ...<Widget>[
              Expanded(
                flex: 20,
                child: GlassButton(
                  onPressed: _isSaving ? null : _back,
                  label: 'Indietro',
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  fontSize: 15,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 27,
              child: GradientPillButton(
                onPressed: _isSaving || _testingApiKey ? null : _next,
                icon: _isSaving || _testingApiKey
                    ? null
                    : (_isLastStep
                          ? Icons.check_rounded
                          : (_bpmnOnboarding && _currentStep == 2
                                ? Icons.verified_user_outlined
                                : Icons.arrow_forward_rounded)),
                iconAfter: true,
                label: _isSaving
                    ? 'Salvataggio...'
                    : _testingApiKey
                    ? 'Verifica chiave...'
                    : (_isLastStep
                          ? 'Completa'
                          : (_bpmnOnboarding && _currentStep == 2
                                ? 'Verifica e continua'
                                : 'Avanti')),
                height: 52,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StepInfo {
  const _StepInfo({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.hex,
    required this.selected,
    required this.onTap,
  });

  final String hex;
  final bool selected;
  final VoidCallback onTap;

  Color get _color {
    final String value = hex.replaceAll('#', '');
    return Color(int.parse('FF$value', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: 'Colore $hex',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _color,
            border: Border.all(
              color: selected
                  ? LiquidColors.ink
                  : Colors.white.withValues(alpha: 0.85),
              width: selected ? 3 : 2,
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x1F0E1220),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: selected
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
              : null,
        ),
      ),
    );
  }
}

class _ModeOptionCard extends StatelessWidget {
  const _ModeOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return GlassCard(
      radius: 24,
      fillAlpha: selected ? 0.7 : 0.46,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: selected ? LiquidColors.accentGradient : null,
              color: selected
                  ? null
                  : Colors.white.withValues(alpha: 0.55),
            ),
            child: Icon(
              icon,
              size: 20,
              color: selected ? Colors.white : LiquidColors.ink,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: LiquidColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: LiquidColors.ink.withValues(alpha: 0.62),
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            selected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            color: selected ? LiquidColors.secondary : LiquidColors.inkMuted,
            size: 22,
          ),
        ],
      ),
    );
  }
}

class _LogoDropArea extends StatelessWidget {
  const _LogoDropArea({required this.onTap, required this.isPicking});

  final VoidCallback? onTap;
  final bool isPicking;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return GlassCard(
      radius: 28,
      blur: 18,
      fillAlpha: 0.48,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.78),
          ),
        ),
        child: Column(
          children: <Widget>[
            Container(
              width: 60,
              height: 60,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    LiquidColors.cyan.withValues(alpha: 0.24),
                    LiquidColors.indigo.withValues(alpha: 0.24),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              child: isPicking
                  ? const Padding(
                      padding: EdgeInsets.all(17),
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    )
                  : const Icon(
                      Icons.cloud_upload_outlined,
                      color: LiquidColors.secondary,
                      size: 28,
                    ),
            ),
            const SizedBox(height: 14),
            Text(
              isPicking ? 'Caricamento...' : 'Seleziona logo',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: LiquidColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Clicca per scegliere un\'immagine dal dispositivo',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LiquidColors.ink.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoPreview extends StatelessWidget {
  const _LogoPreview({
    required this.bytes,
    required this.fileName,
    required this.onChange,
    required this.onRemove,
  });

  final Uint8List bytes;
  final String? fileName;
  final VoidCallback? onChange;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return GlassCard(
      radius: 28,
      blur: 18,
      fillAlpha: 0.5,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 160, maxWidth: 240),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                cacheHeight: (160 * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                gaplessPlayback: true,
                errorBuilder:
                    (
                      BuildContext context,
                      Object error,
                      StackTrace? stackTrace,
                    ) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 48,
                          color: theme.colorScheme.error,
                        ),
                      );
                    },
              ),
            ),
          ),
          if (fileName != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              fileName!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LiquidColors.ink.withValues(alpha: 0.6),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              GlassButton(
                onPressed: onChange,
                icon: Icons.swap_horiz_rounded,
                label: 'Cambia',
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                fontSize: 13,
              ),
              GlassButton(
                onPressed: onRemove,
                icon: Icons.delete_outline,
                label: 'Rimuovi',
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                fontSize: 13,
                foregroundColor: theme.colorScheme.error,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
