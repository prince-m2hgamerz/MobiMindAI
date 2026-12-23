import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Inherited toggle that disables GPU `BackdropFilter` blur passes and raises
/// surface opacity when the user enables **Reduce transparency** or when
/// Android reports thermal throttling (`thermalStatus >= 2`).
class GlassEffectsScope extends InheritedWidget {
  const GlassEffectsScope({
    super.key,
    required this.reduceTransparency,
    required super.child,
  });

  final bool reduceTransparency;

  static bool shouldReduce(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<GlassEffectsScope>()
            ?.reduceTransparency ??
        false;
  }

  @override
  bool updateShouldNotify(GlassEffectsScope oldWidget) =>
      oldWidget.reduceTransparency != reduceTransparency;
}

/// Atmospheric wallpaper backdrop providing soft warm & cool diffused orbs
/// behind translucent Apple iOS 26 Liquid Glass surfaces.
///
/// Wrapped in a [RepaintBoundary] so scrolling content never forces the
/// backdrop gradients to repaint.
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.background),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                isComplex: true,
                willChange: false,
                painter: _AmbientOrbsPainter(
                  warm: context.glassOrbWarm,
                  cool: context.glassOrbCool,
                  sand: context.glassOrbSand,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _AmbientOrbsPainter extends CustomPainter {
  const _AmbientOrbsPainter({
    required this.warm,
    required this.cool,
    required this.sand,
  });

  final Color warm;
  final Color cool;
  final Color sand;

  @override
  void paint(Canvas canvas, Size size) {
    void orb(Offset center, double radius, Color color) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    final shortest = size.shortestSide;
    orb(Offset(size.width * 0.14, size.height * 0.06), shortest * 0.78, warm);
    orb(Offset(size.width * 0.92, size.height * 0.22), shortest * 0.72, cool);
    orb(Offset(size.width * 0.45, size.height * 0.92), shortest * 0.80, sand);
  }

  @override
  bool shouldRepaint(_AmbientOrbsPainter oldDelegate) =>
      oldDelegate.warm != warm ||
      oldDelegate.cool != cool ||
      oldDelegate.sand != sand;
}

/// Tactile Apple iOS-style subtle spring press scale feedback.
class _IosPressScale extends StatefulWidget {
  const _IosPressScale({
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.scale = 0.972,
    this.semanticLabel,
    this.borderRadius,
    this.circle = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final String? semanticLabel;
  final BorderRadius? borderRadius;
  final bool circle;

  @override
  State<_IosPressScale> createState() => _IosPressScaleState();
}

class _IosPressScaleState extends State<_IosPressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null && widget.onLongPress == null) {
      return widget.semanticLabel == null
          ? widget.child
          : Semantics(
              label: widget.semanticLabel,
              container: true,
              child: widget.child,
            );
    }

    return Semantics(
      label: widget.semanticLabel,
      button: widget.onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedScale(
          scale: _pressed ? widget.scale : 1.0,
          duration: Duration(milliseconds: _pressed ? 80 : 180),
          curve: _pressed ? Curves.easeOut : Curves.easeOutCubic,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Fast, luminous Apple iOS 26 Liquid Glass surface.
///
/// By default [useBlur] is `false` so buttons, pills, and headers render with
/// crisp multi-stop translucent sheen, luminous top-edge specular borders, and
/// whisper-soft shadows at a locked 60–120 fps on Android without expensive
/// per-element GPU `BackdropFilter` readbacks.
///
/// Set [useBlur] to `true` ONLY on the few persistent floating overlays
/// (such as [LiquidGlassTabBar], [ChatComposer], and wide side navigation),
/// which are wrapped in a [RepaintBoundary] and use a calibrated light sigma.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = AppRadius.xl,
    this.blur = 14,
    this.useBlur = false,
    this.padding = EdgeInsets.zero,
    this.tintColor,
    this.borderColor,
    this.onTap,
    this.semanticLabel,
    this.showShadow = true,
    this.borderWidth = 0.85,
    this.circle = false,
  });

  final Widget child;
  final double radius;
  final double blur;
  final bool useBlur;
  final EdgeInsetsGeometry padding;
  final Color? tintColor;
  final Color? borderColor;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool showShadow;
  final double borderWidth;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final reduceEffects = GlassEffectsScope.shouldReduce(context);
    final effectiveBlur = useBlur && !reduceEffects && blur > 0;
    final fill = tintColor ??
        (reduceEffects
            ? (isDark ? const Color(0xFF1C1C22) : const Color(0xFFFFFFFF))
            : (effectiveBlur ? context.glassFill : context.glassFillStrong));
    final br = circle ? BorderRadius.circular(999) : BorderRadius.circular(radius);

    final topRim = borderColor ?? context.glassRimBright;
    final sheen = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.alphaBlend(
          Colors.white.withValues(alpha: isDark ? 0.08 : 0.34),
          fill,
        ),
        fill,
      ],
    );

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        gradient: sheen,
        border: Border.all(
          color: borderColor ??
              (isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : Colors.white.withValues(alpha: 0.92)),
          width: borderWidth,
        ),
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          // Subtle inner luminous specular highlight along the top edge (iOS 26 cue).
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 0.85,
            child: IgnorePointer(
              child: FractionallySizedBox(
                widthFactor: circle ? 0.56 : 0.78,
                alignment: Alignment.center,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        topRim.withValues(alpha: 0),
                        topRim.withValues(alpha: isDark ? 0.36 : 0.95),
                        topRim.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );

    if (effectiveBlur) {
      final sigma = blur.clamp(0.0, 14.0);
      surface = ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: surface,
        ),
      );
    }

    final framed = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: context.glassShadow,
                  blurRadius: isDark ? 18 : 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: surface,
    );

    return _IosPressScale(
      onTap: onTap,
      scale: circle ? 0.92 : 0.975,
      semanticLabel: semanticLabel,
      borderRadius: br,
      circle: circle,
      child: framed,
    );
  }
}

/// High-performance Apple iOS grouped inset Liquid Glass card for scrolling
/// lists — zero GPU blur pass, single whisper shadow, crisp specular edge,
/// and subtle iOS press scale when tappable.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.onLongPress,
    this.color,
    this.borderColor,
    this.radius = AppRadius.lg,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? color;
  final Color? borderColor;
  final double radius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final br = BorderRadius.circular(radius);
    final baseFill = color ??
        (isDark
            ? const Color(0xFF17171C).withValues(alpha: 0.90)
            : const Color(0xFFFFFFFF).withValues(alpha: 0.90));
    final edgeColor = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.09)
            : Colors.white.withValues(alpha: 0.95));

    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.03),
            blurRadius: 7,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: baseFill,
        shape: RoundedRectangleBorder(
          borderRadius: br,
          side: BorderSide(color: edgeColor, width: 0.85),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );

    return _IosPressScale(
      onTap: onTap,
      onLongPress: onLongPress,
      scale: 0.984,
      semanticLabel: semanticLabel,
      borderRadius: br,
      child: card,
    );
  }
}

/// Circular translucent iOS 26 glass action button with optional badge.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badge = 0,
    this.badgeColor,
    this.size = 40,
    this.iconSize = 19,
    this.iconColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final int badge;
  final Color? badgeColor;
  final double size;
  final double iconSize;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          GlassSurface(
            circle: true,
            useBlur: false,
            showShadow: true,
            onTap: onTap,
            semanticLabel: tooltip,
            child: SizedBox.square(
              dimension: size,
              child: Icon(
                icon,
                size: iconSize,
                color: iconColor ?? colors.ink,
              ),
            ),
          ),
          if (badge > 0)
            Positioned(
              top: -2,
              right: -2,
              child: IgnorePointer(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 18),
                  height: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeColor ?? colors.accent,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: colors.background, width: 1.5),
                  ),
                  child: Text(
                    badge > 99 ? '99+' : '$badge',
                    style: TextStyle(
                      fontFamily: AppTheme.fontSans,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: colors.onAccent,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Smooth sliding Apple iOS Liquid Glass segmented control.
class GlassSegmentedControl<T> extends StatelessWidget {
  const GlassSegmentedControl({
    super.key,
    required this.values,
    required this.selected,
    required this.labelBuilder,
    required this.onChanged,
    this.iconBuilder,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelBuilder;
  final IconData Function(T value)? iconBuilder;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.isDark;
    final idx = values.indexOf(selected).clamp(0, values.length - 1);
    final alignmentX = values.length <= 1
        ? 0.0
        : -1.0 + (2.0 * idx / (values.length - 1));

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.09)
            : Colors.black.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment(alignmentX, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / values.length,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF33333B)
                        : const Color(0xFFFFFFFF),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : Colors.black.withValues(alpha: 0.04),
                      width: 0.6,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.34 : 0.08,
                        ),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final value in values)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: value == selected,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onChanged == null ? null : () => onChanged!(value),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 9,
                          horizontal: 6,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (iconBuilder != null) ...[
                              Icon(
                                iconBuilder!(value),
                                size: 15,
                                color: value == selected
                                    ? colors.accentStrong
                                    : colors.inkSecondary,
                              ),
                              const SizedBox(width: 5),
                            ],
                            Flexible(
                              child: Text(
                                labelBuilder(value),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: AppTheme.fontSans,
                                  fontSize: 13,
                                  fontWeight: value == selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: value == selected
                                      ? colors.ink
                                      : colors.inkSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Authentic iOS 26 floating Liquid Glass capsule tab bar.
///
/// Uses a single GPU-friendly [BackdropFilter] (`sigma: 14`) isolated in a
/// [RepaintBoundary] so scrolling content glides smoothly beneath it.
class LiquidGlassTabBar extends StatelessWidget {
  const LiquidGlassTabBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<({String label, IconData icon, IconData selectedIcon})>
  destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.isDark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final count = destinations.length;
    final safeIdx = selectedIndex.clamp(0, count - 1);
    final alignmentX = count <= 1 ? 0.0 : -1.0 + (2.0 * safeIdx / (count - 1));

    return RepaintBoundary(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          bottomInset > 0 ? bottomInset + 6 : 14,
        ),
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: GlassSurface(
              radius: 32,
              useBlur: false,
              padding: const EdgeInsets.all(4),
              tintColor: isDark
                  ? const Color(0xFF1A1A20).withValues(alpha: 0.88)
                  : const Color(0xFFFFFFFF).withValues(alpha: 0.90),
              child: SizedBox(
                height: 54,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AnimatedAlign(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment(alignmentX, 0),
                        child: FractionallySizedBox(
                          widthFactor: 1 / count,
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(27),
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.16)
                                  : Colors.white.withValues(alpha: 0.96),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.16)
                                    : colors.accent.withValues(alpha: 0.14),
                                width: 0.7,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.28 : 0.06,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < count; i++)
                          Expanded(
                            child: _LiquidTabItem(
                              destination: destinations[i],
                              selected: i == safeIdx,
                              onTap: () => onSelect(i),
                            ),
                          ),
                      ],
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
}

class _LiquidTabItem extends StatelessWidget {
  const _LiquidTabItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final ({String label, IconData icon, IconData selectedIcon}) destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fg = selected ? colors.accentStrong : colors.inkSecondary;
    return Tooltip(
      message: destination.label,
      child: _IosPressScale(
        scale: 0.92,
        semanticLabel: destination.label,
        onTap: onTap,
        child: Semantics(
          selected: selected,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 20.5,
                  color: fg,
                ),
                const SizedBox(height: 2.5),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTheme.fontSans,
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    letterSpacing: -0.1,
                    color: selected ? colors.ink : colors.inkSecondary,
                    height: 1.05,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
