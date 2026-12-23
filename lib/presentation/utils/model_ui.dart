import 'package:material_ui/material_ui.dart';

import '../../domain/models/memory_estimator.dart';
import '../../domain/models/model_info.dart';
import '../theme/app_theme.dart';

/// Two-letter monogram shown on model tiles.
String familyMonogram(String family) {
  final cleaned = family.replaceAll(RegExp(r'[^A-Za-z0-9 ]'), ' ').trim();
  if (cleaned.isEmpty) return 'AI';
  final parts = cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.length >= 2) {
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
  final word = parts.first;
  return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
}

/// A warm, distinct hue per model family used for monogram tiles.
Color familyColor(String family, {required bool dark}) {
  final key = family.toLowerCase();
  int seed = 0;
  for (final code in key.codeUnits) {
    seed = (seed * 31 + code) & 0x7fffffff;
  }
  const lightPalette = [
    Color(0xFFC05F3C), // terracotta
    Color(0xFF5E7057), // sage
    Color(0xFF8A5A8F), // plum
    Color(0xFF3F6E8C), // slate blue
    Color(0xFFA56A22), // amber brown
    Color(0xFF9C4F63), // rosewood
  ];
  const darkPalette = [
    Color(0xFFD97757),
    Color(0xFF93AD86),
    Color(0xFFC08CC7),
    Color(0xFF7FA8C9),
    Color(0xFFDBA25A),
    Color(0xFFD4889D),
  ];
  final palette = dark ? darkPalette : lightPalette;
  return palette[seed % palette.length];
}

IconData categoryIcon(ModelCategory category) {
  return switch (category) {
    ModelCategory.ultraLightweight => Icons.bolt_rounded,
    ModelCategory.lightweight => Icons.eco_outlined,
    ModelCategory.balanced => Icons.balance_rounded,
    ModelCategory.advanced => Icons.diamond_outlined,
  };
}

/// Semantic colors for a fit level. Returns (foreground, background).
(Color, Color) fitColors(FitLevel fit, AppColors c) {
  return switch (fit) {
    FitLevel.recommended => (c.success, c.successSoft),
    FitLevel.possible => (c.warning, c.warningSoft),
    FitLevel.notRecommended => (c.danger, c.dangerSoft),
  };
}

/// Short, neutral description of who a family suits, used on Discover.
String familySummary(String family) {
  switch (family) {
    case 'SmolLM2':
      return 'Tiny, fast models for quick answers and older phones.';
    case 'Qwen3':
      return 'Strong multilingual reasoning with optional thinking mode.';
    case 'Qwen2.5':
      return 'Reliable all-round chat and writing in a small footprint.';
    case 'Llama 3.2':
      return 'Well-rounded instruction following and general chat.';
    case 'Gemma 2':
      return 'Warm, detailed answers on mid-range devices.';
    case 'Gemma 3':
      return 'Long context and broad knowledge in a compact size.';
    case 'SmolLM3':
      return 'Capable 3B reasoning model for larger phones.';
    case 'TinyLlama':
      return 'Classic lightweight chat model with a small context.';
    default:
      return 'Compatible GGUF model.';
  }
}

/// Optional advisory shown on models with known small-quant or reasoning quirks.
String? modelAdvisory(ModelInfo model) {
  final family = model.family.trim().toLowerCase();
  final quant = model.quantization.trim().toUpperCase();
  if (family == 'qwen3' && quant == 'Q2_K') {
    return 'Q2_K applies heavy 2-bit compression to a 0.6B reasoning model, '
        'which can cause empty or repetitive replies. Prefer Q4_K_M, or use '
        'Qwen2.5 / Gemma 3 / SmolLM2 for more reliable direct answers.';
  }
  if (family == 'qwen3' || family == 'smollm3') {
    return 'This is a hybrid reasoning model. MobiMind automatically enables '
        'concise direct mode, strips empty <think> tags, and retries once if '
        'needed. For faster replies on low-RAM phones, try Qwen2.5, Gemma 3, '
        'or Llama 3.2.';
  }
  return null;
}

bool isThinkingFamily(String family) {
  final key = family.trim().toLowerCase();
  return key == 'qwen3' || key == 'smollm3';
}
