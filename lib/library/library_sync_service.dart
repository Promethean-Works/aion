import 'package:drift/drift.dart';

import '../database/app_database.dart';
import 'host_access.dart';
import 'library_source.dart';
import 'sources/epic_source.dart';
import 'sources/gog_source.dart';
import 'sources/heroic_source.dart';
import 'sources/itch_source.dart';
import 'sources/steam_source.dart';

/// Every store source Aion knows about. Unsupported ones (Epic on Linux, GOG
/// off Windows) are skipped by [LibrarySyncService].
List<LibrarySource> defaultLibrarySources(HostAccess host) => [
  SteamSource(host),
  EpicSource(host),
  GogSource(host),
  ItchSource(host),
  HeroicSource(host),
];

class SourceSyncResult {
  final String sourceId;

  /// Games the source reported.
  final int found;

  /// Games that were not reported this time and are now flagged uninstalled.
  final int markedMissing;

  /// Set when the scan failed; the source's stored games were left untouched.
  final Object? error;

  const SourceSyncResult({
    required this.sourceId,
    this.found = 0,
    this.markedMissing = 0,
    this.error,
  });
}

class SyncReport {
  final List<SourceSyncResult> results;
  const SyncReport(this.results);

  int get found => results.fold(0, (n, r) => n + r.found);
  List<SourceSyncResult> get failures =>
      results.where((r) => r.error != null).toList();
}

/// Keeps the library in step with the installed stores, like Playnite's
/// library plugins: run it on start-up and on demand.
///
/// For each supported source: new games are added, known games keep their
/// favorites, play counts and metadata, and games that disappeared are flagged
/// uninstalled (not deleted) so they return intact after a reinstall.
class LibrarySyncService {
  Future<SyncReport> sync(
    List<LibrarySource> sources,
    AppDatabase database,
  ) async {
    final results = <SourceSyncResult>[];
    for (final source in sources) {
      if (!source.isSupported) continue;
      final List<SourceEntry> entries;
      try {
        entries = await source.scan();
      } catch (e) {
        // A broken scan must not look like "everything was uninstalled".
        results.add(SourceSyncResult(sourceId: source.id, error: e));
        continue;
      }
      final unique = {for (final e in entries) e.externalId: e};
      await database.upsertSourceGames([
        for (final e in unique.values) _toCompanion(e),
      ]);
      final missing = await database.markSourceGamesMissing(
        source.id,
        unique.keys.toSet(),
      );
      results.add(
        SourceSyncResult(
          sourceId: source.id,
          found: unique.length,
          markedMissing: missing,
        ),
      );
    }
    return SyncReport(results);
  }

  /// Starts a store game saved in the database through its source.
  Future<void> launch(
    Game game,
    List<LibrarySource> sources,
    AppDatabase database,
  ) async {
    final target = game.launchTarget;
    final externalId = game.externalId;
    if (target == null || externalId == null) {
      throw StateError('${game.title} is not a store game');
    }
    final source = sources.where((s) => s.id == game.sourceId).firstOrNull;
    if (source == null) {
      throw StateError('No library source "${game.sourceId}"');
    }
    await source.launch(
      SourceEntry(
        sourceId: game.sourceId,
        externalId: externalId,
        title: game.title,
        systemId: game.systemId,
        launchTarget: target,
      ),
    );
    await database.recordGameLaunch(game.id, game.playCount);
  }

  static GamesCompanion _toCompanion(SourceEntry e) => GamesCompanion.insert(
    systemId: e.systemId,
    title: e.title,
    // `filePath` is the table's unique key, so store games get a synthetic one.
    filePath: '${e.sourceId}:${e.externalId}',
    coverPath: Value(e.coverUrl?.toString()),
    sourceId: Value(e.sourceId),
    externalId: Value(e.externalId),
    launchTarget: Value(e.launchTarget),
  );
}
