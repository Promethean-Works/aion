import 'package:aion_launcher/database/app_database.dart';
import 'package:aion_launcher/library/library_source.dart';
import 'package:aion_launcher/library/library_sync_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeSource implements LibrarySource {
  FakeSource(this.id, {this.supported = true});
  @override
  final String id;
  final bool supported;
  List<SourceEntry> next = [];
  Object? failWith;
  final launched = <SourceEntry>[];

  @override
  String get displayName => id;
  @override
  bool get isSupported => supported;
  @override
  Future<List<SourceEntry>> scan() async {
    if (failWith != null) throw failWith!;
    return next;
  }

  @override
  Future<void> launch(SourceEntry entry) async => launched.add(entry);
}

SourceEntry entry(String source, String id, String title) => SourceEntry(
  sourceId: source,
  externalId: id,
  title: title,
  systemId: source,
  launchTarget: '$source://$id',
  coverUrl: Uri.parse('https://img.test/$id.jpg'),
);

void main() {
  late AppDatabase db;
  late FakeSource steam;
  final sync = LibrarySyncService();

  Future<List<Game>> all() => db.select(db.games).get();

  setUp(() {
    db = AppDatabase.forExecutor(NativeDatabase.memory());
    steam = FakeSource('steam');
  });
  tearDown(() => db.close());

  test('adds new games with their source data', () async {
    steam.next = [entry('steam', '10', 'Counter-Strike')];

    final report = await sync.sync([steam], db);

    expect(report.found, 1);
    final g = (await all()).single;
    expect(g.title, 'Counter-Strike');
    expect(g.sourceId, 'steam');
    expect(g.externalId, '10');
    expect(g.launchTarget, 'steam://10');
    expect(g.systemId, 'steam');
    expect(g.coverPath, 'https://img.test/10.jpg');
    expect(g.isInstalled, isTrue);
    expect(g.filePath, 'steam:10');
  });

  test('is idempotent and keeps user data on re-sync', () async {
    steam.next = [entry('steam', '10', 'Counter-Strike')];
    await sync.sync([steam], db);
    final id = (await all()).single.id;
    await db.toggleFavorite(id, false);
    await db.recordGameLaunch(id, 0);
    await db.updateScrapedMetadata(gameId: id, developer: 'Valve');

    steam.next = [entry('steam', '10', 'Counter-Strike (renamed)')];
    await sync.sync([steam], db);

    final g = (await all()).single;
    expect(g.id, id);
    expect(g.title, 'Counter-Strike (renamed)');
    expect(g.isFavorite, isTrue);
    expect(g.playCount, 1);
    expect(g.developer, 'Valve');
  });

  test('flags removed games uninstalled instead of deleting them', () async {
    steam.next = [entry('steam', '1', 'A'), entry('steam', '2', 'B')];
    await sync.sync([steam], db);
    final bId = (await all()).firstWhere((g) => g.externalId == '2').id;
    await db.toggleFavorite(bId, false);

    steam.next = [entry('steam', '1', 'A')];
    final report = await sync.sync([steam], db);

    expect(report.results.single.markedMissing, 1);
    final b = (await all()).firstWhere((g) => g.externalId == '2');
    expect(b.isInstalled, isFalse);
    expect(b.isFavorite, isTrue);
    expect((await db.watchAllGames().first).map((g) => g.title), ['A']);
  });

  test('a returning game becomes installed again with its data', () async {
    steam.next = [entry('steam', '2', 'B')];
    await sync.sync([steam], db);
    await db.toggleFavorite((await all()).single.id, false);
    steam.next = [];
    await sync.sync([steam], db);
    expect((await all()).single.isInstalled, isFalse);

    steam.next = [entry('steam', '2', 'B')];
    await sync.sync([steam], db);

    final g = (await all()).single;
    expect(g.isInstalled, isTrue);
    expect(g.isFavorite, isTrue);
  });

  test('an empty scan flags everything from that source', () async {
    steam.next = [entry('steam', '1', 'A')];
    await sync.sync([steam], db);
    steam.next = [];
    await sync.sync([steam], db);
    expect((await all()).single.isInstalled, isFalse);
  });

  test('a failing scan leaves the stored games alone', () async {
    steam.next = [entry('steam', '1', 'A')];
    await sync.sync([steam], db);

    steam.failWith = StateError('disk unplugged');
    final report = await sync.sync([steam], db);

    expect(report.failures.single.sourceId, 'steam');
    expect(report.failures.single.error, isA<StateError>());
    expect((await all()).single.isInstalled, isTrue);
  });

  test('one failing source does not stop the others', () async {
    final epic = FakeSource('epic')..failWith = StateError('x');
    steam.next = [entry('steam', '1', 'A')];

    final report = await sync.sync([epic, steam], db);

    expect(report.results.map((r) => r.sourceId), ['epic', 'steam']);
    expect(await all(), hasLength(1));
  });

  test('sources are reconciled independently', () async {
    final gog = FakeSource('gog');
    steam.next = [entry('steam', '1', 'A')];
    gog.next = [entry('gog', '1', 'G')];
    await sync.sync([steam, gog], db);

    steam.next = [];
    await sync.sync([steam, gog], db);

    final byTitle = {for (final g in await all()) g.title: g.isInstalled};
    expect(byTitle, {'A': false, 'G': true});
  });

  test('same external id in two sources does not collide', () async {
    final gog = FakeSource('gog');
    steam.next = [entry('steam', '1', 'S')];
    gog.next = [entry('gog', '1', 'G')];
    await sync.sync([steam, gog], db);
    expect(await all(), hasLength(2));
  });

  test('unsupported sources are skipped entirely', () async {
    final epic = FakeSource('epic', supported: false)
      ..next = [entry('epic', '1', 'E')];
    final report = await sync.sync([epic], db);
    expect(report.results, isEmpty);
    expect(await all(), isEmpty);
  });

  test('duplicate ids in one scan collapse to one game', () async {
    steam.next = [entry('steam', '1', 'A'), entry('steam', '1', 'A again')];
    await sync.sync([steam], db);
    expect(await all(), hasLength(1));
  });

  test('a ROM scan cleanup never deletes store games', () async {
    steam.next = [entry('steam', '1', 'A')];
    await sync.sync([steam], db);
    await db.upsertScannedGames([
      GamesCompanion.insert(
        systemId: 'ps2',
        title: 'Rom',
        filePath: '/roms/ps2/rom.iso',
      ),
    ]);

    await db.deleteMissingGames({'/roms/ps2/other.iso'});
    expect((await all()).map((g) => g.title), ['A']);

    await db.deleteMissingGames({});
    expect((await all()).map((g) => g.title), ['A']);
  });

  group('launch', () {
    test('goes through the source and records the launch', () async {
      steam.next = [entry('steam', '10', 'CS')];
      await sync.sync([steam], db);
      final game = (await all()).single;

      await sync.launch(game, [steam], db);

      expect(steam.launched.single.launchTarget, 'steam://10');
      final after = (await all()).single;
      expect(after.playCount, 1);
      expect(after.lastPlayedAt, isNotNull);
    });

    test('refuses ROM rows and unknown sources', () async {
      await db.upsertScannedGames([
        GamesCompanion.insert(
          systemId: 'ps2',
          title: 'Rom',
          filePath: '/roms/rom.iso',
        ),
      ]);
      final rom = (await all()).single;
      expect(() => sync.launch(rom, [steam], db), throwsStateError);

      await db
          .into(db.games)
          .insert(
            GamesCompanion.insert(
              systemId: 'x',
              title: 'Ghost',
              filePath: 'nope:1',
              sourceId: const Value('nope'),
              externalId: const Value('1'),
              launchTarget: const Value('nope://1'),
            ),
          );
      final ghost = (await all()).firstWhere((g) => g.title == 'Ghost');
      expect(() => sync.launch(ghost, [steam], db), throwsStateError);
    });
  });
}
