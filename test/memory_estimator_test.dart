import 'package:flutter_test/flutter_test.dart';
import 'package:mobimind/domain/models/device_profile.dart';
import 'package:mobimind/domain/models/memory_estimator.dart';

import 'helpers/fixtures.dart';

void main() {
  group('DeviceProfile', () {
    test('maps RAM sizes to the published tiers', () {
      RamTier tierFor(num gb) =>
          testDevice(totalRamBytes: (gb * kGiB).round()).ramTier;

      expect(testDevice(totalRamBytes: 0).ramTier, RamTier.unknown);
      expect(tierFor(2), RamTier.gb2);
      expect(tierFor(2.7), RamTier.gb2);
      expect(tierFor(2.8), RamTier.gb3to4);
      expect(tierFor(4), RamTier.gb3to4);
      expect(tierFor(4.5), RamTier.gb3to4);
      // Real 6 GB Android phones reserve ~0.5–0.9 GiB for kernel/GPU/modem.
      expect(tierFor(5.3), RamTier.gb6to8);
      expect(tierFor(5.4), RamTier.gb6to8);
      expect(tierFor(5.6), RamTier.gb6to8);
      expect(tierFor(8), RamTier.gb6to8);
      expect(tierFor(10.6), RamTier.gb12to16);
      expect(tierFor(12), RamTier.gb12to16);
      expect(tierFor(16), RamTier.gb12to16);
      expect(tierFor(22), RamTier.gb24to32);
      expect(tierFor(32), RamTier.gb24to32);
    });

    test('computes conservative safe and tight memory budgets', () {
      const total = 8 * kGiB;
      const available = 4 * kGiB;
      final profile = testDevice(
        totalRamBytes: total,
        availableRamBytes: available,
      );
      expect(profile.safeBudgetBytes, (available * 0.80).round());
      expect(profile.tightBudgetBytes, (available * 0.95).round());
      // 80% of available (3.2 GiB) is below 45% of total (3.6 GiB).
      expect(profile.safeBudgetBytes, lessThan((total * 0.45).round()));
    });

    test('caps budgets by total RAM when available memory is high', () {
      final profile = testDevice(
        totalRamBytes: 4 * kGiB,
        availableRamBytes: 4 * kGiB,
      );
      expect(profile.safeBudgetBytes, (4 * kGiB * 0.45).round());
      expect(profile.tightBudgetBytes, (4 * kGiB * 0.55).round());
    });

    test('falls back to total RAM fractions when available RAM is unknown', () {
      final profile = testDevice(
        totalRamBytes: 6 * kGiB,
        availableRamBytes: 0,
      );
      expect(profile.safeBudgetBytes, (6 * kGiB * 0.40).round());
      expect(profile.tightBudgetBytes, (6 * kGiB * 0.50).round());
    });

    test('unsupported profiles report zero budgets', () {
      final profile = DeviceProfile.unsupported();
      expect(profile.platformSupported, isFalse);
      expect(profile.safeBudgetBytes, 0);
      expect(profile.tightBudgetBytes, 0);
      expect(profile.ramTier, RamTier.unknown);
      expect(profile.recommendedThreads, 1);
      expect(profile.androidVersionLabel, 'Unavailable');
      expect(profile.thermalLabel, 'Unavailable');
    });

    test('chooses a bounded number of decode threads', () {
      int threads(int cores) => testDevice(cpuCores: cores).recommendedThreads;
      expect(threads(0), 1);
      expect(threads(1), 1);
      expect(threads(2), 1);
      expect(threads(3), 2);
      expect(threads(4), 2);
      expect(threads(6), 3);
      expect(threads(8), 4);
      expect(threads(16), 4);
      // Thermal throttling (status >= 2) caps threads at 2.
      expect(testDevice(cpuCores: 8, thermalStatus: 2).isOverheating, isTrue);
      expect(testDevice(cpuCores: 8, thermalStatus: 2).recommendedThreads, 2);
      expect(testDevice(cpuCores: 8, thermalStatus: 1).isOverheating, isFalse);
      expect(testDevice(cpuCores: 8, thermalStatus: 1).recommendedThreads, 4);
    });

    test('formats Android version and thermal labels', () {
      expect(testDevice(sdkInt: 36).androidVersionLabel, 'Android 16 (API 36)');
      expect(testDevice(sdkInt: 31).androidVersionLabel, 'Android 12 (API 31)');
      expect(testDevice(sdkInt: 24).androidVersionLabel, 'Android 7.0 (API 24)');
      expect(testDevice(sdkInt: 99).androidVersionLabel, 'API 99');
      expect(testDevice(thermalStatus: 0).thermalLabel, 'Nominal (cool)');
      expect(
        testDevice(thermalStatus: 3).thermalLabel,
        'Severe throttling',
      );
      expect(testDevice(thermalStatus: null).thermalLabel, 'Unavailable');
      expect(testDevice(thermalStatus: 9).thermalLabel, 'Unknown (9)');
    });

    test('parses the platform map defensively', () {
      final profile = DeviceProfile.fromMap({
        'totalRamBytes': '8589934592',
        'availableRamBytes': 3221225472.0,
        'lowRamDevice': true,
        'sdkInt': '36',
        'supportedAbis': ['arm64-v8a', 'armeabi-v7a'],
        'cpuCores': 8,
        'manufacturer': 'Google',
        'model': 'Pixel 9',
        'socModel': '',
        'thermalStatus': 2,
        'glEsVersion': 3.2,
      });
      expect(profile.platformSupported, isTrue);
      expect(profile.totalRamBytes, 8589934592);
      expect(profile.availableRamBytes, 3221225472);
      expect(profile.lowRamDevice, isTrue);
      expect(profile.sdkInt, 36);
      expect(profile.abi, 'arm64-v8a');
      expect(profile.abiList, ['arm64-v8a', 'armeabi-v7a']);
      expect(profile.is64BitArm, isTrue);
      expect(profile.manufacturer, 'Google');
      expect(profile.model, 'Pixel 9');
      expect(profile.socModel, 'Unknown');
      expect(profile.thermalStatus, 2);
      expect(profile.glEsVersion, '3.2');
      expect(profile.ramTier, RamTier.gb6to8);

      final sparse = DeviceProfile.fromMap(const {});
      expect(sparse.totalRamBytes, 0);
      expect(sparse.abi, 'unknown');
      expect(sparse.model, 'Unknown');
      expect(sparse.thermalStatus, isNull);
      expect(sparse.is64BitArm, isFalse);
    });
  });

  group('MemoryEstimator', () {
    test('scratch memory is at least 64 MiB or 12% of the weights', () {
      expect(
        MemoryEstimator.scratchBytesFor(testModel(downloadSizeBytes: 100 * kMiB)),
        64 * kMiB,
      );
      expect(
        MemoryEstimator.scratchBytesFor(testModel(downloadSizeBytes: 1 * kGiB)),
        (1 * kGiB * 0.12).round(),
      );
    });

    test('clamps context sizes to multiples of 512 within the model limit', () {
      final model = testModel(contextLength: 8192);
      expect(MemoryEstimator.clampContext(model, 100), 512);
      expect(MemoryEstimator.clampContext(model, 512), 512);
      expect(MemoryEstimator.clampContext(model, 600), 512);
      expect(MemoryEstimator.clampContext(model, 1000), 512);
      expect(MemoryEstimator.clampContext(model, 1536), 1536);
      expect(MemoryEstimator.clampContext(model, 4096), 4096);
      expect(MemoryEstimator.clampContext(model, 8192), 8192);
      expect(MemoryEstimator.clampContext(model, 32768), 8192);

      final short = testModel(contextLength: 3000);
      expect(MemoryEstimator.clampContext(short, 3000), 2560);
      expect(MemoryEstimator.clampContext(short, 4096), 2560);

      final odd = testModel(contextLength: 700);
      expect(MemoryEstimator.clampContext(odd, 700), 512);
      expect(MemoryEstimator.clampContext(odd, 512), 512);
    });

    test('totalForContext adds weights, KV cache and scratch', () {
      final model = testModel(
        downloadSizeBytes: 200 * kMiB,
        kvBytesPerToken: 1024,
      );
      // 200 MiB weights + 512 * 1024 KV + max(64 MiB, 24 MiB) scratch.
      expect(
        MemoryEstimator.totalForContext(model, 512),
        200 * kMiB + 512 * 1024 + 64 * kMiB,
      );
    });

    test('recommends a tiny model at full context on an 8 GB device', () {
      final model = testModel(
        downloadSizeBytes: 100 * kMiB,
        kvBytesPerToken: 23040,
        contextLength: 8192,
      );
      final device = testDevice(); // 8 GiB total, 4 GiB available.
      final estimate = MemoryEstimator.estimate(model, device);

      expect(estimate.fit, FitLevel.recommended);
      expect(estimate.contextTokens, 8192);
      expect(estimate.weightsBytes, model.downloadSizeBytes);
      expect(estimate.kvCacheBytes, model.kvBytesPerToken * 8192);
      expect(estimate.scratchBytes, 64 * kMiB);
      expect(
        estimate.requiredRamBytes,
        estimate.weightsBytes + estimate.kvCacheBytes + estimate.scratchBytes,
      );
      expect(estimate.requiredRamBytes, lessThanOrEqualTo(device.safeBudgetBytes));
    });

    test('respects a context preference cap and automatic sizing', () {
      final model = testModel(contextLength: 8192);
      final device = testDevice();
      expect(
        MemoryEstimator.estimate(model, device, contextPreference: 2048)
            .contextTokens,
        2048,
      );
      expect(
        MemoryEstimator.estimate(model, device).contextTokens,
        8192,
      );
      expect(
        MemoryEstimator.chooseContext(model, device, contextPreference: 512),
        512,
      );
    });

    test('marks a tight fit as "May run" with the smallest context', () {
      // 2 GiB device with 1 GiB available: safe = 0.8 GiB, tight = 0.95 GiB.
      final device = testDevice(
        totalRamBytes: 2 * kGiB,
        availableRamBytes: 1 * kGiB,
      );
      final model = testModel(
        downloadSizeBytes: 760 * kMiB,
        kvBytesPerToken: 4096,
        contextLength: 8192,
      );
      final estimate = MemoryEstimator.estimate(model, device);

      expect(device.safeBudgetBytes, (1 * kGiB * 0.80).round());
      expect(device.tightBudgetBytes, (1 * kGiB * 0.95).round());
      expect(estimate.contextTokens, 512);
      expect(estimate.requiredRamBytes, greaterThan(device.safeBudgetBytes));
      expect(estimate.requiredRamBytes, lessThanOrEqualTo(device.tightBudgetBytes));
      expect(estimate.fit, FitLevel.possible);
    });

    test('marks models above the tight budget as not recommended', () {
      final device = testDevice(
        totalRamBytes: 2 * kGiB,
        availableRamBytes: 1 * kGiB,
      );
      final model = testModel(
        downloadSizeBytes: 1500 * kMiB,
        kvBytesPerToken: 8192,
      );
      final estimate = MemoryEstimator.estimate(model, device);
      expect(estimate.fit, FitLevel.notRecommended);
      expect(estimate.contextTokens, 512);
      expect(estimate.requiredRamBytes, greaterThan(device.tightBudgetBytes));
    });

    test('unsupported devices never get a positive recommendation', () {
      final estimate = MemoryEstimator.estimate(
        testModel(),
        DeviceProfile.unsupported(),
      );
      expect(estimate.fit, FitLevel.notRecommended);
      expect(estimate.safeBudgetBytes, 0);
      expect(estimate.tightBudgetBytes, 0);

      // With no budget the chooser falls back to at most 4096 tokens.
      expect(estimate.contextTokens, 4096);
      final capped = MemoryEstimator.estimate(
        testModel(contextLength: 2048),
        DeviceProfile.unsupported(),
      );
      expect(capped.contextTokens, 2048);
    });

    test('fit labels and descriptions are explicit estimates', () {
      expect(FitLevel.recommended.label, 'Runs well');
      expect(FitLevel.possible.label, 'May run');
      expect(FitLevel.notRecommended.label, 'Not recommended');
      expect(FitLevel.recommended.description, contains('memory budget'));
    });

    test('chooseRuntimeContext protects multi-turn memory on 4+ GiB devices', () {
      // 4 GiB phone with 2.2 GiB available: safe = 1.76 GiB, tight = 2.09 GiB.
      final device = testDevice(
        totalRamBytes: 4 * kGiB,
        availableRamBytes: (2.2 * kGiB).round(),
      );
      final model = testModel(
        downloadSizeBytes: 1560 * kMiB,
        kvBytesPerToken: 114688, // ~224 MiB for 2048 ctx
        contextLength: 8192,
      );
      expect(MemoryEstimator.chooseContext(model, device), 512);
      expect(MemoryEstimator.chooseRuntimeContext(model, device), 2048);
      // Explicit user preference is always respected.
      expect(
        MemoryEstimator.chooseRuntimeContext(
          model,
          device,
          contextPreference: 512,
        ),
        512,
      );
    });
  });
}
