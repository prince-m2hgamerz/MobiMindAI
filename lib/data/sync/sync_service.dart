import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/app_user.dart';
import '../local/app_database.dart';

class SyncResult {
  const SyncResult({
    required this.pushedConversations,
    required this.pushedMessages,
    required this.pulledConversations,
    required this.pulledMessages,
    required this.newestRemoteUpdatedAt,
    required this.durationMs,
  });

  final int pushedConversations;
  final int pushedMessages;
  final int pulledConversations;
  final int pulledMessages;
  final int newestRemoteUpdatedAt;
  final int durationMs;

  int get totalChanges =>
      pushedConversations +
      pushedMessages +
      pulledConversations +
      pulledMessages;
}

/// Optional last-write-wins cloud sync backed by Cloud Firestore.
///
/// Data lives under `users/{uid}` and nested conversations/messages, which the
/// deployed Firestore rules restrict to the authenticated owner. Sync is
/// incremental via an `updatedAt` watermark, uses client-generated IDs for
/// de-duplication, and propagates soft-deleted tombstones.
class SyncService {
  SyncService({required this._db, this._firestore});

  final AppDatabase _db;
  final FirebaseFirestore? _firestore;

  bool get isAvailable => _firestore != null;

  CollectionReference<Map<String, dynamic>> _conversations(String uid) =>
      _firestore!.collection('users').doc(uid).collection('conversations');

  Future<SyncResult> sync({
    required AppUser user,
    required int lastPulledAt,
    bool profileSyncEnabled = true,
  }) async {
    final firestore = _firestore;
    if (firestore == null) {
      throw StateError('Cloud sync is not available because Firebase is not initialized.');
    }
    final started = DateTime.now();
    final uid = user.uid;
    var pulledConversations = 0;
    var pulledMessages = 0;
    var newest = lastPulledAt;

    // 1) PULL remote changes newer than the watermark.
    final remoteConversations = await _conversations(uid)
        .where('updatedAt', isGreaterThan: lastPulledAt)
        .get();
    for (final doc in remoteConversations.docs) {
      final data = doc.data();
      final remoteUpdatedAt = (data['updatedAt'] as num?)?.toInt() ?? 0;
      if (remoteUpdatedAt > newest) newest = remoteUpdatedAt;
      final remote = ConversationRow(
        id: data['id'] as String? ?? doc.id,
        title: data['title'] as String? ?? 'Untitled chat',
        modelId: data['modelId'] as String? ?? '',
        systemPrompt: data['systemPrompt'] as String?,
        createdAt: (data['createdAt'] as num?)?.toInt() ?? remoteUpdatedAt,
        updatedAt: remoteUpdatedAt,
        deletedAt: (data['deletedAt'] as num?)?.toInt(),
        syncedAt: remoteUpdatedAt,
      );
      final local = await _db.getConversationAny(remote.id);
      if (local == null || remoteUpdatedAt > local.updatedAt) {
        await _db.upsertConversationFromSync(remote);
        pulledConversations++;
      } else if (local.syncedAt != remoteUpdatedAt &&
          local.updatedAt <= remoteUpdatedAt) {
        await _db.markConversationSynced(local.id, remoteUpdatedAt);
      }

      // Messages inside every remotely-touched conversation.
      final remoteMessages = await _conversations(uid)
          .doc(doc.id)
          .collection('messages')
          .where('updatedAt', isGreaterThan: lastPulledAt)
          .get();
      for (final messageDoc in remoteMessages.docs) {
        final m = messageDoc.data();
        final mUpdated = (m['updatedAt'] as num?)?.toInt() ?? 0;
        if (mUpdated > newest) newest = mUpdated;
        final remoteMessage = MessageRow(
          id: m['id'] as String? ?? messageDoc.id,
          conversationId:
              m['conversationId'] as String? ?? data['id'] as String? ?? doc.id,
          role: m['role'] as String? ?? 'user',
          content: m['content'] as String? ?? '',
          modelId: m['modelId'] as String?,
          tokenCount: (m['tokenCount'] as num?)?.toInt(),
          createdAt: (m['createdAt'] as num?)?.toInt() ?? mUpdated,
          updatedAt: mUpdated,
          deletedAt: (m['deletedAt'] as num?)?.toInt(),
          syncedAt: mUpdated,
          isError: m['isError'] == true,
        );
        final localMessage = await _db.getMessageAny(remoteMessage.id);
        if (localMessage == null || mUpdated > localMessage.updatedAt) {
          await _db.upsertMessageFromSync(remoteMessage);
          pulledMessages++;
        } else if (localMessage.syncedAt != mUpdated &&
            localMessage.updatedAt <= mUpdated) {
          await _db.markMessageSynced(localMessage.id, mUpdated);
        }
      }
    }

    // 2) PUSH local rows that are newer than their last synced version.
    final pushedConversations = await _pushDirtyConversations(uid);
    final pushedMessages = await _pushDirtyMessages(uid);

    // 3) Profile document (owner-only rules allow these exact fields).
    if (profileSyncEnabled && user.email != null) {
      final profile = <String, dynamic>{
        'displayName': user.displayName ?? '',
        'email': user.email,
        'photoURL': user.photoUrl ?? '',
        'lastLoginAt': DateTime.now().millisecondsSinceEpoch,
        'syncEnabled': true,
      };
      await firestore
          .collection('users')
          .doc(uid)
          .set(profile, SetOptions(merge: true));
    }

    return SyncResult(
      pushedConversations: pushedConversations,
      pushedMessages: pushedMessages,
      pulledConversations: pulledConversations,
      pulledMessages: pulledMessages,
      newestRemoteUpdatedAt: newest,
      durationMs: DateTime.now().difference(started).inMilliseconds,
    );
  }

  Future<void> _commitInChunks(List<MapEntry<DocumentReference<Map<String, dynamic>>, Map<String, dynamic>>> writes) async {
    final firestore = _firestore!;
    const chunkSize = 400;
    for (var i = 0; i < writes.length; i += chunkSize) {
      final end = (i + chunkSize) > writes.length ? writes.length : i + chunkSize;
      final batch = firestore.batch();
      for (var j = i; j < end; j++) {
        batch.set(writes[j].key, writes[j].value);
      }
      await batch.commit();
    }
  }

  Future<int> _pushDirtyConversations(String uid) async {
    final all = await _db.getAllConversationsForSync();
    final dirty = all.where((c) => c.updatedAt > (c.syncedAt ?? -1)).toList();
    if (dirty.isEmpty) return 0;
    final writes = <MapEntry<DocumentReference<Map<String, dynamic>>, Map<String, dynamic>>>[];
    for (final c in dirty) {
      writes.add(
        MapEntry(_conversations(uid).doc(c.id), {
          'id': c.id,
          'title': c.title,
          'modelId': c.modelId,
          'systemPrompt': c.systemPrompt,
          'createdAt': c.createdAt,
          'updatedAt': c.updatedAt,
          'deletedAt': c.deletedAt,
        }),
      );
    }
    await _commitInChunks(writes);
    for (final c in dirty) {
      await _db.markConversationSynced(c.id, c.updatedAt);
    }
    return dirty.length;
  }

  Future<int> _pushDirtyMessages(String uid) async {
    final all = await _db.getAllMessagesForSync();
    final dirty = all.where((m) => m.updatedAt > (m.syncedAt ?? -1)).toList();
    if (dirty.isEmpty) return 0;
    final writes = <MapEntry<DocumentReference<Map<String, dynamic>>, Map<String, dynamic>>>[];
    for (final m in dirty) {
      writes.add(
        MapEntry(_conversations(uid).doc(m.conversationId).collection('messages').doc(m.id), {
          'id': m.id,
          'conversationId': m.conversationId,
          'role': m.role,
          'content': m.content,
          'modelId': m.modelId,
          'tokenCount': m.tokenCount,
          'createdAt': m.createdAt,
          'updatedAt': m.updatedAt,
          'deletedAt': m.deletedAt,
          'isError': m.isError,
        }),
      );
    }
    await _commitInChunks(writes);
    // Group by updatedAt so batched SQLite updates stay atomic and fast.
    final byUpdated = <int, List<String>>{};
    for (final m in dirty) {
      byUpdated.putIfAbsent(m.updatedAt, () => []).add(m.id);
    }
    for (final entry in byUpdated.entries) {
      await _db.markMessagesSynced(entry.value, entry.key);
    }
    return dirty.length;
  }

  /// Deletes every Firestore document owned by [uid] (profile, conversations
  /// and nested messages) using chunked client batches.
  Future<void> deleteRemoteData(String uid) async {
    final firestore = _firestore;
    if (firestore == null) return;
    final conversations = await _conversations(uid).get();
    final deletes = <DocumentReference<Map<String, dynamic>>>[];

    for (final conversation in conversations.docs) {
      final messages = await conversation.reference.collection('messages').get();
      for (final message in messages.docs) {
        deletes.add(message.reference);
      }
      deletes.add(conversation.reference);
    }
    deletes.add(firestore.collection('users').doc(uid));

    // Delete batches first, then chunk remaining deletes.
    var handled = 0;
    const chunkSize = 400;
    // conversation references were added after their messages. To keep parent
    // deletion harmless, just chunk all deletes in order (messages first).
    for (var i = 0; i < deletes.length; i += chunkSize) {
      final end = (i + chunkSize) > deletes.length ? deletes.length : i + chunkSize;
      final batch = firestore.batch();
      for (var j = i; j < end; j++) {
        batch.delete(deletes[j]);
      }
      await batch.commit();
      handled = end;
    }
    if (handled < deletes.length) {
      throw StateError('Could not delete all cloud data.');
    }
  }
}
