import 'package:material_ui/material_ui.dart';

import '../../core/AnalisiCrescita/ReputationRisk/CyberRisk.dart';
import '../../core/AnalisiCrescita/ReputationRisk/CyberRiskSummary.dart';
import '../../core/Fondazione/SocialCollection/Post.dart';
import 'LiquidGlass.dart';

/// Pagina dedicata all'analisi dei rischi cyber dei post di un social.
///
/// Mostra il livello di rischio complessivo, il riepilogo per severità e
/// categoria e il dettaglio dei rischi individuati per ciascun post.
///
/// Per ogni post a rischio è possibile accettare il rischio: il post viene
/// così nascosto dai rischi attivi, come accade per i post nascosti, e resta
/// consultabile tramite il pulsante "Mostra rischi accettati".
///
/// Restituisce la lista aggiornata dei post quando si torna indietro, oppure
/// `null` se non sono state fatte modifiche.
class CyberRiskPage extends StatefulWidget {
  const CyberRiskPage({
    super.key,
    required this.platformLabel,
    this.accountLabel,
    required this.posts,
  });

  /// Etichetta della piattaforma social (es. Instagram).
  final String platformLabel;

  /// Identificativo dell'account o della pagina, se disponibile.
  final String? accountLabel;

  /// Post di cui mostrare l'analisi dei rischi cyber.
  final List<Post> posts;

  @override
  State<CyberRiskPage> createState() => _CyberRiskPageState();
}

class _CyberRiskPageState extends State<CyberRiskPage> {
  late List<Post> _posts;
  bool _dirty = false;
  bool _showAccepted = false;

  @override
  void initState() {
    super.initState();
    _posts = List<Post>.of(widget.posts);
  }

  void _finish() {
    Navigator.of(context)
        .pop<List<Post>>(_dirty ? List<Post>.unmodifiable(_posts) : null);
  }

  void _setRiskAccepted(int postIndex, int riskIndex, bool accepted) {
    if (postIndex < 0 || postIndex >= _posts.length) {
      return;
    }
    setState(() {
      _posts[postIndex] = _posts[postIndex].withRiskAccepted(
        riskIndex,
        accepted,
      );
      _dirty = true;
    });
    _showAcceptedFeedback(accepted);
  }

  void _setGenericRiskAccepted(int postIndex, bool accepted) {
    if (postIndex < 0 || postIndex >= _posts.length) {
      return;
    }
    setState(() {
      _posts[postIndex] = _posts[postIndex].withGenericRiskAccepted(accepted);
      _dirty = true;
    });
    _showAcceptedFeedback(accepted);
  }

  void _showAcceptedFeedback(bool accepted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            accepted
                ? 'Rischio accettato: non conta più tra i rischi attivi.'
                : 'Accettazione revocata: il rischio torna tra quelli attivi.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? account = widget.accountLabel?.trim();
    final CyberRiskSummary summary = CyberRiskSummary.fromPosts(_posts);

    return PopScope<List<Post>>(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, List<Post>? result) {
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
                  child: Column(
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: LiquidHeader(
                          leading: const GlassBackButton(),
                          title: 'Rischi cyber',
                          subtitle: account == null || account.isEmpty
                              ? widget.platformLabel
                              : '${widget.platformLabel} · $account',
                          actions: <Widget>[
                            if (summary.hasAcceptedRisks)
                              _buildAcceptedToggle(theme),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(child: _buildBody(theme, summary)),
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

  Widget _buildAcceptedToggle(ThemeData theme) {
    final String message = _showAccepted
        ? 'Nascondi rischi accettati'
        : 'Mostra rischi accettati';
    return Tooltip(
      message: message,
      child: GlassPill(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        fillAlpha: 0.62,
        blur: 20,
        onTap: () => setState(() => _showAccepted = !_showAccepted),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 172),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              message,
              maxLines: 1,
              style:
                  theme.textTheme.labelSmall?.copyWith(
                    color: LiquidColors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                  ) ??
                  const TextStyle(
                    color: LiquidColors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                  ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(ThemeData theme, CyberRiskSummary summary) {
    if (_posts.isEmpty) {
      return _buildEmptyState(
        theme,
        icon: Icons.shield_outlined,
        title: 'Nessun post da analizzare.',
        message:
            'Aggiungi o sincronizza i post del social per valutarne i rischi '
            'cyber.',
      );
    }
    if (summary.analyzedCount == 0) {
      return _buildEmptyState(
        theme,
        icon: Icons.shield_outlined,
        title: 'Nessun post analizzato.',
        message:
            'L\'analisi dei rischi cyber viene eseguita quando i post vengono '
            'sincronizzati dal social.',
      );
    }
    final bool wide = MediaQuery.sizeOf(context).width >= 700;
    final Widget overview = _buildOverviewColumn(theme, summary);
    final List<Widget> sections = _buildSections(theme, summary);
    if (wide) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              flex: 10,
              child: overview,
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 11,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: sections,
              ),
            ),
          ],
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: <Widget>[
        overview,
        if (sections.isNotEmpty) const SizedBox(height: 24),
        ...sections,
      ],
    );
  }

  Widget _buildOverviewColumn(ThemeData theme, CyberRiskSummary summary) {
    final List<CyberRiskSeverity> severities =
        <CyberRiskSeverity>[
          for (final CyberRiskSeverity severity in CyberRiskSeverity.values)
            if (severity != CyberRiskSeverity.none &&
                (summary.severityCounts[severity] ?? 0) > 0)
              severity,
        ]..sort(
          (CyberRiskSeverity a, CyberRiskSeverity b) =>
              a.rank.compareTo(b.rank),
        );
    final List<CyberRiskCategory> categories =
        summary.categoryCounts.keys.toList()
          ..sort((CyberRiskCategory a, CyberRiskCategory b) {
            final int byCount = (summary.categoryCounts[b] ?? 0).compareTo(
              summary.categoryCounts[a] ?? 0,
            );
            return byCount != 0 ? byCount : a.index.compareTo(b.index);
          });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildOverviewCard(theme, summary),
        const SizedBox(height: 24),
        _buildStatsGrid(theme, summary),
        if (severities.isNotEmpty) ...<Widget>[
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final CyberRiskSeverity severity in severities)
                _buildSeverityPill(theme, severity, summary),
            ],
          ),
        ],
        if (categories.isNotEmpty) ...<Widget>[
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Categorie rilevate',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: LiquidColors.ink,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final CyberRiskCategory category in categories)
                _buildCategoryChip(
                  theme,
                  category,
                  summary.categoryCounts[category] ?? 0,
                ),
            ],
          ),
        ],
        if (summary.unanalyzedCount > 0) ...<Widget>[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.72),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.info_outline,
                  size: 17,
                  color: LiquidColors.ink.withValues(alpha: 0.55),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${summary.unanalyzedCount} '
                    '${summary.unanalyzedCount == 1 ? 'post non ancora analizzato' : 'post non ancora analizzati'}'
                    ': l\'analisi viene eseguita alla prossima '
                    'sincronizzazione dei post.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: LiquidColors.ink.withValues(alpha: 0.62),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyState(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: GlassCard(
          radius: 32,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
                child: Icon(icon, size: 30, color: LiquidColors.secondary),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: LiquidColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: LiquidColors.ink.withValues(alpha: 0.62),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewCard(ThemeData theme, CyberRiskSummary summary) {
    final Color overallColor = _riskColor(theme, summary.overall);
    final String activeLabel = switch (summary.overall) {
      CyberRiskSeverity.none => '',
      CyberRiskSeverity.low => 'Basso',
      CyberRiskSeverity.medium => 'Medio',
      CyberRiskSeverity.high => 'Alto',
      CyberRiskSeverity.critical => 'Alto',
    };
    final double fraction = switch (summary.overall) {
      CyberRiskSeverity.none => 0,
      CyberRiskSeverity.low => 0.25,
      CyberRiskSeverity.medium => 0.5,
      CyberRiskSeverity.high => 0.75,
      CyberRiskSeverity.critical => 1,
    };
    return GlassCard(
      radius: 32,
      fillAlpha: 0.56,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Rischio complessivo',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: LiquidColors.ink.withValues(alpha: 0.62),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summary.overall.label,
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: LiquidColors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 32,
                        height: 1.19,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summary.riskyPosts.isEmpty
                          ? 'Nessun post a rischio rilevato'
                          : '${summary.riskyPosts.length} post a rischio '
                                'su ${_posts.length}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: LiquidColors.ink.withValues(alpha: 0.62),
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              LiquidScoreOrb(
                icon: _shieldIcon(summary.overall),
                color: overallColor,
                size: 64,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 20,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Container(
                  height: 10,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                      colors: <Color>[
                        Color(0xFF34D399),
                        Color(0xFFFBBF24),
                        Color(0xFFFB7185),
                      ],
                    ),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x1F0E1220),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment(-1 + 2 * fraction, 0),
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: LiquidColors.cyan, width: 2),
                      boxShadow: const <BoxShadow>[
                        BoxShadow(
                          color: Color(0x290E1220),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              for (final String label in const <String>['Basso', 'Medio', 'Alto'])
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: label == activeLabel
                        ? LiquidColors.ink
                        : LiquidColors.ink.withValues(alpha: 0.62),
                    fontWeight: label == activeLabel
                        ? FontWeight.w700
                        : FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(ThemeData theme, CyberRiskSummary summary) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        const double spacing = 12;
        final int columns = constraints.maxWidth >= 560 ? 4 : 2;
        final double tileWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: <Widget>[
            SizedBox(
              width: tileWidth,
              child: _buildStatTile(
                theme,
                icon: Icons.analytics_outlined,
                label: 'Analizzati',
                value: '${summary.analyzedCount}',
                color: LiquidColors.primary,
                background: LiquidColors.cyan.withValues(alpha: 0.2),
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: _buildStatTile(
                theme,
                icon: Icons.warning_amber_rounded,
                label: 'A rischio',
                value: '${summary.riskyPosts.length}',
                color: const Color(0xFF004C6E),
                background: const Color(0xFFC9E6FF).withValues(alpha: 0.5),
              ),
            ),
            SizedBox(
              width: tileWidth,
              child: _buildStatTile(
                theme,
                icon: Icons.report_rounded,
                label: 'Rischi',
                value: '${summary.riskCount}',
                color: const Color(0xFFBC0B3B),
                background: const Color(0xFFFFDADB).withValues(alpha: 0.6),
              ),
            ),
            if (summary.hasAcceptedRisks)
              SizedBox(
                width: tileWidth,
                child: _buildStatTile(
                  theme,
                  icon: Icons.check_circle_rounded,
                  label: 'Accettati',
                  value: '${summary.acceptedRiskCount}',
                  color: LiquidColors.secondary,
                  background: const Color(0xFFE2DFFF).withValues(alpha: 0.7),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildStatTile(
    ThemeData theme, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required Color background,
  }) {
    return GlassCard(
      radius: 32,
      fillAlpha: 0.56,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: background,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
            child: Icon(icon, size: 22, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  value,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: LiquidColors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                    height: 1.1,
                  ),
                ),
                Text(
                  '$label ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: LiquidColors.ink.withValues(alpha: 0.62),
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeverityPill(
    ThemeData theme,
    CyberRiskSeverity severity,
    CyberRiskSummary summary,
  ) {
    final Color textColor;
    final Color backgroundColor;
    switch (severity) {
      case CyberRiskSeverity.low:
        textColor = LiquidColors.primary;
        backgroundColor = const Color(0xFFC9E6FF).withValues(alpha: 0.45);
      case CyberRiskSeverity.medium:
        textColor = LiquidColors.secondary;
        backgroundColor = const Color(0xFFE2DFFF).withValues(alpha: 0.6);
      case CyberRiskSeverity.high:
        textColor = const Color(0xFFBC0B3B);
        backgroundColor = const Color(0xFFFFDADB).withValues(alpha: 0.6);
      case CyberRiskSeverity.critical:
        textColor = const Color(0xFFBA1A1A);
        backgroundColor = const Color(0xFFFFDADB).withValues(alpha: 0.75);
      case CyberRiskSeverity.none:
        textColor = LiquidColors.inkMuted;
        backgroundColor = Colors.white.withValues(alpha: 0.6);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.85)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x0D0E1220),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Flexible(
            child: Text(
              '${severity.label} ',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: textColor,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          Text(
            '${summary.severityCounts[severity] ?? 0}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(
    ThemeData theme,
    CyberRiskCategory category,
    int count,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.85)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x0D0E1220),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Flexible(
            child: Text(
              category.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: LiquidColors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: theme.textTheme.labelMedium?.copyWith(
              color: LiquidColors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSections(ThemeData theme, CyberRiskSummary summary) {
    final List<Widget> children = <Widget>[];
    final Map<Post, int> postIndexes = <Post, int>{
      for (int index = 0; index < _posts.length; index++) _posts[index]: index,
    };
    if (summary.riskyPosts.isNotEmpty) {
      children.add(
        _buildSectionHeader(
          theme,
          'Post a rischio',
          '${summary.riskyPosts.length}',
        ),
      );
      children.add(const SizedBox(height: 12));
      for (int index = 0; index < summary.riskyPosts.length; index++) {
        if (index > 0) {
          children.add(const SizedBox(height: 16));
        }
        final Post post = summary.riskyPosts[index];
        children.add(
          _buildRiskPostCard(
            theme,
            post,
            postIndexes[post] ?? -1,
            accepted: false,
          ),
        );
      }
    } else if (summary.analyzedCount > 0) {
      final int acceptedCount = summary.acceptedRiskCount;
      children.add(
        GlassCard(
          radius: 32,
          fillAlpha: 0.56,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: LiquidColors.primary.withValues(alpha: 0.14),
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: LiquidColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  acceptedCount == 0
                      ? 'Nessun rischio cyber rilevato nei post analizzati.'
                      : 'Nessun rischio cyber attivo: '
                            '$acceptedCount '
                            '${acceptedCount == 1 ? 'rischio accettato' : 'rischi accettati'}.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: LiquidColors.ink.withValues(alpha: 0.82),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (_showAccepted && summary.acceptedPosts.isNotEmpty) {
      if (children.isNotEmpty) {
        children.add(const SizedBox(height: 24));
      }
      children.add(
        _buildSectionHeader(
          theme,
          'Rischi accettati',
          '${summary.acceptedPosts.length}',
        ),
      );
      children.add(const SizedBox(height: 12));
      for (int index = 0; index < summary.acceptedPosts.length; index++) {
        if (index > 0) {
          children.add(const SizedBox(height: 16));
        }
        final Post post = summary.acceptedPosts[index];
        children.add(
          _buildRiskPostCard(
            theme,
            post,
            postIndexes[post] ?? -1,
            accepted: true,
          ),
        );
      }
    }
    if (summary.safePosts.isNotEmpty) {
      if (children.isNotEmpty) {
        children.add(const SizedBox(height: 24));
      }
      children.add(
        _buildSectionHeader(
          theme,
          'Post senza rischi',
          '${summary.safePosts.length}',
        ),
      );
      children.add(const SizedBox(height: 12));
      for (int index = 0; index < summary.safePosts.length; index++) {
        if (index > 0) {
          children.add(const SizedBox(height: 10));
        }
        children.add(_buildSafePostRow(theme, summary.safePosts[index]));
      }
    }
    return children;
  }

  Widget _buildSectionHeader(ThemeData theme, String title, String count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: LiquidColors.ink,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.62),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.85)),
            ),
            child: Text(
              count,
              style: theme.textTheme.labelMedium?.copyWith(
                color: LiquidColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiskPostCard(
    ThemeData theme,
    Post post,
    int postIndex, {
    required bool accepted,
  }) {
    final CyberRiskAnalysis analysis = post.cyberRiskAnalysis!;
    final CyberRiskSeverity severity = accepted
        ? analysis.maxSeverity
        : analysis.activeSeverity;
    final String caption = post.caption.trim();
    final String summaryText = analysis.summary.trim();
    final int shownRiskCount = accepted
        ? analysis.risks.length
        : analysis.activeRisks.length;
    final int acceptedRiskCount = analysis.acceptedRisks.length;

    return Opacity(
      opacity: accepted ? 0.68 : 1,
      child: GlassCard(
        radius: 32,
        fillAlpha: 0.56,
        padding: EdgeInsets.zero,
        child: Theme(
          data: theme.copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: !accepted,
            shape: const Border(),
            collapsedShape: const Border(),
            backgroundColor: Colors.transparent,
            collapsedBackgroundColor: Colors.transparent,
            iconColor: LiquidColors.ink.withValues(alpha: 0.62),
            collapsedIconColor: LiquidColors.ink.withValues(alpha: 0.62),
            tilePadding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            trailing: accepted ? null : const SizedBox.shrink(),
            leading: _PostThumbnail(post: post, size: 64),
            title: Text(
              caption.isEmpty ? 'Senza caption' : caption,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 15,
                height: 1.35,
                fontStyle: caption.isEmpty ? FontStyle.italic : null,
                color: caption.isEmpty
                    ? LiquidColors.ink.withValues(alpha: 0.55)
                    : LiquidColors.ink,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '${widget.platformLabel} · '
                    '${post.caption.runes.length} caratteri',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: LiquidColors.ink.withValues(alpha: 0.62),
                      fontSize: 13,
                    ),
                  ),
                  if (post.hide) ...<Widget>[
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.visibility_off_outlined,
                          size: 14,
                          color: LiquidColors.ink.withValues(alpha: 0.55),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Nascosto',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: LiquidColors.ink.withValues(alpha: 0.55),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 6),
                  _buildPostRiskPill(
                    theme,
                    severity,
                    shownRiskCount: shownRiskCount,
                    acceptedRiskCount: acceptedRiskCount,
                    accepted: accepted,
                  ),
                  if (accepted) ...<Widget>[
                    const SizedBox(height: 5),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 14,
                          color: LiquidColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Rischio accettato',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: LiquidColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (summaryText.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 5),
                    Text(
                      summaryText,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: LiquidColors.ink.withValues(alpha: 0.62),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            children: <Widget>[
              if (analysis.risks.isEmpty) ...<Widget>[
                GlassCard(
                  radius: 16,
                  blur: 16,
                  fillAlpha: 0.48,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(
                              Icons.info_outline,
                              size: 20,
                              color: LiquidColors.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Nessun dettaglio dei rischi fornito dall\'analisi.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: LiquidColors.ink.withValues(alpha: 0.62),
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (analysis.hasGenericRisk) ...<Widget>[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: analysis.accepted
                              ? Tooltip(
                                  message: 'Revoca accettazione',
                                  child: GlassButton(
                                    onPressed: postIndex < 0
                                        ? null
                                        : () => _setGenericRiskAccepted(
                                            postIndex,
                                            !analysis.accepted,
                                          ),
                                    label: 'Revoca accettazione',
                                    height: 36,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    fontSize: 13,
                                    foregroundColor: LiquidColors.secondary,
                                  ),
                                )
                              : GradientPillButton(
                                  label: 'Accetta rischio',
                                  height: 36,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  fontSize: 13,
                                  tooltip: 'Accetta rischio',
                                  onPressed: postIndex < 0
                                      ? null
                                      : () => _setGenericRiskAccepted(
                                          postIndex,
                                          !analysis.accepted,
                                        ),
                                ),
                        ),
                      ],
                    ],
                  ),
                ),
              ] else
                for (int index = 0; index < analysis.risks.length; index++)
                  if (!analysis.risks[index].accepted ||
                      _showAccepted) ...<Widget>[
                    if (index > 0) const SizedBox(height: 10),
                    _buildRiskEntry(
                      theme,
                      analysis.risks[index],
                      postIndex,
                      index,
                    ),
                  ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPostRiskPill(
    ThemeData theme,
    CyberRiskSeverity severity, {
    required int shownRiskCount,
    required int acceptedRiskCount,
    required bool accepted,
  }) {
    final bool severe =
        severity == CyberRiskSeverity.high ||
        severity == CyberRiskSeverity.critical;
    final Color color = severe || shownRiskCount >= 2
        ? const Color(0xFFBC0B3B)
        : (severity == CyberRiskSeverity.none
              ? LiquidColors.primary
              : LiquidColors.secondary);
    final String label =
        'Rischio ${severity.label}'
        '${shownRiskCount == 0 ? '' : ' · $shownRiskCount ${shownRiskCount == 1 ? 'rischio' : 'rischi'}'}'
        '${!accepted && acceptedRiskCount > 0 ? ' · $acceptedRiskCount ${acceptedRiskCount == 1 ? 'accettato' : 'accettati'}' : ''}';
    return Align(
      alignment: Alignment.centerLeft,
      child: StatusPill(
        label: label,
        color: color,
        compact: true,
      ),
    );
  }

  Widget _buildRiskEntry(
    ThemeData theme,
    CyberRisk risk,
    int postIndex,
    int riskIndex,
  ) {
    final Widget action = risk.accepted
        ? Tooltip(
            message: 'Revoca accettazione',
            child: GlassButton(
              onPressed: postIndex < 0
                  ? null
                  : () => _setRiskAccepted(postIndex, riskIndex, false),
              label: 'Revoca',
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              fontSize: 13,
              foregroundColor: LiquidColors.secondary,
            ),
          )
        : GradientPillButton(
            onPressed: postIndex < 0
                ? null
                : () => _setRiskAccepted(postIndex, riskIndex, true),
            label: 'Accetta rischio',
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            fontSize: 13,
            tooltip: 'Accetta rischio',
          );

    return Opacity(
      opacity: risk.accepted ? 0.68 : 1,
      child: GlassCard(
        radius: 16,
        blur: 16,
        fillAlpha: 0.48,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    _categoryIcon(risk.category),
                    size: 20,
                    color: LiquidColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        risk.category.label,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: LiquidColors.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      if (risk.description.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          risk.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: LiquidColors.ink.withValues(alpha: 0.62),
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (risk.evidence.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              _buildDetailLine(theme, 'Evidenza', risk.evidence),
            ],
            if (risk.recommendation.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              _buildDetailLine(theme, 'Consiglio', risk.recommendation),
            ],
            const SizedBox(height: 10),
            if (risk.accepted)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const Flexible(
                    child: StatusPill(
                      label: 'Rischio accettato',
                      color: LiquidColors.primary,
                      icon: Icons.check_circle_rounded,
                      compact: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  action,
                ],
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[action],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailLine(ThemeData theme, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '$label: ',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: LiquidColors.ink.withValues(alpha: 0.78),
            fontSize: 13,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LiquidColors.ink.withValues(alpha: 0.62),
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSafePostRow(ThemeData theme, Post post) {
    final String caption = post.caption.trim();
    return GlassCard(
      radius: 22,
      blur: 18,
      fillAlpha: 0.5,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: <Widget>[
          _PostThumbnail(post: post, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              caption.isEmpty ? 'Senza caption' : caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontStyle: caption.isEmpty ? FontStyle.italic : null,
                color: caption.isEmpty
                    ? LiquidColors.ink.withValues(alpha: 0.55)
                    : LiquidColors.ink,
              ),
            ),
          ),
          if (post.hide) ...<Widget>[
            const SizedBox(width: 8),
            Icon(
              Icons.visibility_off_outlined,
              size: 14,
              color: LiquidColors.ink.withValues(alpha: 0.55),
            ),
          ],
          const SizedBox(width: 8),
          const Icon(
            Icons.verified_user_outlined,
            size: 17,
            color: LiquidColors.primary,
          ),
          const SizedBox(width: 4),
          Text(
            'Nessun rischio',
            style: theme.textTheme.bodySmall?.copyWith(
              color: LiquidColors.ink.withValues(alpha: 0.62),
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  static Color _riskColor(ThemeData theme, CyberRiskSeverity severity) {
    switch (severity) {
      case CyberRiskSeverity.none:
        return LiquidColors.inkMuted;
      case CyberRiskSeverity.low:
      case CyberRiskSeverity.medium:
        return LiquidColors.amber;
      case CyberRiskSeverity.high:
      case CyberRiskSeverity.critical:
        return LiquidColors.coral;
    }
  }

  static IconData _shieldIcon(CyberRiskSeverity severity) {
    switch (severity) {
      case CyberRiskSeverity.none:
        return Icons.gpp_good_outlined;
      case CyberRiskSeverity.low:
      case CyberRiskSeverity.medium:
        return Icons.shield_outlined;
      case CyberRiskSeverity.high:
      case CyberRiskSeverity.critical:
        return Icons.gpp_bad_outlined;
    }
  }

  static IconData _categoryIcon(CyberRiskCategory category) {
    switch (category) {
      case CyberRiskCategory.personalData:
        return Icons.person_outline;
      case CyberRiskCategory.geolocation:
        return Icons.location_on_outlined;
      case CyberRiskCategory.credentials:
        return Icons.key_outlined;
      case CyberRiskCategory.socialEngineering:
        return Icons.psychology_outlined;
      case CyberRiskCategory.maliciousLinks:
        return Icons.link_rounded;
      case CyberRiskCategory.operationalSecurity:
        return Icons.dns_outlined;
      case CyberRiskCategory.brandReputation:
        return Icons.campaign_outlined;
      case CyberRiskCategory.legalCompliance:
        return Icons.gavel_outlined;
      case CyberRiskCategory.harmfulContent:
        return Icons.warning_amber_rounded;
      case CyberRiskCategory.other:
        return Icons.shield_outlined;
    }
  }
}

class _PostThumbnail extends StatelessWidget {
  const _PostThumbnail({required this.post, required this.size});

  final Post post;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size >= 56 ? 16 : 12),
        color: Colors.white.withValues(alpha: 0.55),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 1,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x140E1220),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Image.memory(
        post.imageBytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
        gaplessPlayback: true,
        errorBuilder:
            (BuildContext context, Object error, StackTrace? stackTrace) {
              return Container(
                width: size,
                height: size,
                color: Colors.white.withValues(alpha: 0.45),
                child: Icon(
                  Icons.broken_image_outlined,
                  color: theme.colorScheme.error,
                  size: size * 0.42,
                ),
              );
            },
      ),
    );
  }
}
