import 'dart:io';

import 'package:aion_launcher/library/host_access.dart';
import 'package:aion_launcher/library/library_source.dart';
import 'package:aion_launcher/library/library_sync_service.dart';
import 'package:aion_launcher/library/sources/heroic_source.dart';
import 'package:aion_launcher/library/sources/itch_source.dart';
import 'package:aion_launcher/library/sqlite_snapshot.dart';
import 'package:drift/drift.dart'
    show OpeningDetails, QueryExecutor, QueryExecutorUser;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Answers `PRAGMA table_info` from [columns] and every other query with [rows].
class FakeSnapshot implements SqlSnapshot {
  FakeSnapshot(this.columns, this.rows);
  final Map<String, List<String>> columns;
  final List<Map<String, Object?>> rows;
  bool closed = false;
  String? lastSql;

  @override
  Future<List<Map<String, Object?>>> select(String sql) async {
    final m = RegExp(r'PRAGMA table_info\((\w+)\)').firstMatch(sql);
    if (m != null) {
      return [
        for (final c in columns[m[1]] ?? const <String>[]) {'name': c},
      ];
    }
    lastSql = sql;
    return rows;
  }

  @override
  Future<void> close() async => closed = true;
}

const _fullColumns = {
  'caves': [
    'id',
    'game_id',
    'install_location_id',
    'install_folder_name',
    'custom_install_folder',
    'installed_at',
  ],
  'install_locations': ['id', 'path'],
  'games': ['id', 'title', 'cover_url', 'still_cover_url', 'classification'],
};

Map<String, Object?> row({
  Object? gameId = 1,
  Object? title = 'Celeste',
  String folder = 'celeste',
  String? location = '/games/itch',
  String? custom,
  Object? installedAt = '2026-01-01',
  String? cover,
  String? still,
  String? classification = 'game',
}) => {
  'game_id': gameId,
  'folder': folder,
  'location_path': location,
  'custom_folder': custom,
  'installed_at': installedAt,
  'title': title,
  'cover_url': cover,
  'still_cover_url': still,
  'classification': classification,
};

HostAccess host(
  String platform, {
  Map<String, String> env = const {'HOME': '/home/me'},
  Set<String> files = const {},
  Set<String> dirs = const {},
  Map<String, String> texts = const {},
  List<List<Object?>>? started,
}) => HostAccess(
  platformKey: platform,
  environment: env,
  fileExists: files.contains,
  dirExists: (d) async => dirs.contains(d),
  readText: (f) async => texts[f],
  start: (exe, args, cwd) async => started?.add([exe, args, cwd]),
);

void main() {
  group('ItchSource', () {
    const db = '/home/me/.config/itch/db/butler.db';

    ItchSource source(
      FakeSnapshot snap, {
      Set<String>? dirs,
      String platform = 'linux',
    }) => ItchSource(
      host(platform, files: {db}, dirs: dirs ?? {'/games/itch/celeste'}),
      openSnapshot: (_) async => snap,
    );

    test('reads installed games with launch URI and cover', () async {
      final snap = FakeSnapshot(_fullColumns, [
        row(
          still: 'https://img.test/still.png',
          cover: 'https://img.test/c.gif',
        ),
      ]);
      final games = await source(snap).scan();

      final g = games.single;
      expect(g.sourceId, 'itch');
      expect(g.externalId, '1');
      expect(g.title, 'Celeste');
      expect(g.systemId, 'itch');
      expect(g.launchTarget, 'itch://install?game_id=1&launch');
      expect(g.coverUrl.toString(), 'https://img.test/still.png');
      expect(snap.closed, isTrue);
    });

    test('falls back to the main cover and ignores non-http covers', () async {
      var games = await source(
        FakeSnapshot(_fullColumns, [row(cover: 'https://img.test/c.png')]),
      ).scan();
      expect(games.single.coverUrl.toString(), 'https://img.test/c.png');

      games = await source(
        FakeSnapshot(_fullColumns, [row(cover: 'file:///x.png')]),
      ).scan();
      expect(games.single.coverUrl, isNull);
    });

    test(
      'skips tools, unfinished installs, missing folders and untitled rows',
      () async {
        final snap = FakeSnapshot(_fullColumns, [
          row(gameId: 1),
          row(gameId: 2, classification: 'tool'),
          row(gameId: 3, installedAt: null),
          row(gameId: 4, folder: 'gone'),
          row(gameId: 5, title: null),
          row(gameId: null),
        ]);
        final games = await source(snap).scan();
        expect(games.map((g) => g.externalId), ['1']);
      },
    );

    test('keeps rows whose classification is unknown or a game mod', () async {
      final games = await source(
        FakeSnapshot(_fullColumns, [
          row(gameId: 1, classification: null),
          row(gameId: 2, classification: 'game_mod'),
        ]),
        dirs: {'/games/itch/celeste'},
      ).scan();
      expect(games.map((g) => g.externalId), ['1', '2']);
    });

    test('a custom install folder replaces the location path', () async {
      final games = await source(
        FakeSnapshot(_fullColumns, [row(custom: '/mnt/big/celeste')]),
        dirs: {'/mnt/big/celeste'},
      ).scan();
      expect(games, hasLength(1));
    });

    test('works when optional columns are absent', () async {
      final snap = FakeSnapshot(
        {
          'caves': [
            'id',
            'game_id',
            'install_location_id',
            'install_folder_name',
          ],
          'install_locations': ['id', 'path'],
          'games': ['id', 'title'],
        },
        [row(installedAt: null, classification: null)],
      );
      final games = await source(snap).scan();
      expect(games, hasLength(1));
      expect(snap.lastSql, isNot(contains('c.installed_at')));
      expect(snap.lastSql, contains('NULL AS installed_at'));
    });

    test('an unexpected layout throws instead of reporting no games', () async {
      final snap = FakeSnapshot({
        ..._fullColumns,
        'games': ['id'], // title is gone
      }, const []);
      await expectLater(
        source(snap).scan(),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('games lacks title'),
          ),
        ),
      );
      expect(snap.closed, isTrue);
    });

    test('no caves table means nothing is installed', () async {
      final snap = FakeSnapshot(const {}, const []);
      expect(await source(snap).scan(), isEmpty);
      expect(snap.closed, isTrue);
    });

    test('returns nothing when itch is not installed', () async {
      final s = ItchSource(
        host('linux'),
        openSnapshot: (_) => fail('must not open a database'),
      );
      expect(await s.scan(), isEmpty);
    });

    test('database locations per platform', () {
      expect(
        ItchSource(
          host('windows', env: {'APPDATA': r'C:\Users\me\AppData\Roaming'}),
        ).databaseCandidates,
        [r'C:\Users\me\AppData\Roaming\itch\db\butler.db'],
      );
      expect(ItchSource(host('macos')).databaseCandidates, [
        '/home/me/Library/Application Support/itch/db/butler.db',
      ]);
      expect(ItchSource(host('linux')).databaseCandidates, [
        '/home/me/.config/itch/db/butler.db',
        '/home/me/.var/app/io.itch.itch/config/itch/db/butler.db',
      ]);
      expect(
        ItchSource(
          host('linux', env: {'HOME': '/h', 'XDG_CONFIG_HOME': '/xdg'}),
        ).databaseCandidates.first,
        '/xdg/itch/db/butler.db',
      );
    });

    test('is unsupported on Android and launches through the OS', () async {
      expect(ItchSource(host('android')).isSupported, isFalse);
      final started = <List<Object?>>[];
      await ItchSource(host('linux', started: started)).launch(
        const SourceEntry(
          sourceId: 'itch',
          externalId: '1',
          title: 'x',
          systemId: 'itch',
          launchTarget: 'itch://install?game_id=1&launch',
        ),
      );
      expect(started.single, [
        'xdg-open',
        ['itch://install?game_id=1&launch'],
        null,
      ]);
    });
  });

  group('openSqliteSnapshot (real SQLite file)', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('aion_itch_test'));
    tearDown(() => tmp.deleteSync(recursive: true));

    Future<void> buildButlerDb(String path) async {
      final exec = NativeDatabase(File(path));
      await exec.ensureOpen(_User());
      for (final sql in [
        'CREATE TABLE install_locations (id TEXT PRIMARY KEY, path TEXT)',
        'CREATE TABLE games (id INTEGER PRIMARY KEY, title TEXT, cover_url TEXT, still_cover_url TEXT, classification TEXT)',
        'CREATE TABLE caves (id TEXT PRIMARY KEY, game_id INTEGER, install_location_id TEXT, install_folder_name TEXT, custom_install_folder TEXT, installed_at TEXT)',
        "INSERT INTO install_locations VALUES ('loc', '${tmp.path.replaceAll("'", "''")}')",
        "INSERT INTO games VALUES (7, 'Celeste', 'https://img.test/c.png', NULL, 'game')",
        "INSERT INTO games VALUES (8, 'Some Tool', NULL, NULL, 'tool')",
        "INSERT INTO caves VALUES ('c1', 7, 'loc', 'celeste', NULL, '2026-01-01')",
        "INSERT INTO caves VALUES ('c2', 8, 'loc', 'tool', NULL, '2026-01-01')",
      ]) {
        await exec.runCustom(sql, const []);
      }
      await exec.close();
    }

    test('reads a butler-style database without changing it', () async {
      Directory(p.join(tmp.path, 'celeste')).createSync();
      Directory(p.join(tmp.path, 'tool')).createSync();
      final dbDir = Directory(p.join(tmp.path, '.config', 'itch', 'db'))
        ..createSync(recursive: true);
      final dbPath = p.join(dbDir.path, 'butler.db');
      await buildButlerDb(dbPath);
      final before = File(dbPath).readAsBytesSync();

      final games = await ItchSource(
        HostAccess(platformKey: 'linux', environment: {'HOME': tmp.path}),
      ).scan();

      expect(games.map((g) => g.title), ['Celeste']);
      expect(games.single.externalId, '7');
      expect(games.single.coverUrl.toString(), 'https://img.test/c.png');
      expect(
        File(dbPath).readAsBytesSync(),
        before,
        reason: 'original untouched',
      );
      expect(
        Directory.systemTemp.listSync().where(
          (e) => p.basename(e.path).startsWith('aion_snapshot'),
        ),
        isEmpty,
        reason: 'temporary copy removed',
      );
    });

    test('a database without butler tables yields no games', () async {
      final dbDir = Directory(p.join(tmp.path, '.config', 'itch', 'db'))
        ..createSync(recursive: true);
      final exec = NativeDatabase(File(p.join(dbDir.path, 'butler.db')));
      await exec.ensureOpen(_User());
      await exec.runCustom('CREATE TABLE other (x INTEGER)', const []);
      await exec.close();

      final games = await ItchSource(
        HostAccess(platformKey: 'linux', environment: {'HOME': tmp.path}),
      ).scan();
      expect(games, isEmpty);
    });
  });

  group('HeroicSource', () {
    const legendary = '''
{
  "Fortnite": {"title": "Fortnite", "install_path": "/games/Fortnite", "executable": "FN.exe"},
  "Untitled": {"install_path": "/games/u"},
  "dlc1": {"title": "A DLC", "is_dlc": true},
  "junk": 5
}''';
    const gog = r'''
{"installed": [
  {"appName": "1207658930", "install_path": "C:\\GOG Games\\The Witcher", "executable": "w.exe"},
  {"appName": "gog-redist", "install_path": "/x"},
  {"appName": "2", "is_dlc": true},
  {"appName": "3", "install_path": "/games/Cyberpunk 2077/"},
  {"appName": "4"}
]}''';
    const sideload = '''
{"games": [
  {"app_name": "my-app", "title": "My App", "is_installed": true, "art_cover": "https://img.test/a.png"},
  {"app_name": "off", "title": "Uninstalled", "is_installed": false},
  {"app_name": "local", "title": "Local Art", "art_cover": "/home/me/a.png"},
  {"title": "No id"}
]}''';

    test('legendary: titles, fallback title, DLC and junk skipped', () {
      final games = HeroicSource.parseLegendary(legendary);
      expect(games.map((g) => g.title), ['Fortnite', 'Untitled']);
      final f = games.first;
      expect(f.externalId, 'legendary:Fortnite');
      expect(
        f.launchTarget,
        'heroic://launch?appName=Fortnite&runner=legendary',
      );
      expect(f.systemId, 'heroic');
    });

    test('gog: folder name stands in for the title', () {
      final games = HeroicSource.parseGog(gog);
      expect(games.map((g) => g.title), ['The Witcher', 'Cyberpunk 2077', '4']);
      expect(games.first.externalId, 'gog:1207658930');
      expect(
        games.first.launchTarget,
        'heroic://launch?appName=1207658930&runner=gog',
      );
    });

    test('sideload: installed apps only, http covers only', () {
      final games = HeroicSource.parseSideload(sideload);
      expect(games.map((g) => g.title), ['My App', 'Local Art']);
      expect(games.first.coverUrl.toString(), 'https://img.test/a.png');
      expect(games.last.coverUrl, isNull);
      expect(games.first.launchTarget, contains('runner=sideload'));
    });

    const nileInstalled = '''
[
  {"id": "amzn1.adg.product.aaa", "version": "1.2", "path": "/games/Amazon/Tomb Raider", "size": 123},
  {"id": "amzn1.adg.product.bbb", "version": "1", "path": "C:\\\\Games\\\\Fallback Game"},
  {"id": "amzn1.adg.product.ccc"},
  {"version": "1", "path": "/no/id"},
  7
]''';
    const nileLibrary = '''
[
  {"id": "x1", "product": {"id": "amzn1.adg.product.aaa", "title": "Tomb Raider"}},
  {"id": "amzn1.adg.product.bbb", "product": {"id": "amzn1.adg.product.bbb"}},
  {"id": "amzn1.adg.product.ddd", "product": {"id": "amzn1.adg.product.ddd", "title": "Not installed"}},
  "junk"
]''';

    test(
      'nile: titles come from the library, with folder and id fallbacks',
      () {
        final games = HeroicSource.parseNile(nileInstalled, nileLibrary);
        expect(games.map((g) => g.title), [
          'Tomb Raider', // product.title
          'Fallback Game', // library entry without a title -> install folder
          'amzn1.adg.product.ccc', // no title, no path -> the id
        ]);
        final first = games.first;
        expect(first.externalId, 'nile:amzn1.adg.product.aaa');
        expect(first.systemId, 'heroic');
        expect(
          first.launchTarget,
          'heroic://launch?appName=amzn1.adg.product.aaa&runner=nile',
        );
      },
    );

    test('nile: library games that are not installed are not listed', () {
      final games = HeroicSource.parseNile(nileInstalled, nileLibrary);
      expect(
        games.map((g) => g.externalId),
        isNot(contains('nile:amzn1.adg.product.ddd')),
      );
    });

    test('nile: works without a library file', () {
      final games = HeroicSource.parseNile(nileInstalled, null);
      expect(games.first.title, 'Tomb Raider'); // from the install folder
      expect(games, hasLength(3));
      expect(HeroicSource.parseNile(nileInstalled, 'not json'), hasLength(3));
    });

    test('nile: missing or malformed installed list gives no games', () {
      expect(HeroicSource.parseNile(null, nileLibrary), isEmpty);
      expect(HeroicSource.parseNile('not json', nileLibrary), isEmpty);
      expect(HeroicSource.parseNile('{"installed": []}', nileLibrary), isEmpty);
      expect(HeroicSource.parseNile('[]', nileLibrary), isEmpty);
    });

    test('scan reads the Nile files from nile_config/nile', () async {
      const base = '/home/me/.config/heroic';
      final games = await HeroicSource(
        host(
          'linux',
          dirs: {base},
          texts: {
            '$base/nile_config/nile/installed.json': nileInstalled,
            '$base/nile_config/nile/library.json': nileLibrary,
          },
        ),
      ).scan();
      expect(games.map((g) => g.externalId).toSet(), {
        'nile:amzn1.adg.product.aaa',
        'nile:amzn1.adg.product.bbb',
        'nile:amzn1.adg.product.ccc',
      });
    });

    test('app names are URL-encoded in the launch target', () {
      final g = HeroicSource.parseLegendary('{"a b&c": {"title": "T"}}').single;
      expect(
        g.launchTarget,
        'heroic://launch?appName=a+b%26c&runner=legendary',
      );
    });

    test('missing and malformed files give no games', () {
      for (final parse in [
        HeroicSource.parseLegendary,
        HeroicSource.parseGog,
        HeroicSource.parseSideload,
      ]) {
        expect(parse(null), isEmpty);
        expect(parse('not json'), isEmpty);
        expect(parse('[1, 2]'), isEmpty);
        expect(parse('{}'), isEmpty);
      }
    });

    test('scan reads all three files from the config folder', () async {
      const base = '/home/me/.config/heroic';
      final games = await HeroicSource(
        host(
          'linux',
          dirs: {base},
          texts: {
            '$base/legendaryConfig/legendary/installed.json': legendary,
            '$base/gog_store/installed.json': gog,
            '$base/sideload_apps/library.json': sideload,
          },
        ),
      ).scan();
      expect(games, hasLength(2 + 3 + 2));
      expect(
        games.map((g) => g.externalId).toSet(),
        containsAll(['legendary:Fortnite', 'gog:3', 'sideload:my-app']),
      );
    });

    test('Flatpak config folder is read and duplicates collapse', () async {
      const native = '/home/me/.config/heroic';
      const flatpak =
          '/home/me/.var/app/com.heroicgameslauncher.hgl/config/heroic';
      const one = '{"games": [{"app_name": "x", "title": "X"}]}';
      final games = await HeroicSource(
        host(
          'linux',
          dirs: {native, flatpak},
          texts: {
            '$native/sideload_apps/library.json': one,
            '$flatpak/sideload_apps/library.json': one,
          },
        ),
      ).scan();
      expect(games, hasLength(1));

      final onlyFlatpak = await HeroicSource(
        host(
          'linux',
          dirs: {flatpak},
          texts: {'$flatpak/sideload_apps/library.json': one},
        ),
      ).scan();
      expect(onlyFlatpak, hasLength(1));
    });

    test('no Heroic folder means no games', () async {
      expect(await HeroicSource(host('linux')).scan(), isEmpty);
    });

    test('config folders per platform', () {
      expect(
        HeroicSource(
          host('windows', env: {'APPDATA': r'C:\Users\me\AppData\Roaming'}),
        ).configFolders,
        [r'C:\Users\me\AppData\Roaming\heroic'],
      );
      expect(HeroicSource(host('macos')).configFolders, [
        '/home/me/Library/Application Support/heroic',
      ]);
    });

    test('launch opens the heroic:// URI through the OS', () async {
      final started = <List<Object?>>[];
      await HeroicSource(host('macos', started: started)).launch(
        const SourceEntry(
          sourceId: 'heroic',
          externalId: 'gog:1',
          title: 'x',
          systemId: 'heroic',
          launchTarget: 'heroic://launch?appName=1&runner=gog',
        ),
      );
      expect(started.single, [
        'open',
        ['heroic://launch?appName=1&runner=gog'],
        null,
      ]);
    });

    test('is unsupported on Android', () {
      expect(HeroicSource(host('android')).isSupported, isFalse);
    });
  });

  test('itch and Heroic are part of the default sources', () {
    final ids = defaultLibrarySources(host('linux')).map((s) => s.id);
    expect(ids, containsAll(['steam', 'epic', 'gog', 'itch', 'heroic']));
  });
}

class _User implements QueryExecutorUser {
  @override
  int get schemaVersion => 1;
  @override
  Future<void> beforeOpen(QueryExecutor e, OpeningDetails d) async {}
}
