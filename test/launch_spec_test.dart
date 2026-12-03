import 'package:aion_launcher/models/config_models.dart';
import 'package:aion_launcher/platform/emulator_launcher.dart';
import 'package:aion_launcher/platform/launch_spec.dart';
import 'package:aion_launcher/services/config_loader_service.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseLaunchSpecs', () {
    test('legacy flat entry parses as Android only', () {
      final specs = parseLaunchSpecs({
        'id': 'ppsspp',
        'packageName': 'org.ppsspp.ppsspp',
        'intentAction': 'android.intent.action.VIEW',
        'useDataUri': true,
        'activity': 'org.ppsspp.ppsspp.PpssppActivity',
        'extras': {'k': 'v'},
        'downloadUrl': 'https://example.com',
      });

      expect(specs.keys, ['android']);
      final android = specs['android'] as AndroidLaunchSpec;
      expect(android.packageName, 'org.ppsspp.ppsspp');
      expect(android.intentAction, 'android.intent.action.VIEW');
      expect(android.useDataUri, isTrue);
      expect(android.activity, 'org.ppsspp.ppsspp.PpssppActivity');
      expect(android.extras, {'k': 'v'});
      expect(android.downloadUrl, 'https://example.com');
    });

    test('legacy entry applies the Android defaults', () {
      final android =
          parseLaunchSpecs({
                'packageName': 'a.b',
                'intentAction': 'android.intent.action.MAIN',
              })['android']
              as AndroidLaunchSpec;

      expect(android.useDataUri, isFalse);
      expect(android.activity, isNull);
      expect(android.extras, isEmpty);
      expect(android.downloadUrl, isNull);
    });

    test('platforms block yields one spec per platform', () {
      final specs = parseLaunchSpecs({
        'platforms': {
          'android': {
            'packageName': 'org.dolphinemu.dolphinemu',
            'intentAction': 'android.intent.action.MAIN',
          },
          'windows': {
            'executable': 'Dolphin.exe',
            'searchPaths': [r'C:\Program Files\Dolphin'],
            'args': ['--batch', '--exec={file.path}'],
            'downloadUrl': 'https://dolphin-emu.org/download/',
          },
          'linux': {
            'executable': 'dolphin-emu',
            'flatpak': 'org.DolphinEmu.dolphin-emu',
          },
          'macos': {'executable': 'Dolphin', 'macApp': 'Dolphin'},
        },
      });

      expect(specs.keys, unorderedEquals(launchPlatformKeys));
      expect(specs['android'], isA<AndroidLaunchSpec>());

      final win = specs['windows'] as DesktopLaunchSpec;
      expect(win.executable, 'Dolphin.exe');
      expect(win.searchPaths, [r'C:\Program Files\Dolphin']);
      expect(win.args, ['--batch', '--exec={file.path}']);
      expect(win.downloadUrl, 'https://dolphin-emu.org/download/');

      final linux = specs['linux'] as DesktopLaunchSpec;
      expect(linux.flatpak, 'org.DolphinEmu.dolphin-emu');
      expect(linux.args, isEmpty);
      expect(linux.searchPaths, isEmpty);

      final mac = specs['macos'] as DesktopLaunchSpec;
      expect(mac.macApp, 'Dolphin');
    });

    test('platforms block ignores unknown keys', () {
      final specs = parseLaunchSpecs({
        'platforms': {
          'ios': {'executable': 'x'},
          'linux': {'executable': 'x'},
        },
      });

      expect(specs.keys, ['linux']);
    });

    test('platforms block ignores stray flat Android fields', () {
      final specs = parseLaunchSpecs({
        'packageName': 'stray.package',
        'intentAction': 'android.intent.action.MAIN',
        'platforms': {
          'linux': {'executable': 'x'},
        },
      });

      expect(specs.keys, ['linux']);
    });

    test('empty platforms block means unsupported everywhere', () {
      expect(parseLaunchSpecs({'platforms': <String, dynamic>{}}), isEmpty);
    });

    test('a missing required field throws', () {
      expect(
        () => parseLaunchSpecs({
          'platforms': {
            'windows': {'args': <String>[]},
          },
        }),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('EmulatorProfile.fromJson', () {
    test('exposes specs through the helpers', () {
      final profile = EmulatorProfile.fromJson({
        'id': 'dolphin_gc',
        'displayName': 'Dolphin',
        'systemIds': ['gc'],
        'platforms': {
          'android': {
            'packageName': 'org.dolphinemu.dolphinemu',
            'intentAction': 'android.intent.action.MAIN',
          },
          'linux': {'executable': 'dolphin-emu'},
        },
      });

      expect(profile.isAvailableOn('android'), isTrue);
      expect(profile.isAvailableOn('linux'), isTrue);
      expect(profile.isAvailableOn('windows'), isFalse);
      expect(profile.android?.packageName, 'org.dolphinemu.dolphinemu');
      expect(profile.specFor('linux'), isA<DesktopLaunchSpec>());
      expect(profile.specFor('windows'), isNull);
    });

    test('desktop-only profile has no Android spec', () {
      final profile = EmulatorProfile.fromJson({
        'id': 'x',
        'displayName': 'X',
        'systemIds': ['pc'],
        'platforms': {
          'windows': {'executable': 'x.exe'},
        },
      });

      expect(profile.android, isNull);
    });
  });

  group('bundled emulator profiles', () {
    // Profiles that exist only on desktop; every other profile must keep
    // working on Android.
    const desktopOnly = {'pcsx2'};
    late List<EmulatorProfile> profiles;

    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      profiles = await ConfigLoaderService.loadEmulators();
    });

    test('all parse and keep their Android spec', () {
      expect(profiles, isNotEmpty);
      for (final p in profiles) {
        if (desktopOnly.contains(p.id)) {
          expect(p.android, isNull, reason: '${p.id} is desktop-only');
        } else {
          expect(p.android, isNotNull, reason: '${p.id} lost its Android spec');
        }
      }
    });

    test('desktop specs pass the game and have a way to find the app', () {
      for (final p in profiles) {
        for (final key in const ['windows', 'linux', 'macos']) {
          final spec = p.specFor(key);
          if (spec == null) continue;
          spec as DesktopLaunchSpec;
          expect(spec.executable, isNotEmpty, reason: '${p.id}/$key');
          expect(
            spec.args.where((a) => a.contains('{file.path}')),
            hasLength(1),
            reason: '${p.id}/$key must pass the game exactly once',
          );
        }
      }
    });

    test('Dolphin, PCSX2 and every RetroArch core run on all desktops', () {
      final ids = {for (final p in profiles) p.id: p};
      final wanted = [
        'dolphin_gc',
        'dolphin_wii',
        'pcsx2',
        ...ids.keys.where((id) => id.startsWith('retroarch_')),
      ];
      for (final id in wanted) {
        for (final key in const ['windows', 'linux', 'macos']) {
          expect(
            ids[id]!.isAvailableOn(key),
            isTrue,
            reason: '$id is missing a $key spec',
          );
        }
      }
    });

    test('RetroArch cores load a desktop library with the right extension', () {
      const ext = {'windows': 'dll', 'linux': 'so', 'macos': 'dylib'};
      for (final p in profiles.where((p) => p.id.startsWith('retroarch_'))) {
        for (final e in ext.entries) {
          final args = (p.specFor(e.key) as DesktopLaunchSpec).args;
          final core = args[args.indexOf('-L') + 1];
          expect(
            core,
            matches(RegExp('_libretro\\.${e.value}\$')),
            reason: '${p.id}/${e.key}: $core',
          );
          expect(core, isNot(contains('android')));
          expect(core, isNot(contains('gles')));
        }
      }
    });

    test('PS2 falls back to PCSX2 on desktop', () {
      final onLinux = emulatorsForPlatform(profiles, 'linux');
      final systems = [
        const SystemConfig(
          id: 'ps2',
          name: 'PlayStation 2',
          shortName: 'PS2',
          folderNames: ['ps2'],
          accentColor: Color(0xFF000000),
          supportedExtensions: ['.iso'],
          defaultEmulatorId: 'nethersx2',
        ),
      ];
      final emu = resolveEmulatorFor(
        systemId: 'ps2',
        overrideId: null,
        systems: systems,
        emulators: onLinux,
      );
      expect(emu?.id, 'pcsx2');
    });
  });

  test('bundled desktop specs are complete and consistent', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final profiles = await ConfigLoaderService.loadEmulators();
    const desktop = ['windows', 'linux', 'macos'];
    // No desktop counterpart with a file-path CLI.
    const androidOnly = {'nethersx2', 'vita3k', 'yabasanshiro'};

    for (final p in profiles) {
      if (androidOnly.contains(p.id)) {
        for (final k in desktop) {
          expect(p.isAvailableOn(k), isFalse, reason: '${p.id} on $k');
        }
        continue;
      }
      for (final k in desktop) {
        final spec = p.specFor(k);
        expect(spec, isA<DesktopLaunchSpec>(), reason: '${p.id} on $k');
        spec as DesktopLaunchSpec;
        expect(
          spec.args.any((a) => a.contains('{file.path}')),
          isTrue,
          reason: '${p.id} on $k never passes the game',
        );
        expect(spec.downloadUrl, isNotNull, reason: '${p.id} on $k');
      }
      if (p.id.startsWith('retroarch_')) {
        for (final k in desktop) {
          final args = (p.specFor(k) as DesktopLaunchSpec).args;
          final core = args.indexOf('-L');
          expect(core, isNonNegative, reason: '${p.id} on $k');
          expect(
            args[core + 1],
            contains('_libretro.'),
            reason: '${p.id} on $k',
          );
        }
      }
    }
  });

  test('emulatorsForPlatform keeps only profiles with a spec there', () {
    EmulatorProfile profile(String id, Map<String, dynamic> platforms) =>
        EmulatorProfile.fromJson({
          'id': id,
          'displayName': id,
          'systemIds': ['x'],
          'platforms': platforms,
        });
    final android = {
      'packageName': 'a.b',
      'intentAction': 'android.intent.action.MAIN',
    };
    final both = profile('both', {
      'android': android,
      'linux': {'executable': 'x'},
    });
    final androidOnly = profile('android_only', {'android': android});
    final desktopOnly = profile('desktop_only', {
      'linux': {'executable': 'y'},
    });
    final all = [both, androidOnly, desktopOnly];

    expect(emulatorsForPlatform(all, 'android'), [both, androidOnly]);
    expect(emulatorsForPlatform(all, 'linux'), [both, desktopOnly]);
    expect(emulatorsForPlatform(all, 'windows'), isEmpty);
  });

  group('resolveEmulatorFor', () {
    EmulatorProfile emu(String id, List<String> systems) =>
        EmulatorProfile.fromJson({
          'id': id,
          'displayName': id,
          'systemIds': systems,
          'platforms': {
            'linux': {'executable': id},
          },
        });
    final systems = [
      const SystemConfig(
        id: 'gc',
        name: 'GameCube',
        shortName: 'GC',
        folderNames: ['gc'],
        accentColor: Color(0xFF000000),
        supportedExtensions: ['iso'],
        defaultEmulatorId: 'dolphin',
      ),
    ];
    final dolphin = emu('dolphin', ['gc']);
    final other = emu('other_gc', ['gc']);
    final wii = emu('wii_only', ['wii']);

    EmulatorProfile? resolve(
      List<EmulatorProfile> emulators, {
      String? override,
      String systemId = 'gc',
    }) => resolveEmulatorFor(
      systemId: systemId,
      overrideId: override,
      systems: systems,
      emulators: emulators,
    );

    test('prefers the per-game override', () {
      expect(resolve([dolphin, other], override: 'other_gc'), other);
    });

    test('uses the system default without an override', () {
      expect(resolve([other, dolphin]), dolphin);
    });

    test('falls back when the default is unavailable', () {
      expect(resolve([wii, other]), other);
    });

    test('falls back when the override is unavailable', () {
      expect(resolve([dolphin, other], override: 'gone'), dolphin);
    });

    test('is null when nothing supports the system', () {
      expect(resolve([wii]), isNull);
      expect(resolve(const []), isNull);
    });
  });
}
