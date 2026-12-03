import 'dart:io';

import 'package:aion_launcher/models/config_models.dart';
import 'package:aion_launcher/platform/desktop_emulator_launcher.dart';
import 'package:aion_launcher/platform/emulator_launcher.dart';
import 'package:aion_launcher/platform/launch_spec.dart';
import 'package:flutter_test/flutter_test.dart';

EmulatorProfile profile(
  Map<String, dynamic> platforms, {
  bool readsZip = false,
}) => EmulatorProfile.fromJson({
  'id': 'dolphin',
  'displayName': 'Dolphin',
  'systemIds': ['gc'],
  'readsZip': readsZip,
  'platforms': platforms,
});

class Started {
  final String exe;
  final List<String> args;
  final String? cwd;
  Started(this.exe, this.args, this.cwd);
}

void main() {
  late Set<String> files;
  late List<Started> started;
  late List<List<String>> ran;
  late int flatpakExit;

  DesktopEmulatorLauncher launcher(
    String platform, {
    Map<String, String> env = const {},
    Future<String?> Function(String)? userExecutable,
    Future<List<String>> Function()? roots,
  }) => DesktopEmulatorLauncher(
    platformKey: platform,
    environment: env,
    fileExists: files.contains,
    run: (exe, args) async {
      ran.add([exe, ...args]);
      if (exe == 'flatpak') return ProcessResult(0, flatpakExit, '', '');
      return ProcessResult(0, 0, '', '');
    },
    start: (exe, args, {workingDirectory}) async =>
        started.add(Started(exe, args, workingDirectory)),
    userExecutable: userExecutable,
    userSearchRoots: roots,
    listSubdirs: (dir) => [
      for (final f in files)
        if (f.startsWith('$dir/') && f.substring(dir.length + 1).contains('/'))
          '$dir/${f.substring(dir.length + 1).split('/').first}',
    ].toSet().toList(),
  );

  setUp(() {
    files = {};
    started = [];
    ran = [];
    flatpakExit = 1;
  });

  group('emulator folder scan', () {
    final e = profile({
      'linux': {'executable': 'dolphin-emu'},
    });

    test('finds an emulator nested in a user-added folder', () async {
      files.add('/mnt/batocera/emulators/dolphin/bin/dolphin-emu');
      final r = await launcher(
        'linux',
        roots: () async => ['/mnt/batocera/emulators'],
      ).resolveCommand(e);
      expect(r!.executable, '/mnt/batocera/emulators/dolphin/bin/dolphin-emu');
      expect(r.workingDirectory, '/mnt/batocera/emulators/dolphin/bin');
    });

    test('finds it in a default location', () async {
      files.add('/home/u/Emulators/Dolphin/dolphin-emu');
      final r = await launcher(
        'linux',
        env: {'HOME': '/home/u'},
      ).resolveCommand(e);
      expect(r!.executable, '/home/u/Emulators/Dolphin/dolphin-emu');
    });

    test('does not go deeper than three levels', () async {
      files.add('/r/a/b/c/d/dolphin-emu');
      expect(
        await launcher('linux', roots: () async => ['/r']).resolveCommand(e),
        isNull,
      );
    });

    test('PATH wins over the scan', () async {
      files
        ..add('/usr/bin/dolphin-emu')
        ..add('/r/dolphin-emu');
      final r = await launcher(
        'linux',
        env: {'PATH': '/usr/bin'},
        roots: () async => ['/r'],
      ).resolveCommand(e);
      expect(r!.executable, '/usr/bin/dolphin-emu');
    });
  });

  test('buildArgs expands {home} in the template but not in the file path', () {
    final spec = DesktopLaunchSpec.fromJson({
      'executable': 'retroarch',
      'args': ['-L', '{home}/cores/x.so', '{file.path}'],
    });
    expect(
      launcher('linux', env: {'HOME': '/home/u'}).buildArgs(spec, '~/rom.gba'),
      ['-L', '/home/u/cores/x.so', '~/rom.gba'],
    );
  });

  group('resolveCommand', () {
    test('returns null without a spec for the platform', () async {
      final e = profile({
        'windows': {'executable': 'Dolphin.exe'},
      });
      expect(await launcher('linux').resolveCommand(e), isNull);
    });

    test('returns null when the emulator is not installed', () async {
      final e = profile({
        'linux': {'executable': 'dolphin-emu'},
      });
      expect(
        await launcher('linux', env: {'PATH': '/usr/bin'}).resolveCommand(e),
        isNull,
      );
    });

    test('finds the executable on PATH', () async {
      files.add('/usr/bin/dolphin-emu');
      final e = profile({
        'linux': {'executable': 'dolphin-emu'},
      });
      final c = await launcher(
        'linux',
        env: {'PATH': '/opt/bin:/usr/bin'},
      ).resolveCommand(e);
      expect(c?.executable, '/usr/bin/dolphin-emu');
      expect(c?.workingDirectory, '/usr/bin');
    });

    test('searchPaths win over PATH and expand ~', () async {
      files.addAll(['/home/me/emus/dolphin-emu', '/usr/bin/dolphin-emu']);
      final e = profile({
        'linux': {
          'executable': 'dolphin-emu',
          'searchPaths': ['~/emus'],
        },
      });
      final c = await launcher(
        'linux',
        env: {'HOME': '/home/me', 'PATH': '/usr/bin'},
      ).resolveCommand(e);
      expect(c?.executable, '/home/me/emus/dolphin-emu');
    });

    test('Windows expands %VAR% and adds .exe', () async {
      files.add(r'C:\Users\me\AppData\Local\Dolphin\Dolphin.exe');
      final e = profile({
        'windows': {
          'executable': 'Dolphin',
          'searchPaths': [r'%LOCALAPPDATA%\Dolphin'],
        },
      });
      final c = await launcher(
        'windows',
        env: {'LOCALAPPDATA': r'C:\Users\me\AppData\Local'},
      ).resolveCommand(e);
      expect(c?.executable, r'C:\Users\me\AppData\Local\Dolphin\Dolphin.exe');
    });

    test('Windows splits PATH on semicolons', () async {
      files.add(r'D:\emus\Dolphin.exe');
      final e = profile({
        'windows': {'executable': 'Dolphin.exe'},
      });
      final c = await launcher(
        'windows',
        env: {'PATH': r'C:\Windows;D:\emus'},
      ).resolveCommand(e);
      expect(c?.executable, r'D:\emus\Dolphin.exe');
    });

    test('Flatpak is preferred on Linux when installed', () async {
      flatpakExit = 0;
      files.add('/usr/bin/dolphin-emu');
      final e = profile({
        'linux': {
          'executable': 'dolphin-emu',
          'flatpak': 'org.DolphinEmu.dolphin-emu',
        },
      });
      final c = await launcher(
        'linux',
        env: {'PATH': '/usr/bin'},
      ).resolveCommand(e);
      expect(c?.executable, 'flatpak');
      expect(c?.prefixArgs, ['run', 'org.DolphinEmu.dolphin-emu']);
      expect(ran.single, ['flatpak', 'info', 'org.DolphinEmu.dolphin-emu']);
    });

    test('falls through when Flatpak is missing', () async {
      files.add('/usr/bin/dolphin-emu');
      final e = profile({
        'linux': {
          'executable': 'dolphin-emu',
          'flatpak': 'org.DolphinEmu.dolphin-emu',
        },
      });
      final c = await launcher(
        'linux',
        env: {'PATH': '/usr/bin'},
      ).resolveCommand(e);
      expect(c?.executable, '/usr/bin/dolphin-emu');
    });

    test('macOS uses open -a with the app bundle', () async {
      files.add('/Applications/Dolphin.app');
      final e = profile({
        'macos': {'executable': 'Dolphin', 'macApp': 'Dolphin'},
      });
      final c = await launcher('macos').resolveCommand(e);
      expect(c?.executable, 'open');
      expect(c?.prefixArgs, ['-a', '/Applications/Dolphin.app', '--args']);
    });

    test('macOS also checks ~/Applications', () async {
      files.add('/Users/me/Applications/Dolphin.app');
      final e = profile({
        'macos': {'executable': 'Dolphin', 'macApp': 'Dolphin'},
      });
      final c = await launcher(
        'macos',
        env: {'HOME': '/Users/me'},
      ).resolveCommand(e);
      expect(c?.prefixArgs[1], '/Users/me/Applications/Dolphin.app');
    });

    test('the user-chosen executable wins over everything', () async {
      files.addAll(['/custom/dolphin', '/usr/bin/dolphin-emu']);
      final e = profile({
        'linux': {'executable': 'dolphin-emu'},
      });
      final c = await launcher(
        'linux',
        env: {'PATH': '/usr/bin'},
        userExecutable: (id) async =>
            id == 'dolphin' ? '/custom/dolphin' : null,
      ).resolveCommand(e);
      expect(c?.executable, '/custom/dolphin');
    });

    test('a chosen macOS .app runs the binary inside it', () async {
      files.addAll([
        '/Apps/Dolphin.app',
        '/Apps/Dolphin.app/Contents/MacOS/Dolphin',
      ]);
      final e = profile({
        'macos': {'executable': 'Dolphin'},
      });
      final c = await launcher(
        'macos',
        userExecutable: (_) async => '/Apps/Dolphin.app',
      ).resolveCommand(e);
      expect(c?.executable, '/Apps/Dolphin.app/Contents/MacOS/Dolphin');
      expect(c?.prefixArgs, isEmpty);
    });

    test('a chosen .app without the expected binary uses open -a', () async {
      files.add('/Apps/Odd.app');
      final e = profile({
        'macos': {'executable': 'Dolphin'},
      });
      final c = await launcher(
        'macos',
        userExecutable: (_) async => '/Apps/Odd.app',
      ).resolveCommand(e);
      expect(c?.executable, 'open');
      expect(c?.prefixArgs, ['-a', '/Apps/Odd.app', '--args']);
    });

    test('a stale user-chosen path is ignored', () async {
      files.add('/usr/bin/dolphin-emu');
      final e = profile({
        'linux': {'executable': 'dolphin-emu'},
      });
      final c = await launcher(
        'linux',
        env: {'PATH': '/usr/bin'},
        userExecutable: (_) async => '/gone/dolphin',
      ).resolveCommand(e);
      expect(c?.executable, '/usr/bin/dolphin-emu');
    });
  });

  test('checkInstalled reports per profile', () async {
    files.add('/usr/bin/dolphin-emu');
    final installed = profile({
      'linux': {'executable': 'dolphin-emu'},
    });
    final missing = EmulatorProfile.fromJson({
      'id': 'other',
      'displayName': 'Other',
      'systemIds': ['x'],
      'platforms': {
        'linux': {'executable': 'nope'},
      },
    });
    final androidOnly = EmulatorProfile.fromJson({
      'id': 'droid',
      'displayName': 'Droid',
      'systemIds': ['x'],
      'packageName': 'a.b',
      'intentAction': 'android.intent.action.MAIN',
    });
    final r = await launcher(
      'linux',
      env: {'PATH': '/usr/bin'},
    ).checkInstalled([installed, missing, androidOnly]);
    expect(r, {'dolphin': true, 'other': false, 'droid': false});
  });

  group('launch', () {
    final e = profile({
      'linux': {
        'executable': 'dolphin-emu',
        'args': ['--batch', '--exec={file.path}', '--dir={file.dir}'],
      },
    });

    test('substitutes file tokens and keeps spaces in one argument', () async {
      files.add('/usr/bin/dolphin-emu');
      await launcher('linux', env: {'PATH': '/usr/bin'}).launch(
        LaunchRequest(
          filePath: '/roms/GC/Super Smash Bros.iso',
          emulator: e,
          systemExtensions: const ['.iso'],
        ),
      );
      final s = started.single;
      expect(s.exe, '/usr/bin/dolphin-emu');
      expect(s.args, [
        '--batch',
        '--exec=/roms/GC/Super Smash Bros.iso',
        '--dir=/roms/GC',
      ]);
      expect(s.cwd, '/usr/bin');
    });

    test('{home} expands to the user home folder', () async {
      files.add('/usr/bin/retroarch');
      final r = profile({
        'linux': {
          'executable': 'retroarch',
          'args': [
            '-L',
            '{home}/.config/retroarch/cores/x_libretro.so',
            '{file.path}',
          ],
        },
      });
      await launcher(
        'linux',
        env: {'PATH': '/usr/bin', 'HOME': '/home/me'},
      ).launch(
        LaunchRequest(
          filePath: '/roms/a.gba',
          emulator: r,
          systemExtensions: const ['.gba'],
        ),
      );
      expect(started.single.args, [
        '-L',
        '/home/me/.config/retroarch/cores/x_libretro.so',
        '/roms/a.gba',
      ]);
    });

    test('prefix args come before the game args', () async {
      flatpakExit = 0;
      final f = profile({
        'linux': {
          'executable': 'dolphin-emu',
          'flatpak': 'org.DolphinEmu.dolphin-emu',
          'args': ['-e', '{file.path}'],
        },
      });
      await launcher('linux').launch(
        LaunchRequest(
          filePath: '/roms/a.iso',
          emulator: f,
          systemExtensions: const ['.iso'],
        ),
      );
      expect(started.single.exe, 'flatpak');
      expect(started.single.args, [
        'run',
        'org.DolphinEmu.dolphin-emu',
        '-e',
        '/roms/a.iso',
      ]);
      expect(started.single.cwd, isNull);
    });

    test('throws a clear error when the emulator is missing', () async {
      expect(
        () =>
            launcher('linux')
                .launch(LaunchRequest(filePath: '/roms/a.iso', emulator: e)),
        throwsA(
          isA<StateError>().having(
            (x) => x.message,
            'message',
            contains('was not found'),
          ),
        ),
      );
      expect(started, isEmpty);
    });

    test('throws when the profile has no spec for this platform', () async {
      final win = profile({
        'windows': {'executable': 'Dolphin.exe'},
      });
      expect(
        () =>
            launcher('linux')
                .launch(LaunchRequest(filePath: '/roms/a.iso', emulator: win)),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('openInstallPage', () {
    final e = profile({
      'windows': {'executable': 'd.exe', 'downloadUrl': 'https://x.test/d'},
      'linux': {'executable': 'd', 'downloadUrl': 'https://x.test/d'},
      'macos': {'executable': 'd', 'downloadUrl': 'https://x.test/d'},
    });

    test('uses the right opener per platform', () async {
      await launcher('windows').openInstallPage(e);
      await launcher('linux').openInstallPage(e);
      await launcher('macos').openInstallPage(e);
      expect(ran, [
        ['cmd', '/c', 'start', '', 'https://x.test/d'],
        ['xdg-open', 'https://x.test/d'],
        ['open', 'https://x.test/d'],
      ]);
    });

    test('does nothing without a downloadUrl', () async {
      final none = profile({
        'linux': {'executable': 'd'},
      });
      await launcher('linux').openInstallPage(none);
      expect(ran, isEmpty);
    });
  });

  test('default existence checks see .app directories and files', () async {
    final tmp = Directory.systemTemp.createTempSync('aion_app_bundle');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final bin = File('${tmp.path}/Dolphin.app/Contents/MacOS/Dolphin')
      ..createSync(recursive: true);
    final plain = File('${tmp.path}/dolphin-emu')..createSync();
    final e = profile({
      'macos': {'executable': 'Dolphin'},
      'linux': {'executable': 'dolphin-emu'},
    });

    final app = await DesktopEmulatorLauncher(
      platformKey: 'macos',
      environment: const {},
      userExecutable: (_) async => '${tmp.path}/Dolphin.app',
    ).resolveCommand(e);
    expect(app?.executable, bin.path);

    final file = await DesktopEmulatorLauncher(
      platformKey: 'linux',
      environment: const {},
      userExecutable: (_) async => plain.path,
    ).resolveCommand(e);
    expect(file?.executable, plain.path);

    final missing = await DesktopEmulatorLauncher(
      platformKey: 'linux',
      environment: const {},
      userExecutable: (_) async => '${tmp.path}/nope',
    ).resolveCommand(e);
    expect(missing, isNull);
  });
}
