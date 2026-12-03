import 'dart:io';

import 'package:aion_launcher/library/host_access.dart';
import 'package:aion_launcher/library/library_source.dart';
import 'package:aion_launcher/library/sources/epic_source.dart';
import 'package:aion_launcher/library/sources/gog_source.dart';
import 'package:aion_launcher/library/sources/steam_source.dart';
import 'package:aion_launcher/library/vdf.dart';
import 'package:flutter_test/flutter_test.dart';

/// In-memory machine: files by path, directories derived from them.
class FakeHost {
  final files = <String, String>{};
  final dirs = <String>{};
  final started = <List<Object?>>[];
  ProcessResult Function(String exe, List<String> args)? onRun;

  HostAccess build(String platform, {Map<String, String> env = const {}}) =>
      HostAccess(
        platformKey: platform,
        environment: env,
        readText: (path) async => files[path],
        listFiles: (dir) async => [
          for (final f in files.keys)
            if (_parent(f, platform) == dir) f,
        ],
        dirExists: (dir) async => dirs.contains(dir),
        run: (exe, args) async =>
            onRun?.call(exe, args) ?? ProcessResult(0, 1, '', ''),
        start: (exe, args, cwd) async => started.add([exe, args, cwd]),
      );

  static String _parent(String path, String platform) {
    final sep = platform == 'windows' ? r'\' : '/';
    final i = path.lastIndexOf(sep);
    return i < 0 ? '' : path.substring(0, i);
  }
}

String acf({required String id, required String name, String flags = '4'}) =>
    '''
"AppState"
{
\t"appid"\t\t"$id"
\t"name"\t\t"$name"
\t"StateFlags"\t\t"$flags"
\t"installdir"\t\t"x"
}
''';

void main() {
  group('parseVdf', () {
    test('parses nested maps and strings', () {
      final m = parseVdf('''
"libraryfolders" // comment
{
  "0" { "path" "/home/me/.steam" "label" "" }
  "1" { "path" "D:\\\\Games" }
}
''');
      final folders = vdfMap(m, 'libraryfolders')!;
      expect(vdfString(vdfMap(folders, '0')!, 'path'), '/home/me/.steam');
      expect(vdfString(vdfMap(folders, '1')!, 'path'), r'D:\Games');
    });

    test('lookups ignore case', () {
      final m = parseVdf('"AppState" { "AppID" "7" }');
      expect(vdfString(vdfMap(m, 'appstate')!, 'appid'), '7');
    });

    test('handles escaped quotes and a brace inside a string', () {
      final m = parseVdf(r'"a" { "name" "He said \"hi\"" "b" "{" }');
      final a = vdfMap(m, 'a')!;
      expect(vdfString(a, 'name'), 'He said "hi"');
      expect(vdfString(a, 'b'), '{');
    });

    test('rejects malformed input', () {
      expect(() => parseVdf('"a" {'), throwsFormatException);
      expect(() => parseVdf('"a" } '), throwsFormatException);
      expect(() => parseVdf('"a" "unterminated'), throwsFormatException);
    });
  });

  group('SteamSource', () {
    test('finds games across library folders (Linux)', () async {
      final h = FakeHost();
      const root = '/home/me/.steam/steam';
      h.dirs.add('$root/steamapps');
      h.files['$root/steamapps/libraryfolders.vdf'] =
          '''
"libraryfolders" {
  "0" { "path" "$root" }
  "1" { "path" "/mnt/games" }
}''';
      h.files['$root/steamapps/appmanifest_10.acf'] = acf(
        id: '10',
        name: 'Counter-Strike',
      );
      h.files['/mnt/games/steamapps/appmanifest_20.acf'] = acf(
        id: '20',
        name: 'Team Fortress Classic',
      );
      final steam = SteamSource(h.build('linux', env: {'HOME': '/home/me'}));

      final games = await steam.scan();

      expect(games.map((g) => g.externalId), unorderedEquals(['10', '20']));
      final cs = games.firstWhere((g) => g.externalId == '10');
      expect(cs.title, 'Counter-Strike');
      expect(cs.systemId, 'steam');
      expect(cs.launchTarget, 'steam://rungameid/10');
      expect(cs.coverUrl.toString(), contains('/apps/10/'));
    });

    test('skips downloading, tool and unreadable manifests', () async {
      final h = FakeHost();
      const root = '/home/me/.local/share/Steam';
      h.dirs.add('$root/steamapps');
      h.files['$root/steamapps/appmanifest_1.acf'] = acf(
        id: '1',
        name: 'Half-installed',
        flags: '1026', // updating, not fully installed
      );
      h.files['$root/steamapps/appmanifest_2.acf'] = acf(
        id: '2',
        name: 'Proton 9.0',
      );
      h.files['$root/steamapps/appmanifest_228980.acf'] = acf(
        id: '228980',
        name: 'Steamworks Common Redistributables',
      );
      h.files['$root/steamapps/appmanifest_3.acf'] = 'not vdf {{';
      h.files['$root/steamapps/appmanifest_4.acf'] = acf(
        id: '4',
        name: 'Real Game',
      );
      h.files['$root/steamapps/notes.txt'] = 'ignored';

      final games = await SteamSource(
        h.build('linux', env: {'HOME': '/home/me'}),
      ).scan();

      expect(games.map((g) => g.title), ['Real Game']);
    });

    test('reads the Windows registry for the install path', () async {
      final h = FakeHost();
      h.onRun = (exe, args) => ProcessResult(
        0,
        0,
        '\r\nHKEY_CURRENT_USER\\Software\\Valve\\Steam\r\n'
            '    SteamPath    REG_SZ    d:/steam\r\n',
        '',
      );
      h.dirs.add(r'd:\steam\steamapps');
      h.files[r'd:\steam\steamapps\appmanifest_5.acf'] = acf(
        id: '5',
        name: 'Win Game',
      );

      final games = await SteamSource(h.build('windows')).scan();

      expect(games.single.title, 'Win Game');
    });

    test('returns nothing when Steam is not installed', () async {
      final steam = SteamSource(
        FakeHost().build('linux', env: {'HOME': '/home/me'}),
      );
      expect(await steam.scan(), isEmpty);
    });

    test('is unsupported on Android', () {
      expect(SteamSource(FakeHost().build('android')).isSupported, isFalse);
    });

    test('launch opens the steam:// URI through the OS', () async {
      final h = FakeHost();
      final steam = SteamSource(h.build('linux'));
      await steam.launch(
        const SourceEntry(
          sourceId: 'steam',
          externalId: '10',
          title: 'x',
          systemId: 'steam',
          launchTarget: 'steam://rungameid/10',
        ),
      );
      expect(h.started.single, [
        'xdg-open',
        ['steam://rungameid/10'],
        null,
      ]);
    });
  });

  group('EpicSource', () {
    const good = '''
{"AppName":"Fortnite","DisplayName":"Fortnite","AppCategories":["public","games","applications"],
 "InstallLocation":"C:\\\\Epic\\\\Fortnite"}''';

    test('reads manifests and builds the launch URI', () async {
      final e = EpicSource.parseManifest(good)!;
      expect(e.externalId, 'Fortnite');
      expect(e.title, 'Fortnite');
      expect(
        e.launchTarget,
        'com.epicgames.launcher://apps/Fortnite?action=launch&silent=true',
      );
    });

    test('skips DLC, incomplete installs and bad JSON', () {
      expect(
        EpicSource.parseManifest(
          '{"AppName":"a","DisplayName":"A","AppCategories":["addons"]}',
        ),
        isNull,
      );
      expect(
        EpicSource.parseManifest(
          '{"AppName":"a","DisplayName":"A","bIsIncompleteInstall":true}',
        ),
        isNull,
      );
      expect(EpicSource.parseManifest('{"DisplayName":"A"}'), isNull);
      expect(EpicSource.parseManifest('nope'), isNull);
      expect(EpicSource.parseManifest('[1]'), isNull);
    });

    test('keeps entries with no category list', () {
      expect(
        EpicSource.parseManifest('{"AppName":"a","DisplayName":"A"}'),
        isNotNull,
      );
    });

    test('encodes unusual app names', () {
      final e = EpicSource.parseManifest(
        '{"AppName":"a b/c","DisplayName":"A"}',
      )!;
      expect(e.launchTarget, contains('a%20b%2Fc'));
    });

    test('scans the manifest folder on Windows', () async {
      final h = FakeHost();
      const dir = r'C:\ProgramData\Epic\EpicGamesLauncher\Data\Manifests';
      h.files['$dir\\A.item'] = good;
      h.files['$dir\\B.item'] = '{"AppName":"b","DisplayName":"B"}';
      h.files['$dir\\readme.txt'] = good;

      final games = await EpicSource(
        h.build('windows', env: {'ProgramData': r'C:\ProgramData'}),
      ).scan();

      expect(
        games.map((g) => g.externalId),
        unorderedEquals(['Fortnite', 'b']),
      );
    });

    test('is unsupported on Linux', () async {
      final epic = EpicSource(FakeHost().build('linux'));
      expect(epic.isSupported, isFalse);
      expect(await epic.scan(), isEmpty);
    });
  });

  group('GogSource', () {
    const dump = r'''
HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\GOG.com\Games

HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\GOG.com\Games\1207658930
    gameID    REG_SZ    1207658930
    gameName    REG_SZ    The Witcher: Enhanced Edition
    exe    REG_SZ    C:\GOG Games\Witcher\witcher.exe
    path    REG_SZ    C:\GOG Games\Witcher

HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\GOG.com\Games\1207658931
    gameID    REG_SZ    1207658931
    gameName    REG_SZ    No Exe Game

HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\GOG.com\Games\1207658932
    gameID    REG_SZ    1207658932
    gameName    REG_SZ    Second Game
    exe    REG_SZ    D:\Games\Second\second.exe
''';

    test('parses the registry dump', () {
      final games = GogSource.parseRegistryDump(dump);
      expect(games.map((g) => g.externalId), ['1207658930', '1207658932']);
      expect(games.first.title, 'The Witcher: Enhanced Edition');
      expect(games.first.launchTarget, r'C:\GOG Games\Witcher\witcher.exe');
    });

    test('scan runs reg query and handles failure', () async {
      final h = FakeHost();
      h.onRun = (exe, args) {
        expect(exe, 'reg');
        expect(args, ['query', GogSource.registryKey, '/s']);
        return ProcessResult(0, 0, dump, '');
      };
      expect(await GogSource(h.build('windows')).scan(), hasLength(2));

      h.onRun = (_, _) => ProcessResult(0, 1, '', 'not found');
      expect(await GogSource(h.build('windows')).scan(), isEmpty);
    });

    test('launching an executable starts it in its own folder', () async {
      final h = FakeHost();
      await GogSource(h.build('windows')).launch(
        const SourceEntry(
          sourceId: 'gog',
          externalId: '1',
          title: 'x',
          systemId: 'gog',
          launchTarget: r'C:\GOG Games\Witcher\witcher.exe',
        ),
      );
      expect(h.started.single, [
        r'C:\GOG Games\Witcher\witcher.exe',
        <String>[],
        r'C:\GOG Games\Witcher',
      ]);
    });

    test('is unsupported off Windows', () {
      expect(GogSource(FakeHost().build('linux')).isSupported, isFalse);
    });
  });
}
