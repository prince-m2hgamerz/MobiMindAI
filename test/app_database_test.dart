import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobimind/data/local/app_database.dart';
import 'package:mobimind/data/local/db_mappers.dart';
import 'package:mobimind/domain/models/chat_models.dart';

void main() {
  late AppDatabase db;
  final sha = List.filled(64, 'f').join();

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> addConversation(
    String id, {
    String title = 'Chat',
    String modelId = 'model-a',
    int updatedAt = 100,
    int? deletedAt,
    int? syncedAt,
    String? systemPrompt,
  }) {
    return db.into(db.conversations).insert(
      ConversationsCompanion.insert(
        id: id,
        title: title,
        modelId: modelId,
        systemPrompt: Value(systemPrompt),
        createdAt: 50,
        updatedAt: updatedAt,
        deletedAt: Value(deletedAt),
        syncedAt: Value(syncedAt),
      ),
    );
  }

  Future<void> addMessage(
    String id,
    String conversationId, {
    String role = 'user',
    String content = 'hello',
    int createdAt = 100,
    int updatedAt = 100,
    int? deletedAt,
    int? syncedAt,
    bool isError = false,
  }) {
    return db.into(db.messages).insert(
      MessagesCompanion.insert(
        id: id,
        conversationId: conversationId,
        role: role,
        content: content,
        modelId: const Value('model-a'),
        tokenCount: const Value(5),
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: Value(deletedAt),
        syncedAt: Value(syncedAt),
        isError: Value(isError),
      ),
    );
  }

  group('settings key/value store', () {
    test('stores, overwrites and reads values', () async {
      expect(await db.getSetting('theme'), isNull);
      await db.putSetting('theme', 'light');
      expect(await db.getSetting('theme'), 'light');
      await db.putSetting('theme', 'dark');
      expect(await db.getSetting('theme'), 'dark');
    });
  });

  group('conversations', () {
    test('lists only active conversations, newest first', () async {
      await addConversation('c1', updatedAt: 100);
      await addConversation('c2', updatedAt: 300);
      await addConversation('c3', updatedAt: 200);
      await addConversation('c4', updatedAt: 999, deletedAt: 999);

      final active = await db.getActiveConversations();
      expect(active.map((c) => c.id).toList(), ['c2', 'c3', 'c1']);

      final watched = await db.watchConversations().first;
      expect(watched.map((c) => c.id).toList(), ['c2', 'c3', 'c1']);

      expect(await db.getConversation('c4'), isNull);
      expect((await db.getConversationAny('c4'))?.deletedAt, 999);
    });

    test('watched conversations update after mutations', () async {
      final emissions = <List<String>>[];
      final sub = db.watchConversations().listen(
        (rows) => emissions.add(rows.map((c) => c.id).toList()),
      );
      await pumpEventQueue();
      await addConversation('c1', updatedAt: 10);
      await addConversation('c2', updatedAt: 20);
      await db.renameConversation('c2', 'Renamed', 30);
      await pumpEventQueue();
      await sub.cancel();

      expect(emissions.first, isEmpty);
      expect(emissions.last, ['c2', 'c1']);
    });

    test('rename and touch clear the sync watermark', () async {
      await addConversation('c1', updatedAt: 100, syncedAt: 100);
      await db.renameConversation('c1', 'New title', 150);
      var row = await db.getConversation('c1');
      expect(row!.title, 'New title');
      expect(row.updatedAt, 150);
      expect(row.syncedAt, isNull);

      await db.markConversationSynced('c1', 150);
      expect((await db.getConversation('c1'))!.syncedAt, 150);

      await db.touchConversation('c1', 200);
      row = await db.getConversation('c1');
      expect(row!.updatedAt, 200);
      expect(row.syncedAt, isNull);
    });

    test('softDeleteConversation tombstones the chat and its messages only', () async {
      await addConversation('c1', syncedAt: 100);
      await addConversation('c2', syncedAt: 100);
      await addMessage('m1', 'c1', syncedAt: 100);
      await addMessage('m2', 'c2', syncedAt: 100);

      await db.softDeleteConversation('c1', 500);

      final c1 = await db.getConversationAny('c1');
      expect(c1!.deletedAt, 500);
      expect(c1.updatedAt, 500);
      expect(c1.syncedAt, isNull);

      final m1 = await db.getMessageAny('m1');
      expect(m1!.deletedAt, 500);
      expect(m1.syncedAt, isNull);

      final m2 = await db.getMessageAny('m2');
      expect(m2!.deletedAt, isNull);
      expect(m2.syncedAt, 100);

      expect(await db.getActiveConversations(), hasLength(1));
      expect(await db.getActiveMessages('c1'), isEmpty);
      expect(await db.getActiveMessages('c2'), hasLength(1));
    });

    test('softDeleteAllConversations returns the count and wipes active rows', () async {
      await addConversation('c1', updatedAt: 100);
      await addConversation('c2', updatedAt: 200);
      await addMessage('m1', 'c1');
      await addMessage('m2', 'c2');

      final count = await db.softDeleteAllConversations(700);
      expect(count, 2);
      expect(await db.getActiveConversations(), isEmpty);
      expect((await db.getMessageAny('m1'))!.deletedAt, 700);
      expect((await db.getMessageAny('m2'))!.deletedAt, 700);
      expect(await db.softDeleteAllConversations(800), 0);
    });

    test('domain mapper preserves all conversation fields', () async {
      await addConversation(
        'c1',
        title: 'T',
        modelId: 'm',
        systemPrompt: 'sys',
        updatedAt: 42,
        syncedAt: 43,
      );
      final domain = (await db.getConversation('c1'))!.toDomain();
      expect(domain.id, 'c1');
      expect(domain.title, 'T');
      expect(domain.modelId, 'm');
      expect(domain.systemPrompt, 'sys');
      expect(domain.createdAt, 50);
      expect(domain.updatedAt, 42);
      expect(domain.syncedAt, 43);
      expect(domain.isDeleted, isFalse);
    });
  });

  group('messages', () {
    test('orders active messages by createdAt then id', () async {
      await addMessage('m3', 'c1', createdAt: 10, content: 'third');
      await addMessage('m1', 'c1', createdAt: 10, content: 'first');
      await addMessage('m2', 'c1', createdAt: 20, content: 'second');
      await addMessage('m4', 'c1', createdAt: 30, deletedAt: 99);
      await addMessage('m5', 'c2', createdAt: 5);

      final active = await db.getActiveMessages('c1');
      expect(active.map((m) => m.id).toList(), ['m1', 'm3', 'm2']);

      final watched = await db.watchMessages('c1').first;
      expect(watched.map((m) => m.id).toList(), ['m1', 'm3', 'm2']);
    });

    test('softDeleteMessages tombstones the given ids', () async {
      await addMessage('m1', 'c1', syncedAt: 100);
      await addMessage('m2', 'c1', syncedAt: 100);
      await db.softDeleteMessages(['m1'], 400);
      final m1 = await db.getMessageAny('m1');
      final m2 = await db.getMessageAny('m2');
      expect(m1!.deletedAt, 400);
      expect(m1.syncedAt, isNull);
      expect(m2!.deletedAt, isNull);
      expect(m2.syncedAt, 100);
    });

    test('softDeleteMessagesFrom removes newer rows in one conversation', () async {
      await addMessage('old-user', 'c1', createdAt: 10);
      await addMessage('old-assistant', 'c1', createdAt: 11);
      await addMessage('edited-user', 'c1', createdAt: 20);
      await addMessage('reply', 'c1', createdAt: 21);
      await addMessage('other-chat', 'c2', createdAt: 20);

      await db.softDeleteMessagesFrom('c1', 20, 500);

      final remaining = await db.getActiveMessages('c1');
      expect(remaining.map((m) => m.id).toList(), ['old-user', 'old-assistant']);
      expect((await db.getMessageAny('other-chat'))!.deletedAt, isNull);
      expect((await db.getMessageAny('edited-user'))!.deletedAt, 500);
      expect((await db.getMessageAny('reply'))!.deletedAt, 500);
    });

    test('message mapper round-trips error flags and role', () async {
      await addMessage(
        'err',
        'c1',
        role: 'assistant',
        content: 'oops',
        isError: true,
        updatedAt: 77,
      );
      final domain = (await db.getMessageAny('err'))!.toDomain();
      expect(domain.role, MessageRole.assistant);
      expect(domain.isError, isTrue);
      expect(domain.content, 'oops');
      expect(domain.modelId, 'model-a');
      expect(domain.tokenCount, 5);
      expect(domain.updatedAt, 77);
    });
  });

  group('installed models', () {
    InstalledModelsCompanion installed(String id, {int installedAt = 100}) {
      return InstalledModelsCompanion.insert(
        id: id,
        name: 'Model $id',
        family: 'SmolLM2',
        quantization: 'Q4_K_M',
        repoId: 'org/$id',
        fileName: '$id.gguf',
        localPath: '/models/$id.gguf',
        sizeBytes: 1000,
        sha256: sha,
        contextLength: 8192,
        kvBytesPerToken: 23040,
        installedAt: installedAt,
        verified: const Value(true),
      );
    }

    test('lists installed models newest first and marks usage', () async {
      await db.upsertInstalledModel(installed('a', installedAt: 100));
      await db.upsertInstalledModel(installed('b', installedAt: 300));
      await db.upsertInstalledModel(installed('c', installedAt: 200));

      final rows = await db.getInstalledModels();
      expect(rows.map((r) => r.id).toList(), ['b', 'c', 'a']);
      expect((await db.watchInstalledModels().first).length, 3);

      await db.markModelUsed('a', 900);
      expect((await db.getInstalledModel('a'))!.lastUsedAt, 900);

      final domain = (await db.getInstalledModel('b'))!.toDomain();
      expect(domain.verified, isTrue);
      expect(domain.localPath, '/models/b.gguf');
      expect(domain.displayName, 'Model b · Q4_K_M');
    });

    test('upsert replaces existing rows and delete removes them', () async {
      await db.upsertInstalledModel(installed('a', installedAt: 100));
      await db.upsertInstalledModel(installed('a', installedAt: 500));
      expect((await db.getInstalledModel('a'))!.installedAt, 500);

      await db.deleteInstalledModel('a');
      expect(await db.getInstalledModel('a'), isNull);
      expect(await db.getInstalledModels(), isEmpty);
    });
  });

  group('download tasks', () {
    DownloadTasksCompanion task(
      String modelId, {
      String status = 'downloading',
      int updatedAt = 100,
      int receivedBytes = 10,
    }) {
      return DownloadTasksCompanion.insert(
        modelId: modelId,
        status: status,
        receivedBytes: Value(receivedBytes),
        totalBytes: const Value(100),
        updatedAt: updatedAt,
        error: const Value(null),
        partPath: Value('/tmp/$modelId.part'),
      );
    }

    test('stores, orders, updates and deletes tasks', () async {
      await db.upsertDownloadTask(task('a', updatedAt: 100));
      await db.upsertDownloadTask(task('b', updatedAt: 300));
      await db.upsertDownloadTask(task('c', updatedAt: 200));

      final rows = await db.getDownloadTasks();
      expect(rows.map((r) => r.modelId).toList(), ['b', 'c', 'a']);

      await db.upsertDownloadTask(
        task('a', status: 'failed', updatedAt: 400, receivedBytes: 55),
      );
      final updated = await db.getDownloadTasks();
      expect(updated.first.modelId, 'a');
      expect(updated.first.status, 'failed');
      expect(updated.first.receivedBytes, 55);

      await db.deleteDownloadTask('a');
      expect((await db.getDownloadTasks()).map((r) => r.modelId), ['b', 'c']);

      await db.deleteDownloadTasks(['b', 'c', 'missing']);
      expect(await db.getDownloadTasks(), isEmpty);
    });
  });

  group('sync helpers and wipe', () {
    test('returns tombstones for sync and marks rows synced', () async {
      await addConversation('c1', updatedAt: 100);
      await addConversation('c2', updatedAt: 200, deletedAt: 250);
      await addMessage('m1', 'c1', updatedAt: 100);
      await addMessage('m2', 'c1', updatedAt: 200, deletedAt: 250);

      final allConversations = await db.getAllConversationsForSync();
      expect(allConversations.map((c) => c.id).toSet(), {'c1', 'c2'});
      final allMessages = await db.getAllMessagesForSync();
      expect(allMessages.map((m) => m.id).toSet(), {'m1', 'm2'});

      await db.markConversationSynced('c1', 111);
      await db.markMessageSynced('m1', 222);
      await db.markMessagesSynced(['m2'], 333);
      expect((await db.getConversationAny('c1'))!.syncedAt, 111);
      expect((await db.getMessageAny('m1'))!.syncedAt, 222);
      expect((await db.getMessageAny('m2'))!.syncedAt, 333);
    });

    test('upserting from sync preserves tombstones and error flags', () async {
      await db.upsertConversationFromSync(
        ConversationRow(
          id: 'remote-c',
          title: 'Remote',
          modelId: 'm',
          systemPrompt: null,
          createdAt: 10,
          updatedAt: 20,
          deletedAt: 30,
          syncedAt: 20,
        ),
      );
      await db.upsertMessageFromSync(
        MessageRow(
          id: 'remote-m',
          conversationId: 'remote-c',
          role: 'assistant',
          content: 'bad',
          modelId: 'm',
          tokenCount: 2,
          createdAt: 11,
          updatedAt: 21,
          deletedAt: 31,
          syncedAt: 21,
          isError: true,
        ),
      );

      final c = await db.getConversationAny('remote-c');
      expect(c!.deletedAt, 30);
      expect(c.syncedAt, 20);
      final m = await db.getMessageAny('remote-m');
      expect(m!.isError, isTrue);
      expect(m.deletedAt, 31);
      expect(m.syncedAt, 21);
    });

    test('wipeChatData clears chats but keeps settings and installed models', () async {
      await addConversation('c1');
      await addMessage('m1', 'c1');
      await db.putSetting('k', 'v');
      await db.upsertInstalledModel(
        InstalledModelsCompanion.insert(
          id: 'installed',
          name: 'Installed',
          family: 'SmolLM2',
          quantization: 'Q4_K_M',
          repoId: 'org/repo',
          fileName: 'm.gguf',
          localPath: '/m.gguf',
          sizeBytes: 10,
          sha256: sha,
          contextLength: 512,
          kvBytesPerToken: 1024,
          installedAt: 1,
        ),
      );

      await db.wipeChatData();

      expect(await db.getAllConversationsForSync(), isEmpty);
      expect(await db.getAllMessagesForSync(), isEmpty);
      expect(await db.getSetting('k'), 'v');
      expect(await db.getInstalledModel('installed'), isNotNull);
    });
  });
}
