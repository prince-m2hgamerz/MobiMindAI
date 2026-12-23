import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/auth/auth_service.dart';
import '../data/catalog/catalog_repository.dart';
import '../data/device/device_service.dart';
import '../data/downloads/download_manager.dart';
import '../data/inference/llama_engine_service.dart';
import '../data/local/app_database.dart';
import '../data/local/db_mappers.dart';
import '../data/safety/content_report_service.dart';
import '../data/sync/sync_service.dart';
import '../domain/models/app_settings.dart';
import '../domain/models/device_profile.dart';
import '../domain/models/model_info.dart';

/// Everything the app needs, built once during the splash bootstrap.
class AppEnvironment {
  const AppEnvironment({
    required this.db,
    required this.settingsRepository,
    required this.initialSettings,
    required this.deviceService,
    required this.initialDeviceProfile,
    required this.catalog,
    required this.engine,
    required this.authService,
    required this.syncService,
    required this.downloadManager,
    this.contentReportService,
    required this.appDirectory,
    required this.firebaseWarning,
    required this.versionLabel,
  });

  final AppDatabase db;
  final SettingsRepository settingsRepository;
  final AppSettings initialSettings;
  final DeviceService deviceService;
  final DeviceProfile initialDeviceProfile;
  final ModelCatalog catalog;
  final LlamaEngineService engine;
  final AuthService authService;
  final SyncService syncService;
  final DownloadManager downloadManager;
  final ContentReportService? contentReportService;
  final Directory appDirectory;
  final String? firebaseWarning;
  final String versionLabel;

  bool get accountsAvailable => authService.isAvailable;
}

/// Cloud Firestore database used for optional chat sync.
///
/// MobiMind AI uses its own dedicated Firebase project `mobimind-ai`
/// (project number 151263336461) and its `(default)` Cloud Firestore database
/// in `asia-south1`. No database or project from any other app is shared.
const String mobiMindFirestoreDatabaseId = '(default)';

/// Builds the runtime environment. Offline-first: every non-Firebase step is
/// required, while Firebase initialization failure is recorded as a warning so
/// local inference and chat remain fully usable.
Future<AppEnvironment> buildEnvironment() async {
  final db = AppDatabase();
  final settingsRepository = SettingsRepository(db);
  final initialSettings = await settingsRepository.load();

  final deviceService = DeviceService();
  final initialDeviceProfile = await deviceService.readProfile();

  final catalog = await CatalogRepository().load();

  final support = await getApplicationSupportDirectory();
  final appDirectory = Directory(p.join(support.path, 'mobimind'));
  await appDirectory.create(recursive: true);

  FirebaseAuth? firebaseAuth;
  FirebaseFirestore? firestore;
  String? firebaseWarning;
  try {
    final app = await Firebase.initializeApp();
    firebaseAuth = FirebaseAuth.instance;
    firestore = FirebaseFirestore.instanceFor(
      app: app,
      databaseId: mobiMindFirestoreDatabaseId,
    );
  } catch (e) {
    firebaseWarning =
        'Optional account services could not start (${_shortError(e)}). Offline chat still works.';
  }

  final authService = AuthService(auth: firebaseAuth);
  final syncService = SyncService(db: db, firestore: firestore);
  final contentReportService = ContentReportService(
    db: db,
    firestore: firestore,
  );
  if (firestore != null) {
    unawaited(
      contentReportService.flushPending(
        currentUid: firebaseAuth?.currentUser?.uid,
      ),
    );
  }
  final engine = LlamaEngineService();

  final downloadManager = DownloadManager(
    db: db,
    catalog: catalog.models,
    rootDirectory: appDirectory,
    freeStorageBytes: () async {
      final profile = await deviceService.readProfile();
      return profile.freeStorageBytes;
    },
    isWifiOnlyEnabled: () async {
      final current = await settingsRepository.load();
      return current.wifiOnlyDownloads;
    },
    isUnmeteredConnection: () async {
      try {
        final results = await Connectivity().checkConnectivity();
        return results.contains(ConnectivityResult.wifi) ||
            results.contains(ConnectivityResult.ethernet);
      } catch (_) {
        // Don't block downloads on platforms where connectivity status fails.
        return true;
      }
    },
  );
  await downloadManager.initialize();

  var versionLabel = '1.0.0';
  try {
    final info = await PackageInfo.fromPlatform();
    versionLabel = '${info.version} (${info.buildNumber})';
  } catch (_) {
    // Version metadata is unavailable in some test hosts; keep the fallback.
  }

  return AppEnvironment(
    db: db,
    settingsRepository: settingsRepository,
    initialSettings: initialSettings,
    deviceService: deviceService,
    initialDeviceProfile: initialDeviceProfile,
    catalog: catalog,
    engine: engine,
    authService: authService,
    syncService: syncService,
    downloadManager: downloadManager,
    contentReportService: contentReportService,
    appDirectory: appDirectory,
    firebaseWarning: firebaseWarning,
    versionLabel: versionLabel,
  );
}

String _shortError(Object error) {
  final text = error.toString().replaceAll('\n', ' ');
  return text.length > 140 ? '${text.substring(0, 140)}…' : text;
}
