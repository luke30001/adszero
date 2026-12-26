import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/AnalisiCrescita/ReputationRisk/CyberRisk.dart';
import '../../core/AnalisiCrescita/ReputationRisk/CyberRiskSummary.dart';
import '../../core/Fondazione/SocialAccount/Social.dart';
import '../../core/Fondazione/SocialAccount/SocialPlatform.dart';
import '../../core/Fondazione/SocialCollection/Post.dart';
import 'CyberRiskPage.dart';
import 'LiquidGlass.dart';
import 'PostFormDialog.dart';
import 'SocialPresentation.dart';

enum _PostFilter { all, risky, hidden }

/// Pagina CRUD dei post di un [Social].
///
/// Restituisce il [Social] aggiornato quando si torna indietro, oppure `null`
/// se non sono state fatte modifiche.
class SocialPostsPage extends StatefulWidget {
  const SocialPostsPage({super.key, required this.social});

  /// Social di cui gestire i post.
  final Social social;

  @override
  State<SocialPostsPage> createState() => _SocialPostsPageState();
}

class _SocialPostsPageState extends State<SocialPostsPage> {
  late Social _social;
  late List<Post> _posts;
  bool _dirty = false;
  _PostFilter _filter = _PostFilter.all;

  @override
  void initState() {
    super.initState();
    _social = widget.social;
    _posts = List<Post>.of(widget.social.posts);
  }

  void _apply(List<Post> posts) {
    setState(() {
      _posts = posts;
      _dirty = true;
      _social = Social(_social.name, _social.credentials, posts);
    });
  }

  Future<void> _addPost() async {
    final Post? created = await showPostFormDialog(context, social: _social);
    if (created == null || !mounted) {
      return;
    }
    _apply(<Post>[..._posts, created]);
  }

  Future<void> _editPost(int index) async {
    if (index < 0 || index >= _posts.length) {
      return;
    }
    final Post? edited = await showPostFormDialog(
      context,
      social: _social,
      initial: _posts[index],
    );
    if (edited == null || !mounted) {
      return;
    }
    final List<Post> updated = List<Post>.of(_posts);
    updated[index] = edited;
    _apply(updated);
  }

  Future<void> _removePost(int index) async {
    if (index < 0 || index >= _posts.length) {
      return;
    }
    final Post post = _posts[index];
    final String caption = post.caption.trim();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Eliminare il post?'),
          content: Text(
            caption.isEmpty
                ? 'Il post verrà rimosso dal social.'
                : 'Il post "$caption" verrà rimosso dal social.',
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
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
    final List<Post> updated = List<Post>.of(_posts)..removeAt(index);
    _apply(updated);
  }

  void _toggleHidden(int index) {
    if (index < 0 || index >= _posts.length) {
      return;
    }
    final Post post = _posts[index];
    final Social shell = Social(_social.name, _social.credentials);
    final List<Post> updated = List<Post>.of(_posts);
    updated[index] = post.withSocial(shell).withHide(!post.hide);
    _apply(updated);
  }

  void _finish() {
    Navigator.of(context).pop<Social>(_dirty ? _social : null);
  }

  int get _riskyPostCount => CyberRiskSummary.riskyPostCount(_posts);

  int get _hiddenPostCount =>
      _posts.where((Post post) => post.hide).length;

  Future<void> _openCyberRisk() async {
    final SocialPlatform? platform = _social.platform;
    final List<Post>? updated = await Navigator.of(context).push<List<Post>>(
      MaterialPageRoute<List<Post>>(
        builder: (BuildContext context) => CyberRiskPage(
          platformLabel: platform?.label ?? _social.name,
          accountLabel: socialAccountIdentifier(_social),
          posts: List<Post>.of(_posts),
        ),
      ),
    );
    if (updated == null || !mounted) {
      return;
    }
    _apply(updated);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SocialPlatform? platform = _social.platform;
    final String? identifier = socialAccountIdentifier(_social);
    final int riskyPostCount = _riskyPostCount;

    return PopScope<Social>(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Social? result) {
        if (didPop) {
          return;
        }
        _finish();
      },
      child: Scaffold(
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
                              title: 'Post ${platform?.label ?? _social.name}',
                              subtitle: identifier,
                              actions: <Widget>[
                                GradientPillButton(
                                  onPressed: _addPost,
                                  label: '＋ Nuovo post',
                                  height: 36,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  fontSize: 13,
                                ),
                                GlassIconButton(
                                  tooltip: riskyPostCount == 0
                                      ? 'Rischi cyber'
                                      : 'Rischi cyber: $riskyPostCount post a rischio',
                                  size: 36,
                                  onPressed: _openCyberRisk,
                                  icon: Badge(
                                    isLabelVisible: riskyPostCount > 0,
                                    label: Text('$riskyPostCount'),
                                    child: const Icon(
                                      Icons.shield_outlined,
                                      size: 19,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildFilterRow(theme, riskyPostCount),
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
                            child: _buildDock(riskyPostCount),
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
      ),
    );
  }

  Widget _buildFilterRow(ThemeData theme, int riskyPostCount) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
      child: Row(
        children: <Widget>[
          _buildFilterPill(
            theme,
            label: 'Tutti ${_posts.length}',
            selected: _filter == _PostFilter.all,
            onTap: () => setState(() => _filter = _PostFilter.all),
          ),
          const SizedBox(width: 8),
          _buildFilterPill(
            theme,
            label: 'A rischio $riskyPostCount',
            selected: _filter == _PostFilter.risky,
            showDot: true,
            onTap: () => setState(() => _filter = _PostFilter.risky),
          ),
          const SizedBox(width: 8),
          _buildFilterPill(
            theme,
            label: 'Nascosti $_hiddenPostCount',
            selected: _filter == _PostFilter.hidden,
            muted: true,
            onTap: () => setState(() => _filter = _PostFilter.hidden),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPill(
    ThemeData theme, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
    bool showDot = false,
    bool muted = false,
  }) {
    final TextStyle style =
        theme.textTheme.labelMedium?.copyWith(
          color: selected
              ? Colors.white
              : (muted
                    ? LiquidColors.ink.withValues(alpha: 0.62)
                    : LiquidColors.ink),
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ) ??
        TextStyle(
          color: selected ? Colors.white : LiquidColors.ink,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        );
    final Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (showDot) ...<Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? Colors.white : const Color(0xFFBC0B3B),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Text(label, style: style),
      ],
    );
    if (selected) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LiquidColors.accentGradient,
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x4D0EA5E9),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: content,
            ),
          ),
        ),
      );
    }
    return GlassPill(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      fillAlpha: 0.55,
      blur: 20,
      onTap: onTap,
      child: content,
    );
  }

  Widget _buildDock(int riskyPostCount) {
    return LiquidDock(
      entries: <LiquidDockEntry>[
        LiquidDockEntry(
          label: 'Brand',
          icon: Icons.verified_outlined,
          onTap: _finish,
        ),
        LiquidDockEntry(
          label: 'Rischi',
          icon: Icons.warning_amber_rounded,
          badgeCount: riskyPostCount,
          onTap: _openCyberRisk,
        ),
        const LiquidDockEntry(
          label: 'Post',
          icon: Icons.article_rounded,
          active: true,
        ),
        LiquidDockEntry(
          label: 'Altro',
          icon: Icons.more_horiz_rounded,
          onTap: () {},
        ),
      ],
    );
  }

  Widget _buildBody(ThemeData theme) {
    final List<int> visibleIndexes = <int>[];
    for (int index = 0; index < _posts.length; index++) {
      final Post post = _posts[index];
      final bool include = switch (_filter) {
        _PostFilter.all => true,
        _PostFilter.risky => CyberRiskSummary.isRiskyPost(post),
        _PostFilter.hidden => post.hide,
      };
      if (include) {
        visibleIndexes.add(index);
      }
    }

    if (visibleIndexes.isEmpty) {
      final bool hasHidden = _posts.isNotEmpty;
      final String message = _posts.isEmpty
          ? 'Nessun post per questo social.'
          : _filter == _PostFilter.hidden
          ? 'Nessun post nascosto.'
          : _filter == _PostFilter.risky
          ? 'Nessun post a rischio.'
          : 'Tutti i post sono nascosti.';
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          child: GlassCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  hasHidden && _filter == _PostFilter.hidden
                      ? Icons.visibility_off_outlined
                      : Icons.photo_library_outlined,
                  size: 48,
                  color: LiquidColors.ink.withValues(alpha: 0.55),
                ),
                const SizedBox(height: 16),
                Text(message, textAlign: TextAlign.center),
                if (_filter != _PostFilter.all && _posts.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 16),
                  GlassButton(
                    onPressed: () =>
                        setState(() => _filter = _PostFilter.all),
                    label: 'Mostra tutti',
                    height: 46,
                    foregroundColor: LiquidColors.primary,
                  ),
                ],
                const SizedBox(height: 14),
                GradientPillButton(
                  onPressed: _addPost,
                  icon: Icons.add_rounded,
                  label: 'Aggiungi post',
                ),
              ],
            ),
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      itemCount: visibleIndexes.length,
      separatorBuilder: (BuildContext context, int index) =>
          const SizedBox(height: 16),
      itemBuilder: (BuildContext context, int index) {
        final int postIndex = visibleIndexes[index];
        return _buildPostCard(theme, postIndex, _posts[postIndex]);
      },
    );
  }

  Widget _buildPostCard(ThemeData theme, int index, Post post) {
    final String caption = post.caption.trim();
    final String? imageUrl = post.imageUrl;

    return Opacity(
      opacity: post.hide ? 0.65 : 1,
      child: GlassCard(
        radius: 32,
        fillAlpha: 0.56,
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _PostImage(bytes: post.imageBytes, size: 80),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (post.hide) ...<Widget>[
                    StatusPill(
                      label: 'Nascosto',
                      color: LiquidColors.inkMuted,
                      icon: Icons.visibility_off_outlined,
                      compact: true,
                    ),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    caption.isEmpty ? 'Senza caption' : caption,
                    maxLines: post.hide ? 2 : 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      height: 1.38,
                      fontStyle: caption.isEmpty ? FontStyle.italic : null,
                      color: caption.isEmpty
                          ? LiquidColors.ink.withValues(alpha: 0.55)
                          : LiquidColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        '${post.caption.runes.length} caratteri',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: LiquidColors.ink.withValues(alpha: 0.62),
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                      if (imageUrl != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.public,
                              size: 12,
                              color: LiquidColors.primary,
                            ),
                            const SizedBox(width: 4),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 140),
                              child: Text(
                                imageUrl,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: LiquidColors.ink.withValues(
                                    alpha: 0.62,
                                  ),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  if (!post.hide) ...<Widget>[
                    const SizedBox(height: 6),
                    _buildRiskPill(post),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            _PostActionRail(
              hidden: post.hide,
              onToggleHidden: () => _toggleHidden(index),
              onEdit: () => _editPost(index),
              onRemove: () => _removePost(index),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRiskPill(Post post) {
    final CyberRiskAnalysis? analysis = post.cyberRiskAnalysis;
    if (analysis == null) {
      return const SizedBox.shrink();
    }
    if (analysis.hasActiveRisks) {
      final CyberRiskSeverity severity = analysis.activeSeverity;
      final int riskCount = analysis.activeRisks.isNotEmpty
          ? analysis.activeRisks.length
          : (analysis.hasGenericRisk ? 1 : 0);
      final bool severe =
          severity == CyberRiskSeverity.high ||
          severity == CyberRiskSeverity.critical;
      final Color color = severe || riskCount >= 2
          ? const Color(0xFFBC0B3B)
          : LiquidColors.secondary;
      final String countLabel = riskCount == 0
          ? ''
          : ' · $riskCount ${riskCount == 1 ? 'rischio' : 'rischi'}';
      return StatusPill(
        label: 'Rischio ${severity.label}$countLabel',
        color: color,
        compact: true,
      );
    }
    if (analysis.isFullyAccepted) {
      return const StatusPill(
        label: 'Rischio accettato',
        color: LiquidColors.primary,
        compact: true,
      );
    }
    return const StatusPill(
      label: 'Nessun rischio',
      color: LiquidColors.primary,
      compact: true,
    );
  }
}

class _PostActionRail extends StatelessWidget {
  const _PostActionRail({
    required this.hidden,
    required this.onToggleHidden,
    required this.onEdit,
    required this.onRemove,
  });

  final bool hidden;
  final VoidCallback onToggleHidden;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x0D0E1220),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _railButton(
            tooltip: hidden ? 'Mostra post' : 'Nascondi post',
            onPressed: onToggleHidden,
            icon: hidden
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: LiquidColors.ink.withValues(alpha: 0.62),
          ),
          const SizedBox(height: 4),
          _railButton(
            tooltip: 'Modifica post',
            onPressed: onEdit,
            icon: Icons.edit_outlined,
            color: LiquidColors.ink.withValues(alpha: 0.62),
          ),
          const SizedBox(height: 4),
          _railButton(
            tooltip: 'Elimina post',
            onPressed: onRemove,
            icon: Icons.delete_outline,
            color: const Color(0xFFBC0B3B),
          ),
        ],
      ),
    );
  }

  Widget _railButton({
    required String tooltip,
    required VoidCallback onPressed,
    required IconData icon,
    required Color color,
  }) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      color: color,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 28, height: 28),
      style: IconButton.styleFrom(
        fixedSize: const Size(28, 28),
        minimumSize: const Size(28, 28),
        maximumSize: const Size(28, 28),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

class _PostImage extends StatelessWidget {
  const _PostImage({required this.bytes, required this.size});

  final Uint8List bytes;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withValues(alpha: 0.55),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x140E1220),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Image.memory(
        bytes,
        fit: BoxFit.cover,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
        gaplessPlayback: true,
        errorBuilder:
            (BuildContext context, Object error, StackTrace? stackTrace) {
              return const Icon(
                Icons.broken_image_outlined,
                color: Color(0xFFBA1A1A),
              );
            },
      ),
    );
  }
}
