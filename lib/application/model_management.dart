import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/chat_models.dart';
import 'providers.dart';

/// Coordinates selecting, installing and removing on-device models.
class ModelManagement {
  ModelManagement(this._ref);

  final Ref _ref;

  Future<void> selectModel(String? modelId) {
    return _ref.read(settingsProvider.notifier).selectModel(modelId);
  }

  /// Deletes an installed model's file, its database row and any stale
  /// download task. Returns an error message on failure, or null on success.
  Future<String?> deleteInstalled(InstalledModel model) async {
    final env = _ref.read(environmentProvider);
    // Unload the model first so the file handle is released on every platform.
    if (env.engine.loaded?.modelId == model.id) {
      try {
        await env.engine.unload();
      } catch (_) {
        // The engine may already be stopped; deletion below still applies.
      }
    }
    try {
      final file = File(model.localPath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      return 'Could not delete the model file. Close any chat using it and try again.';
    }
    await env.db.deleteInstalledModel(model.id);
    env.downloadManager.handleModelDeleted(model.id);

    final settings = _ref.read(settingsProvider);
    if (settings.selectedModelId == model.id) {
      final remaining = await env.db.getInstalledModels();
      await _ref
          .read(settingsProvider.notifier)
          .selectModel(remaining.isEmpty ? null : remaining.first.id);
    }
    return null;
  }
}

final modelManagementProvider = Provider<ModelManagement>(
  (ref) => ModelManagement(ref),
);
