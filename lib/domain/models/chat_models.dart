/// Conversation, message, installed-model and download domain models.
library;

enum MessageRole {
  user('user'),
  assistant('assistant'),
  system('system');

  const MessageRole(this.wireName);
  final String wireName;

  static MessageRole fromWire(String? value) {
    return MessageRole.values.firstWhere(
      (r) => r.wireName == value,
      orElse: () => MessageRole.user,
    );
  }
}

class Conversation {
  const Conversation({
    required this.id,
    required this.title,
    required this.modelId,
    this.systemPrompt,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.syncedAt,
  });

  final String id;
  final String title;
  final String modelId;
  final String? systemPrompt;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final int? syncedAt;

  bool get isDeleted => deletedAt != null;

  @override
  bool operator ==(Object other) => other is Conversation && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    this.modelId,
    this.tokenCount,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.syncedAt,
    this.isError = false,
    this.isStreaming = false,
  });

  final String id;
  final String conversationId;
  final MessageRole role;
  final String content;
  final String? modelId;
  final int? tokenCount;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final int? syncedAt;
  final bool isError;

  /// UI-only flag for an in-progress assistant message (never persisted).
  final bool isStreaming;

  bool get isDeleted => deletedAt != null;

  ChatMessage copyWith({
    String? content,
    int? tokenCount,
    int? updatedAt,
    bool? isStreaming,
    bool? isError,
  }) {
    return ChatMessage(
      id: id,
      conversationId: conversationId,
      role: role,
      content: content ?? this.content,
      modelId: modelId,
      tokenCount: tokenCount ?? this.tokenCount,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt,
      syncedAt: syncedAt,
      isError: isError ?? this.isError,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }
}

class InstalledModel {
  const InstalledModel({
    required this.id,
    required this.name,
    required this.family,
    required this.quantization,
    required this.repoId,
    required this.fileName,
    required this.localPath,
    required this.sizeBytes,
    required this.sha256,
    required this.contextLength,
    required this.kvBytesPerToken,
    required this.installedAt,
    this.lastUsedAt,
    required this.verified,
  });

  final String id;
  final String name;
  final String family;
  final String quantization;
  final String repoId;
  final String fileName;
  final String localPath;
  final int sizeBytes;
  final String sha256;
  final int contextLength;
  final int kvBytesPerToken;
  final int installedAt;
  final int? lastUsedAt;
  final bool verified;

  String get displayName => '$name · $quantization';
}

enum DownloadStatus {
  queued('queued'),
  downloading('downloading'),
  verifying('verifying'),
  paused('paused'),
  failed('failed'),
  completed('completed'),
  cancelled('cancelled');

  const DownloadStatus(this.wireName);
  final String wireName;

  bool get isActive =>
      this == queued || this == downloading || this == verifying;

  bool get isTerminal => this == completed || this == cancelled;

  static DownloadStatus fromWire(String? value) {
    return DownloadStatus.values.firstWhere(
      (s) => s.wireName == value,
      orElse: () => DownloadStatus.paused,
    );
  }
}

class DownloadTask {
  const DownloadTask({
    required this.modelId,
    required this.status,
    required this.receivedBytes,
    required this.totalBytes,
    required this.updatedAt,
    this.speedBytesPerSec,
    this.error,
    this.partPath,
  });

  final String modelId;
  final DownloadStatus status;
  final int receivedBytes;
  final int totalBytes;
  final int updatedAt;
  final double? speedBytesPerSec;
  final String? error;
  final String? partPath;

  double get progress {
    if (totalBytes <= 0) return 0;
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }

  int? get etaSeconds {
    final speed = speedBytesPerSec;
    if (speed == null || speed <= 0 || totalBytes <= 0) return null;
    final remaining = totalBytes - receivedBytes;
    if (remaining <= 0) return 0;
    return (remaining / speed).ceil();
  }

  DownloadTask copyWith({
    DownloadStatus? status,
    int? receivedBytes,
    int? totalBytes,
    int? updatedAt,
    double? speedBytesPerSec,
    bool clearSpeed = false,
    String? error,
    bool clearError = false,
    String? partPath,
  }) {
    return DownloadTask(
      modelId: modelId,
      status: status ?? this.status,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      updatedAt: updatedAt ?? this.updatedAt,
      speedBytesPerSec: clearSpeed
          ? null
          : (speedBytesPerSec ?? this.speedBytesPerSec),
      error: clearError ? null : (error ?? this.error),
      partPath: partPath ?? this.partPath,
    );
  }
}
