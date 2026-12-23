import 'dart:async';
import 'dart:io';

import 'package:mobimind/domain/models/device_profile.dart';
import 'package:mobimind/domain/models/model_info.dart';

const int kGiB = 1024 * 1024 * 1024;
const int kMiB = 1024 * 1024;

ModelInfo testModel({
  String id = 'test-model',
  String name = 'Test Model',
  String family = 'SmolLM2',
  String developer = 'Test Lab',
  int parameters = 135000000,
  String parameterLabel = '135M',
  String quantization = 'Q4_K_M',
  ModelCategory category = ModelCategory.ultraLightweight,
  String repoId = 'test/repo',
  String fileName = 'model.gguf',
  int downloadSizeBytes = 100 * kMiB,
  String? sha256,
  int contextLength = 8192,
  String architecture = 'llama',
  int kvBytesPerToken = 23040,
  List<String> languages = const ['English'],
  List<String> capabilities = const ['Chat'],
  String license = 'apache-2.0',
  String licenseName = 'Apache 2.0',
  String licenseUrl = 'https://huggingface.co/test/repo',
  String? repoUrl,
  String description = 'A deterministic model fixture for tests.',
  String verifiedAt = '2026-12-23',
}) {
  return ModelInfo(
    id: id,
    name: name,
    family: family,
    developer: developer,
    parameters: parameters,
    parameterLabel: parameterLabel,
    quantization: quantization,
    category: category,
    repoId: repoId,
    fileName: fileName,
    downloadSizeBytes: downloadSizeBytes,
    sha256: sha256 ?? List.filled(64, 'a').join(),
    contextLength: contextLength,
    architecture: architecture,
    kvBytesPerToken: kvBytesPerToken,
    languages: languages,
    capabilities: capabilities,
    license: license,
    licenseName: licenseName,
    licenseUrl: licenseUrl,
    repoUrl: repoUrl ?? 'https://huggingface.co/$repoId',
    description: description,
    verifiedAt: verifiedAt,
  );
}

DeviceProfile testDevice({
  bool platformSupported = true,
  int totalRamBytes = 8 * kGiB,
  int availableRamBytes = 4 * kGiB,
  bool lowRamDevice = false,
  int sdkInt = 36,
  String abi = 'arm64-v8a',
  List<String> abiList = const ['arm64-v8a', 'armeabi-v7a'],
  int cpuCores = 8,
  String manufacturer = 'TestCorp',
  String model = 'Pixel Test',
  String socModel = 'Test SoC',
  String hardware = 'test',
  int totalStorageBytes = 128 * kGiB,
  int freeStorageBytes = 40 * kGiB,
  int? thermalStatus = 0,
  String? glEsVersion = '3.2',
}) {
  return DeviceProfile(
    platformSupported: platformSupported,
    totalRamBytes: totalRamBytes,
    availableRamBytes: availableRamBytes,
    lowRamDevice: lowRamDevice,
    sdkInt: sdkInt,
    abi: abi,
    abiList: abiList,
    cpuCores: cpuCores,
    manufacturer: manufacturer,
    model: model,
    socModel: socModel,
    hardware: hardware,
    totalStorageBytes: totalStorageBytes,
    freeStorageBytes: freeStorageBytes,
    thermalStatus: thermalStatus,
    glEsVersion: glEsVersion,
  );
}

/// Polls [condition] until it returns true or [timeout] elapses.
Future<void> waitUntil(
  FutureOr<bool> Function() condition, {
  Duration timeout = const Duration(seconds: 8),
  Duration interval = const Duration(milliseconds: 5),
  String? reason,
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    if (await condition()) return;
    await Future<void>.delayed(interval);
  }
  throw TimeoutException(reason ?? 'Condition was not met in time');
}

/// Recursively deletes a temporary directory, ignoring errors on Windows
/// where a file may still be closing.
Future<void> deleteTempDirectory(Directory dir) async {
  for (var attempt = 0; attempt < 5; attempt++) {
    try {
      if (await dir.exists()) await dir.delete(recursive: true);
      return;
    } catch (_) {
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }
  }
}
