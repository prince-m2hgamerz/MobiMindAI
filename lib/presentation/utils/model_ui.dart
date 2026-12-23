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

/// Plain-language label for quantization codes shown on cards and pickers.
/// Raw codes like `Q4_K_M` stay under Advanced / Specifications.
String plainQuantLabel(String quant) {
  final q = quant.trim().toUpperCase();
  if (q.startsWith('Q2') || q.startsWith('IQ2')) return 'Tiny';
  if (q == 'Q4_0' || q.startsWith('Q3') || q.startsWith('IQ3')) return 'Smaller';
  if (q.startsWith('Q4_K')) return 'Balanced';
  if (q.startsWith('Q5') || q.startsWith('Q6') || q.startsWith('Q8') || q == 'F16') {
    return 'Better';
  }
  return quant;
}

/// Sort key for ordering variants from lightest to highest quality.
int quantRank(String quant) {
  final q = quant.trim().toUpperCase();
  if (q.startsWith('Q2') || q.startsWith('IQ2')) return 0;
  if (q.startsWith('Q3') || q.startsWith('IQ3')) return 1;
  if (q == 'Q4_0') return 2;
  if (q.startsWith('Q4_K')) return 3;
  if (q.startsWith('Q5')) return 4;
  if (q.startsWith('Q6')) return 5;
  if (q.startsWith('Q8')) return 6;
  return 7;
}

/// Picks the best default variant inside a grouped base model (`Q4_K_M` preferred).
ModelInfo defaultVariantFor(List<ModelInfo> variants) {
  for (final v in variants) {
    if (v.quantization.toUpperCase() == 'Q4_K_M') return v;
  }
  for (final v in variants) {
    if (plainQuantLabel(v.quantization) == 'Balanced') return v;
  }
  final sorted = [...variants]
    ..sort((a, b) => a.downloadSizeBytes.compareTo(b.downloadSizeBytes));
  return sorted[sorted.length ~/ 2];
}

/// Heuristic quality score used alongside device fit so recommendations prefer
/// genuinely capable models (e.g. Qwen2.5 1.5B, Gemma 3 1B, Llama 3.2 1B) over
/// tiny 135M models whenever the device has room.
int modelQualityScore(ModelInfo model) {
  final family = model.family.trim().toLowerCase();
  final name = model.name.trim().toLowerCase();
  final quant = model.quantization.trim().toUpperCase();
  var score = 0;

  if (name.contains('1.5b') || name.contains('1.7b') || name.contains('2b')) {
    score += 70;
  } else if (name.contains('3b') || name.contains('4b')) {
    score += 80;
  } else if (name.contains('1b') || name.contains('1.1b')) {
    score += 55;
  } else if (name.contains('0.5b') || name.contains('0.6b')) {
    score += 36;
  } else if (name.contains('360m')) {
    score += 22;
  } else if (name.contains('135m')) {
    score += 5;
  } else {
    score += 30;
  }

  // Prefer reliable direct-answer instruction families for first-time users.
  if (family == 'qwen2.5') score += 20;
  if (family == 'gemma 3') score += 19;
  if (family == 'llama 3.2') score += 16;
  if (family == 'gemma 2') score += 12;
  if (family == 'smollm2') score += 6;
  if (family == 'qwen3' || family == 'smollm3') score += 8;
  if (family == 'tinyllama') score += 2;

  // Prefer Balanced 4-bit K-quant over tiny 2-bit or oversized 8-bit.
  if (quant == 'Q4_K_M') score += 10;
  if (quant == 'Q4_0') score += 6;
  if (quant == 'Q2_K') score -= 18;
  return score;
}

/// True when a model family offers decent Hindi / broad multilingual support.
bool supportsMultilingualWell(ModelInfo model) {
  final family = model.family.trim().toLowerCase();
  final joined = model.languages.join(' ').toLowerCase();
  return family == 'gemma 3' ||
      family == 'qwen2.5' ||
      family == 'qwen3' ||
      joined.contains('140+') ||
      joined.contains('hindi') ||
      joined.contains('29+');
}

/// Clear language guidance for Hindi and other non-English users.
String languageGuidance(ModelInfo model) {
  if (supportsMultilingualWell(model)) {
    return 'Handles English well and supports Hindi and other major languages. '
        'Quality is strongest in English and simpler in other scripts on small phone models.';
  }
  return 'Primarily tuned for English. Replies in Hindi or other non-English languages '
      'may be weak or inaccurate — consider Gemma 3 or Qwen2.5 for better multilingual results.';
}
