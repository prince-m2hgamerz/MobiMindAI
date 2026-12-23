import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;

import '../../domain/models/chat_models.dart';
import '../../domain/models/model_info.dart';
import '../local/app_database.dart';
import '../local/db_mappers.dart';

class DownloadException implements Exception {
  DownloadException(this.message);
  final String message;
  @override
  String toString() => message;
}

class _ActiveDownload {
  _ActiveDownload(this.modelId, this.token);

  final String modelId;
  final CancelToken token;
  bool pauseRequested = false;
  bool cancelRequested = false;
  int lastProgressAt = 0;
  int lastSampleAt = 0;
  int lastSampleBytes = 0;
  double? speed;
}

/// Resumable, SHA-256 verified model downloader with bounded concurrency.
///
/// Downloads run while the app process is alive. Android may suspend or kill
/// the process in the background; in-progress tasks are persisted as paused and
/// can be resumed from the Download Manager. Background download services are
/// intentionally not implemented in this release.
class DownloadManager {
  DownloadManager({
    required this._db,
    required List<ModelInfo> catalog,
    required Directory rootDirectory,
    this._freeStorageBytes,
    this._isWifiOnlyEnabled,
    this._isUnmeteredConnection,
    Dio? dio,
    int maxConcurrent = 2,
  }) : _root = rootDirectory,
       _catalog = {for (final m in catalog) m.id: m},
       _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 30),
               sendTimeout: const Duration(seconds: 30),
               receiveTimeout: const Duration(seconds: 60),
             ),
           ),
       _maxConcurrent = maxConcurrent < 1 ? 1 : maxConcurrent;

  static const int storageSafetyMarginBytes = 128 * 1024 * 1024;
  static const int _progressEmitIntervalMs = 150;

  final AppDatabase _db;
  final Directory _root;
  final Map<String, ModelInfo> _catalog;
  final Future<int> Function()? _freeStorageBytes;
  final Future<bool> Function()? _isWifiOnlyEnabled;
  final Future<bool> Function()? _isUnmeteredConnection;
  final Dio _dio;
  final int _maxConcurrent;

  final Map<String, DownloadTask> _tasks = {};
  final Map<String, _ActiveDownload> _active = {};
  final StreamController<List<DownloadTask>> _changes =
      StreamController<List<DownloadTask>>.broadcast();

  bool _initialized = false;
  bool _disposed = false;
  Future<void> _dbQueue = Future.value();

  Stream<List<DownloadTask>> get changes => _changes.stream;

  List<DownloadTask> get tasks {
    final list = _tasks.values.toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  DownloadTask? taskFor(String modelId) => _tasks[modelId];

  Directory get _downloadsDir => Directory(p.join(_root.path, 'downloads'));
  Directory get _modelsDir => Directory(p.join(_root.path, 'models'));

  File partFileFor(String modelId) =>
      File(p.join(_downloadsDir.path, '$modelId.part'));

  File finalFileFor(ModelInfo model) =>
      File(p.join(_modelsDir.path, '${model.id}.gguf'));

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    final rows = await _db.getDownloadTasks();
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final row in rows) {
      if (row.status == DownloadStatus.completed.wireName ||
          row.status == DownloadStatus.cancelled.wireName ||
          !_catalog.containsKey(row.modelId)) {
        await _db.deleteDownloadTask(row.modelId);
        continue;
      }
      var task = row.toDomain();
      if (task.status == DownloadStatus.verifying) {
        task = task.copyWith(
          status: DownloadStatus.paused,
          error: 'Verification was interrupted. Tap resume to verify again.',
          clearSpeed: true,
          updatedAt: now,
          partPath: partFileFor(row.modelId).path,
        );
      } else if (task.status == DownloadStatus.downloading ||
          task.status == DownloadStatus.queued) {
        task = task.copyWith(
          status: DownloadStatus.paused,
          error: 'Download was interrupted when the app closed. Tap resume to continue.',
          clearSpeed: true,
          updatedAt: now,
          partPath: partFileFor(row.modelId).path,
        );
      }
      _tasks[row.modelId] = task;
      _persist(task);
    }
    await _dbQueue;
    _emit();
  }

  Future<void> enqueue(String modelId) async {
    if (_disposed) throw DownloadException('Download manager is disposed.');
    final model = _catalog[modelId];
    if (model == null) {
      throw DownloadException('This model is not in the verified catalog.');
    }
    if (!model.isSafeCatalogUrl) {
      throw DownloadException('Refusing to download from an unverified URL.');
    }
    if (await _db.getInstalledModel(modelId) != null) {
      throw DownloadException('${model.displayName} is already installed.');
    }
    await _ensureNetworkAllowed();
    final existing = _tasks[modelId];
    if (existing != null) {
      if (existing.status.isActive) return;
      if (existing.status == DownloadStatus.completed) {
        _tasks.remove(modelId);
      } else if (existing.status == DownloadStatus.paused ||
          existing.status == DownloadStatus.failed) {
        await resume(modelId);
        return;
      }
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final task = DownloadTask(
      modelId: modelId,
      status: DownloadStatus.queued,
      receivedBytes: 0,
      totalBytes: model.downloadSizeBytes,
      updatedAt: now,
      partPath: partFileFor(modelId).path,
    );
    _put(task, persist: true);
    _pumpQueue();
  }

  Future<void> pause(String modelId) async {
    final task = _tasks[modelId];
    if (task == null) return;
    final active = _active[modelId];
    if (active != null) {
      if (task.status == DownloadStatus.verifying) return;
      active.pauseRequested = true;
      active.token.cancel('paused');
      return;
    }
    if (task.status == DownloadStatus.queued) {
      _put(
        task.copyWith(
          status: DownloadStatus.paused,
          clearSpeed: true,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
        persist: true,
      );
    }
  }

  Future<void> resume(String modelId) async {
    if (_disposed) return;
    final task = _tasks[modelId];
    final model = _catalog[modelId];
    if (task == null || model == null) {
      if (model != null) await enqueue(modelId);
      return;
    }
    if (await _db.getInstalledModel(modelId) != null) {
      handleModelDeleted(modelId);
      return;
    }
    if (task.status.isActive) return;
    await _ensureNetworkAllowed();
    final updated = task.copyWith(
      status: DownloadStatus.queued,
      clearError: true,
      clearSpeed: true,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      partPath: partFileFor(modelId).path,
    );
    _put(updated, persist: true);
    _pumpQueue();
  }

  Future<void> retry(String modelId) => resume(modelId);

  Future<void> cancel(String modelId) async {
    final task = _tasks[modelId];
    if (task == null) return;
    final active = _active[modelId];
    if (active != null) {
      active.pauseRequested = false;
      active.cancelRequested = true;
      active.token.cancel('cancelled');
      return;
    }
    _tasks.remove(modelId);
    _emit();
    await _deleteQuietly(partFileFor(modelId));
    await _db.deleteDownloadTask(modelId);
  }

  Future<void> clearFinished() async {
    _tasks.removeWhere(
      (_, t) =>
          t.status == DownloadStatus.completed ||
          t.status == DownloadStatus.cancelled,
    );
    _emit();
  }

  /// Called after an installed model is deleted so it can be downloaded again.
  void handleModelDeleted(String modelId) {
    if (_active.containsKey(modelId)) return;
    final task = _tasks[modelId];
    if (task != null) {
      _tasks.remove(modelId);
      _emit();
    }
    // A stale partial file is harmless, but remove leftovers after uninstall.
    _deleteQuietly(partFileFor(modelId));
    _enqueueDb(() => _db.deleteDownloadTask(modelId));
  }

  void _pumpQueue() {
    if (_disposed) return;
    while (_active.length < _maxConcurrent) {
      // A task is put into [_active] before its async [_runTask] reaches its
      // first await, so it is still "queued" in [_tasks]. Exclude active ids
      // here or the loop would pick the same queued task forever.
      final queued = _tasks.values
          .where(
            (t) =>
                t.status == DownloadStatus.queued &&
                !_active.containsKey(t.modelId),
          )
          .toList()
        ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
      if (queued.isEmpty) break;
      final next = queued.first;
      final active = _ActiveDownload(next.modelId, CancelToken());
      _active[next.modelId] = active;
      unawaited(_runTask(next.modelId, active));
    }
  }

  Future<void> _runTask(String modelId, _ActiveDownload active) async {
    final model = _catalog[modelId]!;
    final partFile = partFileFor(modelId);
    RandomAccessFile? raf;
    Future<void> closeRaf() async {
      final open = raf;
      raf = null;
      if (open == null) return;
      try {
        await open.close();
      } catch (_) {}
    }

    var received = 0;
    int now() => DateTime.now().millisecondsSinceEpoch;
    try {
      await _downloadsDir.create(recursive: true);
      await _modelsDir.create(recursive: true);

      var existing = 0;
      if (await partFile.exists()) {
        existing = await partFile.length();
      }
      if (existing > model.downloadSizeBytes) {
        await _deleteQuietly(partFile);
        existing = 0;
      }
      received = existing;
      final needDownload = existing < model.downloadSizeBytes;

      if (needDownload) {
        final free = await _readFreeStorage();
        if (free >= 0) {
          final needed =
              (model.downloadSizeBytes - existing) + storageSafetyMarginBytes;
          if (free < needed) {
            throw DownloadException(
              'Not enough free storage. Need about ${_formatBytes(needed)}, '
              'but only ${_formatBytes(free)} is available.',
            );
          }
        }

        _put(
          DownloadTask(
            modelId: modelId,
            status: DownloadStatus.downloading,
            receivedBytes: existing,
            totalBytes: model.downloadSizeBytes,
            updatedAt: now(),
            partPath: partFile.path,
          ),
          persist: true,
        );

        final headers = <String, dynamic>{};
        if (existing > 0) headers['range'] = 'bytes=$existing-';
        final response = await _dio.get<ResponseBody>(
          model.downloadUrl,
          options: Options(
            responseType: ResponseType.stream,
            followRedirects: true,
            headers: headers.isEmpty ? null : headers,
            validateStatus: (s) => s == 200 || s == 206,
            receiveTimeout: const Duration(seconds: 60),
          ),
          cancelToken: active.token,
        );
        if (active.pauseRequested || active.cancelRequested) {
          if (active.cancelRequested) {
            await _removeWithPart(modelId, partFile);
          } else {
            _put(
              _tasks[modelId]!.copyWith(
                status: DownloadStatus.paused,
                receivedBytes: existing,
                clearSpeed: true,
                clearError: true,
                updatedAt: now(),
              ),
              persist: true,
            );
          }
          return;
        }

        final body = response.data;
        if (body == null) {
          throw DownloadException('The download server returned an empty response.');
        }

        // Resume only when the server honored the Range header with a 206.
        final offset = (existing > 0 && response.statusCode == 206)
            ? existing
            : 0;
        final writer = await partFile.open(
          mode: offset > 0 ? FileMode.append : FileMode.write,
        );
        raf = writer;
        received = offset;
        active.lastSampleAt = DateTime.now().millisecondsSinceEpoch;
        active.lastSampleBytes = received;
        active.lastProgressAt = 0;
        _pumpProgress(modelId, active, received, model.downloadSizeBytes, force: true);

        await for (final Uint8List chunk in body.stream) {
          if (active.pauseRequested || active.cancelRequested) break;
          await writer.writeFrom(chunk);
          received += chunk.length;
          _pumpProgress(
            modelId,
            active,
            received,
            model.downloadSizeBytes,
          );
        }
        await closeRaf();

        if (active.pauseRequested) {
          _put(
            _tasks[modelId]!.copyWith(
              status: DownloadStatus.paused,
              receivedBytes: received,
              clearSpeed: true,
              clearError: true,
              updatedAt: now(),
            ),
            persist: true,
          );
          return;
        }
        if (active.cancelRequested) {
          await _removeWithPart(modelId, partFile);
          return;
        }
        if (received != model.downloadSizeBytes) {
          throw DownloadException(
            'Download ended early ($received of ${model.downloadSizeBytes} bytes). '
            'Tap Retry to resume from where it stopped.',
          );
        }
      }

      // ---------------------------------------------------------------------
      // Verify and install
      // ---------------------------------------------------------------------
      _put(
        _tasks[modelId]!.copyWith(
          status: DownloadStatus.verifying,
          receivedBytes: model.downloadSizeBytes,
          totalBytes: model.downloadSizeBytes,
          clearSpeed: true,
          clearError: true,
          updatedAt: now(),
        ),
        persist: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));

      if (active.cancelRequested) {
        await _removeWithPart(modelId, partFile);
        return;
      }
      if (active.pauseRequested) {
        _put(
          _tasks[modelId]!.copyWith(
            status: DownloadStatus.paused,
            receivedBytes: model.downloadSizeBytes,
            clearSpeed: true,
            updatedAt: now(),
          ),
          persist: true,
        );
        return;
      }

      final String digest;
      try {
        digest = (await sha256.bind(partFile.openRead()).first).toString();
      } catch (e) {
        throw DownloadException('Could not read the downloaded file for verification: $e');
      }
      if (active.cancelRequested) {
        await _removeWithPart(modelId, partFile);
        return;
      }
      if (digest.toLowerCase() != model.sha256.toLowerCase()) {
        await _deleteQuietly(partFile);
        throw DownloadException(
          'SHA-256 verification failed. The file did not match the verified '
          'checksum and was deleted.',
        );
      }

      final finalFile = finalFileFor(model);
      if (await finalFile.exists()) await finalFile.delete();
      try {
        await partFile.rename(finalFile.path);
      } on FileSystemException {
        await partFile.copy(finalFile.path);
        await _deleteQuietly(partFile);
      }

      final installedAt = now();
      await _db.upsertInstalledModel(
        InstalledModelsCompanion.insert(
          id: model.id,
          name: model.name,
          family: model.family,
          quantization: model.quantization,
          repoId: model.repoId,
          fileName: model.fileName,
          localPath: finalFile.path,
          sizeBytes: model.downloadSizeBytes,
          sha256: model.sha256,
          contextLength: model.contextLength,
          kvBytesPerToken: model.kvBytesPerToken,
          installedAt: installedAt,
          verified: const Value(true),
        ),
      );
      await _db.deleteDownloadTask(modelId);
      _put(
        _tasks[modelId]!.copyWith(
          status: DownloadStatus.completed,
          receivedBytes: model.downloadSizeBytes,
          totalBytes: model.downloadSizeBytes,
          clearSpeed: true,
          clearError: true,
          updatedAt: installedAt,
        ),
        persist: false,
      );
    } catch (e) {
      if (active.cancelRequested) {
        // Close the handle first: on Windows an open file cannot be deleted.
        await closeRaf();
        await _removeWithPart(modelId, partFile);
      } else if (active.pauseRequested) {
        final existingTask = _tasks[modelId];
        if (existingTask != null) {
          _put(
            existingTask.copyWith(
              status: DownloadStatus.paused,
              receivedBytes: received,
              clearSpeed: true,
              clearError: true,
              updatedAt: now(),
            ),
            persist: true,
          );
        }
      } else {
        final existingTask = _tasks[modelId];
        if (existingTask != null) {
          final message = e is DownloadException
              ? e.message
              : _friendlyError(e);
          _put(
            existingTask.copyWith(
              status: DownloadStatus.failed,
              receivedBytes: received,
              clearSpeed: true,
              error: message,
              updatedAt: now(),
            ),
            persist: true,
          );
        }
      }
    } finally {
      await closeRaf();
      _active.remove(modelId);
      if (!_disposed) _pumpQueue();
    }
  }

  void _pumpProgress(
    String modelId,
    _ActiveDownload active,
    int received,
    int total, {
    bool force = false,
  }) {
    final task = _tasks[modelId];
    if (task == null || active.cancelRequested || active.pauseRequested) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (!force && nowMs - active.lastProgressAt < _progressEmitIntervalMs) {
      return;
    }
    final elapsed = nowMs - active.lastSampleAt;
    if (elapsed >= 600) {
      final deltaBytes = received - active.lastSampleBytes;
      if (deltaBytes >= 0) {
        final instant = deltaBytes * 1000 / elapsed;
        active.speed = active.speed == null
            ? instant
            : (active.speed! * 0.65 + instant * 0.35);
      }
      active.lastSampleAt = nowMs;
      active.lastSampleBytes = received;
    }
    active.lastProgressAt = nowMs;
    _put(
      task.copyWith(
        status: DownloadStatus.downloading,
        receivedBytes: received,
        totalBytes: total,
        speedBytesPerSec: active.speed,
        updatedAt: nowMs,
      ),
      persist: false,
      emit: true,
    );
  }

  Future<void> _removeWithPart(String modelId, File partFile) async {
    _tasks.remove(modelId);
    _emit();
    await _deleteQuietly(partFile);
    await _db.deleteDownloadTask(modelId);
  }

  Future<int> _readFreeStorage() async {
    final callback = _freeStorageBytes;
    if (callback == null) return -1;
    try {
      return await callback();
    } catch (_) {
      return -1;
    }
  }

  Future<void> _ensureNetworkAllowed() async {
    final wifiOnlyCheck = _isWifiOnlyEnabled;
    final connCheck = _isUnmeteredConnection;
    if (wifiOnlyCheck == null || connCheck == null) return;
    final wifiOnly = await wifiOnlyCheck();
    if (!wifiOnly) return;
    final unmetered = await connCheck();
    if (!unmetered) {
      throw DownloadException(
        'Wi-Fi-only downloads is turned on. Connect to Wi-Fi, or turn off Wi-Fi-only in Downloads.',
      );
    }
  }

  String _friendlyError(Object error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'The connection timed out. Check your network and tap Retry.';
        case DioExceptionType.connectionError:
          return 'Could not connect to the model host. Check your internet connection.';
        case DioExceptionType.badResponse:
          final code = error.response?.statusCode;
          return code == 416
              ? 'The server rejected the resume range. Tap Retry.'
              : 'The download server responded with HTTP ${code ?? 'error'}. Tap Retry.';
        case DioExceptionType.cancel:
          return 'Download was cancelled.';
        default:
          return 'Download failed. Tap Retry to resume.';
      }
    }
    return 'Download failed: $error';
  }

  void _put(
    DownloadTask task, {
    required bool persist,
    bool emit = true,
  }) {
    if (_disposed) return;
    _tasks[task.modelId] = task;
    if (persist) _persist(task);
    if (emit) _emit();
  }

  void _emit() {
    if (_changes.isClosed) return;
    _changes.add(tasks);
  }

  void _persist(DownloadTask task) {
    final companion = DownloadTasksCompanion.insert(
      modelId: task.modelId,
      status: task.status.wireName,
      receivedBytes: Value(task.receivedBytes),
      totalBytes: Value(task.totalBytes),
      updatedAt: task.updatedAt,
      error: Value(task.error),
      partPath: Value(task.partPath),
    );
    _enqueueDb(() async {
      if (task.status == DownloadStatus.completed ||
          task.status == DownloadStatus.cancelled) {
        await _db.deleteDownloadTask(task.modelId);
      } else {
        await _db.upsertDownloadTask(companion);
      }
    });
  }

  void _enqueueDb(Future<void> Function() action) {
    _dbQueue = _dbQueue.then((_) => action()).catchError((_) {});
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  String _formatBytes(int bytes) {
    const units = ['B', 'KB', 'MB', 'GB'];
    var value = bytes.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    final digits = unit == 0 ? 0 : 1;
    return '${value.toStringAsFixed(digits)} ${units[unit]}';
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final active in _active.values) {
      active.cancelRequested = true;
      active.token.cancel('disposed');
    }
    _active.clear();
    await _dbQueue;
    await _changes.close();
  }
}
