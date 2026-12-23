import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../local/app_database.dart';

/// Standard report reasons matching the deployed Firestore security rules.
const List<String> kContentReportReasons = [
  'Harmful or unsafe content',
  'Hate or harassment',
  'Sexual or violent content',
  'Self-harm or dangerous advice',
  'Inaccurate or misleading',
  'Other',
];

/// A user-submitted report for an AI response generated on device.
class ContentReport {
  const ContentReport({
    required this.id,
    required this.reason,
    required this.note,
    required this.modelId,
    required this.modelName,
    required this.includeExcerpt,
    required this.responseExcerpt,
    required this.userPromptExcerpt,
    required this.appVersion,
    required this.platform,
    required this.createdAtMs,
    this.uid,
    this.synced = false,
  });

  final String id;
  final String reason;
  final String note;
  final String modelId;
  final String modelName;
  final bool includeExcerpt;
  final String responseExcerpt;
  final String userPromptExcerpt;
  final String appVersion;
  final String platform;
  final int createdAtMs;
  final String? uid;
  final bool synced;

  ContentReport copyWith({bool? synced}) => ContentReport(
    id: id,
    reason: reason,
    note: note,
    modelId: modelId,
    modelName: modelName,
    includeExcerpt: includeExcerpt,
    responseExcerpt: responseExcerpt,
    userPromptExcerpt: userPromptExcerpt,
    appVersion: appVersion,
    platform: platform,
    createdAtMs: createdAtMs,
    uid: uid,
    synced: synced ?? this.synced,
  );

  Map<String, dynamic> toFirestoreMap() => {
    'id': id,
    'reason': reason,
    'note': note,
    'modelId': modelId,
    'modelName': modelName,
    'includeExcerpt': includeExcerpt,
    'responseExcerpt': includeExcerpt ? responseExcerpt : '',
    'userPromptExcerpt': includeExcerpt ? userPromptExcerpt : '',
    'appVersion': appVersion,
    'platform': platform,
    'createdAtMs': createdAtMs,
    'uid': uid,
  };

  Map<String, dynamic> toJson() => {
    ...toFirestoreMap(),
    'synced': synced,
  };

  factory ContentReport.fromJson(Map<String, dynamic> json) {
    String str(dynamic v) => v is String ? v : '';
    return ContentReport(
      id: str(json['id']),
      reason: str(json['reason']),
      note: str(json['note']),
      modelId: str(json['modelId']),
      modelName: str(json['modelName']),
      includeExcerpt: json['includeExcerpt'] == true,
      responseExcerpt: str(json['responseExcerpt']),
      userPromptExcerpt: str(json['userPromptExcerpt']),
      appVersion: str(json['appVersion']),
      platform: str(json['platform']),
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
      uid: json['uid'] is String ? json['uid'] as String : null,
      synced: json['synced'] == true,
    );
  }

  String toShareText() {
    final buf = StringBuffer()
      ..writeln('MobiMind AI — Response Report')
      ..writeln('Report ID: $id')
      ..writeln('Reason: $reason')
      ..writeln('Model: $modelName ($modelId)')
      ..writeln('App version: $appVersion ($platform)');
    if (note.isNotEmpty) {
      buf.writeln('\nDetails:\n$note');
    }
    if (includeExcerpt && responseExcerpt.isNotEmpty) {
      buf.writeln('\nFlagged reply excerpt:\n$responseExcerpt');
    }
    return buf.toString();
  }
}

class ReportSubmitResult {
  const ReportSubmitResult({
    required this.report,
    required this.uploadedToCloud,
  });

  final ContentReport report;
  final bool uploadedToCloud;
}

/// Persists in-app AI content reports locally and uploads them directly to the
/// write-only Cloud Firestore `content_reports` inbox when available.
class ContentReportService {
  ContentReportService({
    required this._db,
    this._firestore,
  });

  static const String _storageKey = 'content_reports_queue_v1';
  static const int _maxStoredReports = 50;
  static const _uuid = Uuid();

  final AppDatabase _db;
  final FirebaseFirestore? _firestore;

  Future<ReportSubmitResult> submit({
    required String reason,
    required String note,
    required String modelId,
    required String modelName,
    required bool includeExcerpt,
    required String responseText,
    String? userPromptText,
    required String appVersion,
    String? uid,
  }) async {
    final safeReason = kContentReportReasons.contains(reason) ? reason : 'Other';
    final report = ContentReport(
      id: _uuid.v4(),
      reason: safeReason,
      note: _truncate(note.trim(), 500),
      modelId: _truncate(modelId.trim().isEmpty ? 'unknown' : modelId.trim(), 120),
      modelName: _truncate(modelName.trim(), 120),
      includeExcerpt: includeExcerpt,
      responseExcerpt: includeExcerpt ? _truncate(responseText.trim(), 1200) : '',
      userPromptExcerpt: includeExcerpt
          ? _truncate((userPromptText ?? '').trim(), 500)
          : '',
      appVersion: _truncate(appVersion.trim().isEmpty ? '1.0.0' : appVersion.trim(), 40),
      platform: _truncate(Platform.operatingSystem, 20),
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
      uid: uid,
    );

    final existing = await _loadAll();
    existing.add(report);
    if (existing.length > _maxStoredReports) {
      existing.removeRange(0, existing.length - _maxStoredReports);
    }
    await _saveAll(existing);

    final uploaded = await _upload(report);
    if (uploaded) {
      final updated = existing
          .map((r) => r.id == report.id ? r.copyWith(synced: true) : r)
          .toList();
      await _saveAll(updated);
      return ReportSubmitResult(
        report: report.copyWith(synced: true),
        uploadedToCloud: true,
      );
    }
    return ReportSubmitResult(report: report, uploadedToCloud: false);
  }

  /// Retries uploading any previously saved offline reports.
  ///
  /// Uses [currentUid] when uploading so queued reports stay compatible with
  /// the Firestore anti-spoofing rule if the user signed in or out since
  /// submitting the report.
  Future<int> flushPending({String? currentUid}) async {
    if (_firestore == null) return 0;
    final all = await _loadAll();
    var sent = 0;
    var changed = false;
    final updated = <ContentReport>[];
    for (final report in all) {
      if (report.synced) {
        updated.add(report);
        continue;
      }
      final payload = report.toFirestoreMap()..['uid'] = currentUid;
      if (await _uploadMap(report.id, payload)) {
        updated.add(report.copyWith(synced: true));
        sent++;
        changed = true;
      } else {
        updated.add(report);
      }
    }
    if (changed) await _saveAll(updated);
    return sent;
  }

  Future<bool> _upload(ContentReport report) =>
      _uploadMap(report.id, report.toFirestoreMap());

  Future<bool> _uploadMap(String id, Map<String, dynamic> data) async {
    final firestore = _firestore;
    if (firestore == null) return false;
    try {
      await firestore
          .collection('content_reports')
          .doc(id)
          .set(data)
          .timeout(const Duration(seconds: 5));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<ContentReport>> _loadAll() async {
    final raw = await _db.getSetting(_storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((m) => ContentReport.fromJson(Map<String, dynamic>.from(m)))
          .where((r) => r.id.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveAll(List<ContentReport> reports) async {
    await _db.putSetting(
      _storageKey,
      jsonEncode([for (final r in reports) r.toJson()]),
    );
  }

  static String _truncate(String value, int maxLen) {
    if (value.length <= maxLen) return value;
    return value.substring(0, maxLen);
  }
}
