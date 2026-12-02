import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../services/metadata_scraper_service.dart';
import 'app_providers.dart';

/// Immutable snapshot of the background scrape job.
class ScraperJobState {
  final bool isRunning;
  final bool stopRequested;
  final int processed;
  final int total;
  final String current;
  final ScrapeCandidate? latest;
  final Game? latestGame;

  const ScraperJobState({
    this.isRunning = false,
    this.stopRequested = false,
    this.processed = 0,
    this.total = 0,
    this.current = '',
    this.latest,
    this.latestGame,
  });

  ScraperJobState copyWith({
    bool? isRunning,
    bool? stopRequested,
    int? processed,
    int? total,
    String? current,
    ScrapeCandidate? latest,
    Game? latestGame,
  }) => ScraperJobState(
    isRunning: isRunning ?? this.isRunning,
    stopRequested: stopRequested ?? this.stopRequested,
    processed: processed ?? this.processed,
    total: total ?? this.total,
    current: current ?? this.current,
    latest: latest ?? this.latest,
    latestGame: latestGame ?? this.latestGame,
  );
}

/// Runs the scrape loop independently of the UI so it survives navigation.
class ScraperJobController extends Notifier<ScraperJobState> {
  @override
  ScraperJobState build() => const ScraperJobState();

  /// Scrape every game missing box art. No-op if already running or nothing to do.
  Future<void> start(List<Game> games) async {
    if (state.isRunning) return;
    final targets = games.where((g) => g.coverPath == null).toList();
    if (targets.isEmpty) return;

    state = state.copyWith(
      isRunning: true,
      stopRequested: false,
      processed: 0,
      total: targets.length,
      current: '',
      latest: null,
      latestGame: null,
    );

    final scraper = ref.read(scraperServiceProvider);
    final db = ref.read(databaseProvider);

    try {
      for (final game in targets) {
        if (state.stopRequested) break;
        state = state.copyWith(current: game.title);

        final candidates = await search(game.title, game.systemId);
        if (state.stopRequested) break;

        if (candidates.isNotEmpty) {
          final best = candidates.first;
          await scraper.applyCandidateToGame(
            game: game,
            candidate: best,
            database: db,
          );
          if (!state.stopRequested) {
            state = state.copyWith(latest: best, latestGame: game);
          }
        }
        if (!state.stopRequested) {
          state = state.copyWith(processed: state.processed + 1);
        }
      }
    } finally {
      state = state.copyWith(isRunning: false, stopRequested: false);
    }
  }

  /// Request the loop to stop after the in-flight item.
  void stop() {
    if (state.isRunning) state = state.copyWith(stopRequested: true);
  }

  /// Preview update after a manual match.
  void setLatest(ScrapeCandidate candidate, Game game) {
    state = state.copyWith(latest: candidate, latestGame: game);
  }

  /// Query the enabled providers using the persisted scraper settings.
  Future<List<ScrapeCandidate>> search(String title, String systemId) async {
    final scraper = ref.read(scraperServiceProvider);
    final db = ref.read(databaseProvider);
    final results = <ScrapeCandidate>[];

    final useScreenScraper =
        (await db.getSetting('scrape_screenscraper')) == 'true';
    final useTheGamesDb = (await db.getSetting('scrape_thegamesdb')) != 'false';

    if (useScreenScraper) {
      final creds = ScreenScraperCreds(
        await db.getSetting('ss_devid') ?? '',
        await db.getSetting('ss_devpassword') ?? '',
        await db.getSetting('ss_user') ?? '',
        await db.getSetting('ss_pass') ?? '',
      );
      final systems = await ref.read(systemsConfigProvider.future);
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
      final key = await db.getSetting('tgdb_api_key');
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

final scraperJobProvider =
    NotifierProvider<ScraperJobController, ScraperJobState>(
      ScraperJobController.new,
    );
