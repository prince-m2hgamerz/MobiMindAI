import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobimind/data/downloads/download_manager.dart';
import 'package:mobimind/data/local/app_database.dart';
import 'package:mobimind/domain/models/chat_models.dart';
import 'package:mobimind/domain/models/model_info.dart';

import 'helpers/fixtures.dart';

// ---------------------------------------------------------------------------
// Fake Hugging Face host for download tests.
// ---------------------------------------------------------------------------

List<int> makeContent(int length, {int seed = 7}) =>
    List<int>.generate(length, (i) => (i * 31 + seed) % 256);

String sha256Hex(List<int> bytes) => crypto.sha256.convert(bytes).toString();

String? _header(RequestOptions options, String name) {
  for (final entry in options.headers.entries) {
    if (entry.key.toLowerCase() == name) return entry.value?.toString();
  }
  return null;
}

class FakeModelRequest {
  FakeModelRequest._(
    this.options,
    this.statusCode,
    this.body,
    this.offset,
    this._controller,
    this._onFinished,
  );

  final RequestOptions options;
  final int statusCode;

  /// Response bytes (the remainder of the file when a range was requested).
  final List<int> body;

  /// Absolute file offset where [body] starts (0 for a full response).
  final int offset;
  final StreamController<Uint8List> _controller;
  final void Function() _onFinished;

  int _sent = 0;
  bool _closed = false;

  int get sentBytes => _sent;
  int get remainingBytes => body.length - _sent;
  bool get isClosed => _closed;
  String get url => options.uri.toString();
  String? get rangeHeader => _header(options, 'range');

  /// Pushes up to [count] bytes as a single chunk.
  void sendBytes(int count) {
    if (_closed || _sent >= body.length) return;
    final end = math.min(_sent + count, body.length);
    final chunk = Uint8List.fromList(body.sublist(_sent, end));
    _sent = end;
    _controller.add(chunk);
  }

  /// Pushes the rest of the body in chunks (stream left open).
  void sendAll({int chunkSize = 1 << 20}) {
    while (!_closed && _sent < body.length) {
      sendBytes(chunkSize);
    }
  }

  /// Ends the response (possibly before the whole body was sent).
  void finish() {
    if (_closed) return;
    _closed = true;
    _controller.close();
    _onFinished();
  }
}

/// In-memory stand-in for `huggingface.co` used by the fake [Dio] adapter.
class FakeModelServer implements HttpClientAdapter {
  FakeModelServer({
    this.chunkDelay,
    this.chunkSize = 512,
    this.honorRange = true,
  });

  /// When non-null the body streams automatically with this delay between
  /// chunks. When null the test drives chunks through [FakeModelRequest].
  final Duration? chunkDelay;
  final int chunkSize;
  bool honorRange;

  final Map<String, List<int>> files = {};
  final List<FakeModelRequest> requests = [];
  final Set<FakeModelRequest> _open = {};

  /// When true every request throws a connection error.
  bool refuseConnections = false;

  int get activeRequests => _open.length;
  int maxActiveRequests = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (refuseConnections) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'Simulated offline device',
      );
    }

    final bytes = files[options.uri.toString()];
    if (bytes == null) {
      return ResponseBody.fromString(
        'Not found',
        404,
        headers: {
          Headers.contentTypeHeader: ['text/plain'],
        },
      );
    }

    var start = 0;
    final range = _header(options, 'range');
    if (honorRange &&
        range != null &&
        range.startsWith('bytes=') &&
        range.endsWith('-')) {
      final parsed = int.tryParse(range.substring(6, range.length - 1));
      if (parsed != null && parsed > 0) {
        if (parsed >= bytes.length) {
          return ResponseBody.fromString('Range not satisfiable', 416);
        }
        start = parsed;
      }
    }

    final body = bytes.sublist(start);
    final status = start > 0 ? 206 : 200;
    late final StreamController<Uint8List> controller;
    late final FakeModelRequest request;
    var released = false;
    var cancelled = false;

    void release() {
      if (released) return;
      released = true;
      _open.remove(request);
    }

    controller = StreamController<Uint8List>(
      onListen: () {
        if (chunkDelay != null) {
          unawaited(_autoPump(request, controller, release, () => cancelled));
        }
      },
      onCancel: release,
    );

    request = FakeModelRequest._(
      options,
      status,
      body,
      start,
      controller,
      release,
    );
    requests.add(request);
    _open.add(request);
    if (_open.length > maxActiveRequests) {
      maxActiveRequests = _open.length;
    }

    cancelFuture?.whenComplete(() {
      cancelled = true;
      release();
    });

    return ResponseBody(
      controller.stream,
      status,
      headers: {
        Headers.contentLengthHeader: ['${body.length}'],
        Headers.contentTypeHeader: ['application/octet-stream'],
      },
      onClose: release,
    );
  }

  Future<void> _autoPump(
    FakeModelRequest request,
    StreamController<Uint8List> controller,
    void Function() release,
    bool Function() isCancelled,
  ) async {
    final delay = chunkDelay ?? Duration.zero;
    while (!request.isClosed &&
        request.remainingBytes > 0 &&
        !isCancelled() &&
        !controller.isClosed) {
      if (delay > Duration.zero) {
        await Future<void>.delayed(delay);
      } else {
        await Future<void>.delayed(Duration.zero);
      }
      if (request.isClosed || isCancelled() || controller.isClosed) break;
      request.sendBytes(chunkSize);
    }
    if (!isCancelled() && !request.isClosed) {
      request.finish();
    }
    release();
  }

  @override
  void close({bool force = false}) {}
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  late AppDatabase db;
  late Directory tempDir;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
    await deleteTempDirectory(tempDir);
  });

  Future<Directory> makeTempDir() async {
    tempDir = await Directory.systemTemp.createTemp('mobimind_dl_');
    return tempDir;
  }

  ModelInfo modelFor(String id, List<int> content, {String? sha}) {
    return testModel(
      id: id,
      name: 'Model $id',
      repoId: 'test/$id',
      fileName: '$id.gguf',
      downloadSizeBytes: content.length,
      sha256: sha ?? sha256Hex(content),
      contextLength: 2048,
      kvBytesPerToken: 2048,
    );
  }

  DownloadManager buildManager(
    FakeModelServer server,
    List<ModelInfo> catalog, {
    Future<int> Function()? freeStorageBytes,
    int maxConcurrent = 2,
  }) {
    final dio = Dio();
    dio.httpClientAdapter = server;
    return DownloadManager(
      db: db,
      catalog: catalog,
      rootDirectory: tempDir,
      freeStorageBytes: freeStorageBytes ?? () async => 10 * kGiB,
      dio: dio,
      maxConcurrent: maxConcurrent,
    );
  }

  Future<void> waitForDbTask(
    String modelId,
    String status, {
    int? receivedBytes,
  }) {
    return waitUntil(() async {
      final rows = await db.getDownloadTasks();
      final row = rows.where((r) => r.modelId == modelId).firstOrNull;
      return row != null &&
          row.status == status &&
          (receivedBytes == null || row.receivedBytes == receivedBytes);
    }, reason: 'DB row for $modelId never reached $status');
  }

  /// Progress events are throttled to one per 150 ms, but bytes are written
  /// to the partial file as each chunk arrives. Waiting on the file length is
  /// therefore the reliable signal that a chunk was fully processed.
  Future<void> waitForPartBytes(
    DownloadManager manager,
    String modelId,
    int bytes,
  ) {
    return waitUntil(() async {
      final file = manager.partFileFor(modelId);
      return await file.exists() && await file.length() == bytes;
    }, reason: 'part file for $modelId never reached $bytes bytes');
  }

  group('enqueue validation', () {
    test('rejects unknown and already-installed models and never double-runs',
        () async {
      await makeTempDir();
      final content = makeContent(64);
      final good = modelFor('good', content);

      final server = FakeModelServer(chunkDelay: Duration.zero, chunkSize: 32);
      server.files[good.downloadUrl] = content;
      final manager = buildManager(server, [good]);
      await manager.initialize();

      await expectLater(
        manager.enqueue('missing-model'),
        throwsA(
          isA<DownloadException>().having(
            (e) => e.message,
            'message',
            contains('verified catalog'),
          ),
        ),
      );
      expect(server.requests, isEmpty);
      expect(manager.tasks, isEmpty);

      await manager.enqueue('good');
      await waitUntil(
        () async => (await db.getInstalledModel('good')) != null,
        reason: 'model never installed',
      );
      await expectLater(
        manager.enqueue('good'),
        throwsA(
          isA<DownloadException>().having(
            (e) => e.message,
            'message',
            contains('already installed'),
          ),
        ),
      );
      expect(server.requests, hasLength(1));

      await manager.dispose();
    });
  });

  group('successful download', () {
    test('downloads, verifies SHA-256, installs and clears the task', () async {
      await makeTempDir();
      final content = makeContent(3000);
      final model = modelFor('alpha', content);
      final server = FakeModelServer(
        chunkDelay: Duration.zero,
        chunkSize: 400,
        honorRange: true,
      );
      server.files[model.downloadUrl] = content;
      var freeChecks = 0;
      final manager = buildManager(
        server,
        [model],
        freeStorageBytes: () async {
          freeChecks++;
          return 10 * kGiB;
        },
      );

      final statuses = <DownloadStatus>[];
      final statusSub = manager.changes.listen(
        (tasks) => statuses.addAll(tasks.map((t) => t.status)),
      );

      await manager.initialize();
      await manager.enqueue(model.id);
      await waitUntil(
        () async => (await db.getInstalledModel(model.id)) != null,
        reason: 'model was not installed',
      );
      await waitUntil(
        () async => (await db.getDownloadTasks()).isEmpty,
        reason: 'download row was not removed after install',
      );
      await pumpEventQueue();

      expect(freeChecks, 1);
      expect(server.requests, hasLength(1));
      final request = server.requests.single;
      expect(request.url, model.downloadUrl);
      expect(request.statusCode, 200);
      expect(request.rangeHeader, isNull);
      expect(request.offset, 0);

      final task = manager.taskFor(model.id)!;
      expect(task.status, DownloadStatus.completed);
      expect(task.receivedBytes, content.length);
      expect(task.totalBytes, content.length);
      expect(task.progress, 1.0);
      expect(task.error, isNull);

      final installed = await db.getInstalledModel(model.id);
      expect(installed, isNotNull);
      expect(installed!.verified, isTrue);
      expect(installed.sha256, model.sha256);
      expect(installed.sizeBytes, content.length);
      expect(installed.localPath, manager.finalFileFor(model).path);
      expect(installed.name, model.name);
      expect(installed.family, model.family);
      expect(installed.quantization, model.quantization);
      expect(installed.repoId, model.repoId);
      expect(installed.fileName, model.fileName);
      expect(installed.contextLength, model.contextLength);
      expect(installed.kvBytesPerToken, model.kvBytesPerToken);

      final finalFile = manager.finalFileFor(model);
      expect(finalFile.path, endsWith('${model.id}.gguf'));
      expect(await finalFile.readAsBytes(), content);
      expect(await manager.partFileFor(model.id).exists(), isFalse);

      // Progress events reached the stream in a sensible order.
      expect(statuses, contains(DownloadStatus.queued));
      expect(statuses, contains(DownloadStatus.downloading));
      expect(statuses, contains(DownloadStatus.verifying));
      expect(statuses, contains(DownloadStatus.completed));
      final firstQueued = statuses.indexOf(DownloadStatus.queued);
      final firstDownloading = statuses.indexOf(DownloadStatus.downloading);
      final firstVerifying = statuses.indexOf(DownloadStatus.verifying);
      final firstCompleted = statuses.indexOf(DownloadStatus.completed);
      expect(firstQueued, lessThan(firstDownloading));
      expect(firstDownloading, lessThan(firstVerifying));
      expect(firstVerifying, lessThan(firstCompleted));

      // Completed tasks can be dismissed from the manager without touching
      // the installed model.
      manager.clearFinished();
      expect(manager.taskFor(model.id), isNull);
      expect(await db.getInstalledModel(model.id), isNotNull);

      await statusSub.cancel();
      await manager.dispose();
    });

    test('ignores a server that ignores the Range header on resume', () async {
      await makeTempDir();
      final content = makeContent(2048);
      final model = modelFor('no-range', content);
      final server = FakeModelServer(chunkDelay: Duration.zero, chunkSize: 256);
      server.files[model.downloadUrl] = content;
      final manager = buildManager(server, [model]);
      await manager.initialize();

      // A stale partial file from an earlier session.
      final part = manager.partFileFor(model.id);
      await part.parent.create(recursive: true);
      await part.writeAsBytes(content.sublist(0, 700), flush: true);

      server.honorRange = false;
      await manager.enqueue(model.id);
      await waitUntil(() async => (await db.getInstalledModel(model.id)) != null);

      final request = server.requests.single;
      expect(request.rangeHeader, 'bytes=700-');
      // 200 means the full body was returned and written from offset 0.
      expect(request.statusCode, 200);
      expect(request.offset, 0);
      expect(await manager.finalFileFor(model).readAsBytes(), content);

      await manager.dispose();
    });
  });

  group('failures', () {
    test('checksum mismatch deletes the file and reports a clear error',
        () async {
      await makeTempDir();
      final content = makeContent(1500);
      final wrongSha = List.filled(64, 'a').join();
      final model = modelFor('tampered', content, sha: wrongSha);
      final server = FakeModelServer(chunkDelay: Duration.zero, chunkSize: 500);
      server.files[model.downloadUrl] = content;
      final manager = buildManager(server, [model]);
      await manager.initialize();

      await manager.enqueue(model.id);
      await waitUntil(
        () => manager.taskFor(model.id)?.status == DownloadStatus.failed,
        reason: 'task never failed',
      );

      final task = manager.taskFor(model.id)!;
      expect(task.error, contains('SHA-256 verification failed'));
      expect(task.receivedBytes, content.length);
      expect(await db.getInstalledModel(model.id), isNull);
      expect(await manager.partFileFor(model.id).exists(), isFalse);
      expect(await manager.finalFileFor(model).exists(), isFalse);
      await waitForDbTask(model.id, 'failed', receivedBytes: content.length);

      // The failed task stays visible for retry and clears on cancel.
      expect(manager.tasks.map((t) => t.modelId), contains(model.id));
      await manager.cancel(model.id);
      expect(manager.taskFor(model.id), isNull);
      expect(await db.getDownloadTasks(), isEmpty);

      await manager.dispose();
    });

    test('insufficient free storage fails before any network request',
        () async {
      await makeTempDir();
      final content = makeContent(4096);
      final model = modelFor('big', content);
      final server = FakeModelServer(chunkDelay: Duration.zero);
      server.files[model.downloadUrl] = content;
      // Need 4096 + 128 MiB margin; report exactly the margin only.
      final manager = buildManager(
        server,
        [model],
        freeStorageBytes: () async => 128 * kMiB,
      );
      await manager.initialize();

      await manager.enqueue(model.id);
      await waitUntil(
        () => manager.taskFor(model.id)?.status == DownloadStatus.failed,
      );

      final task = manager.taskFor(model.id)!;
      expect(task.error, contains('Not enough free storage'));
      expect(server.requests, isEmpty);
      await waitForDbTask(model.id, 'failed');

      // With enough space the same model can be retried successfully.
      final secondServer = FakeModelServer(
        chunkDelay: Duration.zero,
        chunkSize: 1024,
      );
      secondServer.files[model.downloadUrl] = content;
      final secondManager = buildManager(secondServer, [model]);
      await secondManager.initialize();
      await db.deleteDownloadTask(model.id);
      await secondManager.enqueue(model.id);
      await waitUntil(
        () async => (await db.getInstalledModel(model.id)) != null,
      );
      expect(await secondManager.finalFileFor(model).readAsBytes(), content);

      await manager.dispose();
      await secondManager.dispose();
    });

    test('unknown storage size (negative) skips the pre-flight check', () async {
      await makeTempDir();
      final content = makeContent(600);
      final model = modelFor('unknown-free', content);
      final server = FakeModelServer(chunkDelay: Duration.zero, chunkSize: 256);
      server.files[model.downloadUrl] = content;
      final manager = buildManager(
        server,
        [model],
        freeStorageBytes: () async => -1,
      );
      await manager.initialize();
      await manager.enqueue(model.id);
      await waitUntil(() async => (await db.getInstalledModel(model.id)) != null);
      expect(server.requests, hasLength(1));
      await manager.dispose();
    });

    test('a storage probe that throws is treated as unknown', () async {
      await makeTempDir();
      final content = makeContent(600);
      final model = modelFor('probe-throws', content);
      final server = FakeModelServer(chunkDelay: Duration.zero, chunkSize: 256);
      server.files[model.downloadUrl] = content;
      final manager = buildManager(
        server,
        [model],
        freeStorageBytes: () async => throw const FileSystemException('no stat'),
      );
      await manager.initialize();
      await manager.enqueue(model.id);
      await waitUntil(() async => (await db.getInstalledModel(model.id)) != null);
      await manager.dispose();
    });

    test('HTTP 404 becomes a readable failure with the status code', () async {
      await makeTempDir();
      final content = makeContent(100);
      final model = modelFor('missing-remote', content);
      final server = FakeModelServer(chunkDelay: Duration.zero);
      // No file registered: the fake host answers 404.
      final manager = buildManager(server, [model]);
      await manager.initialize();

      await manager.enqueue(model.id);
      await waitUntil(
        () => manager.taskFor(model.id)?.status == DownloadStatus.failed,
      );
      final task = manager.taskFor(model.id)!;
      expect(task.error, contains('HTTP 404'));
      expect(await db.getInstalledModel(model.id), isNull);
      expect(await manager.partFileFor(model.id).exists(), isFalse);
      await manager.dispose();
    });

    test('connection errors are mapped to an offline-friendly message',
        () async {
      await makeTempDir();
      final content = makeContent(100);
      final model = modelFor('offline', content);
      final server = FakeModelServer(chunkDelay: Duration.zero)
        ..refuseConnections = true;
      final manager = buildManager(server, [model]);
      await manager.initialize();

      await manager.enqueue(model.id);
      await waitUntil(
        () => manager.taskFor(model.id)?.status == DownloadStatus.failed,
      );
      final task = manager.taskFor(model.id)!;
      expect(task.error, contains('Could not connect to the model host'));
      await waitForDbTask(model.id, 'failed');
      await manager.dispose();
    });

    test('a stream that ends early fails and can resume from the partial file',
        () async {
      await makeTempDir();
      final content = makeContent(3000);
      final model = modelFor('short', content);
      final server = FakeModelServer(chunkDelay: null);
      server.files[model.downloadUrl] = content;
      final manager = buildManager(server, [model]);
      await manager.initialize();

      await manager.enqueue(model.id);
      await waitUntil(() => server.requests.length == 1);
      final first = server.requests.single;
      first.sendBytes(1200);
      first.finish();
      await waitUntil(
        () => manager.taskFor(model.id)?.status == DownloadStatus.failed,
      );

      final failed = manager.taskFor(model.id)!;
      expect(failed.error, contains('ended early'));
      expect(failed.error, contains('1200 of 3000'));
      expect(failed.receivedBytes, 1200);
      final part = manager.partFileFor(model.id);
      expect(await part.exists(), isTrue);
      expect(await part.length(), 1200);
      await waitForDbTask(model.id, 'failed', receivedBytes: 1200);

      // Retrying resumes from byte 1200 using a Range request.
      await manager.retry(model.id);
      await waitUntil(() => server.requests.length == 2);
      final second = server.requests[1];
      expect(second.statusCode, 206);
      expect(second.rangeHeader, 'bytes=1200-');
      expect(second.offset, 1200);
      expect(second.body.length, 1800);
      second.sendAll();
      second.finish();

      await waitUntil(
        () async => (await db.getInstalledModel(model.id)) != null,
      );
      expect(await manager.finalFileFor(model).readAsBytes(), content);
      expect(await part.exists(), isFalse);
      await manager.dispose();
    });
  });

  group('pause, resume and cancel', () {
    test('pause keeps the partial file and resume continues with a 206',
        () async {
      await makeTempDir();
      final content = makeContent(4096);
      final model = modelFor('resumable', content);
      final server = FakeModelServer(chunkDelay: null);
      server.files[model.downloadUrl] = content;
      final manager = buildManager(server, [model]);
      await manager.initialize();

      await manager.enqueue(model.id);
      await waitUntil(() => server.requests.length == 1);
      final first = server.requests.single;
      expect(first.statusCode, 200);
      expect(first.rangeHeader, isNull);

      first.sendBytes(1024);
      await waitForPartBytes(manager, model.id, 1024);

      await manager.pause(model.id);
      await waitUntil(
        () => manager.taskFor(model.id)?.status == DownloadStatus.paused,
        reason: 'task did not pause',
      );
      var task = manager.taskFor(model.id)!;
      expect(task.receivedBytes, 1024);
      expect(task.error, isNull);
      expect(task.speedBytesPerSec, isNull);
      final part = manager.partFileFor(model.id);
      await waitUntil(() async => await part.exists());
      expect(await part.length(), 1024);
      await waitForDbTask(model.id, 'paused', receivedBytes: 1024);

      // Pausing again is a no-op, and cancelling isn't triggered by resume.
      await manager.pause(model.id);
      expect(manager.taskFor(model.id)!.status, DownloadStatus.paused);

      await manager.resume(model.id);
      await waitUntil(() => server.requests.length == 2);
      final second = server.requests[1];
      expect(second.statusCode, 206);
      expect(second.rangeHeader, 'bytes=1024-');
      expect(second.offset, 1024);
      expect(second.body.length, 3072);

      second.sendAll(chunkSize: 512);
      second.finish();
      await waitUntil(
        () async => (await db.getInstalledModel(model.id)) != null,
      );
      await waitUntil(
        () async => (await db.getDownloadTasks()).isEmpty,
      );
      task = manager.taskFor(model.id)!;
      expect(task.status, DownloadStatus.completed);
      expect(await manager.finalFileFor(model).readAsBytes(), content);
      expect(await part.exists(), isFalse);
      expect(server.activeRequests, 0);

      await manager.dispose();
    });

    test('pausing a queued task keeps it paused while others finish', () async {
      await makeTempDir();
      final contentA = makeContent(2000, seed: 1);
      final contentB = makeContent(1200, seed: 2);
      final modelA = modelFor('first', contentA);
      final modelB = modelFor('second', contentB);
      final server = FakeModelServer(chunkDelay: null);
      server.files[modelA.downloadUrl] = contentA;
      server.files[modelB.downloadUrl] = contentB;
      final manager = buildManager(server, [modelA, modelB], maxConcurrent: 1);
      await manager.initialize();

      await manager.enqueue(modelA.id);
      await waitUntil(() => server.requests.length == 1);
      await manager.enqueue(modelB.id);
      expect(manager.taskFor(modelB.id)!.status, DownloadStatus.queued);

      await manager.pause(modelB.id);
      expect(manager.taskFor(modelB.id)!.status, DownloadStatus.paused);
      await waitForDbTask(modelB.id, 'paused');

      // Finishing A must not start the paused B.
      final first = server.requests.single;
      first.sendAll();
      first.finish();
      await waitUntil(() async => (await db.getInstalledModel(modelA.id)) != null);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(server.requests, hasLength(1));
      expect(manager.taskFor(modelB.id)!.status, DownloadStatus.paused);

      await manager.resume(modelB.id);
      await waitUntil(() => server.requests.length == 2);
      final second = server.requests[1];
      expect(second.url, modelB.downloadUrl);
      expect(second.statusCode, 200);
      second.sendAll();
      second.finish();
      await waitUntil(() async => (await db.getInstalledModel(modelB.id)) != null);
      expect(await manager.finalFileFor(modelB).readAsBytes(), contentB);

      await manager.dispose();
    });

    test('cancel while downloading removes the task, part file and DB row',
        () async {
      await makeTempDir();
      final content = makeContent(4096);
      final model = modelFor('cancel-active', content);
      final server = FakeModelServer(chunkDelay: null);
      server.files[model.downloadUrl] = content;
      final manager = buildManager(server, [model]);
      await manager.initialize();

      await manager.enqueue(model.id);
      await waitUntil(() => server.requests.length == 1);
      server.requests.single.sendBytes(800);
      await waitForPartBytes(manager, model.id, 800);
      await waitForDbTask(model.id, 'downloading');

      await manager.cancel(model.id);
      await waitUntil(
        () => manager.taskFor(model.id) == null,
        reason: 'cancelled task was not removed',
      );
      final part = manager.partFileFor(model.id);
      await waitUntil(
        () async => !await part.exists(),
        reason: 'part file was not deleted',
      );
      await waitUntil(
        () async => (await db.getDownloadTasks()).isEmpty,
        reason: 'download DB row was not deleted',
      );
      expect(await db.getInstalledModel(model.id), isNull);
      expect(await manager.finalFileFor(model).exists(), isFalse);
      expect(manager.tasks, isEmpty);
      await waitUntil(
        () => server.activeRequests == 0,
        reason: 'server stream still active',
      );

      // Cancelling again or cancelling an unknown model is harmless.
      await manager.cancel(model.id);
      await manager.cancel('never-seen');
      await manager.dispose();
    });

    test('cancel while paused deletes the partial file immediately', () async {
      await makeTempDir();
      final content = makeContent(2048);
      final model = modelFor('cancel-paused', content);
      final server = FakeModelServer(chunkDelay: null);
      server.files[model.downloadUrl] = content;
      final manager = buildManager(server, [model]);
      await manager.initialize();

      await manager.enqueue(model.id);
      await waitUntil(() => server.requests.length == 1);
      server.requests.single.sendBytes(512);
      await waitForPartBytes(manager, model.id, 512);
      await manager.pause(model.id);
      await waitUntil(
        () => manager.taskFor(model.id)?.status == DownloadStatus.paused,
      );
      await waitForDbTask(model.id, 'paused', receivedBytes: 512);

      await manager.cancel(model.id);
      expect(manager.taskFor(model.id), isNull);
      await waitUntil(
        () async => !await manager.partFileFor(model.id).exists(),
      );
      await waitUntil(() async => (await db.getDownloadTasks()).isEmpty);
      await manager.dispose();
    });

    test('enqueue on a paused task resumes it instead of restarting', () async {
      await makeTempDir();
      final content = makeContent(3000);
      final model = modelFor('auto-resume', content);
      final server = FakeModelServer(chunkDelay: null);
      server.files[model.downloadUrl] = content;
      final manager = buildManager(server, [model]);
      await manager.initialize();

      await manager.enqueue(model.id);
      await waitUntil(() => server.requests.length == 1);
      server.requests.single.sendBytes(1000);
      await waitForPartBytes(manager, model.id, 1000);
      await manager.pause(model.id);
      await waitUntil(
        () => manager.taskFor(model.id)?.status == DownloadStatus.paused,
      );

      await manager.enqueue(model.id);
      await waitUntil(() => server.requests.length == 2);
      expect(server.requests[1].rangeHeader, 'bytes=1000-');
      expect(server.requests[1].statusCode, 206);
      server.requests[1].sendAll();
      server.requests[1].finish();
      await waitUntil(
        () async => (await db.getInstalledModel(model.id)) != null,
      );
      expect(await manager.finalFileFor(model).readAsBytes(), content);
      await manager.dispose();
    });

    test('handleModelDeleted clears a finished task and its leftovers',
        () async {
      await makeTempDir();
      final content = makeContent(900);
      final model = modelFor('deleted', content);
      final server = FakeModelServer(chunkDelay: null);
      server.files[model.downloadUrl] = content;
      final manager = buildManager(server, [model]);
      await manager.initialize();

      await manager.enqueue(model.id);
      await waitUntil(() => server.requests.length == 1);
      server.requests.single.sendBytes(300);
      await waitForPartBytes(manager, model.id, 300);
      await manager.pause(model.id);
      await waitUntil(
        () => manager.taskFor(model.id)?.status == DownloadStatus.paused,
      );
      await waitForDbTask(model.id, 'paused');
      final part = manager.partFileFor(model.id);
      expect(await part.exists(), isTrue);

      manager.handleModelDeleted(model.id);
      expect(manager.taskFor(model.id), isNull);
      await waitUntil(() async => !await part.exists());
      await waitUntil(() async => (await db.getDownloadTasks()).isEmpty);
      await manager.dispose();
    });
  });

  group('queue and concurrency', () {
    test('never runs more than maxConcurrent downloads at once', () async {
      await makeTempDir();
      final models = <ModelInfo>[];
      final server = FakeModelServer(chunkDelay: null);
      for (var i = 0; i < 3; i++) {
        final content = makeContent(1500, seed: i + 10);
        final model = modelFor('parallel-$i', content);
        server.files[model.downloadUrl] = content;
        models.add(model);
      }
      final manager = buildManager(server, models, maxConcurrent: 2);
      await manager.initialize();

      for (final model in models) {
        await manager.enqueue(model.id);
      }
      await waitUntil(() => server.requests.length == 2);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(server.requests, hasLength(2));
      expect(server.activeRequests, 2);
      expect(server.maxActiveRequests, 2);

      // Completing one active download lets the third start.
      final first = server.requests.first;
      final firstModel = models.firstWhere((m) => m.downloadUrl == first.url);
      first.sendAll();
      first.finish();
      await waitUntil(
        () async => (await db.getInstalledModel(firstModel.id)) != null,
      );
      await waitUntil(() => server.requests.length == 3);
      expect(server.maxActiveRequests, 2);

      final remaining = server.requests.skip(1).toList();
      for (final request in remaining) {
        if (!request.isClosed) {
          request.sendAll();
          request.finish();
        }
      }
      await waitUntil(() async {
        final installed = await db.getInstalledModels();
        return installed.length == 3;
      });
      expect(server.maxActiveRequests, 2);
      expect(server.requests, hasLength(3));
      for (final model in models) {
        final file = manager.finalFileFor(model);
        expect(await file.readAsBytes(), server.files[model.downloadUrl]);
      }
      await manager.dispose();
    });

    test('enqueuing an active model twice does not start a second request',
        () async {
      await makeTempDir();
      final content = makeContent(3000);
      final model = modelFor('dupe', content);
      final server = FakeModelServer(chunkDelay: null);
      server.files[model.downloadUrl] = content;
      final manager = buildManager(server, [model]);
      await manager.initialize();

      await manager.enqueue(model.id);
      await waitUntil(() => server.requests.length == 1);
      await manager.enqueue(model.id);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(server.requests, hasLength(1));

      server.requests.single.sendAll();
      server.requests.single.finish();
      await waitUntil(
        () async => (await db.getInstalledModel(model.id)) != null,
      );
      await manager.dispose();
    });
  });

  group('persistence across restarts', () {
    test('initialize converts interrupted tasks to resumable paused tasks',
        () async {
      await makeTempDir();
      final content = makeContent(500);
      final models = [
        modelFor('interrupted-downloading', content),
        modelFor('interrupted-queued', content),
        modelFor('interrupted-verifying', content),
        modelFor('left-completed', content),
        modelFor('left-cancelled', content),
      ];
      final server = FakeModelServer(chunkDelay: Duration.zero);
      final manager = buildManager(server, models);

      Future<void> seed(
        String modelId,
        String status, {
        int received = 100,
        String? error,
      }) {
        return db.upsertDownloadTask(
          DownloadTasksCompanion.insert(
            modelId: modelId,
            status: status,
            receivedBytes: Value(received),
            totalBytes: const Value(500),
            updatedAt: 10,
            error: Value(error),
            partPath: Value(manager.partFileFor(modelId).path),
          ),
        );
      }

      await seed('interrupted-downloading', 'downloading');
      await seed('interrupted-queued', 'queued');
      await seed('interrupted-verifying', 'verifying', received: 500);
      await seed('left-completed', 'completed', received: 500);
      await seed('left-cancelled', 'cancelled');
      await seed('not-in-catalog', 'downloading');

      await manager.initialize();

      final downloading = manager.taskFor('interrupted-downloading')!;
      expect(downloading.status, DownloadStatus.paused);
      expect(downloading.error, contains('interrupted'));
      expect(downloading.receivedBytes, 100);
      expect(downloading.partPath, manager.partFileFor('interrupted-downloading').path);

      final queued = manager.taskFor('interrupted-queued')!;
      expect(queued.status, DownloadStatus.paused);
      expect(queued.error, contains('interrupted'));

      final verifying = manager.taskFor('interrupted-verifying')!;
      expect(verifying.status, DownloadStatus.paused);
      expect(verifying.error, contains('Verification was interrupted'));
      expect(verifying.receivedBytes, 500);

      expect(manager.taskFor('left-completed'), isNull);
      expect(manager.taskFor('left-cancelled'), isNull);
      expect(manager.taskFor('not-in-catalog'), isNull);
      expect(manager.tasks, hasLength(3));

      // The changes are persisted back to the database.
      await waitForDbTask('interrupted-downloading', 'paused', receivedBytes: 100);
      await waitForDbTask('interrupted-queued', 'paused');
      final rows = await db.getDownloadTasks();
      expect(rows.map((r) => r.modelId).toSet(), {
        'interrupted-downloading',
        'interrupted-queued',
        'interrupted-verifying',
      });
      expect(rows.every((r) => r.status == 'paused'), isTrue);

      // Nothing was started automatically after initialize.
      expect(server.requests, isEmpty);
      await manager.dispose();
    });

    test('a paused download resumes from its part file after a restart',
        () async {
      await makeTempDir();
      final content = makeContent(4096);
      final model = modelFor('restart', content);
      final server1 = FakeModelServer(chunkDelay: null);
      server1.files[model.downloadUrl] = content;
      final first = buildManager(server1, [model]);
      await first.initialize();

      await first.enqueue(model.id);
      await waitUntil(() => server1.requests.length == 1);
      server1.requests.single.sendBytes(1536);
      await waitForPartBytes(first, model.id, 1536);
      await first.pause(model.id);
      await waitUntil(
        () => first.taskFor(model.id)?.status == DownloadStatus.paused,
      );
      await waitForDbTask(model.id, 'paused', receivedBytes: 1536);
      await first.dispose();

      final server2 = FakeModelServer(chunkDelay: null);
      server2.files[model.downloadUrl] = content;
      final second = buildManager(server2, [model]);
      await second.initialize();

      final restored = second.taskFor(model.id)!;
      expect(restored.status, DownloadStatus.paused);
      expect(restored.receivedBytes, 1536);
      expect(await second.partFileFor(model.id).length(), 1536);

      await second.resume(model.id);
      await waitUntil(() => server2.requests.length == 1);
      final request = server2.requests.single;
      expect(request.statusCode, 206);
      expect(request.rangeHeader, 'bytes=1536-');
      request.sendAll(chunkSize: 300);
      request.finish();
      await waitUntil(
        () async => (await db.getInstalledModel(model.id)) != null,
      );
      expect(await second.finalFileFor(model).readAsBytes(), content);
      expect(await second.partFileFor(model.id).exists(), isFalse);

      await second.dispose();
    });
  });
}
