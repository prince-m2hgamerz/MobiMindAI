/// Conservative memory estimation and model fit recommendations.
library;

import 'dart:math' as math;

import 'device_profile.dart';
import 'model_info.dart';

enum FitLevel {
  recommended('Runs well', 'Fits the comfortable memory budget for this device.'),
  possible(
    'May run',
    'Tight fit. Close other apps and expect slower responses.',
  ),
  notRecommended(
    'Not recommended',
    'Exceeds the safe memory budget. It may crash or be killed by Android.',
  );

  const FitLevel(this.label, this.description);
  final String label;
  final String description;
}

class MemoryEstimate {
  const MemoryEstimate({
    required this.weightsBytes,
    required this.kvCacheBytes,
    required this.scratchBytes,
    required this.contextTokens,
    required this.requiredRamBytes,
    required this.safeBudgetBytes,
    required this.tightBudgetBytes,
    required this.fit,
  });

  final int weightsBytes;
  final int kvCacheBytes;
  final int scratchBytes;
  final int contextTokens;
  final int requiredRamBytes;
  final int safeBudgetBytes;
  final int tightBudgetBytes;
  final FitLevel fit;
}

/// Estimates RAM required to run a GGUF model.
///
/// The estimate is intentionally conservative. It accounts for model weights,
/// a KV cache at the chosen context length, and scratch/compute buffers. It is
/// a planning aid and never a guarantee of runtime performance.
class MemoryEstimator {
  const MemoryEstimator._();

  static const int mib = 1024 * 1024;

  static const List<int> candidateContexts = [8192, 4096, 2048, 1024, 512];

  static int scratchBytesFor(ModelInfo model) {
    return math.max(64 * mib, (model.downloadSizeBytes * 0.12).round());
  }

  static int totalForContext(ModelInfo model, int contextTokens) {
    final ctx = clampContext(model, contextTokens);
    final scratch = scratchBytesFor(model);
    final kv = model.kvBytesPerToken * ctx;
    return model.downloadSizeBytes + kv + scratch;
  }

  static int clampContext(ModelInfo model, int requested) {
    final maxCtx = math.max(512, model.contextLength);
    // Keep context in multiples of 512 (minimum 512) and never above the model limit.
    var ctx = requested.clamp(512, maxCtx);
    ctx = (ctx ~/ 512) * 512;
    if (ctx < 512) ctx = 512;
    if (ctx > maxCtx) {
      ctx = (maxCtx ~/ 512) * 512;
      if (ctx < 512) ctx = 512;
    }
    return ctx;
  }

  /// Chooses the largest context from [candidateContexts] that fits the safe
  /// budget, capped by [contextPreference] (null or 0 means automatic).
  static int chooseContext(
    ModelInfo model,
    DeviceProfile device, {
    int? contextPreference,
  }) {
    final maxCtx = model.contextLength;
    final cap = (contextPreference != null && contextPreference > 0)
        ? math.min(contextPreference, maxCtx)
        : maxCtx;

    // Automatic mode uses the largest context that stays within the safe budget.
    final budget = device.safeBudgetBytes;
    if (budget <= 0) {
      final fallback = cap >= 4096 ? 4096 : cap;
      return clampContext(model, fallback);
    }

    int? chosen;
    for (final candidate in candidateContexts) {
      if (candidate > cap) continue;
      if (totalForContext(model, candidate) <= budget) {
        chosen = candidate;
        break;
      }
    }
    // If even 512 tokens exceed the comfortable budget, still pick the smallest
    // usable context so the user can see the model's true "not recommended" fit.
    return clampContext(model, chosen ?? 512);
  }

  /// Chooses the context length used at runtime when loading a model.
  ///
  /// On devices with >= 3.5 GiB RAM, avoids silently crushing automatic context
  /// down to 512 tokens (which drops Turn 1 history almost immediately in
  /// multi-turn chat) whenever 2048 tokens still fit inside the tight budget.
  static int chooseRuntimeContext(
    ModelInfo model,
    DeviceProfile device, {
    int? contextPreference,
  }) {
    final chosen = chooseContext(
      model,
      device,
      contextPreference: contextPreference,
    );
    if (contextPreference != null && contextPreference > 0) return chosen;
    const minMultiTurnRam = 3.5 * 1024 * 1024 * 1024;
    if (chosen >= 2048 ||
        !device.platformSupported ||
        device.totalRamBytes < minMultiTurnRam) {
      return chosen;
    }
    final target = clampContext(model, 2048);
    if (target > chosen &&
        device.tightBudgetBytes > 0 &&
        totalForContext(model, target) <= device.tightBudgetBytes) {
      return target;
    }
    final fallback1024 = clampContext(model, 1024);
    if (fallback1024 > chosen &&
        device.tightBudgetBytes > 0 &&
        totalForContext(model, fallback1024) <= device.tightBudgetBytes) {
      return fallback1024;
    }
    return chosen;
  }

  static MemoryEstimate estimate(
    ModelInfo model,
    DeviceProfile device, {
    int? contextPreference,
  }) {
    final ctx = chooseContext(
      model,
      device,
      contextPreference: contextPreference,
    );
    final weights = model.downloadSizeBytes;
    final kv = model.kvBytesPerToken * ctx;
    final scratch = scratchBytesFor(model);
    final required = weights + kv + scratch;
    final safe = device.safeBudgetBytes;
    final tight = device.tightBudgetBytes;

    FitLevel fit;
    if (!device.platformSupported || safe <= 0) {
      fit = FitLevel.notRecommended;
    } else if (required <= safe) {
      fit = FitLevel.recommended;
    } else if (required <= tight) {
      fit = FitLevel.possible;
    } else {
      fit = FitLevel.notRecommended;
    }

    return MemoryEstimate(
      weightsBytes: weights,
      kvCacheBytes: kv,
      scratchBytes: scratch,
      contextTokens: ctx,
      requiredRamBytes: required,
      safeBudgetBytes: safe,
      tightBudgetBytes: tight,
      fit: fit,
    );
  }
}
