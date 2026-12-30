import 'package:material_ui/material_ui.dart';

import '../../core/AnalisiCrescita/ReputationRisk/CyberRisk.dart';
import '../../core/AnalisiCrescita/ReputationRisk/CyberRiskSummary.dart';
import '../../core/Fondazione/BrandProfile/Brand.dart';
import '../../core/Fondazione/BrandProfile/Logo.dart';
import '../../core/Fondazione/BrandProfile/StoredBrand.dart';
import '../../core/Fondazione/SocialAccount/Social.dart';
import '../../core/Fondazione/SocialCollection/Post.dart';
import '../../core/ProduzioneInvio/Creation/CreativeChatAgent.dart';
import '../../core/ProduzioneInvio/Creation/CreativeContentGenerator.dart';
import '../../core/ProduzioneInvio/Creation/PromptIdeasGenerator.dart';
import '../../ports/inbound/AcceptReputationRisksInputPort.dart';
import '../../ports/inbound/AnalyzeReputationRisksInputPort.dart';
import '../../ports/inbound/CreationDraftsInputPort.dart';
import '../../ports/inbound/DeleteBrandInputPort.dart';
import '../../ports/inbound/DestroyAllDataInputPort.dart';
import '../../ports/inbound/FixReputationRisksInputPort.dart';
import '../../ports/inbound/GenerateCreativeImageInputPort.dart';
import '../../ports/inbound/ListAccountPagesInputPort.dart';
import '../../ports/inbound/ListBrandsInputPort.dart';
import '../../ports/inbound/LoadAppSettingsInputPort.dart';
import '../../ports/inbound/MetaOAuthInputPort.dart';
import '../../ports/inbound/PublishSocialPostInputPort.dart';
import '../../ports/inbound/RefreshSocialPostsInputPort.dart';
import '../../ports/inbound/SaveAppSettingsInputPort.dart';
import '../../ports/inbound/SaveBrandInputPort.dart';
import '../../ports/inbound/TestOpenRouterKeyInputPort.dart';
import 'BrandDetailsPage.dart';
import 'LiquidGlass.dart';
import 'SettingsPage.dart';
import 'WizardPage.dart';

/// Home con la lista dei brand salvati e le operazioni CRUD.
///
/// Permette di visualizzare i dettagli, creare, modificare ed eliminare un
/// brand tramite le porte in ingresso e di distruggere tutti i dati dell'app.
class Home extends StatefulWidget {
  const Home({
    super.key,
    required this.listBrands,
    required this.saveBrand,
    required this.deleteBrand,
    required this.destroyAllData,
    required this.listAccountPages,
    required this.metaOAuth,
    required this.refreshSocialPosts,
    required this.loadSettings,
    required this.saveSettings,
    this.onIndexChanged,
    this.initialBrands,
    this.testOpenRouterKey,
    this.analyzeReputationRisks,
    this.acceptReputationRisks,
    this.fixReputationRisks,
    this.publishPost,
    this.creativeChatAgent,
    this.creativeContentGenerator,
    this.promptIdeasGenerator,
    this.generateCreativeImage,
    this.creationDrafts,
  });

  final ListBrandsInputPort listBrands;
  final SaveBrandInputPort saveBrand;
  final DeleteBrandInputPort deleteBrand;
  final DestroyAllDataInputPort destroyAllData;
  final ListAccountPagesInputPort listAccountPages;
  final MetaOAuthInputPort metaOAuth;
  final RefreshSocialPostsInputPort refreshSocialPosts;
  final LoadAppSettingsInputPort loadSettings;
  final SaveAppSettingsInputPort saveSettings;
  final TestOpenRouterKeyInputPort? testOpenRouterKey;
  final AnalyzeReputationRisksInputPort? analyzeReputationRisks;
  final AcceptReputationRisksInputPort? acceptReputationRisks;
  final FixReputationRisksInputPort? fixReputationRisks;
  final PublishSocialPostInputPort? publishPost;
  final CreativeChatAgent? creativeChatAgent;
  final CreativeContentGenerator? creativeContentGenerator;
  final PromptIdeasGenerator? promptIdeasGenerator;
  final GenerateCreativeImageInputPort? generateCreativeImage;
  final CreationDraftsInputPort? creationDrafts;

  /// Invocata dopo una modifica all'indice dei brand.
  final VoidCallback? onIndexChanged;

  /// Brand gia' caricati dal chiamante, se disponibili.
  ///
  /// Evita una seconda lettura dell'archivio all'apertura dell'app.
  final List<StoredBrand>? initialBrands;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List<StoredBrand> _brands = <StoredBrand>[];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final List<StoredBrand>? initial = widget.initialBrands;
    if (initial != null) {
      _brands = initial;
      _loading = false;
    } else {
      _loadBrands();
    }
  }

  Future<void> _loadBrands() async {
    try {
      final List<StoredBrand> brands = await widget.listBrands.listBrands();
      if (!mounted) {
        return;
      }
      setState(() {
        _brands = brands;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'Impossibile caricare i brand.';
      });
    }
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await _loadBrands();
  }

  Future<void> _createBrand() async {
    final Brand? created = await Navigator.of(context).push<Brand>(
      MaterialPageRoute<Brand>(
        builder: (BuildContext context) => Wizard(
          saveBrand: widget.saveBrand,
          listAccountPages: widget.listAccountPages,
          metaOAuth: widget.metaOAuth,
          refreshSocialPosts: widget.refreshSocialPosts,
          loadSettings: widget.loadSettings,
          saveSettings: widget.saveSettings,
          testOpenRouterKey: widget.testOpenRouterKey,
        ),
      ),
    );
    if (created == null || !mounted) {
      return;
    }
    widget.onIndexChanged?.call();
    await _loadBrands();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Brand "${created.name}" creato con successo.')),
      );
  }

  Future<void> _editBrand(StoredBrand entry) async {
    final Brand? updated = await Navigator.of(context).push<Brand>(
      MaterialPageRoute<Brand>(
        builder: (BuildContext context) => Wizard(
          saveBrand: widget.saveBrand,
          listAccountPages: widget.listAccountPages,
          metaOAuth: widget.metaOAuth,
          refreshSocialPosts: widget.refreshSocialPosts,
          initialBrand: entry.brand,
          editHash: entry.hash,
          loadSettings: widget.loadSettings,
          saveSettings: widget.saveSettings,
          testOpenRouterKey: widget.testOpenRouterKey,
        ),
      ),
    );
    if (updated == null || !mounted) {
      return;
    }
    widget.onIndexChanged?.call();
    await _loadBrands();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Brand "${updated.name}" aggiornato con successo.'),
        ),
      );
  }

  Future<void> _deleteBrand(StoredBrand entry) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Eliminare il brand?'),
          content: Text(
            'Il brand "${entry.brand.name}" verrà eliminato definitivamente.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Annulla'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Elimina'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _busy = true);
    try {
      await widget.deleteBrand.deleteBrand(entry.hash);
      if (!mounted) {
        return;
      }
      await _loadBrands();
      widget.onIndexChanged?.call();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Brand "${entry.brand.name}" eliminato.')),
        );
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Impossibile eliminare il brand.')),
        );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _confirmSelfDestruct() async {
    if (_busy) {
      return;
    }
    final ThemeData theme = Theme.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final ThemeData dialogTheme = Theme.of(dialogContext);
        return AlertDialog(
          icon: Icon(
            Icons.warning_amber_rounded,
            color: dialogTheme.colorScheme.error,
          ),
          title: const Text('Distruggere tutti i dati?'),
          content: const Text(
            'Brand, credenziali dei social, post e immagini salvate verranno '
            'eliminati definitivamente. L\'operazione non può essere '
            'annullata.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Annulla'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: dialogTheme.colorScheme.error,
                foregroundColor: dialogTheme.colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Distruggi'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _busy = true);
    try {
      await widget.destroyAllData.destroyAll();
      if (!mounted) {
        return;
      }
      setState(() {
        _brands = <StoredBrand>[];
        _busy = false;
      });
      widget.onIndexChanged?.call();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Tutti i dati sono stati eliminati.')),
        );
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Impossibile completare la distruzione.'),
            backgroundColor: theme.colorScheme.error,
          ),
        );
    }
  }

  Future<void> _showBrandActions(StoredBrand entry) async {
    if (_busy) {
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x330E1220),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: GlassCard(
              radius: 32,
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    entry.brand.name,
                    textAlign: TextAlign.center,
                    style: Theme.of(sheetContext).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  GlassButton(
                    label: 'Modifica brand',
                    icon: Icons.edit_outlined,
                    height: 46,
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _editBrand(entry);
                    },
                  ),
                  const SizedBox(height: 8),
                  GlassButton(
                    label: 'Elimina brand',
                    icon: Icons.delete_outline,
                    height: 46,
                    foregroundColor: const Color(0xFFBA1A1A),
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _deleteBrand(entry);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openSettings() async {
    if (_busy) {
      return;
    }
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) => SettingsPage(
          loadSettings: widget.loadSettings,
          saveSettings: widget.saveSettings,
        ),
      ),
    );
    if (saved != true || !mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Impostazioni salvate.')));
  }

  Future<void> _openBrandDetails(StoredBrand entry) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => BrandDetails(
          entry: entry,
          saveBrand: widget.saveBrand,
          listAccountPages: widget.listAccountPages,
          metaOAuth: widget.metaOAuth,
          refreshSocialPosts: widget.refreshSocialPosts,
          onChanged: () {
            widget.onIndexChanged?.call();
            _loadBrands();
          },
          analyzeReputationRisks: widget.analyzeReputationRisks,
          acceptReputationRisks: widget.acceptReputationRisks,
          fixReputationRisks: widget.fixReputationRisks,
          publishPost: widget.publishPost,
          creativeChatAgent: widget.creativeChatAgent,
          creativeContentGenerator: widget.creativeContentGenerator,
          promptIdeasGenerator: widget.promptIdeasGenerator,
          generateCreativeImage: widget.generateCreativeImage,
          creationDrafts: widget.creationDrafts,
          loadSettings: widget.loadSettings,
          saveSettings: widget.saveSettings,
          testOpenRouterKey: widget.testOpenRouterKey,
        ),
      ),
    );
  }

  int get _riskyPostCount {
    int count = 0;
    for (final StoredBrand entry in _brands) {
      for (final Social social in entry.brand.social) {
        count += CyberRiskSummary.riskyPostCount(social.posts);
      }
    }
    return count;
  }

  CyberRiskSeverity get _overallSeverity {
    CyberRiskSeverity overall = CyberRiskSeverity.none;
    for (final StoredBrand entry in _brands) {
      for (final Social social in entry.brand.social) {
        for (final Post post in social.posts) {
          final CyberRiskAnalysis? analysis = post.cyberRiskAnalysis;
          if (analysis == null) {
            continue;
          }
          final CyberRiskSeverity severity = analysis.activeSeverity;
          if (severity.rank > overall.rank) {
            overall = severity;
          }
        }
      }
    }
    return overall;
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
                child: Stack(
                  children: <Widget>[
                    Column(
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                          child: _buildHeader(theme),
                        ),
                        const SizedBox(height: 24),
                        Expanded(child: _buildBody(theme)),
                      ],
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 14,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 430),
                          child: _buildDock(),
                        ),
                      ),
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

  Widget _buildDock() {
    return LiquidDock(
      entries: <LiquidDockEntry>[
        const LiquidDockEntry(
          label: 'Brand',
          icon: Icons.verified_rounded,
          active: true,
        ),
        LiquidDockEntry(
          label: 'Rischi',
          icon: Icons.warning_amber_rounded,
          onTap: () {},
        ),
        LiquidDockEntry(
          label: 'Post',
          icon: Icons.article_outlined,
          onTap: () {},
        ),
        LiquidDockEntry(
          label: 'Altro',
          icon: Icons.more_horiz_rounded,
          onTap: _confirmSelfDestruct,
          tooltip: 'Distruggi tutti i dati',
        ),
      ],
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return LiquidHeader(
      leading: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.68),
          border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x140E1220),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          'A°',
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            color: LiquidColors.ink,
          ),
        ),
      ),
      title: 'I tuoi brand',
      titleStyle: theme.textTheme.headlineMedium?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: LiquidColors.ink,
        letterSpacing: -0.35,
      ),
      actions: <Widget>[
        GlassIconButton(
          tooltip: 'Impostazioni',
          size: 40,
          onPressed: _loading || _busy ? null : _openSettings,
          icon: const Icon(Icons.settings_outlined, size: 20),
        ),
        const SizedBox(width: 8),
        DropletButton(
          label: '＋ Nuovo brand',
          onPressed: _loading || _busy ? null : _createBrand,
        ),
      ],
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final String? error = _error;
    if (error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
          child: GlassCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.error_outline,
                  size: 48,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(error, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                GradientPillButton(
                  onPressed: _busy ? null : _reload,
                  label: 'Riprova',
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (_brands.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
          child: GlassCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.storefront_outlined,
                  size: 48,
                  color: LiquidColors.inkMuted,
                ),
                const SizedBox(height: 16),
                const Text('Nessun brand salvato.'),
                const SizedBox(height: 16),
                GradientPillButton(
                  onPressed: _busy ? null : _createBrand,
                  icon: Icons.add_rounded,
                  label: 'Crea brand',
                ),
              ],
            ),
          ),
        ),
      );
    }
    final int riskyCount = _riskyPostCount;
    final CyberRiskSeverity overall = _overallSeverity;
    final Color orbColor = _severityColor(overall);
    final String orbLabel = overall == CyberRiskSeverity.none
        ? 'Ok'
        : overall.label;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
      children: <Widget>[
        GlassCard(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${_brands.length} brand',
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: LiquidColors.ink,
                        height: 1.19,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      riskyCount == 0
                          ? 'Nessun rischio da controllare'
                          : '$riskyCount '
                                '${riskyCount == 1 ? 'rischio' : 'rischi'} '
                                'da controllare',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: LiquidColors.ink.withValues(alpha: 0.6),
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              LiquidScoreOrb(
                icon: overall == CyberRiskSeverity.none
                    ? Icons.verified_user_outlined
                    : Icons.shield_outlined,
                label: orbLabel,
                color: orbColor,
                size: 80,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (int index = 0; index < _brands.length; index++) ...<Widget>[
          if (index > 0) const SizedBox(height: 16),
          _buildBrandCard(theme, _brands[index], index),
        ],
      ],
    );
  }

  Widget _buildBrandCard(ThemeData theme, StoredBrand entry, int index) {
    final Brand brand = entry.brand;
    final _BrandRiskInfo risk = _brandRisk(brand);
    final bool hasRisks = risk.riskCount > 0;
    final bool severe =
        risk.severity == CyberRiskSeverity.high ||
        risk.severity == CyberRiskSeverity.critical;
    final Color statusColor = !hasRisks
        ? LiquidColors.primary
        : severe
        ? const Color(0xFF93000A)
        : const Color(0xFF6C001D);
    final String statusLabel = !hasRisks
        ? 'Tutto ok'
        : severe
        ? '${risk.riskCount} ${risk.riskCount == 1 ? 'rischio alto' : 'rischi alti'}'
        : '${risk.riskCount} ${risk.riskCount == 1 ? 'rischio attivo' : 'rischi attivi'}';

    return GlassCard(
      padding: const EdgeInsets.all(20),
      onTap: () => _openBrandDetails(entry),
      onLongPress: _busy ? null : () => _showBrandActions(entry),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _BrandLogo(logo: brand.logo, name: brand.name, index: index),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  brand.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: LiquidColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  brand.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: LiquidColors.ink.withValues(alpha: 0.6),
                    fontSize: 13,
                    height: 1.38,
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: StatusPill(
                    label: statusLabel,
                    color: statusColor,
                    dot: hasRisks && !severe,
                    compact: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  _BrandRiskInfo _brandRisk(Brand brand) {
    int riskyCount = 0;
    CyberRiskSeverity severity = CyberRiskSeverity.none;
    for (final Social social in brand.social) {
      riskyCount += CyberRiskSummary.riskyPostCount(social.posts);
      for (final Post post in social.posts) {
        final CyberRiskAnalysis? analysis = post.cyberRiskAnalysis;
        if (analysis == null) {
          continue;
        }
        final CyberRiskSeverity current = analysis.activeSeverity;
        if (current.rank > severity.rank) {
          severity = current;
        }
      }
    }
    return _BrandRiskInfo(riskyCount, severity);
  }

  static Color _severityColor(CyberRiskSeverity severity) {
    switch (severity) {
      case CyberRiskSeverity.none:
        return LiquidColors.mint;
      case CyberRiskSeverity.low:
      case CyberRiskSeverity.medium:
        return LiquidColors.amber;
      case CyberRiskSeverity.high:
      case CyberRiskSeverity.critical:
        return LiquidColors.coral;
    }
  }
}

class _BrandRiskInfo {
  const _BrandRiskInfo(this.riskCount, this.severity);

  final int riskCount;
  final CyberRiskSeverity severity;
}

class _BrandLogo extends StatelessWidget {
  const _BrandLogo({
    required this.logo,
    required this.name,
    required this.index,
  });

  final Logo? logo;
  final String name;
  final int index;

  static const List<List<Color>> _gradients = <List<Color>>[
    <Color>[Color(0xFFFF7E5F), Color(0xFFFEB47B)],
    <Color>[Color(0xFF10B981), Color(0xFF34D399)],
    <Color>[Color(0xFF2563EB), Color(0xFF4F46E5)],
    <Color>[Color(0xFF0EA5E9), Color(0xFF4F46E5)],
    <Color>[Color(0xFFDB2777), Color(0xFFF472B6)],
  ];

  IconData? _iconForName() {
    final String lower = name.toLowerCase();
    if (lower.contains('natura') ||
        lower.contains('bio') ||
        lower.contains('cosmetic')) {
      return Icons.eco_rounded;
    }
    if (lower.contains('legale') || lower.contains('legal')) {
      return Icons.balance_rounded;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Logo? logo = this.logo;
    final List<Color> gradient = _gradients[index % _gradients.length];
    final String initial = name.trim().isEmpty
        ? '?'
        : String.fromCharCode(name.trim().runes.first).toUpperCase();
    final IconData? icon = _iconForName();

    return Container(
      width: 56,
      height: 56,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: logo == null || logo.src.isEmpty
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradient,
              )
            : null,
        color: logo == null || logo.src.isEmpty ? null : Colors.white,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.55),
          width: 1,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: gradient.first.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: logo == null || logo.src.isEmpty
          ? Center(
              child: icon == null
                  ? Text(
                      initial,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                      ),
                    )
                  : Icon(icon, color: Colors.white, size: 28),
            )
          : Center(
              child: Image.memory(
                logo.src,
                fit: BoxFit.cover,
                width: 56,
                height: 56,
                cacheWidth: (56 * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                gaplessPlayback: true,
                errorBuilder:
                    (
                      BuildContext context,
                      Object error,
                      StackTrace? stackTrace,
                    ) {
                      return const Icon(
                        Icons.broken_image_outlined,
                        color: LiquidColors.coral,
                      );
                    },
              ),
            ),
    );
  }
}
