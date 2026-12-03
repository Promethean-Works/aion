import '../database/app_database.dart';
import '../models/config_models.dart';
import '../services/metadata_scraper_service.dart';

/// Progress checkpoint persisted to `AppSettings` so a fresh background
/// isolate (after process death) can resume instead of restarting.
class ScrapeProgress {
  final bool running;
  final int processed;
  final int total;
  final String current;

  const ScrapeProgress({
    this.running = false,
    this.processed = 0,
    this.total = 0,
    this.current = '',
  });

  static const key = 'scrape_progress';

  String encode() =>
      '$running|$processed|$total|${current.replaceAll('|', '/')}';

  static ScrapeProgress decode(String? raw) {
    if (raw == null || raw.isEmpty) return const ScrapeProgress();
    final parts = raw.split('|');
    if (parts.length < 4) return const ScrapeProgress();
    return ScrapeProgress(
      running: parts[0] == 'true',
      processed: int.tryParse(parts[1]) ?? 0,
      total: int.tryParse(parts[2]) ?? 0,
      current: parts[3],
    );
  }

  static ScrapeProgress idle(int total) =>
      ScrapeProgress(processed: 0, total: total, current: '');
}

/// Outcome of one background scrape run.
class ScrapeResult {
  final bool completed;
  final int processed;
  final int total;

  const ScrapeResult({
    required this.completed,
    required this.processed,
    required this.total,
  });
}

/// Pure scrape loop shared by the foreground notifier and the headless
/// background isolate. Holds no Flutter or plugin dependencies so it can be
/// unit-tested directly.
class ScrapeWorker {
  ScrapeWorker({
    required this.database,
    required this.scraper,
    required this.systems,
    this.onProgress,
    this.onApplied,
    this.shouldStop,
  });

  final AppDatabase database;
  final MetadataScraperService scraper;
  final List<SystemConfig> systems;
  final void Function(ScrapeProgress progress)? onProgress;
  final void Function(ScrapeCandidate candidate, Game game)? onApplied;

  /// Checked before each item; returning true stops after the in-flight item.
  final bool Function()? shouldStop;

  /// Scrape games missing box art, resuming from the persisted checkpoint.
  /// Returns [ScrapeResult.completed] = false when stopped early.
  Future<ScrapeResult> run() async {
    final games = await database.watchAllGames().first;
    // Store games get their art from the store, not from ScreenScraper.
    final targets = games
        .where((g) => g.coverPath == null && g.sourceId == romsSourceId)
        .toList();

    final resume = ScrapeProgress.decode(
      await database.getSetting(ScrapeProgress.key),
    );
    final startAt = resume.running
        ? resume.processed.clamp(0, targets.length)
        : 0;

    var processed = startAt;
    onProgress?.call(
      ScrapeProgress(
        running: true,
        processed: processed,
        total: targets.length,
        current: startAt < targets.length ? targets[startAt].title : '',
      ),
    );

    for (var i = startAt; i < targets.length; i++) {
      if (shouldStop?.call() ?? false) {
        await database.setSetting(
          ScrapeProgress.key,
          const ScrapeProgress().encode(),
        );
        return ScrapeResult(
          completed: false,
          processed: processed,
          total: targets.length,
        );
      }

      final game = targets[i];
      onProgress?.call(
        ScrapeProgress(
          running: true,
          processed: processed,
          total: targets.length,
          current: game.title,
        ),
      );

      // One bad item (network drop, etc.) must not abort the whole batch.
      try {
        final candidates = await search(game.title, game.systemId);
        if (candidates.isNotEmpty) {
          final best = candidates.first;
          await scraper.applyCandidateToGame(
            game: game,
            candidate: best,
            database: database,
          );
          onApplied?.call(best, game);
        }
      } on Exception {
        // Skipped; it still has no cover so the next run retries it.
      }
      processed++;

      final done = processed >= targets.length;
      await database.setSetting(
        ScrapeProgress.key,
        ScrapeProgress(
          running: !done,
          processed: processed,
          total: targets.length,
          current: done ? '' : targets[i + 1].title,
        ).encode(),
      );
      onProgress?.call(
        ScrapeProgress(
          running: !done,
          processed: processed,
          total: targets.length,
          current: done ? '' : targets[i + 1].title,
        ),
      );
    }

    await database.setSetting(
      ScrapeProgress.key,
      const ScrapeProgress().encode(),
    );
    return ScrapeResult(
      completed: true,
      processed: processed,
      total: targets.length,
    );
  }

  /// Query the enabled providers using the persisted scraper settings.
  Future<List<ScrapeCandidate>> search(String title, String systemId) async {
    final results = <ScrapeCandidate>[];

    final useScreenScraper =
        (await database.getSetting('scrape_screenscraper')) == 'true';
    final useTheGamesDb =
        (await database.getSetting('scrape_thegamesdb')) != 'false';

    if (useScreenScraper) {
      final creds = ScreenScraperCreds(
        await database.getSetting('ss_devid') ?? '',
        await database.getSetting('ss_devpassword') ?? '',
        await database.getSetting('ss_user') ?? '',
        await database.getSetting('ss_pass') ?? '',
      );
      final ssId = systems
          .where((s) => s.id == systemId)
          .firstOrNull
          ?.screenscraperId;
      results.addAll(
        await scraper.searchScreenScraper(
          gameTitle: title,
          screenscraperId: ssId,
          creds: creds,
        ),
      );
    }

    if (useTheGamesDb) {
      final key = await database.getSetting('tgdb_api_key');
      results.addAll(
        await scraper.searchCandidates(
          gameTitle: title,
          systemId: systemId,
          apiKey: key,
        ),
      );
    }

    return results;
  }
}
