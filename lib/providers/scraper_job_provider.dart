import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../services/background_scrape.dart';
import '../services/metadata_scraper_service.dart';
import '../services/scrape_worker.dart';
import 'app_providers.dart';

/// Immutable snapshot of the scrape job shown by the UI.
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

/// Runs the scrape in-process for instant feedback and enqueues a durable
/// WorkManager job as a fallback that survives process death. The fallback is
/// cancelled once the in-process run finishes or is stopped by the user.
class ScraperJobController extends Notifier<ScraperJobState> {
  bool _stop = false;

  @override
  ScraperJobState build() => const ScraperJobState();

  Future<void> start(List<Game> games) async {
    if (state.isRunning) return;
    final targets = games.where((g) => g.coverPath == null).toList();
    if (targets.isEmpty) return;

    _stop = false;
    state = state.copyWith(
      isRunning: true,
      stopRequested: false,
      processed: 0,
      total: targets.length,
      current: '',
      latest: null,
      latestGame: null,
    );

    // Durable fallback; cancelled when the in-process run settles.
    final background = ref.read(backgroundScrapeServiceProvider);
    try {
      await background.start();
    } catch (_) {
      // Scheduling is best-effort; the in-process run still proceeds.
    }

    final db = ref.read(databaseProvider);
    final worker = ScrapeWorker(
      database: db,
      scraper: ref.read(scraperServiceProvider),
      systems: await ref.read(systemsConfigProvider.future),
      shouldStop: () => _stop,
      onProgress: (p) {
        state = state.copyWith(
          processed: p.processed,
          total: p.total,
          current: p.current,
          stopRequested: _stop,
        );
      },
      onApplied: (candidate, game) {
        state = state.copyWith(latest: candidate, latestGame: game);
      },
    );

    try {
      await worker.run();
    } finally {
      _stop = false;
      state = state.copyWith(isRunning: false, stopRequested: false);
      try {
        await background.cancel();
      } catch (_) {}
    }
  }

  void stop() {
    if (!state.isRunning) return;
    _stop = true;
    state = state.copyWith(stopRequested: true);
    ref.read(backgroundScrapeServiceProvider).cancel().catchError((_) {});
  }

  /// Preview update after a manual match.
  void setLatest(ScrapeCandidate candidate, Game game) {
    state = state.copyWith(latest: candidate, latestGame: game);
  }

  /// Query providers using the persisted scraper settings (manual match).
  Future<List<ScrapeCandidate>> search(String title, String systemId) {
    return ScrapeWorker(
      database: ref.read(databaseProvider),
      scraper: ref.read(scraperServiceProvider),
      systems: ref.read(systemsConfigProvider).value ?? const [],
    ).search(title, systemId);
  }
}

final scraperJobProvider =
    NotifierProvider<ScraperJobController, ScraperJobState>(
      ScraperJobController.new,
    );
