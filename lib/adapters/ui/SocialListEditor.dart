import 'package:material_ui/material_ui.dart';

import '../../core/AnalisiCrescita/ReputationRisk/CyberRisk.dart';
import '../../core/AnalisiCrescita/ReputationRisk/CyberRiskSummary.dart';
import '../../core/Fondazione/SocialAccount/Social.dart';
import '../../core/Fondazione/SocialAccount/SocialPlatform.dart';
import '../../core/Fondazione/SocialCollection/Post.dart';
import 'LiquidGlass.dart';
import 'SocialPresentation.dart';

/// Lista CRUD dei social con pulsanti di aggiunta, modifica ed eliminazione.
class SocialListEditor extends StatelessWidget {
  const SocialListEditor({
    super.key,
    required this.socials,
    required this.onAdd,
    required this.onEdit,
    required this.onRemove,
    this.onManagePosts,
    this.enabled = true,
    this.emptyMessage = 'Nessun social configurato.',
    this.showAddButton = true,
    this.showRowActions = true,
    this.showPostsMeta = true,
  });

  final List<Social> socials;
  final VoidCallback? onAdd;
  final ValueChanged<int>? onEdit;
  final ValueChanged<int>? onRemove;

  /// Invocata per gestire i post del social all'indice indicato.
  final ValueChanged<int>? onManagePosts;
  final bool enabled;
  final String emptyMessage;
  final bool showAddButton;
  final bool showRowActions;
  final bool showPostsMeta;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (socials.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              emptyMessage,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LiquidColors.ink.withValues(alpha: 0.6),
              ),
            ),
          )
        else
          for (int index = 0; index < socials.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildSocialRow(theme, index, socials[index]),
            ),
        if (showAddButton) ...<Widget>[
          const SizedBox(height: 4),
          GlassButton(
            onPressed: enabled ? onAdd : null,
            icon: Icons.add_rounded,
            label: 'Aggiungi social',
            foregroundColor: LiquidColors.primary,
            height: 50,
          ),
        ],
      ],
    );
  }

  Widget _buildSocialRow(ThemeData theme, int index, Social social) {
    final String? identifier = socialAccountIdentifier(social);
    final int postCount = social.posts.where((Post post) => !post.hide).length;
    final String postsLabel = postCount == 0
        ? 'Nessun post'
        : (postCount == 1 ? '1 post' : '$postCount post');
    final int riskyCount = CyberRiskSummary.riskyPostCount(social.posts);
    CyberRiskSeverity severity = CyberRiskSeverity.none;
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
    final bool hasRisks = riskyCount > 0;
    final bool severe =
        severity == CyberRiskSeverity.high ||
        severity == CyberRiskSeverity.critical;
    final Color statusColor = !hasRisks
        ? LiquidColors.primary
        : (severe ? const Color(0xFFBC0B3B) : LiquidColors.secondary);
    final String statusLabel = hasRisks
        ? '$riskyCount ${riskyCount == 1 ? 'rischio' : 'rischi'}'
        : 'Tutto ok';

    if (!showRowActions) {
      final VoidCallback? openPosts =
          enabled && onManagePosts != null ? () => onManagePosts!(index) : null;
      return GlassCard(
        radius: 32,
        fillAlpha: 0.54,
        padding: const EdgeInsets.all(16),
        onTap: openPosts,
        child: Row(
          children: <Widget>[
            _SocialPlatformIcon(platform: social.platform),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    socialPlatformLabel(social),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: LiquidColors.ink,
                      height: 1.2,
                    ),
                  ),
                  if (identifier != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      identifier,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: LiquidColors.ink.withValues(alpha: 0.6),
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusPill(
              label: statusLabel,
              color: statusColor,
              compact: true,
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: 'Gestisci post',
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: openPosts,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: LiquidColors.ink.withValues(alpha: 0.62),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return GlassCard(
      radius: 32,
      fillAlpha: 0.54,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: <Widget>[
          _SocialPlatformIcon(platform: social.platform),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  socialPlatformLabel(social),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: LiquidColors.ink,
                    height: 1.2,
                  ),
                ),
                if (identifier != null)
                  Text(
                    identifier,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: LiquidColors.ink.withValues(alpha: 0.6),
                      fontSize: 13,
                    ),
                  ),
                if (showPostsMeta) ...<Widget>[
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        postsLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: LiquidColors.ink.withValues(alpha: 0.56),
                        ),
                      ),
                      if (hasRisks)
                        StatusPill(
                          label: statusLabel,
                          color: statusColor,
                          compact: true,
                        )
                      else if (social.posts.isNotEmpty)
                        const StatusPill(
                          label: 'Tutto ok',
                          color: LiquidColors.primary,
                          compact: true,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Gestisci post',
            onPressed: enabled && onManagePosts != null
                ? () => onManagePosts!(index)
                : null,
            icon: const Icon(Icons.photo_library_outlined),
            iconSize: 17,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.52),
              foregroundColor: LiquidColors.ink.withValues(alpha: 0.72),
              shape: const CircleBorder(),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          const SizedBox(width: 3),
          IconButton(
            tooltip: 'Modifica social',
            onPressed: enabled && onEdit != null ? () => onEdit!(index) : null,
            icon: const Icon(Icons.edit_outlined),
            iconSize: 17,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.52),
              foregroundColor: LiquidColors.ink.withValues(alpha: 0.72),
              shape: const CircleBorder(),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          const SizedBox(width: 3),
          IconButton(
            tooltip: 'Elimina social',
            onPressed: enabled && onRemove != null
                ? () => onRemove!(index)
                : null,
            icon: const Icon(Icons.delete_outline),
            iconSize: 17,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.52),
              foregroundColor: const Color(0xFFBA1A1A),
              shape: const CircleBorder(),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
    );
  }
}

class _SocialPlatformIcon extends StatelessWidget {
  const _SocialPlatformIcon({required this.platform});

  final SocialPlatform? platform;

  @override
  Widget build(BuildContext context) {
    IconData? icon;
    String? letter;
    List<Color> colors = const <Color>[
      Color(0xFF0EA5E9),
      Color(0xFF4F46E5),
    ];
    switch (platform) {
      case SocialPlatform.instagram:
        icon = Icons.camera_alt_rounded;
        colors = const <Color>[
          Color(0xFFF58529),
          Color(0xFFDD2A7B),
          Color(0xFF8134AF),
        ];
      case SocialPlatform.facebook:
        letter = 'f';
        colors = const <Color>[Color(0xFF1877F2), Color(0xFF0A66C2)];
      case SocialPlatform.linkedin:
        letter = 'in';
        colors = const <Color>[Color(0xFF0EA5E9), Color(0xFF0A66C2)];
      case SocialPlatform.x:
        letter = 'X';
        colors = const <Color>[Color(0xFF171B29), Color(0xFF0E1220)];
      case null:
        icon = Icons.public_rounded;
        break;
    }

    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.6),
          width: 1,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.last.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: letter != null
          ? Text(
              letter,
              style: TextStyle(
                color: Colors.white,
                fontSize: letter == 'in' ? 18 : 22,
                fontWeight: FontWeight.w800,
                letterSpacing: letter == 'in' ? -0.5 : 0,
                height: 1,
              ),
            )
          : Icon(icon, color: Colors.white, size: 22),
    );
  }
}
