import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Shared geometry for the redesigned MobiMind AI emblem on a 1024×1024 grid.
///
/// A symmetrical, sculptural twin-arch "M" cradling a plump 4-point mind spark —
/// evoking an on-device pocket companion (M) holding a quiet, self-contained
/// spark of intelligence. Matches `tool/render_branding_test.dart` pixel-for-pixel.
void paintMobiMindMark(
  Canvas canvas,
  double size, {
  required Color markColor,
  required Color sparkColor,
  Color? depthColor,
}) {
  final scale = size / 1024.0;
  canvas.save();
  canvas.scale(scale);

  // Continuous, optically symmetrical twin-arch "M" with generous rounded
  // terminals and a poised central cradle.
  final mPath = Path()
    ..moveTo(256, 756)
    ..lineTo(256, 512)
    ..cubicTo(256, 434, 282, 396, 328, 396)
    ..cubicTo(394, 396, 464, 558, 512, 648)
    ..cubicTo(560, 558, 630, 396, 696, 396)
    ..cubicTo(742, 396, 768, 434, 768, 512)
    ..lineTo(768, 756);

  final mRect = const Rect.fromLTWH(200, 340, 624, 470);
  final mPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 104.0
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  if (depthColor != null) {
    mPaint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [markColor, depthColor],
    ).createShader(mRect);
  } else {
    mPaint.color = markColor;
  }

  canvas.drawPath(mPath, mPaint);

  // Plump, organic 4-point compass spark poised precisely inside the M cradle.
  const cx = 512.0;
  const cy = 294.0;
  const rx = 108.0;
  const ry = 114.0;
  const pinch = 25.0;
  final sparkPath = Path()
    ..moveTo(cx, cy - ry)
    ..cubicTo(
      cx + pinch * 0.44,
      cy - pinch * 1.15,
      cx + pinch * 1.12,
      cy - pinch * 0.44,
      cx + rx,
      cy,
    )
    ..cubicTo(
      cx + pinch * 1.12,
      cy + pinch * 0.44,
      cx + pinch * 0.44,
      cy + pinch * 1.15,
      cx,
      cy + ry,
    )
    ..cubicTo(
      cx - pinch * 0.44,
      cy + pinch * 1.15,
      cx - pinch * 1.12,
      cy + pinch * 0.44,
      cx - rx,
      cy,
    )
    ..cubicTo(
      cx - pinch * 1.12,
      cy - pinch * 0.44,
      cx - pinch * 0.44,
      cy - pinch * 1.15,
      cx,
      cy - ry,
    )
    ..close();

  canvas.drawPath(
    sparkPath,
    Paint()
      ..color = sparkColor
      ..isAntiAlias = true,
  );

  canvas.restore();
}

/// The MobiMind brand mark: crisp vector emblem with optional custom colors.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 32,
    this.markColor,
    this.sparkColor,
    this.depthColor,
  });

  final double size;
  final Color? markColor;
  final Color? sparkColor;
  final Color? depthColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _BrandMarkPainter(
          markColor: markColor ?? colors.accent,
          sparkColor: sparkColor ?? colors.amber,
          depthColor: depthColor,
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({
    required this.markColor,
    required this.sparkColor,
    this.depthColor,
  });

  final Color markColor;
  final Color sparkColor;
  final Color? depthColor;

  @override
  void paint(Canvas canvas, Size size) {
    paintMobiMindMark(
      canvas,
      size.shortestSide,
      markColor: markColor,
      sparkColor: sparkColor,
      depthColor: depthColor,
    );
  }

  @override
  bool shouldRepaint(_BrandMarkPainter oldDelegate) =>
      oldDelegate.markColor != markColor ||
      oldDelegate.sparkColor != sparkColor ||
      oldDelegate.depthColor != depthColor;
}

/// Refined terracotta squircle tile carrying the ivory MobiMind emblem.
class BrandBadge extends StatelessWidget {
  const BrandBadge({
    super.key,
    this.size = 40,
    this.radius,
    this.showShadow = true,
  });

  final double size;
  final double? radius;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final r = radius ?? size * 0.27;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFDD7C58),
            Color(0xFFC6613F),
            Color(0xFF9F4224),
          ],
          stops: [0.0, 0.52, 1.0],
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: const Color(0xFF9F4224).withValues(
                    alpha: context.isDark ? 0.36 : 0.22,
                  ),
                  blurRadius: size * 0.34,
                  offset: Offset(0, size * 0.12),
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: EdgeInsets.all(size * 0.06),
        child: BrandMark(
          size: size,
          markColor: const Color(0xFFFFFDF9),
          depthColor: const Color(0xFFF6E7D6),
          sparkColor: const Color(0xFFFFE9C8),
        ),
      ),
    );
  }
}

/// Horizontal brand lockup: badge + "MobiMind AI" editorial wordmark.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({
    super.key,
    this.badgeSize = 36,
    this.fontSize = 21,
    this.showBadge = true,
    this.color,
  });

  final double badgeSize;
  final double fontSize;
  final bool showBadge;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ink = color ?? colors.ink;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showBadge) ...[
          BrandBadge(size: badgeSize, showShadow: badgeSize >= 42),
          const SizedBox(width: 10),
        ],
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'MobiMind',
                style: TextStyle(
                  fontFamily: AppTheme.fontSerif,
                  fontWeight: FontWeight.w600,
                  fontSize: fontSize,
                  letterSpacing: -0.55,
                  color: ink,
                  height: 1.08,
                ),
              ),
              TextSpan(
                text: ' AI',
                style: TextStyle(
                  fontFamily: AppTheme.fontSans,
                  fontWeight: FontWeight.w700,
                  fontSize: fontSize * 0.50,
                  letterSpacing: 1.5,
                  color: colors.accent,
                  height: 1.08,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
