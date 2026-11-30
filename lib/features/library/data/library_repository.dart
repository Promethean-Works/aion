import 'package:drift/drift.dart';

import '../domain/scanner.dart';
import 'db/app_database.dart';

class LibraryRepository {
  LibraryRepository(this._db);

  final AppDatabase _db;

  /// Replaces the games under [rootUri] with [scanned]. Existing games (same
  /// content URI) keep their id and favourite flag; games no longer present
  /// are removed.
  Future<void> applyScan(String rootUri, List<ScannedGame> scanned) {
    return _db.transaction(() async {
      for (final g in scanned) {
        await _db
            .into(_db.games)
            .insert(
              GamesCompanion.insert(
                systemId: g.systemId,
                rootUri: rootUri,
                contentUri: g.contentUri,
                path: Value(g.path),
                relativePath: g.relativePath,
                title: g.title,
              ),
              onConflict: DoUpdate(
                (_) => GamesCompanion(
                  systemId: Value(g.systemId),
                  rootUri: Value(rootUri),
                  path: Value(g.path),
                  relativePath: Value(g.relativePath),
                  title: Value(g.title),
                ),
                target: [_db.games.contentUri],
              ),
            );
      }
      final keep = {for (final g in scanned) g.contentUri};
      await (_db.delete(_db.games)..where(
            (t) => t.rootUri.equals(rootUri) & t.contentUri.isNotIn(keep),
          ))
          .go();
    });
  }

  Future<List<Game>> gamesFor(String systemId) =>
      (_db.select(_db.games)
            ..where((t) => t.systemId.equals(systemId))
            ..orderBy([(t) => OrderingTerm.asc(t.title)]))
          .get();

  Future<void> setFavourite(int id, {required bool favourite}) =>
      (_db.update(_db.games)..where((t) => t.id.equals(id))).write(
        GamesCompanion(favourite: Value(favourite)),
      );
}
