import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@DataClassName('ConversationRow')
class Conversations extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get modelId => text()();
  TextColumn get systemPrompt => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  IntColumn get syncedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('MessageRow')
class Messages extends Table {
  TextColumn get id => text()();
  TextColumn get conversationId => text()();
  TextColumn get role => text()();
  TextColumn get content => text()();
  TextColumn get modelId => text().nullable()();
  IntColumn get tokenCount => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  IntColumn get syncedAt => integer().nullable()();
  BoolColumn get isError => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('InstalledModelRow')
@TableIndex(name: 'idx_installed_installed_at', columns: {#installedAt})
class InstalledModels extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get family => text()();
  TextColumn get quantization => text()();
  TextColumn get repoId => text()();
  TextColumn get fileName => text()();
  TextColumn get localPath => text()();
  IntColumn get sizeBytes => integer()();
  TextColumn get sha256 => text()();
  IntColumn get contextLength => integer()();
  IntColumn get kvBytesPerToken => integer()();
  IntColumn get installedAt => integer()();
  IntColumn get lastUsedAt => integer().nullable()();
  BoolColumn get verified => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('DownloadTaskRow')
class DownloadTasks extends Table {
  TextColumn get modelId => text()();
  TextColumn get status => text()();
  IntColumn get receivedBytes => integer().withDefault(const Constant(0))();
  IntColumn get totalBytes => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer()();
  TextColumn get error => text().nullable()();
  TextColumn get partPath => text().nullable()();

  @override
  Set<Column> get primaryKey => {modelId};
}

@DataClassName('SettingRow')
class SettingEntries extends Table {
  @override
  String get tableName => 'settings';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Conversations,
    Messages,
    InstalledModels,
    DownloadTasks,
    SettingEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'mobimind'));

  @override
  int get schemaVersion => 1;

  // -------------------------------------------------------------------------
  // Conversations & messages
  // -------------------------------------------------------------------------

  Stream<List<ConversationRow>> watchConversations() {
    return (select(conversations)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .watch();
  }

  Future<List<ConversationRow>> getActiveConversations() {
    return (select(conversations)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
  }

  Future<ConversationRow?> getConversation(String id) {
    return (select(conversations)
          ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
        .getSingleOrNull();
  }

  /// Reads a conversation even if it is soft-deleted (used by sync).
  Future<ConversationRow?> getConversationAny(String id) {
    return (select(
      conversations,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> upsertConversationFromSync(ConversationRow row) {
    return into(conversations).insertOnConflictUpdate(
      ConversationsCompanion(
        id: Value(row.id),
        title: Value(row.title),
        modelId: Value(row.modelId),
        systemPrompt: Value(row.systemPrompt),
        createdAt: Value(row.createdAt),
        updatedAt: Value(row.updatedAt),
        deletedAt: Value(row.deletedAt),
        syncedAt: Value(row.syncedAt),
      ),
    );
  }

  Future<void> upsertConversation(ConversationsCompanion row) {
    return into(conversations).insertOnConflictUpdate(row);
  }

  Future<void> renameConversation(String id, String title, int now) {
    return (update(conversations)..where((t) => t.id.equals(id))).write(
      ConversationsCompanion(
        title: Value(title),
        updatedAt: Value(now),
        syncedAt: const Value(null),
      ),
    );
  }

  Future<void> touchConversation(String id, int now) {
    return (update(conversations)..where((t) => t.id.equals(id))).write(
      ConversationsCompanion(
        updatedAt: Value(now),
        syncedAt: const Value(null),
      ),
    );
  }

  Future<void> softDeleteConversation(String id, int now) async {
    await transaction(() async {
      await (update(conversations)..where((t) => t.id.equals(id))).write(
        ConversationsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncedAt: const Value(null),
        ),
      );
      await (update(messages)
            ..where((t) => t.conversationId.equals(id) & t.deletedAt.isNull()))
          .write(
            MessagesCompanion(
              deletedAt: Value(now),
              updatedAt: Value(now),
              syncedAt: const Value(null),
            ),
          );
    });
  }

  Future<int> softDeleteAllConversations(int now) async {
    final active = await getActiveConversations();
    if (active.isEmpty) return 0;
    await transaction(() async {
      await (update(messages)..where((t) => t.deletedAt.isNull())).write(
        MessagesCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncedAt: const Value(null),
        ),
      );
      await (update(conversations)..where((t) => t.deletedAt.isNull())).write(
        ConversationsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncedAt: const Value(null),
        ),
      );
    });
    return active.length;
  }

  Stream<List<MessageRow>> watchMessages(String conversationId) {
    return (select(messages)
          ..where(
            (t) =>
                t.conversationId.equals(conversationId) & t.deletedAt.isNull(),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.createdAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Future<List<MessageRow>> getActiveMessages(String conversationId) {
    return (select(messages)
          ..where(
            (t) =>
                t.conversationId.equals(conversationId) & t.deletedAt.isNull(),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.createdAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  Future<void> upsertMessage(MessagesCompanion row) {
    return into(messages).insertOnConflictUpdate(row);
  }

  /// Reads a message even if it is soft-deleted (used by sync).
  Future<MessageRow?> getMessageAny(String id) {
    return (select(messages)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> upsertMessageFromSync(MessageRow row) {
    return into(messages).insertOnConflictUpdate(
      MessagesCompanion(
        id: Value(row.id),
        conversationId: Value(row.conversationId),
        role: Value(row.role),
        content: Value(row.content),
        modelId: Value(row.modelId),
        tokenCount: Value(row.tokenCount),
        createdAt: Value(row.createdAt),
        updatedAt: Value(row.updatedAt),
        deletedAt: Value(row.deletedAt),
        syncedAt: Value(row.syncedAt),
        isError: Value(row.isError),
      ),
    );
  }

  Future<void> softDeleteMessages(Iterable<String> ids, int now) async {
    final list = ids.toList();
    if (list.isEmpty) return;
    await (update(messages)..where((t) => t.id.isIn(list))).write(
      MessagesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncedAt: const Value(null),
      ),
    );
  }

  /// Soft-deletes every active message in [conversationId] created at or after
  /// [createdAt]. Used for edit-and-resend and regenerate flows.
  Future<void> softDeleteMessagesFrom(
    String conversationId,
    int createdAt,
    int now,
  ) async {
    await (update(messages)..where(
          (t) =>
              t.conversationId.equals(conversationId) &
              t.deletedAt.isNull() &
              t.createdAt.isBiggerOrEqualValue(createdAt),
        ))
        .write(
          MessagesCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
            syncedAt: const Value(null),
          ),
        );
  }

  // -------------------------------------------------------------------------
  // Settings key/value store
  // -------------------------------------------------------------------------

  Future<String?> getSetting(String key) async {
    final row = await (select(
      settingEntries,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> putSetting(String key, String value) {
    return into(
      settingEntries,
    ).insertOnConflictUpdate(SettingEntriesCompanion(key: Value(key), value: Value(value)));
  }

  // -------------------------------------------------------------------------
  // Installed models
  // -------------------------------------------------------------------------

  Stream<List<InstalledModelRow>> watchInstalledModels() {
    return (select(installedModels)
          ..orderBy([(t) => OrderingTerm.desc(t.installedAt)]))
        .watch();
  }

  Future<List<InstalledModelRow>> getInstalledModels() {
    return (select(installedModels)
          ..orderBy([(t) => OrderingTerm.desc(t.installedAt)]))
        .get();
  }

  Future<InstalledModelRow?> getInstalledModel(String id) {
    return (select(
      installedModels,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> upsertInstalledModel(InstalledModelsCompanion row) {
    return into(installedModels).insertOnConflictUpdate(row);
  }

  Future<void> markModelUsed(String id, int now) {
    return (update(installedModels)..where((t) => t.id.equals(id))).write(
      InstalledModelsCompanion(lastUsedAt: Value(now)),
    );
  }

  Future<void> deleteInstalledModel(String id) {
    return (delete(installedModels)..where((t) => t.id.equals(id))).go();
  }

  // -------------------------------------------------------------------------
  // Download tasks
  // -------------------------------------------------------------------------

  Future<List<DownloadTaskRow>> getDownloadTasks() {
    return (select(downloadTasks)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
  }

  Future<void> upsertDownloadTask(DownloadTasksCompanion row) {
    return into(downloadTasks).insertOnConflictUpdate(row);
  }

  Future<void> deleteDownloadTask(String modelId) {
    return (delete(downloadTasks)..where((t) => t.modelId.equals(modelId))).go();
  }

  Future<void> deleteDownloadTasks(Iterable<String> ids) async {
    final list = ids.toList();
    if (list.isEmpty) return;
    await (delete(downloadTasks)..where((t) => t.modelId.isIn(list))).go();
  }

  // -------------------------------------------------------------------------
  // Sync helpers
  // -------------------------------------------------------------------------

  Future<List<ConversationRow>> getAllConversationsForSync() {
    return select(conversations).get();
  }

  Future<List<MessageRow>> getAllMessagesForSync() {
    return select(messages).get();
  }

  Future<void> markConversationSynced(String id, int syncedAt) {
    return (update(conversations)..where((t) => t.id.equals(id))).write(
      ConversationsCompanion(syncedAt: Value(syncedAt)),
    );
  }

  Future<void> markMessageSynced(String id, int syncedAt) {
    return (update(messages)..where((t) => t.id.equals(id))).write(
      MessagesCompanion(syncedAt: Value(syncedAt)),
    );
  }

  Future<void> markMessagesSynced(Iterable<String> ids, int syncedAt) async {
    final list = ids.toList();
    if (list.isEmpty) return;
    await (update(messages)..where((t) => t.id.isIn(list))).write(
      MessagesCompanion(syncedAt: Value(syncedAt)),
    );
  }

  /// Removes every chat/message locally (hard delete). Used by account deletion.
  Future<void> wipeChatData() async {
    await transaction(() async {
      await delete(messages).go();
      await delete(conversations).go();
    });
  }
}
