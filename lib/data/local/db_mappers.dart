import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/models/app_settings.dart';
import '../../domain/models/chat_models.dart';
import 'app_database.dart';

/// Mapping helpers between Drift rows/companions and domain models.
extension ConversationRowMapper on ConversationRow {
  Conversation toDomain() => Conversation(
    id: id,
    title: title,
    modelId: modelId,
    systemPrompt: systemPrompt,
    createdAt: createdAt,
    updatedAt: updatedAt,
    deletedAt: deletedAt,
    syncedAt: syncedAt,
  );
}

extension MessageRowMapper on MessageRow {
  ChatMessage toDomain({bool streaming = false}) => ChatMessage(
    id: id,
    conversationId: conversationId,
    role: MessageRole.fromWire(role),
    content: content,
    modelId: modelId,
    tokenCount: tokenCount,
    createdAt: createdAt,
    updatedAt: updatedAt,
    deletedAt: deletedAt,
    syncedAt: syncedAt,
    isError: isError,
    isStreaming: streaming,
  );
}

extension InstalledModelRowMapper on InstalledModelRow {
  InstalledModel toDomain() => InstalledModel(
    id: id,
    name: name,
    family: family,
    quantization: quantization,
    repoId: repoId,
    fileName: fileName,
    localPath: localPath,
    sizeBytes: sizeBytes,
    sha256: sha256,
    contextLength: contextLength,
    kvBytesPerToken: kvBytesPerToken,
    installedAt: installedAt,
    lastUsedAt: lastUsedAt,
    verified: verified,
  );
}

extension DownloadTaskRowMapper on DownloadTaskRow {
  DownloadTask toDomain() => DownloadTask(
    modelId: modelId,
    status: DownloadStatus.fromWire(status),
    receivedBytes: receivedBytes,
    totalBytes: totalBytes,
    updatedAt: updatedAt,
    error: error,
    partPath: partPath,
  );
}

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  static const String _settingsKey = 'app_settings_v1';

  Future<AppSettings> load() async {
    final raw = await _db.getSetting(_settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) return AppSettings.fromJson(map);
    } catch (_) {
      // Corrupt settings fall back to defaults instead of blocking startup.
    }
    return const AppSettings();
  }

  Future<void> save(AppSettings settings) {
    return _db.putSetting(_settingsKey, jsonEncode(settings.toJson()));
  }
}

/// Convenience helpers used by the chat controller to build DB companions.
extension ConversationCompanionFactory on ConversationsCompanion {
  static ConversationsCompanion fromDomain(Conversation c) =>
      ConversationsCompanion(
        id: Value(c.id),
        title: Value(c.title),
        modelId: Value(c.modelId),
        systemPrompt: Value(c.systemPrompt),
        createdAt: Value(c.createdAt),
        updatedAt: Value(c.updatedAt),
        deletedAt: Value(c.deletedAt),
        syncedAt: Value(c.syncedAt),
      );
}

extension MessageCompanionFactory on MessagesCompanion {
  static MessagesCompanion fromDomain(ChatMessage m) => MessagesCompanion(
    id: Value(m.id),
    conversationId: Value(m.conversationId),
    role: Value(m.role.wireName),
    content: Value(m.content),
    modelId: Value(m.modelId),
    tokenCount: Value(m.tokenCount),
    createdAt: Value(m.createdAt),
    updatedAt: Value(m.updatedAt),
    deletedAt: Value(m.deletedAt),
    syncedAt: Value(m.syncedAt),
    isError: Value(m.isError),
  );
}
