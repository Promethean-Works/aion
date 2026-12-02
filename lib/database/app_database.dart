import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class Games extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get systemId => text()();
  TextColumn get title => text()();
  TextColumn get filePath => text().unique()();
  TextColumn get coverPath => text().nullable()();
  TextColumn get releaseYear => text().withDefault(const Constant('Unknown'))();
  TextColumn get developer =>
      text().withDefault(const Constant('Unknown Studio'))();
  TextColumn get synopsis => text().withDefault(
    const Constant(
      'No synopsis available. Run the Artwork Scraper or launch to play.',
    ),
  )();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  IntColumn get playCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastPlayedAt => dateTime().nullable()();
  TextColumn get emulatorOverrideId => text().nullable()();
}

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

class Collections extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class CollectionGames extends Table {
  IntColumn get collectionId =>
      integer().references(Collections, #id, onDelete: KeyAction.cascade)();
  IntColumn get gameId =>
      integer().references(Games, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {collectionId, gameId};
}

@DriftDatabase(tables: [Games, AppSettings, Collections, CollectionGames])
/// Settings key holding the emulator/core chosen for every game of a system.
String systemEmulatorSettingKey(String systemId) => 'emulator_$systemId';

class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'aion_library'));

  /// For tests (e.g. `NativeDatabase.memory()`).
  AppDatabase.forExecutor(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(collections);
        await m.createTable(collectionGames);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  // ---- custom collections ----
  Stream<List<Collection>> watchCollections() => (select(
    collections,
  )..orderBy([(t) => OrderingTerm(expression: t.name)])).watch();

  /// collectionId -> game ids
  Stream<Map<int, Set<int>>> watchCollectionMembers() =>
      select(collectionGames).watch().map((rows) {
        final map = <int, Set<int>>{};
        for (final r in rows) {
          map.putIfAbsent(r.collectionId, () => {}).add(r.gameId);
        }
        return map;
      });

  Future<int> createCollection(String name) =>
      into(collections).insert(CollectionsCompanion.insert(name: name));

  Future<void> deleteCollection(int id) =>
      (delete(collections)..where((t) => t.id.equals(id))).go();

  Future<void> setGameInCollection(
    int collectionId,
    int gameId,
    bool member,
  ) async {
    if (member) {
      await into(collectionGames).insertOnConflictUpdate(
        CollectionGamesCompanion.insert(
          collectionId: collectionId,
          gameId: gameId,
        ),
      );
    } else {
      await (delete(collectionGames)..where(
            (t) =>
                t.collectionId.equals(collectionId) & t.gameId.equals(gameId),
          ))
          .go();
    }
  }

  Stream<List<Game>> watchAllGames() {
    return (select(games)..orderBy([
          (t) =>
              OrderingTerm(expression: t.isFavorite, mode: OrderingMode.desc),
          (t) => OrderingTerm(expression: t.title, mode: OrderingMode.asc),
        ]))
        .watch();
  }

  Future<void> upsertScannedGames(List<GamesCompanion> entries) async {
    await batch((b) {
      for (final entry in entries) {
        b.insert(
          games,
          entry,
          onConflict: DoUpdate(
            (old) => GamesCompanion(
              title: entry.title,
              systemId: entry.systemId,
              coverPath: entry.coverPath,
            ),
            target: [games.filePath],
          ),
        );
      }
    });
  }

  Future<void> deleteMissingGames(Set<String> validFilePaths) async {
    if (validFilePaths.isEmpty) {
      await delete(games).go();
      return;
    }
    await (delete(
      games,
    )..where((t) => t.filePath.isNotIn(validFilePaths))).go();
  }

  Future<void> updateScrapedMetadata({
    required int gameId,
    String? coverPath,
    String? releaseYear,
    String? developer,
    String? synopsis,
  }) async {
    await (update(games)..where((t) => t.id.equals(gameId))).write(
      GamesCompanion(
        coverPath: coverPath != null ? Value(coverPath) : const Value.absent(),
        releaseYear: releaseYear != null
            ? Value(releaseYear)
            : const Value.absent(),
        developer: developer != null ? Value(developer) : const Value.absent(),
        synopsis: synopsis != null ? Value(synopsis) : const Value.absent(),
      ),
    );
  }

  Future<void> toggleFavorite(int gameId, bool currentStatus) async {
    await (update(games)..where((t) => t.id.equals(gameId))).write(
      GamesCompanion(isFavorite: Value(!currentStatus)),
    );
  }

  Future<void> setEmulatorOverride(int gameId, String? emulatorId) async {
    await (update(games)..where((t) => t.id.equals(gameId))).write(
      GamesCompanion(emulatorOverrideId: Value(emulatorId)),
    );
  }

  Future<void> setSystemEmulator(String systemId, String? emulatorId) async {
    final key = systemEmulatorSettingKey(systemId);
    if (emulatorId == null) {
      await (delete(appSettings)..where((t) => t.key.equals(key))).go();
    } else {
      await setSetting(key, emulatorId);
    }
  }

  Future<void> recordGameLaunch(int gameId, int currentPlayCount) async {
    await (update(games)..where((t) => t.id.equals(gameId))).write(
      GamesCompanion(
        playCount: Value(currentPlayCount + 1),
        lastPlayedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<String?> getSetting(String key) async {
    final row = await (select(
      appSettings,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Stream<String?> watchSetting(String key) =>
      (select(appSettings)..where((t) => t.key.equals(key))).watch().map(
        (rows) => rows.isEmpty ? null : rows.first.value,
      );

  Future<void> setSetting(String key, String value) async {
    await into(appSettings).insertOnConflictUpdate(
      AppSettingsCompanion(key: Value(key), value: Value(value)),
    );
  }
}
