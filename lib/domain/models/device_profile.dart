/// Device profile captured from the Android platform channel.
library;

import 'dart:math' as math;

class DeviceProfile {
  const DeviceProfile({
    required this.platformSupported,
    required this.totalRamBytes,
    required this.availableRamBytes,
    required this.lowRamDevice,
    required this.sdkInt,
    required this.abi,
    required this.abiList,
    required this.cpuCores,
    required this.manufacturer,
    required this.model,
    required this.socModel,
    required this.hardware,
    required this.totalStorageBytes,
    required this.freeStorageBytes,
    required this.thermalStatus,
    required this.glEsVersion,
  });

  factory DeviceProfile.unsupported() => const DeviceProfile(
    platformSupported: false,
    totalRamBytes: 0,
    availableRamBytes: 0,
    lowRamDevice: false,
    sdkInt: 0,
    abi: 'unknown',
    abiList: [],
    cpuCores: 0,
    manufacturer: 'Unknown',
    model: 'Unknown device',
    socModel: 'Unknown',
    hardware: 'unknown',
    totalStorageBytes: 0,
    freeStorageBytes: 0,
    thermalStatus: null,
    glEsVersion: null,
  );

  factory DeviceProfile.fromMap(Map<dynamic, dynamic> map) {
    int intOf(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    String strOf(dynamic v, [String fallback = 'Unknown']) {
      final s = v?.toString() ?? '';
      return s.isEmpty ? fallback : s;
    }

    final abiList = (map['supportedAbis'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList(growable: false);

    return DeviceProfile(
      platformSupported: true,
      totalRamBytes: intOf(map['totalRamBytes']),
      availableRamBytes: intOf(map['availableRamBytes']),
      lowRamDevice: map['lowRamDevice'] == true,
      sdkInt: intOf(map['sdkInt']),
      abi: strOf(map['abi'], abiList.isNotEmpty ? abiList.first : 'unknown'),
      abiList: abiList,
      cpuCores: intOf(map['cpuCores']),
      manufacturer: strOf(map['manufacturer']),
      model: strOf(map['model']),
      socModel: strOf(map['socModel']),
      hardware: strOf(map['hardware']),
      totalStorageBytes: intOf(map['totalStorageBytes']),
      freeStorageBytes: intOf(map['freeStorageBytes']),
      thermalStatus: map['thermalStatus'] is num
          ? (map['thermalStatus'] as num).toInt()
          : null,
      glEsVersion: map['glEsVersion']?.toString(),
    );
  }

  final bool platformSupported;
  final int totalRamBytes;
  final int availableRamBytes;
  final bool lowRamDevice;
  final int sdkInt;
  final String abi;
  final List<String> abiList;
  final int cpuCores;
  final String manufacturer;
  final String model;
  final String socModel;
  final String hardware;
  final int totalStorageBytes;
  final int freeStorageBytes;
  final int? thermalStatus;
  final String? glEsVersion;

  bool get is64BitArm => abi == 'arm64-v8a' || abiList.contains('arm64-v8a');

  String get androidVersionLabel {
    if (!platformSupported || sdkInt <= 0) return 'Unavailable';
    return switch (sdkInt) {
      36 => 'Android 16 (API 36)',
      35 => 'Android 15 (API 35)',
      34 => 'Android 14 (API 34)',
      33 => 'Android 13 (API 33)',
      32 => 'Android 12L (API 32)',
      31 => 'Android 12 (API 31)',
      30 => 'Android 11 (API 30)',
      29 => 'Android 10 (API 29)',
      28 => 'Android 9 (API 28)',
      27 => 'Android 8.1 (API 27)',
      26 => 'Android 8.0 (API 26)',
      25 => 'Android 7.1 (API 25)',
      24 => 'Android 7.0 (API 24)',
      _ => 'API $sdkInt',
    };
  }

  /// Maps physical RAM to the published device tiers.
  ///
  /// Android reserves ~0.4–0.9 GiB of RAM for kernel/GPU/modem, so a 6 GB
  /// phone typically reports ~5.1–5.5 GiB to `ActivityManager.MemoryInfo`.
  RamTier get ramTier {
    if (totalRamBytes <= 0) return RamTier.unknown;
    const gib = 1024 * 1024 * 1024;
    final gb = totalRamBytes / gib;
    if (gb < 2.75) return RamTier.gb2;
    if (gb < 4.6) return RamTier.gb3to4;
    if (gb < 10.5) return RamTier.gb6to8;
    if (gb < 21.0) return RamTier.gb12to16;
    return RamTier.gb24to32;
  }

  /// True when Android reports moderate or worse thermal throttling (`>= 2`).
  bool get isOverheating => thermalStatus != null && thermalStatus! >= 2;

  String get thermalLabel {
    if (thermalStatus == null) return 'Unavailable';
    return switch (thermalStatus!) {
      0 => 'Nominal (cool)',
      1 => 'Light throttling',
      2 => 'Moderate throttling',
      3 => 'Severe throttling',
      4 => 'Critical',
      5 => 'Emergency',
      6 => 'Shutdown',
      _ => 'Unknown ($thermalStatus)',
    };
  }

  /// Number of decode threads used by the inference worker.
  /// Drops to at most 2 threads when Android reports thermal throttling.
  int get recommendedThreads {
    if (cpuCores <= 1) return 1;
    final base = math.min(4, math.max(1, (cpuCores / 2).ceil()));
    if (isOverheating) return math.min(2, base);
    return base;
  }

  /// Conservative memory budget used for recommendation checks.
  /// Real available memory fluctuates; this is deliberately an estimate.
  int get safeBudgetBytes {
    if (!platformSupported || totalRamBytes <= 0) return 0;
    final fromAvailable = availableRamBytes > 0
        ? (availableRamBytes * 0.80).round()
        : (totalRamBytes * 0.40).round();
    final fromTotal = (totalRamBytes * 0.45).round();
    return math.min(fromAvailable, fromTotal);
  }

  /// Upper bound for a model that can be considered usable at all.
  int get tightBudgetBytes {
    if (!platformSupported || totalRamBytes <= 0) return 0;
    final fromAvailable = availableRamBytes > 0
        ? (availableRamBytes * 0.95).round()
        : (totalRamBytes * 0.50).round();
    final fromTotal = (totalRamBytes * 0.55).round();
    return math.min(fromAvailable, fromTotal);
  }
}

enum RamTier {
  gb2('2 GB', 'Entry-level memory'),
  gb3to4('3 – 4 GB', 'Light usage'),
  gb6to8('6 – 8 GB', 'Balanced'),
  gb12to16('12 – 16 GB', 'Enthusiast'),
  gb24to32('24 – 32 GB', 'Flagship'),
  unknown('Unknown', 'Memory tier unavailable');

  const RamTier(this.label, this.description);
  final String label;
  final String description;
}
