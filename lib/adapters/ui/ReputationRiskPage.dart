import 'package:material_ui/material_ui.dart';

import '../../core/AnalisiCrescita/ReputationRisk/ReputationFixResult.dart';
import '../../core/AnalisiCrescita/ReputationRisk/ReputationRisk.dart';
import '../../core/Fondazione/BrandProfile/Brand.dart';
import '../../core/Fondazione/SocialAccount/Social.dart';
import '../../core/Fondazione/SocialCollection/Post.dart';
import '../../ports/inbound/AcceptReputationRisksInputPort.dart';
import '../../ports/inbound/AnalyzeReputationRisksInputPort.dart';
import '../../ports/inbound/FixReputationRisksInputPort.dart';
import '../../ports/inbound/PublishSocialPostInputPort.dart';
import '../../ports/inbound/SaveBrandInputPort.dart';
import 'LiquidGlass.dart';

/// Centro rischi reputazionali: selezione post, analisi, accetta o correggi.
///
/// Implementa i processi BPMN «Analisi del rischio reputazionale per post» e
/// «Gestione dei rischi: accetta o correggi».
class ReputationRiskPage extends StatefulWidget {
  const ReputationRiskPage({
    super.key,
    required this.brand,
    required this.brandHash,
    required this.saveBrand,
    required this.analyzeRisks,
    required this.acceptRisks,
    required this.fixRisks,
    this.publishPost,
    this.onBrandChanged,
  });

  final Brand brand;
  final String brandHash;
  final SaveBrandInputPort saveBrand;
  final AnalyzeReputationRisksInputPort analyzeRisks;
  final AcceptReputationRisksInputPort acceptRisks;
  final FixReputationRisksInputPort fixRisks;
  final PublishSocialPostInputPort? publishPost;
  final ValueChanged<Brand>? onBrandChanged;

  @override
  State<ReputationRiskPage> createState() => _ReputationRiskPageState();
}

class _ReputationRiskPageState extends State<ReputationRiskPage> {
  late Brand _baseBrand;
  late List<Social> _socials;
  final Set<String> _selectedPosts = <String>{};
  final Set<String> _selectedRisks = <String>{};
  bool _fixMode = true;
  bool _autoApply = false;
  bool _analyzing = false;
  bool _applying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _baseBrand = widget.brand;
    _socials = List<Social>.of(widget.brand.social);
  }

  Brand get _brand => Brand(
    _baseBrand.name,
    _baseBrand.description,
    _baseBrand.logo,
    List<Social>.unmodifiable(_socials),
    _baseBrand.colors,
  );

  String _postKey(int socialIndex, int postIndex) => '$socialIndex:$postIndex';

  String _riskKey(int socialIndex, int postIndex, String riskId) =>
      '$socialIndex:$postIndex:$riskId';

  void _updatePost(int socialIndex, int postIndex, Post post) {
    final List<Post> posts = List<Post>.of(_socials[socialIndex].posts);
    posts[postIndex] = post;
    _socials[socialIndex] = _socials[socialIndex].withPosts(posts);
  }

  Future<void> _persist() async {
    final Brand brand = _brand;
    await widget.saveBrand.saveBrand(brand, hash: widget.brandHash);
    widget.onBrandChanged?.call(brand);
  }

  Future<void> _analyzeSelected() async {
    if (_analyzing || _selectedPosts.isEmpty) {
      return;
    }
    final List<MapEntry<String, Post>> selected = <MapEntry<String, Post>>[];
    for (int s = 0; s < _socials.length; s++) {
      for (int p = 0; p < _socials[s].posts.length; p++) {
        final String key = _postKey(s, p);
        if (_selectedPosts.contains(key)) {
          selected.add(MapEntry<String, Post>(key, _socials[s].posts[p]));
        }
      }
    }
    setState(() {
      _analyzing = true;
      _error = null;
    });
    try {
      final List<Post> analyzed = await widget.analyzeRisks.analyze(
        _brand,
        <Post>[for (final MapEntry<String, Post> item in selected) item.value],
      );
      if (!mounted) {
        return;
      }
      setState(() {
        for (int index = 0; index < selected.length; index++) {
          final List<String> parts = selected[index].key.split(':');
          final int s = int.parse(parts[0]);
          final int p = int.parse(parts[1]);
          _updatePost(s, p, analyzed[index]);
        }
        _selectedPosts.clear();
        _selectedRisks.clear();
      });
      await _persist();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Analisi completata su ${analyzed.length} '
              '${analyzed.length == 1 ? 'post' : 'post'}.',
            ),
          ),
        );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Analisi non riuscita: $error';
      });
    } finally {
      if (mounted) {
        setState(() => _analyzing = false);
      }
    }
  }

  Future<void> _confirm() async {
    if (_applying || _selectedRisks.isEmpty) {
      return;
    }
    if (_fixMode) {
      await _fixSelected();
    } else {
      await _acceptSelected();
    }
  }

  Future<void> _acceptSelected() async {
    setState(() {
      _applying = true;
      _error = null;
    });
    try {
      final Map<String, List<String>> byPost = <String, List<String>>{};
      for (final String key in _selectedRisks) {
        final List<String> parts = key.split(':');
        if (parts.length < 3) {
          continue;
        }
        final String postKey = '${parts[0]}:${parts[1]}';
        final String riskId = parts.sublist(2).join(':');
        byPost.putIfAbsent(postKey, () => <String>[]).add(riskId);
      }
      int accepted = 0;
      for (final MapEntry<String, List<String>> entry in byPost.entries) {
        final List<String> parts = entry.key.split(':');
        final int s = int.parse(parts[0]);
        final int p = int.parse(parts[1]);
        final Post updated = await widget.acceptRisks.accept(
          _socials[s].posts[p],
          entry.value,
        );
        _updatePost(s, p, updated);
        accepted += entry.value.length;
      }
      await _persist();
      if (!mounted) {
        return;
      }
      setState(() {
        _selectedRisks.clear();
        _applying = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '$accepted ${accepted == 1 ? 'rischio accettato' : 'rischi accettati'}: '
              'i post non vengono modificati.',
            ),
          ),
        );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _applying = false;
        _error = 'Operazione non riuscita: $error';
      });
    }
  }

  Future<void> _fixSelected() async {
    setState(() {
      _applying = true;
      _error = null;
    });
    try {
      final Map<String, List<ReputationRisk>> byPost =
          <String, List<ReputationRisk>>{};
      for (final String key in _selectedRisks) {
        final List<String> parts = key.split(':');
        if (parts.length < 3) {
          continue;
        }
        final int s = int.parse(parts[0]);
        final int p = int.parse(parts[1]);
        final String riskId = parts.sublist(2).join(':');
        final Post post = _socials[s].posts[p];
        ReputationRisk? risk;
        for (final ReputationRisk item in post.reputationRisks) {
          if (item.id == riskId) {
            risk = item;
            break;
          }
        }
        final ReputationRisk? found = risk;
        if (found == null) {
          continue;
        }
        byPost.putIfAbsent('$s:$p', () => <ReputationRisk>[]).add(found);
      }
      final List<String> outcomes = <String>[];
      for (final MapEntry<String, List<ReputationRisk>> entry
          in byPost.entries) {
        final List<String> parts = entry.key.split(':');
        final int s = int.parse(parts[0]);
        final int p = int.parse(parts[1]);
        final Social social = _socials[s];
        final Post original = social.posts[p];
        final ReputationFixResult result = await widget.fixRisks.fix(
          _brand,
          original,
          entry.value,
        );
        final Set<String> ids = <String>{
          for (final ReputationRisk risk in entry.value) risk.id,
        };
        Post updatedOriginal = original.withReputationRisks(<ReputationRisk>[
          for (final ReputationRisk risk in original.reputationRisks)
            ids.contains(risk.id)
                ? risk.withStatus(ReputationRiskStatus.fixed)
                : risk,
        ]);
        Post draft = Post(
          social: Social(social.name, social.credentials),
          caption: result.caption,
          image: result.image ?? original.image,
          imageUrl: original.imageUrl,
          isDraft: true,
        );
        String outcome = 'Bozza corretta salvata';
        bool published = false;
        if (_autoApply) {
          if (original.isDraft && widget.publishPost != null) {
            try {
              published = await widget.publishPost!.publish(
                Social(social.name, social.credentials),
                draft.imageBase64,
                draft.caption,
                imageUrl: draft.imageUrl,
              );
            } catch (_) {
              published = false;
            }
            if (published) {
              draft = draft.withDraft(false);
              outcome = 'Bozza pubblicata';
            } else {
              outcome = 'Pubblicazione non riuscita: bozza conservata';
            }
          } else if (!original.isDraft) {
            outcome =
                'Bozza corretta salvata: il canale non consente di aggiornare il post pubblicato';
          } else {
            outcome = 'Bozza corretta salvata';
          }
        }
        if (published && original.isDraft) {
          updatedOriginal = updatedOriginal.withHide(true);
        }
        final List<Post> posts = List<Post>.of(_socials[s].posts);
        posts[p] = updatedOriginal;
        posts.add(draft);
        _socials[s] = _socials[s].withPosts(posts);
        outcomes.add('${social.platform?.label ?? social.name}: $outcome');
      }
      await _persist();
      if (!mounted) {
        return;
      }
      setState(() {
        _selectedRisks.clear();
        _applying = false;
      });
      final String summary = outcomes.isEmpty
          ? 'Nessuna correzione applicata.'
          : outcomes.join('\n');
      await showDialog<void>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: const Text('Esito correzioni'),
          content: Text(summary),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Chiudi'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _applying = false;
        _error = 'Correzione non riuscita: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int riskCount = _riskCount();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LiquidBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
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
                            title: 'Analisi rischi',
                            subtitle: _brand.name,
                            actions: <Widget>[
                              GlassPill(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Text(
                                  '$riskCount rischi aperti',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: LiquidColors.ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(child: _buildBody(theme)),
                      ],
                    ),
                    if (_selectedRisks.isNotEmpty)
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 12,
                        child: _ReputationActionPanel(
                          selectedCount: _selectedRisks.length,
                          fixMode: _fixMode,
                          autoApply: _autoApply,
                          busy: _applying,
                          onModeChanged: (bool fix) {
                            setState(() => _fixMode = fix);
                          },
                          onAutoApplyChanged: (bool value) {
                            setState(() => _autoApply = value);
                          },
                          onConfirm: _confirm,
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

  int _riskCount() {
    int count = 0;
    for (final Social social in _socials) {
      for (final Post post in social.posts) {
        count += post.reputationRisks
            .where(
              (ReputationRisk risk) =>
                  risk.status == ReputationRiskStatus.open,
            )
            .length;
      }
    }
    return count;
  }

  Widget _buildBody(ThemeData theme) {
    final List<Widget> postCards = <Widget>[];
    for (int s = 0; s < _socials.length; s++) {
      final Social social = _socials[s];
      for (int p = 0; p < social.posts.length; p++) {
        final Post post = social.posts[p];
        postCards.add(_buildPostCard(theme, s, p, social, post));
      }
    }
    if (postCards.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.shield_outlined,
                  size: 44,
                  color: LiquidColors.inkMuted,
                ),
                const SizedBox(height: 12),
                Text(
                  'Nessun post da analizzare. Aggiungi o sincronizza i post del brand.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 190),
      children: <Widget>[
        GlassCard(
          radius: 28,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Seleziona i post da analizzare',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: LiquidColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Le analisi vengono eseguite in batch da DeepSeek V4.1 Flash 1214. '
                'Puoi selezionare rischi di post diversi.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LiquidColors.ink.withValues(alpha: 0.62),
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 12),
              if (_error != null) ...<Widget>[
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              GradientPillButton(
                onPressed: _analyzing || _selectedPosts.isEmpty
                    ? null
                    : _analyzeSelected,
                icon: _analyzing
                    ? null
                    : Icons.auto_awesome_rounded,
                label: _analyzing
                    ? 'Analisi in corso...'
                    : 'Analizza ${_selectedPosts.length} '
                          '${_selectedPosts.length == 1 ? 'post' : 'post'}',
                height: 44,
                fontSize: 14,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...postCards,
      ],
    );
  }

  Widget _buildPostCard(
    ThemeData theme,
    int s,
    int p,
    Social social,
    Post post,
  ) {
    final String key = _postKey(s, p);
    final bool selected = _selectedPosts.contains(key);
    final String caption = post.caption.trim();
    final List<Widget> riskWidgets = <Widget>[
      for (final ReputationRisk risk in post.reputationRisks)
        _buildRiskCard(theme, s, p, risk),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        radius: 28,
        fillAlpha: selected ? 0.68 : 0.54,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                setState(() {
                  if (!_selectedPosts.add(key)) {
                    _selectedPosts.remove(key);
                  }
                });
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    selected
                        ? Icons.check_box_rounded
                        : Icons.check_box_outline_blank_rounded,
                    color: selected
                        ? LiquidColors.secondary
                        : LiquidColors.inkMuted,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  _PostThumb(post: post),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          caption.isEmpty ? 'Senza caption' : caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 14,
                            color: LiquidColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: <Widget>[
                            StatusPill(
                              label: social.platform?.label ?? social.name,
                              color: LiquidColors.primary,
                              compact: true,
                            ),
                            if (post.isDraft)
                              const StatusPill(
                                label: 'Bozza',
                                color: LiquidColors.indigo,
                                compact: true,
                              ),
                            if (post.reactionCount != null)
                              StatusPill(
                                label: '${post.reactionCount} reazioni',
                                color: LiquidColors.inkMuted,
                                compact: true,
                              ),
                            if (post.reputationRisks.isNotEmpty)
                              StatusPill(
                                label:
                                    '${post.reputationRisks.where((ReputationRisk r) => r.status == ReputationRiskStatus.open).length} aperti',
                                color: LiquidColors.coral,
                                compact: true,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (riskWidgets.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              ...riskWidgets,
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRiskCard(
    ThemeData theme,
    int s,
    int p,
    ReputationRisk risk,
  ) {
    final String key = _riskKey(s, p, risk.id);
    final bool selected = _selectedRisks.contains(key);
    final bool open = risk.status == ReputationRiskStatus.open;
    final String? missing = risk.missingData.trim().isEmpty
        ? null
        : risk.missingData.trim();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: selected ? 0.7 : 0.42),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected
              ? LiquidColors.secondary.withValues(alpha: 0.45)
              : Colors.white.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InkWell(
            onTap: open
                ? () {
                    setState(() {
                      if (!_selectedRisks.add(key)) {
                        _selectedRisks.remove(key);
                      }
                    });
                  }
                : null,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (open)
                  Icon(
                    selected
                        ? Icons.check_box_rounded
                        : Icons.check_box_outline_blank_rounded,
                    size: 20,
                    color: selected
                        ? LiquidColors.secondary
                        : LiquidColors.inkMuted,
                  ),
                if (open) const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    risk.problem.isEmpty
                        ? 'Rischio senza descrizione'
                        : risk.problem,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: LiquidColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StatusPill(
                  label: risk.severity.label,
                  color: _severityColor(risk.severity),
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: <Widget>[
              StatusPill(
                label: risk.element.label,
                color: LiquidColors.primary,
                compact: true,
              ),
              StatusPill(
                label: risk.status.label,
                color: risk.status == ReputationRiskStatus.open
                    ? LiquidColors.coral
                    : (risk.status == ReputationRiskStatus.fixed
                          ? LiquidColors.mint
                          : LiquidColors.primary),
                compact: true,
              ),
            ],
          ),
          if (risk.motivation.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            _line(theme, 'Motivazione', risk.motivation),
          ],
          if (risk.impact.isNotEmpty) ...<Widget>[
            _line(theme, 'Impatto', risk.impact),
          ],
          if (missing != null) ...<Widget>[
            _line(theme, 'Dati mancanti', missing),
          ],
          if (risk.fixSuggestions.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'Consigli di fix',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: LiquidColors.ink.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 2),
            for (final String suggestion in risk.fixSuggestions)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '• $suggestion',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    color: LiquidColors.ink.withValues(alpha: 0.78),
                    height: 1.35,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _line(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text.rich(
        TextSpan(
          children: <InlineSpan>[
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
        style: theme.textTheme.bodySmall?.copyWith(
          fontSize: 12.5,
          color: LiquidColors.ink.withValues(alpha: 0.78),
          height: 1.35,
        ),
      ),
    );
  }

  static Color _severityColor(ReputationRiskSeverity severity) {
    switch (severity) {
      case ReputationRiskSeverity.low:
        return LiquidColors.primary;
      case ReputationRiskSeverity.medium:
        return LiquidColors.amber;
      case ReputationRiskSeverity.high:
        return const Color(0xFFBC0B3B);
      case ReputationRiskSeverity.critical:
        return const Color(0xFF93000A);
    }
  }
}

/// Action panel floating for selection and confirm; kept in build via Stack below.
class _ReputationActionPanel extends StatelessWidget {
  const _ReputationActionPanel({
    required this.selectedCount,
    required this.fixMode,
    required this.autoApply,
    required this.busy,
    required this.onModeChanged,
    required this.onAutoApplyChanged,
    required this.onConfirm,
  });

  final int selectedCount;
  final bool fixMode;
  final bool autoApply;
  final bool busy;
  final ValueChanged<bool> onModeChanged;
  final ValueChanged<bool> onAutoApplyChanged;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return GlassCard(
      radius: 28,
      fillAlpha: 0.82,
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            '$selectedCount ${selectedCount == 1 ? 'rischio selezionato' : 'rischi selezionati'}',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: LiquidColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: _SegmentButton(
                  label: 'Accetta',
                  selected: !fixMode,
                  onTap: () => onModeChanged(false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SegmentButton(
                  label: 'Correggi',
                  selected: fixMode,
                  onTap: () => onModeChanged(true),
                ),
              ),
            ],
          ),
          if (fixMode) ...<Widget>[
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onAutoApplyChanged(!autoApply),
              child: Row(
                children: <Widget>[
                  Switch(
                    value: autoApply,
                    onChanged: onAutoApplyChanged,
                  ),
                  Expanded(
                    child: Text(
                      'Applica in automatico: aggiorna i post pubblicati e pubblica le bozze senza altra conferma.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        color: LiquidColors.ink.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          GradientPillButton(
            onPressed: busy || selectedCount == 0 ? null : onConfirm,
            icon: busy ? null : Icons.check_rounded,
            label: busy
                ? 'Elaborazione...'
                : (fixMode ? 'Correggi selezionati' : 'Accetta selezionati'),
            height: 46,
            fontSize: 14,
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: selected ? LiquidColors.accentGradient : null,
          color: selected ? null : Colors.white.withValues(alpha: 0.55),
          border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
            color: selected ? Colors.white : LiquidColors.ink,
          ),
        ),
      ),
    );
  }
}

class _PostThumb extends StatelessWidget {
  const _PostThumb({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Colors.white.withValues(alpha: 0.6),
      ),
      child: post.imageBytes.isEmpty
          ? const Icon(Icons.image_outlined, color: LiquidColors.inkMuted)
          : Image.memory(
              post.imageBytes,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder:
                  (
                    BuildContext context,
                    Object error,
                    StackTrace? stackTrace,
                  ) => const Icon(
                    Icons.broken_image_outlined,
                    color: LiquidColors.coral,
                  ),
            ),
    );
  }
}
