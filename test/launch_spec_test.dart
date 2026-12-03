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

  test('every bundled emulator profile parses and supports Android', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final profiles = await ConfigLoaderService.loadEmulators();

    expect(profiles, isNotEmpty);
    for (final p in profiles) {
      expect(p.android, isNotNull, reason: '${p.id} lost its Android spec');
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
