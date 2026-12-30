import 'package:flutter/services.dart';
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
import '../../ports/inbound/FixReputationRisksInputPort.dart';
import '../../ports/inbound/GenerateCreativeImageInputPort.dart';
import '../../ports/inbound/ListAccountPagesInputPort.dart';
import '../../ports/inbound/LoadAppSettingsInputPort.dart';
import '../../ports/inbound/MetaOAuthInputPort.dart';
import '../../ports/inbound/PublishSocialPostInputPort.dart';
import '../../ports/inbound/RefreshSocialPostsInputPort.dart';
import '../../ports/inbound/SaveAppSettingsInputPort.dart';
import '../../ports/inbound/SaveBrandInputPort.dart';
import '../../ports/inbound/TestOpenRouterKeyInputPort.dart';
import 'CreationPage.dart';
import 'CyberRiskPage.dart';
import 'DiscoveryPage.dart';
import 'LiquidGlass.dart';
import 'ReputationRiskPage.dart';
import 'SocialFormDialog.dart';
import 'SocialListEditor.dart';
import 'SocialPostsPage.dart';
import 'SocialPresentation.dart';
import 'WizardPage.dart';

/// Pagina di dettaglio di un brand con CRUD dei social.
class BrandDetails extends StatefulWidget {
  const BrandDetails({
    super.key,
    required this.entry,
    required this.saveBrand,
    required this.listAccountPages,
    required this.metaOAuth,
    required this.refreshSocialPosts,
    this.onChanged,
    this.analyzeReputationRisks,
    this.acceptReputationRisks,
    this.fixReputationRisks,
    this.publishPost,
    this.creativeChatAgent,
    this.creativeContentGenerator,
    this.promptIdeasGenerator,
    this.generateCreativeImage,
    this.creationDrafts,
    this.loadSettings,
    this.saveSettings,
    this.testOpenRouterKey,
  });

  final StoredBrand entry;
  final SaveBrandInputPort saveBrand;
  final ListAccountPagesInputPort listAccountPages;
  final MetaOAuthInputPort metaOAuth;
  final RefreshSocialPostsInputPort refreshSocialPosts;

  /// Invocata dopo una modifica al brand o ai suoi social.
  final VoidCallback? onChanged;

  final AnalyzeReputationRisksInputPort? analyzeReputationRisks;
  final AcceptReputationRisksInputPort? acceptReputationRisks;
  final FixReputationRisksInputPort? fixReputationRisks;
  final PublishSocialPostInputPort? publishPost;
  final CreativeChatAgent? creativeChatAgent;
  final CreativeContentGenerator? creativeContentGenerator;
  final PromptIdeasGenerator? promptIdeasGenerator;
  final GenerateCreativeImageInputPort? generateCreativeImage;
  final CreationDraftsInputPort? creationDrafts;
  final LoadAppSettingsInputPort? loadSettings;
  final SaveAppSettingsInputPort? saveSettings;
  final TestOpenRouterKeyInputPort? testOpenRouterKey;

  @override
  State<BrandDetails> createState() => _BrandDetailsState();
}

class _BrandDetailsState extends State<BrandDetails> {
  late Brand _brand;
  bool _busy = false;
  bool _copied = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _brand = widget.entry.brand;
  }

  Future<void> _editBrand() async {
    if (_busy) {
      return;
    }
    final Brand? updated = await Navigator.of(context).push<Brand>(
      MaterialPageRoute<Brand>(
        builder: (BuildContext context) => Wizard(
          saveBrand: widget.saveBrand,
          listAccountPages: widget.listAccountPages,
          metaOAuth: widget.metaOAuth,
          refreshSocialPosts: widget.refreshSocialPosts,
          initialBrand: _brand,
          editHash: widget.entry.hash,
          loadSettings: widget.loadSettings,
          saveSettings: widget.saveSettings,
          testOpenRouterKey: widget.testOpenRouterKey,
        ),
      ),
    );
    if (updated == null || !mounted) {
      return;
    }
    setState(() {
      _brand = updated;
      _error = null;
    });
    widget.onChanged?.call();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Brand "${updated.name}" aggiornato con successo.'),
        ),
      );
  }

  Future<void> _addSocial() async {
    final Social? created = await showSocialFormDialog(
      context,
      accountPageSelection: widget.listAccountPages,
      metaOAuth: widget.metaOAuth,
      refreshSocialPosts: widget.refreshSocialPosts,
    );
    if (created == null || !mounted) {
      return;
    }
    await _persistSocials(<Social>[..._brand.social, created]);
  }

  Future<void> _editSocial(int index) async {
    if (index < 0 || index >= _brand.social.length) {
      return;
    }
    final Social? edited = await showSocialFormDialog(
      context,
      accountPageSelection: widget.listAccountPages,
      metaOAuth: widget.metaOAuth,
      refreshSocialPosts: widget.refreshSocialPosts,
      initial: _brand.social[index],
    );
    if (edited == null || !mounted) {
      return;
    }
    final List<Social> socials = List<Social>.of(_brand.social);
    socials[index] = edited;
    await _persistSocials(socials);
  }

  Future<void> _removeSocial(int index) async {
    if (index < 0 || index >= _brand.social.length) {
      return;
    }
    final Social social = _brand.social[index];
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Eliminare il social?'),
          content: Text(
            'Il social "${socialPlatformLabel(social)}" verrà rimosso dal brand.',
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
    final List<Social> socials = List<Social>.of(_brand.social)
      ..removeAt(index);
    await _persistSocials(socials);
  }

  Future<void> _managePosts(int index) async {
    if (_busy || index < 0 || index >= _brand.social.length) {
      return;
    }
    final Social? updated = await Navigator.of(context).push<Social>(
      MaterialPageRoute<Social>(
        builder: (BuildContext context) =>
            SocialPostsPage(social: _brand.social[index]),
      ),
    );
    if (updated == null || !mounted) {
      return;
    }
    final List<Social> socials = List<Social>.of(_brand.social);
    socials[index] = updated;
    await _persistSocials(socials);
  }

  Future<void> _openRiskOverview() async {
    if (_busy || _brand.social.isEmpty) {
      return;
    }
    int index = _brand.social.indexWhere(
      (Social social) => CyberRiskSummary.riskyPostCount(social.posts) > 0,
    );
    if (index < 0) {
      index = 0;
    }
    final Social social = _brand.social[index];
    final List<Post>? updated = await Navigator.of(context).push<List<Post>>(
      MaterialPageRoute<List<Post>>(
        builder: (BuildContext context) => CyberRiskPage(
          platformLabel: social.platform?.label ?? social.name,
          accountLabel: socialAccountIdentifier(social),
          posts: List<Post>.of(social.posts),
        ),
      ),
    );
    if (updated == null || !mounted) {
      return;
    }
    final List<Social> socials = List<Social>.of(_brand.social);
    socials[index] = Social(social.name, social.credentials, updated);
    await _persistSocials(socials);
  }

  Future<void> _persistSocials(List<Social> socials) async {
    if (_busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final Brand updated = Brand(
      _brand.name,
      _brand.description,
      _brand.logo,
      List<Social>.unmodifiable(socials),
    );
    try {
      await widget.saveBrand.saveBrand(updated, hash: widget.entry.hash);
      if (!mounted) {
        return;
      }
      setState(() => _brand = updated);
      widget.onChanged?.call();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Impossibile salvare le modifiche ai social.';
      });
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _openReputationRisk() async {
    final AnalyzeReputationRisksInputPort? analyze = widget.analyzeReputationRisks;
    final AcceptReputationRisksInputPort? accept = widget.acceptReputationRisks;
    final FixReputationRisksInputPort? fix = widget.fixReputationRisks;
    if (_busy || analyze == null || accept == null || fix == null) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => ReputationRiskPage(
          brand: _brand,
          brandHash: widget.entry.hash,
          saveBrand: widget.saveBrand,
          analyzeRisks: analyze,
          acceptRisks: accept,
          fixRisks: fix,
          publishPost: widget.publishPost,
          onBrandChanged: (Brand brand) {
            if (!mounted) {
              return;
            }
            setState(() => _brand = brand);
            widget.onChanged?.call();
          },
        ),
      ),
    );
  }

  Future<void> _openCreation() async {
    final CreativeChatAgent? chat = widget.creativeChatAgent;
    final CreativeContentGenerator? generator = widget.creativeContentGenerator;
    final PromptIdeasGenerator? ideas = widget.promptIdeasGenerator;
    final GenerateCreativeImageInputPort? image = widget.generateCreativeImage;
    final CreationDraftsInputPort? drafts = widget.creationDrafts;
    final PublishSocialPostInputPort? publish = widget.publishPost;
    if (_busy ||
        chat == null ||
        generator == null ||
        ideas == null ||
        image == null ||
        drafts == null ||
        publish == null) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => CreationPage(
          brand: _brand,
          chatAgent: chat,
          contentGenerator: generator,
          ideasGenerator: ideas,
          generateImage: image,
          publishPost: publish,
          drafts: drafts,
          onBrandChanged: (Brand brand) {
            if (!mounted) {
              return;
            }
            setState(() => _brand = brand);
            widget.onChanged?.call();
          },
        ),
      ),
    );
  }

  Future<void> _openDiscovery() async {
    if (_busy) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => DiscoveryPage(brand: _brand),
      ),
    );
  }

  Future<void> _copyHash() async {
    await Clipboard.setData(ClipboardData(text: widget.entry.hash));
    if (!mounted) {
      return;
    }
    setState(() => _copied = true);
    Future<void>.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  CyberRiskSeverity _brandOverallSeverity(Brand brand) {
    CyberRiskSeverity overall = CyberRiskSeverity.none;
    for (final Social social in brand.social) {
      for (final Post post in social.posts) {
        final CyberRiskAnalysis? analysis = post.cyberRiskAnalysis;
        if (analysis == null) {
          continue;
        }
        final CyberRiskSeverity current = analysis.activeSeverity;
        if (current.rank > overall.rank) {
          overall = current;
        }
      }
    }
    return overall;
  }

  int _brandRiskyPostCount(Brand brand) {
    int count = 0;
    for (final Social social in brand.social) {
      count += CyberRiskSummary.riskyPostCount(social.posts);
    }
    return count;
  }

  int _brandPostCount(Brand brand) {
    int count = 0;
    for (final Social social in brand.social) {
      count += social.posts.length;
    }
    return count;
  }

  Color _severityColor(CyberRiskSeverity severity) {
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

  String _formatHash(String hash) {
    final String raw = hash.trim();
    if (raw.isEmpty) {
      return raw;
    }
    String hex = raw.startsWith('0x') || raw.startsWith('0X')
        ? raw.substring(2)
        : raw;
    if (hex.length > 16) {
      hex = hex.substring(0, 16);
    }
    final List<String> parts = <String>[];
    for (int index = 0; index < hex.length; index += 4) {
      final int end = index + 4 > hex.length ? hex.length : index + 4;
      parts.add(hex.substring(index, end));
    }
    return '0x${parts.join('·')}';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Brand brand = _brand;
    final CyberRiskSeverity overall = _brandOverallSeverity(brand);
    final int riskyPosts = _brandRiskyPostCount(brand);
    final Color overallColor = _severityColor(overall);
    final bool severe =
        overall == CyberRiskSeverity.high ||
        overall == CyberRiskSeverity.critical;
    final Color severityLabelColor = severe
        ? const Color(0xFFBC0B3B)
        : LiquidColors.primary;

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
                          child: LiquidHeader(
                            leading: const GlassBackButton(),
                            title: brand.name,
                            centerTitle: true,
                            actions: <Widget>[
                              GradientPillButton(
                                label: 'Modifica',
                                icon: Icons.edit_outlined,
                                height: 36,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                fontSize: 13,
                                onPressed: _busy ? null : _editBrand,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                GlassCard(
                                  radius: 32,
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    children: <Widget>[
                                      _BrandHeroLogo(
                                        logo: brand.logo,
                                        name: brand.name,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        brand.name,
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.headlineLarge
                                            ?.copyWith(
                                              fontSize: 28,
                                              fontWeight: FontWeight.w700,
                                              color: LiquidColors.ink,
                                              letterSpacing: -0.56,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 280,
                                        ),
                                        child: Text(
                                          brand.description,
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                color: LiquidColors.ink
                                                    .withValues(alpha: 0.62),
                                                fontSize: 15,
                                                height: 1.4,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Wrap(
                                        alignment: WrapAlignment.center,
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: <Widget>[
                                          _buildInfoChip(
                                            theme,
                                            '${brand.social.length} '
                                            '${brand.social.length == 1 ? 'social' : 'social'}',
                                          ),
                                          _buildInfoChip(
                                            theme,
                                            '${_brandPostCount(brand)} '
                                            '${_brandPostCount(brand) == 1 ? 'post' : 'post'}',
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                GlassCard(
                                  radius: 32,
                                  padding: const EdgeInsets.all(16),
                                  onTap: _openRiskOverview,
                                  child: Row(
                                    children: <Widget>[
                                      LiquidScoreOrb(
                                        icon: overall == CyberRiskSeverity.none
                                            ? Icons.verified_user_outlined
                                            : Icons.shield_outlined,
                                        color: overallColor,
                                        size: 48,
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              'Rischio reputazionale',
                                              style: theme
                                                  .textTheme
                                                  .labelMedium
                                                  ?.copyWith(
                                                    color: LiquidColors.ink
                                                        .withValues(alpha: 0.62),
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13,
                                                  ),
                                            ),
                                            const SizedBox(height: 2),
                                            Wrap(
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.end,
                                              spacing: 8,
                                              runSpacing: 2,
                                              children: <Widget>[
                                                Text(
                                                  overall ==
                                                          CyberRiskSeverity.none
                                                      ? 'Tutto ok'
                                                      : overall.label,
                                                  style: theme
                                                      .textTheme
                                                      .headlineMedium
                                                      ?.copyWith(
                                                        color:
                                                            severityLabelColor,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        fontSize: 22,
                                                        height: 1.1,
                                                      ),
                                                ),
                                                Text(
                                                  riskyPosts == 0
                                                      ? 'Nessun post a rischio'
                                                      : '$riskyPosts '
                                                            '${riskyPosts == 1 ? 'post a rischio' : 'post a rischio'}',
                                                  style: theme
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: LiquidColors
                                                            .ink
                                                            .withValues(
                                                              alpha: 0.62,
                                                            ),
                                                        fontSize: 13,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 22,
                                        color: LiquidColors.ink.withValues(
                                          alpha: 0.55,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (widget.analyzeReputationRisks != null ||
                                    widget.creativeChatAgent != null) ...<Widget>[
                                  const SizedBox(height: 16),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: Text(
                                      'Strumenti AI',
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: LiquidColors.ink,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  if (widget.analyzeReputationRisks != null &&
                                      widget.acceptReputationRisks != null &&
                                      widget.fixReputationRisks != null)
                                    _buildToolCard(
                                      theme,
                                      icon: Icons.shield_outlined,
                                      title: 'Analisi rischi',
                                      subtitle:
                                          'Seleziona i post, analizza i rischi reputazionali e scegli se accettare o correggere.',
                                      onTap: _openReputationRisk,
                                    ),
                                  if (widget.creativeChatAgent != null &&
                                      widget.creativeContentGenerator != null &&
                                      widget.promptIdeasGenerator != null &&
                                      widget.generateCreativeImage != null &&
                                      widget.creationDrafts != null &&
                                      widget.publishPost != null)
                                    _buildToolCard(
                                      theme,
                                      icon: Icons.auto_awesome_rounded,
                                      title: 'Crea con AI',
                                      subtitle:
                                          'Chatbot per brief, bozze immagine o video, idee prompt e pubblicazione.',
                                      onTap: _openCreation,
                                    ),
                                  _buildToolCard(
                                    theme,
                                    icon: Icons.person_search_outlined,
                                    title: 'Scopri nuovi utenti',
                                    subtitle:
                                        'Ricerca profili affini a partire dai follower autorizzati.',
                                    onTap: _openDiscovery,
                                  ),
                                ],
                                const SizedBox(height: 16),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Text(
                                        'Social',
                                        style: theme.textTheme.headlineSmall
                                            ?.copyWith(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                              color: LiquidColors.ink,
                                            ),
                                      ),
                                      const SizedBox(width: 8),
                                      GlassPill(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 2,
                                        ),
                                        fillAlpha: 0.6,
                                        child: Text(
                                          '${brand.social.length}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: LiquidColors.ink
                                                    .withValues(alpha: 0.62),
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      const Spacer(),
                                      if (_busy)
                                        const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      else
                                        GlassPill(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          fillAlpha: 0.6,
                                          onTap: _addSocial,
                                          child: Text(
                                            '＋ Aggiungi',
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                                  color: LiquidColors.primary,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13,
                                                ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SocialListEditor(
                                  socials: brand.social,
                                  enabled: !_busy,
                                  onAdd: _addSocial,
                                  onEdit: _editSocial,
                                  onRemove: _removeSocial,
                                  onManagePosts: _managePosts,
                                  emptyMessage: 'Nessun social configurato.',
                                  showAddButton: false,
                                  showRowActions: false,
                                  showPostsMeta: false,
                                ),
                                if (_error != null) ...<Widget>[
                                  const SizedBox(height: 12),
                                  GlassPill(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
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
                                            _error!,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color:
                                                      theme.colorScheme.error,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Text(
                                    'Dettagli',
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: LiquidColors.ink,
                                        ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                GlassCard(
                                  radius: 32,
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              'Hash',
                                              style: theme
                                                  .textTheme
                                                  .labelSmall
                                                  ?.copyWith(
                                                    color: LiquidColors.ink
                                                        .withValues(
                                                          alpha: 0.62,
                                                        ),
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              _formatHash(widget.entry.hash),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                    color: LiquidColors.ink,
                                                    fontFamily: 'monospace',
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w500,
                                                    letterSpacing: -0.2,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      GlassPill(
                                        padding: EdgeInsets.zero,
                                        fillAlpha: 0.6,
                                        child: SizedBox(
                                          width: 40,
                                          height: 40,
                                          child: IconButton(
                                            tooltip: 'Copia Hash',
                                            padding: EdgeInsets.zero,
                                            onPressed: _copyHash,
                                            icon: Icon(
                                              _copied
                                                  ? Icons.check_rounded
                                                  : Icons.content_copy_rounded,
                                              size: 18,
                                              color: _copied
                                                  ? LiquidColors.primary
                                                  : LiquidColors.ink,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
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

  Widget _buildToolCard(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        radius: 24,
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: LiquidColors.secondary.withValues(alpha: 0.12),
              ),
              child: Icon(icon, color: LiquidColors.secondary, size: 21),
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
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12.5,
                      height: 1.35,
                      color: LiquidColors.ink.withValues(alpha: 0.62),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: LiquidColors.ink.withValues(alpha: 0.55),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(ThemeData theme, String label) {
    return GlassPill(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      fillAlpha: 0.6,
      blur: 18,
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: LiquidColors.ink.withValues(alpha: 0.68),
          fontWeight: FontWeight.w600,
          fontSize: 13,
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
          onTap: _openRiskOverview,
        ),
        LiquidDockEntry(
          label: 'Post',
          icon: Icons.article_outlined,
          onTap: _brand.social.isNotEmpty ? () => _managePosts(0) : null,
        ),
        LiquidDockEntry(
          label: 'Altro',
          icon: Icons.more_horiz_rounded,
          onTap: () {},
        ),
      ],
    );
  }
}

class _BrandHeroLogo extends StatelessWidget {
  const _BrandHeroLogo({required this.logo, required this.name});

  final Logo? logo;
  final String name;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Logo? logo = this.logo;
    final String initial = name.trim().isEmpty
        ? '?'
        : String.fromCharCode(name.trim().runes.first).toUpperCase();

    if (logo == null || logo.src.isEmpty) {
      return Container(
        width: 80,
        height: 80,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFFFF7666),
              Color(0xFFFF9950),
              Color(0xFFFFB84D),
            ],
            stops: <double>[0, 0.55, 1],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.55),
            width: 1,
          ),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x52FF7666),
              blurRadius: 26,
              offset: Offset(0, 13),
            ),
          ],
        ),
        child: Text(
          initial,
          style: theme.textTheme.displayMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 38,
            height: 1,
            letterSpacing: -0.8,
          ),
        ),
      );
    }

    return Container(
      width: 80,
      height: 80,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: Colors.white.withValues(alpha: 0.72),
        border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x140E1220),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.memory(
          logo.src,
          fit: BoxFit.contain,
          cacheHeight: (160 * MediaQuery.devicePixelRatioOf(context)).round(),
          gaplessPlayback: true,
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stackTrace) {
                return Icon(
                  Icons.broken_image_outlined,
                  size: 40,
                  color: theme.colorScheme.error,
                );
              },
        ),
      ),
    );
  }
}
