// Renders Google Play Store listing artwork into `docs/store_assets/`:
// - play_store_icon_512.png (512x512 opaque PNG, high-res app icon)
// - play_store_feature_graphic.png (1024x500 opaque PNG, Liquid Glass banner)
//
// Run with:
//   flutter test tool/render_store_assets_test.dart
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
const Color _pearl = Color(0xFFF4F3EF);
const Color _ink = Color(0xFF121214);
const Color _inkSecondary = Color(0xFF5A5960);
const Color _accent = Color(0xFFC65D3B);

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

void _drawMark(
  ui.Canvas canvas, {
  required double left,
  required double top,
  required double size,
}) {
  final scale = size / 1024.0;
  canvas.save();
  canvas.translate(left, top);
  canvas.scale(scale);

  canvas.drawCircle(
    const ui.Offset(512, 294),
    195,
    ui.Paint()
      ..shader = ui.Gradient.radial(
        const ui.Offset(512, 294),
        195,
        const [Color(0x36FFE9C8), Color(0x00FFE9C8)],
      ),
  );

  final mPath = ui.Path()
    ..moveTo(256, 756)
    ..lineTo(256, 512)
    ..cubicTo(256, 434, 282, 396, 328, 396)
    ..cubicTo(394, 396, 464, 558, 512, 648)
    ..cubicTo(560, 558, 630, 396, 696, 396)
    ..cubicTo(742, 396, 768, 434, 768, 512)
    ..lineTo(768, 756);

  canvas.drawPath(
    mPath,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 104.0
      ..strokeCap = ui.StrokeCap.round
      ..strokeJoin = ui.StrokeJoin.round
      ..isAntiAlias = true
      ..shader = ui.Gradient.linear(
        const ui.Offset(512, 340),
        const ui.Offset(512, 810),
        const [_markIvory, _markDepth],
      ),
  );

  const cx = 512.0;
  const cy = 294.0;
  const rx = 108.0;
  const ry = 114.0;
  const pinch = 25.0;
  final sparkPath = ui.Path()
    ..moveTo(cx, cy - ry)
    ..cubicTo(cx + pinch * 0.44, cy - pinch * 1.15, cx + pinch * 1.12, cy - pinch * 0.44, cx + rx, cy)
    ..cubicTo(cx + pinch * 1.12, cy + pinch * 0.44, cx + pinch * 0.44, cy + pinch * 1.15, cx, cy + ry)
    ..cubicTo(cx - pinch * 0.44, cy + pinch * 1.15, cx - pinch * 1.12, cy + pinch * 0.44, cx - rx, cy)
    ..cubicTo(cx - pinch * 1.12, cy - pinch * 0.44, cx - pinch * 0.44, cy - pinch * 1.15, cx, cy - ry)
    ..close();
  canvas.drawPath(sparkPath, ui.Paint()..color = _sparkGlow..isAntiAlias = true);

  canvas.restore();
}

void _drawTerracottaRect(ui.Canvas canvas, ui.Rect rect) {
  canvas.drawRect(
    rect,
    ui.Paint()
      ..shader = ui.Gradient.linear(
        rect.topLeft,
        rect.bottomRight,
        const [_tileLight, _tileMid, _tileDark],
        const [0.0, 0.50, 1.0],
      ),
  );
  canvas.drawRect(
    rect,
    ui.Paint()
      ..shader = ui.Gradient.radial(
        ui.Offset(rect.left + rect.width * 0.44, rect.top + rect.height * 0.24),
        rect.width * 0.72,
        const [Color(0x26FFD8BA), Color(0x00FFD8BA)],
      ),
  );
}

ui.Paragraph _text(
  String value, {
  required String family,
  required double size,
  required FontWeight weight,
  required Color color,
  double letterSpacing = 0,
  double height = 1.15,
  double maxWidth = 800,
}) {
  final b = ui.ParagraphBuilder(
    ui.ParagraphStyle(
      fontFamily: family,
      fontSize: size,
      fontWeight: weight,
      height: height,
      textAlign: ui.TextAlign.left,
    ),
  )..pushStyle(
      ui.TextStyle(
        color: color,
        fontFamily: family,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        height: height,
      ),
    );
  b.addText(value);
  final p = b.build();
  p.layout(ui.ParagraphConstraints(width: maxWidth));
  return p;
}

void _drawBadge(ui.Canvas canvas, ui.Rect rect) {
  final radius = ui.Radius.circular(rect.width * 0.27);
  final rrect = ui.RRect.fromRectAndRadius(rect, radius);
  final shadow = ui.RRect.fromRectAndRadius(rect.shift(const ui.Offset(0, 16)), radius);
  canvas.drawRRect(
    shadow,
    ui.Paint()
      ..color = const Color(0x389F4224)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 26),
  );
  canvas.save();
  canvas.clipRRect(rrect);
  _drawTerracottaRect(canvas, rect);
  final pad = rect.width * 0.06;
  _drawMark(canvas, left: rect.left + pad, top: rect.top + pad, size: rect.width - pad * 2);
  canvas.restore();
}

void _drawPill(ui.Canvas canvas, ui.Offset origin, String label) {
  final p = _text(
    label,
    family: 'Inter',
    size: 16,
    weight: FontWeight.w600,
    color: _ink,
    maxWidth: 400,
  );
  final rect = ui.Rect.fromLTWH(origin.dx, origin.dy, p.maxIntrinsicWidth + 32, 42);
  final rrect = ui.RRect.fromRectAndRadius(rect, const ui.Radius.circular(999));
  canvas.drawRRect(
    rrect.shift(const ui.Offset(0, 4)),
    ui.Paint()
      ..color = const Color(0x14121214)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 10),
  );
  canvas.drawRRect(rrect, ui.Paint()..color = const Color(0xD8FFFFFF));
  canvas.drawRRect(
    rrect,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xEEFFFFFF),
  );
  canvas.drawParagraph(p, ui.Offset(origin.dx + 16, origin.dy + (42 - p.height) / 2));
}

Future<void> _writePng(
  String path,
  int width,
  int height,
  void Function(ui.Canvas canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder, ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()));
  paint(canvas);
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) throw StateError('Could not encode $path');
  final bytes = Uint8List.view(data.buffer, data.offsetInBytes, data.lengthInBytes);
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes, flush: true);
  // ignore: avoid_print
  print('wrote ${file.path} (${bytes.length} bytes)');
}

void main() {
  test('render Google Play Store graphic assets', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();

    await _writePng('docs/store_assets/play_store_icon_512.png', 512, 512, (canvas) {
      _drawTerracottaRect(canvas, const ui.Rect.fromLTWH(0, 0, 512, 512));
      const markSize = 380.0;
      _drawMark(
        canvas,
        left: (512 - markSize) / 2,
        top: (512 - markSize) / 2 + 8,
        size: markSize,
      );
    });

    await _writePng('docs/store_assets/play_store_feature_graphic.png', 1024, 500, (canvas) {
      const full = ui.Rect.fromLTWH(0, 0, 1024, 500);
      canvas.drawRect(full, ui.Paint()..color = _pearl);

      // Ambient Liquid Glass orbs
      void orb(ui.Offset c, double r, Color color) {
        canvas.drawCircle(
          c,
          r,
          ui.Paint()
            ..shader = ui.Gradient.radial(c, r, [color, color.withValues(alpha: 0)]),
        );
      }

      orb(const ui.Offset(180, 90), 340, const Color(0x99FFD8C4));
      orb(const ui.Offset(900, 120), 320, const Color(0x99DCE8F6));
      orb(const ui.Offset(640, 460), 360, const Color(0xAAF6EBD8));

      // Frosted main glass card
      final cardRect = const ui.Rect.fromLTWH(56, 52, 912, 396);
      final cardRRect = ui.RRect.fromRectAndRadius(cardRect, const ui.Radius.circular(36));
      canvas.drawRRect(
        cardRRect.shift(const ui.Offset(0, 14)),
        ui.Paint()
          ..color = const Color(0x161C1B18)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 28),
      );
      canvas.drawRRect(
        cardRRect,
        ui.Paint()
          ..shader = ui.Gradient.linear(
            cardRect.topLeft,
            cardRect.bottomRight,
            const [Color(0xDAFFFFFF), Color(0xB8FFFFFF)],
          ),
      );
      canvas.drawRRect(
        cardRRect,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..shader = ui.Gradient.linear(
            cardRect.topLeft,
            cardRect.bottomRight,
            const [Color(0xFFFFFFFF), Color(0x33121214)],
          ),
      );

      // Brand badge on the left
      _drawBadge(canvas, const ui.Rect.fromLTWH(106, 138, 224, 224));

      // Wordmark & tagline on the right
      final title = _text(
        'MobiMind',
        family: 'Lora',
        size: 74,
        weight: FontWeight.w600,
        color: _ink,
        letterSpacing: -1.8,
        height: 1.0,
      );
      final ai = _text(
        'AI',
        family: 'Inter',
        size: 30,
        weight: FontWeight.w700,
        color: _accent,
        letterSpacing: 5.0,
        height: 1.0,
      );
      canvas.drawParagraph(title, const ui.Offset(374, 144));
      canvas.drawParagraph(ai, ui.Offset(374 + title.maxIntrinsicWidth + 14, 174));

      final sub = _text(
        'Private, offline AI chat on your phone.\n'
        'Download open models once. No API keys. No cloud.',
        family: 'Inter',
        size: 21,
        weight: FontWeight.w400,
        color: _inkSecondary,
        height: 1.5,
        maxWidth: 560,
      );
      canvas.drawParagraph(sub, const ui.Offset(374, 240));

      var pillX = 374.0;
      for (final label in const ['100% On-Device', '39 GGUF Models', 'SHA-256 Verified']) {
        final w = _text(
          label,
          family: 'Inter',
          size: 16,
          weight: FontWeight.w600,
          color: _ink,
          maxWidth: 400,
        ).maxIntrinsicWidth + 32;
        _drawPill(canvas, ui.Offset(pillX, 336), label);
        pillX += w + 12;
      }
    });

    for (final path in const [
      'docs/store_assets/play_store_icon_512.png',
      'docs/store_assets/play_store_feature_graphic.png',
    ]) {
      final bytes = File(path).readAsBytesSync();
      expect(bytes.length, greaterThan(5000));
      expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
    }
  });
}
