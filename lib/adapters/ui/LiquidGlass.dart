import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

/// Palette del design system "AdsZero Liquid Glass 26".
class LiquidColors {
  const LiquidColors._();

  static const Color ink = Color(0xFF0E1220);
  static const Color inkMuted = Color(0xFF6E7881);
  static const Color surface = Color(0xFFFAF8FF);
  static const Color primary = Color(0xFF006591);
  static const Color cyan = Color(0xFF0EA5E9);
  static const Color indigo = Color(0xFF4F46E5);
  static const Color secondary = Color(0xFF4B41E1);
  static const Color mint = Color(0xFF10B981);
  static const Color amber = Color(0xFFF59E0B);
  static const Color coral = Color(0xFFF43F5E);
  static const Color outlineVariant = Color(0xFFBEC8D2);

  /// Gradiente liquido per azioni primarie e stati attivi.
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[Color(0xFF0EA5E9), Color(0xFF4F46E5)],
  );
}

/// Varianti dello sfondo liquido.
enum LiquidBackdropVariant { standard, wizard }

/// Sfondo luminoso con gradiente fluido e orb sfumati.
class LiquidBackdrop extends StatelessWidget {
  const LiquidBackdrop({
    super.key,
    required this.child,
    this.variant = LiquidBackdropVariant.standard,
  });

  final Widget child;
  final LiquidBackdropVariant variant;

  @override
  Widget build(BuildContext context) {
    final bool wizard = variant == LiquidBackdropVariant.wizard;
    final List<Color> colors = wizard
        ? const <Color>[
            Color(0xFFFFF1EB),
            Color(0xFFFCE7F3),
            Color(0xFFEDE9FE),
            Color(0xFFE0F2FE),
            Color(0xFFDCFCE7),
          ]
        : const <Color>[
            Color(0xFFFFF1EB),
            Color(0xFFFCE7F3),
            Color(0xFFEDE9FE),
            Color(0xFFE0F2FE),
            Color(0xFFD1FAE5),
          ];
    const List<double> stops = <double>[0, 0.28, 0.58, 0.82, 1];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final double height = constraints.maxHeight;
        final double unit = width > 820 ? 820 : width;
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                  stops: stops,
                ),
              ),
            ),
            LiquidOrb(
              left: -unit * 0.2,
              top: -unit * 0.18,
              size: unit * 0.68,
              color: const Color(0xFFFFCBB2),
              opacity: 0.85,
            ),
            LiquidOrb(
              right: -unit * 0.25,
              top: height * 0.05,
              size: unit * 0.78,
              color: const Color(0xFFFFB6D5),
              opacity: 0.78,
            ),
            LiquidOrb(
              right: -unit * 0.2,
              top: height * 0.4,
              size: unit * 0.72,
              color: const Color(0xFFC4B5FD),
              opacity: 0.7,
            ),
            LiquidOrb(
              left: -unit * 0.25,
              top: height * 0.58,
              size: unit * 0.82,
              color: const Color(0xFFA5F3FC),
              opacity: 0.75,
            ),
            LiquidOrb(
              left: unit * 0.12,
              bottom: -unit * 0.28,
              size: unit * 0.82,
              color: const Color(0xFFA7F3D0),
              opacity: 0.78,
            ),
            child,
          ],
        );
      },
    );
  }
}

/// Orb luminoso usato come elemento decorativo dello sfondo.
class LiquidOrb extends StatelessWidget {
  const LiquidOrb({
    super.key,
    this.left,
    this.right,
    this.top,
    this.bottom,
    required this.size,
    required this.color,
    required this.opacity,
  });

  final double? left;
  final double? right;
  final double? top;
  final double? bottom;
  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
      width: size,
      height: size,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: <Color>[
                color.withValues(alpha: opacity),
                color.withValues(alpha: opacity * 0.55),
                color.withValues(alpha: 0),
              ],
              stops: const <double>[0, 0.55, 1],
            ),
          ),
        ),
      ),
    );
  }
}

/// Card in vetro smerigliato con blur, bordo speculare e ombra morbida.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 32,
    this.blur = 26,
    this.fillAlpha = 0.56,
    this.onTap,
    this.onLongPress,
    this.borderRadiusOverride,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final double fillAlpha;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius? borderRadiusOverride;

  @override
  Widget build(BuildContext context) {
    final BorderRadius borderRadius =
        borderRadiusOverride ?? BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x140E1220),
            blurRadius: 32,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Material(
            color: Colors.transparent,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Colors.white.withValues(alpha: fillAlpha + 0.08),
                    Colors.white.withValues(alpha: fillAlpha - 0.1),
                  ],
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
              ),
              child: InkWell(
                borderRadius: borderRadius,
                onTap: onTap,
                onLongPress: onLongPress,
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Capsula in vetro per pillole, chip, pulsanti secondari e header.
class GlassPill extends StatelessWidget {
  const GlassPill({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.fillAlpha = 0.62,
    this.blur = 18,
    this.onTap,
    this.borderRadius,
    this.boxShadow = const <BoxShadow>[
      BoxShadow(color: Color(0x0D0E1220), blurRadius: 18, offset: Offset(0, 8)),
    ],
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double fillAlpha;
  final double blur;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;
  final List<BoxShadow> boxShadow;

  @override
  Widget build(BuildContext context) {
    final BorderRadius shape = borderRadius ?? BorderRadius.circular(999);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: boxShadow),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Material(
            color: Colors.transparent,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: shape,
                color: Colors.white.withValues(alpha: fillAlpha),
                border: Border.all(color: Colors.white.withValues(alpha: 0.85)),
              ),
              child: InkWell(
                borderRadius: shape,
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Header flottante in vetro con pulsante indietro, titolo e azioni.
class LiquidHeader extends StatelessWidget {
  const LiquidHeader({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.actions = const <Widget>[],
    this.centerTitle = false,
    this.titleStyle,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool centerTitle;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? subtitle = this.subtitle;
    final TextAlign alignment = centerTitle
        ? TextAlign.center
        : TextAlign.start;
    final Widget titleBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centerTitle
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: alignment,
          style:
              titleStyle ??
              theme.textTheme.headlineSmall?.copyWith(
                color: LiquidColors.ink,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
        ),
        if (subtitle != null && subtitle.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: alignment,
              style: theme.textTheme.labelSmall?.copyWith(
                color: LiquidColors.ink.withValues(alpha: 0.6),
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
                letterSpacing: 0.1,
              ),
            ),
          ),
      ],
    );

    return GlassPill(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      fillAlpha: 0.55,
      child: Row(
        children: <Widget>[
          if (leading != null) ...<Widget>[leading!, const SizedBox(width: 8)],
          Expanded(
            child: centerTitle && actions.isEmpty
                ? Center(child: titleBlock)
                : titleBlock,
          ),
          for (final Widget action in actions)
            Padding(padding: const EdgeInsets.only(left: 4), child: action),
        ],
      ),
    );
  }
}

/// Pulsante circolare in vetro con tooltip.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.size = 40,
    this.color,
    this.badgeCount = 0,
  });

  final Widget icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final Color? color;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final Widget button = GlassPill(
      padding: EdgeInsets.zero,
      fillAlpha: 0.5,
      child: SizedBox(
        width: size,
        height: size,
        child: IconButton(
          padding: EdgeInsets.zero,
          iconSize: 20,
          color: color ?? LiquidColors.ink,
          disabledColor: LiquidColors.ink.withValues(alpha: 0.3),
          tooltip: tooltip,
          onPressed: onPressed,
          icon: icon,
        ),
      ),
    );
    if (badgeCount <= 0) {
      return button;
    }
    // Il badge sta fuori dal ClipRRect del GlassPill: dentro il cerchio
    // verrebbe tagliato sui lati quando il conteggio ha più cifre.
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        button,
        Positioned(
          top: 4,
          right: 0,
          child: IgnorePointer(child: _CountBadge(count: badgeCount)),
        ),
      ],
    );
  }
}

/// Badge rosso con conteggio, a pillola per restare leggibile con più cifre.
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final String label = count > 999 ? '999+' : '$count';
    return Container(
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFBC0B3B),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          height: 1,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Pulsante indietro circolare in vetro compatibile con `pageBack()`.
class GlassBackButton extends StatelessWidget {
  const GlassBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassPill(
      padding: EdgeInsets.zero,
      fillAlpha: 0.5,
      child: SizedBox(
        width: 40,
        height: 40,
        child: IconButton(
          padding: EdgeInsets.zero,
          iconSize: 19,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: LiquidColors.ink,
          ),
        ),
      ),
    );
  }
}

/// Pulsante primario a capsula con gradiente cyan-to-indigo.
class GradientPillButton extends StatelessWidget {
  const GradientPillButton({
    super.key,
    required this.label,
    this.icon,
    this.iconAfter = false,
    this.onPressed,
    this.height = 48,
    this.padding = const EdgeInsets.symmetric(horizontal: 18),
    this.tooltip,
    this.fontSize = 15,
  });

  final String label;
  final IconData? icon;
  final bool iconAfter;
  final VoidCallback? onPressed;
  final double height;
  final EdgeInsets padding;
  final String? tooltip;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final TextStyle style =
        Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: fontSize,
        ) ??
        TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: fontSize,
        );
    final Widget iconWidget = icon == null
        ? const SizedBox.shrink()
        : Icon(icon, size: 18, color: Colors.white);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool bounded =
            constraints.hasBoundedWidth && constraints.maxWidth.isFinite;
        final Widget labelWidget = Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        );
        final Widget content = DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LiquidColors.accentGradient,
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x3D0EA5E9),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
              BoxShadow(
                color: Color(0x334F46E5),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: enabled ? onPressed : null,
              child: Container(
                height: height,
                padding: padding,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (icon != null && !iconAfter) ...<Widget>[
                      iconWidget,
                      const SizedBox(width: 8),
                    ],
                    if (bounded) Flexible(child: labelWidget) else labelWidget,
                    if (icon != null && iconAfter) ...<Widget>[
                      const SizedBox(width: 8),
                      iconWidget,
                    ],
                  ],
                ),
              ),
            ),
          ),
        );

        final Widget wrapped = Opacity(
          opacity: enabled ? 1 : 0.5,
          child: content,
        );
        if (tooltip == null) {
          return wrapped;
        }
        return Tooltip(message: tooltip!, child: wrapped);
      },
    );
  }
}

/// Pulsante secondario a capsula in vetro.
class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.label,
    this.icon,
    this.iconAfter = false,
    this.onPressed,
    this.height = 48,
    this.padding = const EdgeInsets.symmetric(horizontal: 18),
    this.foregroundColor = LiquidColors.ink,
    this.fontSize = 15,
  });

  final String label;
  final IconData? icon;
  final bool iconAfter;
  final VoidCallback? onPressed;
  final double height;
  final EdgeInsets padding;
  final Color foregroundColor;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final Color color = enabled
        ? foregroundColor
        : foregroundColor.withValues(alpha: 0.4);
    final TextStyle style =
        Theme.of(context).textTheme.labelLarge?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: fontSize,
        ) ??
        TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: fontSize,
        );
    final Widget iconWidget = icon == null
        ? const SizedBox.shrink()
        : Icon(icon, size: 18, color: color);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool bounded =
            constraints.hasBoundedWidth && constraints.maxWidth.isFinite;
        final Widget labelWidget = Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        );
        return Opacity(
          opacity: enabled ? 1 : 0.55,
          child: GlassPill(
            padding: EdgeInsets.zero,
            fillAlpha: 0.58,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: enabled ? onPressed : null,
              child: Container(
                height: height,
                padding: padding,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (icon != null && !iconAfter) ...<Widget>[
                      iconWidget,
                      const SizedBox(width: 8),
                    ],
                    if (bounded) Flexible(child: labelWidget) else labelWidget,
                    if (icon != null && iconAfter) ...<Widget>[
                      const SizedBox(width: 8),
                      iconWidget,
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Pulsante "goccia" chiaro con bordo cyan (es. "＋ Nuovo brand").
class DropletButton extends StatelessWidget {
  const DropletButton({
    super.key,
    required this.label,
    this.onPressed,
    this.height = 34,
    this.padding = const EdgeInsets.symmetric(horizontal: 12),
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final TextStyle style =
        Theme.of(context).textTheme.labelMedium?.copyWith(
          color: LiquidColors.primary,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ) ??
        const TextStyle(
          color: LiquidColors.primary,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        );
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x380EA5E9),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Material(
              color: Colors.transparent,
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[Color(0xE6FFFFFF), Color(0xFFE0F4FF)],
                  ),
                  border: Border.all(
                    color: LiquidColors.cyan.withValues(alpha: 0.25),
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: enabled ? onPressed : null,
                  child: Container(
                    height: height,
                    padding: padding,
                    alignment: Alignment.center,
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Entry della dock di navigazione inferiore.
class LiquidDockEntry {
  const LiquidDockEntry({
    required this.label,
    required this.icon,
    this.active = false,
    this.badgeCount = 0,
    this.onTap,
    this.tooltip,
  });

  final String label;
  final IconData icon;
  final bool active;
  final int badgeCount;
  final VoidCallback? onTap;
  final String? tooltip;
}

/// Dock di navigazione flottante in vetro (Brand / Rischi / Post / Altro).
class LiquidDock extends StatelessWidget {
  const LiquidDock({super.key, required this.entries});

  final List<LiquidDockEntry> entries;

  @override
  Widget build(BuildContext context) {
    return GlassPill(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      fillAlpha: 0.55,
      blur: 28,
      boxShadow: const <BoxShadow>[
        BoxShadow(
          color: Color(0x1A0E1220),
          blurRadius: 32,
          offset: Offset(0, 14),
        ),
      ],
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: <Widget>[
          for (final LiquidDockEntry entry in entries)
            _LiquidDockItem(entry: entry),
        ],
      ),
    );
  }
}

class _LiquidDockItem extends StatelessWidget {
  const _LiquidDockItem({required this.entry});

  final LiquidDockEntry entry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = entry.active
        ? Colors.white
        : LiquidColors.ink.withValues(alpha: 0.66);
    final Widget icon = Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Icon(entry.icon, size: 21, color: color),
        if (entry.badgeCount > 0)
          Positioned(
            top: -4,
            right: -10,
            child: _CountBadge(count: entry.badgeCount),
          ),
      ],
    );
    final Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        icon,
        const SizedBox(height: 2),
        Text(
          entry.label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 10.5,
            letterSpacing: 0.1,
          ),
        ),
      ],
    );
    Widget item;
    if (entry.active) {
      item = Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LiquidColors.accentGradient,
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x330EA5E9),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: content,
      );
    } else {
      item = InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: entry.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: content,
        ),
      );
    }
    if (entry.tooltip != null) {
      item = Tooltip(message: entry.tooltip!, child: item);
    }
    return item;
  }
}

/// Capsula di stato pastello (rischio, ok, accettato, ecc.).
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.dot = false,
    this.compact = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool dot;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: color,
      fontWeight: FontWeight.w700,
      fontSize: compact ? 11 : 12,
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool bounded =
            constraints.hasBoundedWidth && constraints.maxWidth.isFinite;
        final Widget labelText = Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: labelStyle,
        );
        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: 12,
            vertical: compact ? 4 : 6,
          ),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: color.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (dot) ...<Widget>[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              if (icon != null) ...<Widget>[
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 5),
              ],
              if (bounded) Flexible(child: labelText) else labelText,
            ],
          ),
        );
      },
    );
  }
}

/// Orb lucido con icona e punteggio (es. rischio complessivo).
class LiquidScoreOrb extends StatelessWidget {
  const LiquidScoreOrb({
    super.key,
    required this.icon,
    this.label,
    this.color = LiquidColors.amber,
    this.size = 76,
  });

  final IconData icon;
  final String? label;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Color light = Color.lerp(color, Colors.white, 0.52)!;
    final Color dark = Color.lerp(color, Colors.black, 0.16)!;
    final String? label = this.label;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.38, -0.45),
          radius: 1.05,
          colors: <Color>[light, color, dark],
          stops: const <double>[0, 0.58, 1],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.72),
          width: 1,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: color.withValues(alpha: 0.36),
            blurRadius: size * 0.34,
            offset: Offset(0, size * 0.13),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: size * (label == null || label.isEmpty ? 0.5 : 0.3),
              color: label == null || label.isEmpty
                  ? Colors.white
                  : LiquidColors.ink.withValues(alpha: 0.82),
            ),
            if (label != null && label.isNotEmpty) ...<Widget>[
              const SizedBox(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: LiquidColors.ink.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w800,
                    fontSize: size >= 72 ? 11 : 9.5,
                    height: 1.1,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tema Material coerente con il design system Liquid Glass.
class LiquidGlassTheme {
  const LiquidGlassTheme._();

  static ThemeData light() {
    final ColorScheme seed = ColorScheme.fromSeed(
      seedColor: LiquidColors.cyan,
      brightness: Brightness.light,
    );
    final ColorScheme scheme = seed.copyWith(
      primary: LiquidColors.primary,
      onPrimary: Colors.white,
      primaryContainer: LiquidColors.cyan,
      onPrimaryContainer: const Color(0xFF003751),
      secondary: LiquidColors.secondary,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFE2DFFF),
      onSecondaryContainer: const Color(0xFF0F0069),
      tertiary: const Color(0xFFBC0B3B),
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFFFF697B),
      onTertiaryContainer: const Color(0xFF6C001D),
      error: const Color(0xFFBA1A1A),
      onError: Colors.white,
      errorContainer: const Color(0xFFFFDAD6),
      onErrorContainer: const Color(0xFF93000A),
      surface: LiquidColors.surface,
      onSurface: LiquidColors.ink,
      onSurfaceVariant: const Color(0xFF3E4850),
      outline: const Color(0xFF6E7881),
      outlineVariant: LiquidColors.outlineVariant,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF3F2FF),
      surfaceContainer: const Color(0xFFEBEDFF),
      surfaceContainerHigh: const Color(0xFFE4E7FC),
      surfaceContainerHighest: const Color(0xFFDFE1F6),
    );

    final ThemeData base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: LiquidColors.surface,
      fontFamily: 'Inter',
    );
    final TextTheme baseText = base.textTheme.apply(
      bodyColor: LiquidColors.ink,
      displayColor: LiquidColors.ink,
    );
    final TextTheme textTheme = baseText.copyWith(
      displayLarge: baseText.displayLarge?.copyWith(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.9,
      ),
      displayMedium: baseText.displayMedium?.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.19,
        letterSpacing: -0.8,
      ),
      displaySmall: baseText.displaySmall?.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.19,
        letterSpacing: -0.8,
      ),
      headlineLarge: baseText.headlineLarge?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.21,
        letterSpacing: -0.56,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.27,
        letterSpacing: -0.4,
      ),
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.33,
        letterSpacing: -0.18,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.27,
        letterSpacing: -0.33,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.28,
      ),
      titleSmall: baseText.titleSmall?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      bodyLarge: baseText.bodyLarge?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w400,
        height: 1.41,
        letterSpacing: -0.08,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.4,
      ),
      bodySmall: baseText.bodySmall?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.38,
        letterSpacing: 0.06,
        color: LiquidColors.ink.withValues(alpha: 0.62),
      ),
      labelLarge: baseText.labelLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.33,
      ),
      labelMedium: baseText.labelMedium?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        height: 1.23,
      ),
      labelSmall: baseText.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        height: 1.27,
        letterSpacing: 0.22,
      ),
    );

    final OutlineInputBorder roundedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(26),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.8)),
    );
    final OutlineInputBorder focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(26),
      borderSide: const BorderSide(color: LiquidColors.cyan, width: 1.6),
    );

    return base.copyWith(
      textTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.55),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        labelStyle: TextStyle(
          color: LiquidColors.ink.withValues(alpha: 0.72),
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: const TextStyle(
          color: LiquidColors.primary,
          fontWeight: FontWeight.w700,
        ),
        hintStyle: TextStyle(color: LiquidColors.ink.withValues(alpha: 0.42)),
        prefixIconColor: LiquidColors.primary,
        suffixIconColor: LiquidColors.ink.withValues(alpha: 0.65),
        helperStyle: TextStyle(
          color: LiquidColors.ink.withValues(alpha: 0.56),
          fontSize: 12.5,
        ),
        errorStyle: const TextStyle(
          color: Color(0xFFBA1A1A),
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        border: roundedBorder,
        enabledBorder: roundedBorder,
        disabledBorder: roundedBorder,
        focusedBorder: focusedBorder,
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(26),
          borderSide: const BorderSide(color: Color(0xFFBA1A1A)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(26),
          borderSide: const BorderSide(color: Color(0xFFBA1A1A), width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: LiquidColors.cyan,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: LiquidColors.ink,
          backgroundColor: Colors.white.withValues(alpha: 0.58),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.86)),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: LiquidColors.primary,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: LiquidColors.ink),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.94),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(32),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.9)),
        ),
        titleTextStyle: const TextStyle(
          color: LiquidColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: TextStyle(
          color: LiquidColors.ink.withValues(alpha: 0.78),
          fontSize: 15,
          height: 1.42,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: LiquidColors.ink.withValues(alpha: 0.92),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.all(16),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: LiquidColors.cyan,
        linearTrackColor: Colors.white.withValues(alpha: 0.45),
      ),
    );
  }
}
