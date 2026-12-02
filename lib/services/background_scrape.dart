import 'dart:io';

import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:workmanager/workmanager.dart';

import '../database/app_database.dart';
import '../services/config_loader_service.dart';
import '../services/metadata_scraper_service.dart';
import '../services/scrape_worker.dart';

const _taskName = 'aion_scrape';

/// Durable background enqueue, injectable so tests can swap in a no-op.
class BackgroundScrapeService {
  Future<void> start() => startBackgroundScrape();
  Future<void> cancel() => cancelBackgroundScrape();
}

final backgroundScrapeServiceProvider = Provider<BackgroundScrapeService>(
  (ref) => BackgroundScrapeService(),
);
const _dbPathKey = 'dbPath';

/// Headless entrypoint invoked by WorkManager in a fresh background isolate.
/// The isolate has no Flutter plugins, so the database path is passed in via
/// [inputData] (computed by the foreground isolate through path_provider).
/// Survives process death and app restart; resumes from the persisted
/// checkpoint written by [ScrapeWorker].
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    final path = inputData?[_dbPathKey] as String?;
    if (path == null || path.isEmpty) return Future.value(false);

    final db = AppDatabase.forExecutor(NativeDatabase(File(path)));
    try {
      final systems = await ConfigLoaderService.loadSystems();
      final worker = ScrapeWorker(
        database: db,
        scraper: MetadataScraperService(),
        systems: systems,
      );
      await worker.run();
    } finally {
      await db.close();
    }
    return Future.value(true);
  });
}

/// Enqueue the scrape as a deferrable, network-constrained background job.
/// Promoted to a foreground service so it keeps running beyond the usual
/// background execution limits (persistent notification). The durable job is a
/// fallback: the foreground isolate also runs the loop in-process and cancels
/// this job once it settles.
Future<void> startBackgroundScrape() async {
  final dir = await getApplicationSupportDirectory();
  final dbPath = p.join(dir.path, 'aion_library.sqlite');

  await Workmanager().initialize(callbackDispatcher);
  await Workmanager().registerOneOffTask(
    _taskName,
    _taskName,
    inputData: {_dbPathKey: dbPath},
    initialDelay: const Duration(seconds: 30),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingWorkPolicy.replace,
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(seconds: 30),
    foregroundServiceConfig: ForegroundServiceConfig(
      notificationTitle: 'AION Artwork Scraper',
      notificationText: 'Fetching box art & metadata...',
      notificationChannelId: 'aion_scrape',
      notificationChannelName: 'Artwork Scraper',
    ),
  );
}

/// Cancel the pending/running background scrape job.
Future<void> cancelBackgroundScrape() async {
  await Workmanager().cancelByUniqueName(_taskName);
}
