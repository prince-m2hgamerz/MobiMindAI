// Renders the redesigned MobiMind AI brand artwork into `assets/branding/`.
//
// Run with:
//   flutter test tool/render_branding_test.dart
//
// The emblem geometry mirrors `paintMobiMindMark` in
// `lib/presentation/widgets/brand_mark.dart` (defined on a 1024x1024 grid) so
// launcher icons, adaptive foregrounds, splash screens, and in-app logos stay
// visually identical.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show Color, FontWeight;

import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';

const Color _tileLight = Color(0xFFDD7C58);
const Color _tileMid = Color(0xFFC6613F);
const Color _tileDark = Color(0xFF9F4224);
const Color _markIvory = Color(0xFFFFFDF9);
const Color _markDepth = Color(0xFFF6E7D6);
const Color _sparkGlow = Color(0xFFFFE9C8);
const Color _inkLight = Color(0xFF141413);
const Color _inkDark = Color(0xFFFAF9F5);
const Color _accentLight = Color(0xFFC6613F);
const Color _accentDark = Color(0xFFD97757);

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }

  await load('Lora', ['assets/fonts/Lora-SemiBold.ttf', 'assets/fonts/Lora-Regular.ttf']);
  await load('Inter', [
    'assets/fonts/Inter-Regular.ttf',
    'assets/fonts/Inter-Medium.ttf',
    'assets/fonts/Inter-SemiBold.ttf',
    'assets/fonts/Inter-Bold.ttf',
  ]);
}

/// Draws the optically symmetrical twin-arch "M" + plump 4-point mind spark
/// inside a square of [size] starting at ([left], [top]).
void _drawMark(
  ui.Canvas canvas, {
  required double left,
  required double top,
  required double size,
  required Color mark,
  required Color spark,
  Color? depth,
  bool withSparkGlow = false,
}) {
  final scale = size / 1024.0;
  canvas.save();
  canvas.translate(left, top);
  canvas.scale(scale);

  if (withSparkGlow) {
    canvas.drawCircle(
      const ui.Offset(512, 294),
      195,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          const ui.Offset(512, 294),
          195,
          [const Color(0x36FFE9C8), const Color(0x00FFE9C8)],
        ),
    );
  }

  final mPath = ui.Path()
    ..moveTo(256, 756)
    ..lineTo(256, 512)
    ..cubicTo(256, 434, 282, 396, 328, 396)
    ..cubicTo(394, 396, 464, 558, 512, 648)
    ..cubicTo(560, 558, 630, 396, 696, 396)
    ..cubicTo(742, 396, 768, 434, 768, 512)
    ..lineTo(768, 756);

  final mPaint = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 104.0
    ..strokeCap = ui.StrokeCap.round
    ..strokeJoin = ui.StrokeJoin.round
    ..isAntiAlias = true;

  if (depth != null) {
    mPaint.shader = ui.Gradient.linear(
      const ui.Offset(512, 340),
      const ui.Offset(512, 810),
      [mark, depth],
    );
  } else {
    mPaint.color = mark;
  }

  canvas.drawPath(mPath, mPaint);

  const cx = 512.0;
  const cy = 294.0;
  const rx = 108.0;
  const ry = 114.0;
  const pinch = 25.0;
  final sparkPath = ui.Path()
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
    ui.Paint()
      ..color = spark
      ..isAntiAlias = true,
  );

  canvas.restore();
}

/// Full-bleed rich terracotta gradient background for the launcher icon.
void _drawFullBleedTerracotta(ui.Canvas canvas, double size) {
  final rect = ui.Rect.fromLTWH(0, 0, size, size);
  canvas.drawRect(
    rect,
    ui.Paint()
      ..shader = ui.Gradient.linear(
        ui.Offset.zero,
        ui.Offset(size, size),
        const [_tileLight, _tileMid, _tileDark],
        const [0.0, 0.50, 1.0],
      ),
  );
  canvas.drawRect(
    rect,
    ui.Paint()
      ..shader = ui.Gradient.radial(
        ui.Offset(size * 0.44, size * 0.24),
        size * 0.72,
        const [Color(0x26FFD8BA), Color(0x00FFD8BA)],
      ),
  );
  canvas.drawRect(
    rect,
    ui.Paint()
      ..shader = ui.Gradient.radial(
        ui.Offset(size * 0.5, size * 0.48),
        size * 0.85,
        const [Color(0x007A2F18), Color(0x247A2F18)],
      ),
  );
}

/// Rounded terracotta squircle badge for splash lockups.
void _drawBadge(
  ui.Canvas canvas,
  ui.Rect rect, {
  bool shadow = true,
}) {
  final radius = ui.Radius.circular(rect.width * 0.27);
  final rrect = ui.RRect.fromRectAndRadius(rect, radius);
  final path = ui.Path()..addRRect(rrect);

  if (shadow) {
    final spread = rect.width * 0.01;
    for (final layer in const [
      (0.036, 0.055, 0.09),
      (0.020, 0.036, 0.14),
      (0.010, 0.020, 0.16),
    ]) {
      final (dy, sigma, alpha) = layer;
      final shadowPath = ui.Path()
        ..addRRect(
          ui.RRect.fromRectAndRadius(
            rect.shift(ui.Offset(0, rect.width * dy)).inflate(spread),
            radius,
          ),
        );
      canvas.drawPath(
        shadowPath,
        ui.Paint()
          ..color = const Color(0xFF7D341C).withValues(alpha: alpha)
          ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, rect.width * sigma),
      );
    }
  }

  canvas.drawPath(
    path,
    ui.Paint()
      ..isAntiAlias = true
      ..shader = ui.Gradient.linear(
        rect.topLeft,
        rect.bottomRight,
        const [_tileLight, _tileMid, _tileDark],
        const [0.0, 0.52, 1.0],
      ),
  );

  canvas.save();
  canvas.clipPath(path);
  canvas.drawRect(
    rect,
    ui.Paint()
      ..shader = ui.Gradient.radial(
        ui.Offset(rect.left + rect.width * 0.5, rect.top + rect.height * 0.26),
        rect.width * 0.65,
        const [Color(0x26FFD8BA), Color(0x00FFD8BA)],
      ),
  );
  canvas.restore();

  final pad = rect.width * 0.06;
  _drawMark(
    canvas,
    left: rect.left + pad,
    top: rect.top + pad,
    size: rect.width - pad * 2,
    mark: _markIvory,
    depth: _markDepth,
    spark: _sparkGlow,
    withSparkGlow: true,
  );
}

ui.Paragraph _layoutText(
  String text, {
  required String family,
  required double fontSize,
  required FontWeight weight,
  required Color color,
  double letterSpacing = 0,
}) {
  final builder = ui.ParagraphBuilder(
    ui.ParagraphStyle(
      textAlign: ui.TextAlign.left,
      fontFamily: family,
      fontSize: fontSize,
      fontWeight: weight,
      height: 1.0,
    ),
  )..pushStyle(
      ui.TextStyle(
        color: color,
        fontFamily: family,
        fontSize: fontSize,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        height: 1.0,
      ),
    );
  builder.addText(text);
  final paragraph = builder.build();
  paragraph.layout(const ui.ParagraphConstraints(width: 10000));
  return paragraph;
}

void _drawWordmark(
  ui.Canvas canvas, {
  required double size,
  required double baselineY,
  required Color ink,
  required Color accent,
}) {
  final serif = _layoutText(
    'MobiMind',
    family: 'Lora',
    fontSize: size * 0.086,
    weight: FontWeight.w600,
    color: ink,
    letterSpacing: -size * 0.0024,
  );
  final sans = _layoutText(
    'AI',
    family: 'Inter',
    fontSize: size * 0.043,
    weight: FontWeight.w700,
    color: accent,
    letterSpacing: size * 0.007,
  );
  final gap = size * 0.012;
  final total = serif.maxIntrinsicWidth + gap + sans.maxIntrinsicWidth;
  var x = (size - total) / 2;
  canvas.drawParagraph(serif, ui.Offset(x, baselineY - serif.alphabeticBaseline));
  x += serif.maxIntrinsicWidth + gap;
  canvas.drawParagraph(sans, ui.Offset(x, baselineY - sans.alphabeticBaseline));
}

Future<void> _writePng(
  String name,
  int width,
  int height,
  void Function(ui.Canvas canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder, ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()));
  paint(canvas);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) {
    throw StateError('Could not encode $name');
  }
  final bytes = Uint8List.view(data.buffer, data.offsetInBytes, data.lengthInBytes);
  final file = File('assets/branding/$name');
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes, flush: true);
  // ignore: avoid_print
  print('wrote ${file.path} (${bytes.length} bytes)');
}

void main() {
  test('render redesigned MobiMind branding artwork', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();

    await _writePng('app_icon.png', 1024, 1024, (canvas) {
      _drawFullBleedTerracotta(canvas, 1024);
      const markSize = 760.0;
      _drawMark(
        canvas,
        left: (1024 - markSize) / 2,
        top: (1024 - markSize) / 2 + 16,
        size: markSize,
        mark: _markIvory,
        depth: _markDepth,
        spark: _sparkGlow,
        withSparkGlow: true,
      );
    });

    await _writePng('app_icon_foreground.png', 1024, 1024, (canvas) {
      const markSize = 800.0;
      _drawMark(
        canvas,
        left: (1024 - markSize) / 2,
        top: (1024 - markSize) / 2 + 16,
        size: markSize,
        mark: _markIvory,
        depth: _markDepth,
        spark: _sparkGlow,
        withSparkGlow: false,
      );
    });

    await _writePng('splash_logo.png', 1024, 1024, (canvas) {
      const badgeSize = 310.0;
      const badgeTop = 288.0;
      _drawBadge(
        canvas,
        ui.Rect.fromLTWH((1024 - badgeSize) / 2, badgeTop, badgeSize, badgeSize),
      );
      _drawWordmark(
        canvas,
        size: 1024,
        baselineY: badgeTop + badgeSize + 150,
        ink: _inkLight,
        accent: _accentLight,
      );
    });

    await _writePng('splash_logo_dark.png', 1024, 1024, (canvas) {
      const badgeSize = 310.0;
      const badgeTop = 288.0;
      _drawBadge(
        canvas,
        ui.Rect.fromLTWH((1024 - badgeSize) / 2, badgeTop, badgeSize, badgeSize),
      );
      _drawWordmark(
        canvas,
        size: 1024,
        baselineY: badgeTop + badgeSize + 150,
        ink: _inkDark,
        accent: _accentDark,
      );
    });

    await _writePng('splash_icon.png', 1152, 1152, (canvas) {
      const markSize = 620.0;
      _drawMark(
        canvas,
        left: (1152 - markSize) / 2,
        top: (1152 - markSize) / 2 + 14,
        size: markSize,
        mark: _markIvory,
        depth: _markDepth,
        spark: _sparkGlow,
        withSparkGlow: false,
      );
    });

    for (final name in const [
      'app_icon.png',
      'app_icon_foreground.png',
      'splash_logo.png',
      'splash_logo_dark.png',
      'splash_icon.png',
    ]) {
      final bytes = File('assets/branding/$name').readAsBytesSync();
      expect(bytes.length, greaterThan(1000), reason: '$name should not be empty');
      expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10], reason: '$name must be a PNG');
    }
  });
}
