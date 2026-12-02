import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aion_launcher/database/app_database.dart';
import 'package:aion_launcher/services/metadata_scraper_service.dart';
import 'package:aion_launcher/services/scrape_worker.dart';

class _FakeScraper extends MetadataScraperService {
  final List<Game> applied = [];

  @override
  Future<List<ScrapeCandidate>> searchCandidates({
    required String gameTitle,
    required String systemId,
    String? apiKey,
  }) async => const [
    ScrapeCandidate(
      title: 'Matched',
      releaseYear: '2005',
      developer: 'Studio',
      synopsis: 'Synopsis',
    ),
  ];

  @override
  Future<void> applyCandidateToGame({
    required Game game,
    required ScrapeCandidate candidate,
    required AppDatabase database,
  }) async {
    applied.add(game);
  }
}

GamesCompanion _game(int id, String title) => GamesCompanion.insert(
  id: Value(id),
  systemId: 'ps2',
  title: title,
  filePath: '/roms/$title.iso',
  coverPath: const Value(null),
);

Future<AppDatabase> _db() async {
  final db = AppDatabase.forExecutor(NativeDatabase.memory());
  return db;
}

void main() {
  test(
    'run scrapes every game missing box art and clears the checkpoint',
    () async {
      final db = await _db();
      addTearDown(db.close);
      await db.upsertScannedGames([_game(1, 'A'), _game(2, 'B')]);
      final scraper = _FakeScraper();

      final result = await ScrapeWorker(
        database: db,
        scraper: scraper,
        systems: const [],
      ).run();

      expect(result.completed, isTrue);
      expect(result.processed, 2);
      expect(scraper.applied.map((g) => g.title), ['A', 'B']);
      expect(
        await db.getSetting(ScrapeProgress.key),
        const ScrapeProgress().encode(),
      );
    },
  );

  test('resumes from the persisted checkpoint instead of restarting', () async {
    final db = await _db();
    addTearDown(db.close);
    await db.upsertScannedGames([_game(1, 'A'), _game(2, 'B'), _game(3, 'C')]);
    await db.setSetting(
      ScrapeProgress.key,
      ScrapeProgress(
        running: true,
        processed: 1,
        total: 3,
        current: 'B',
      ).encode(),
    );
    final scraper = _FakeScraper();

    final result = await ScrapeWorker(
      database: db,
      scraper: scraper,
      systems: const [],
    ).run();

    expect(result.completed, isTrue);
    expect(result.processed, 3);
    expect(scraper.applied.map((g) => g.title), ['B', 'C']);
  });

  test('stops after the in-flight item when shouldStop returns true', () async {
    final db = await _db();
    addTearDown(db.close);
    await db.upsertScannedGames([_game(1, 'A'), _game(2, 'B'), _game(3, 'C')]);
    final scraper = _FakeScraper();

    final result = await ScrapeWorker(
      database: db,
      scraper: scraper,
      systems: const [],
      shouldStop: () => scraper.applied.isNotEmpty,
    ).run();

    expect(result.completed, isFalse);
    expect(result.processed, 1);
    expect(scraper.applied.map((g) => g.title), ['A']);
    expect(
      await db.getSetting(ScrapeProgress.key),
      const ScrapeProgress().encode(),
    );
  });
}
