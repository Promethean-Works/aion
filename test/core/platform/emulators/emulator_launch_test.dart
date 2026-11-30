import 'package:aion/core/platform/emulators/emulator_adapter.dart';
import 'package:aion/core/platform/emulators/fake_emulator_platform.dart';
import 'package:aion/core/platform/emulators/game_ref.dart';
import 'package:aion/core/platform/emulators/intent_spec.dart';
import 'package:aion/core/platform/emulators/launch_result.dart';
import 'package:aion/features/library/data/catalogue_loader.dart';
import 'package:aion/features/library/domain/emulator_entry.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const standalone = EmulatorEntry(
  id: 'ppsspp',
  name: 'PPSSPP',
  kind: EmulatorKind.standalone,
  packageNames: ['org.ppsspp.ppsspp'],
  launch: {
    'action': 'android.intent.action.VIEW',
    'package': true,
    'data': '{uri}',
    'extras': {'name': '{fileName}'},
  },
  status: EmulatorStatus.stable,
);

const retroarch = EmulatorEntry(
  id: 'retroarch',
  name: 'RetroArch',
  kind: EmulatorKind.retroarchCore,
  packageNames: ['com.retroarch', 'com.retroarch.aarch64'],
  launch: {
    'component': '{package}/Activity',
    'extras': {'ROM': '{path}', 'LIBRETRO': '{corePath}'},
    'cores': {'nes': 'nestopia_libretro_android.so'},
  },
  status: EmulatorStatus.stable,
);

const game = GameRef(
  systemId: 'nes',
  path: '/sdcard/ROMs/mario.nes',
  contentUri: 'content://docs/mario.nes',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StandaloneAdapter', () {
    test('renders the template and starts the intent', () async {
      final p = FakeEmulatorPlatform({'org.ppsspp.ppsspp'});
      final r = await StandaloneAdapter(p).launch(standalone, game);
      expect(r, isA<Launched>());
      expect(
        p.started.single,
        const IntentSpec(
          action: 'android.intent.action.VIEW',
          package: 'org.ppsspp.ppsspp',
          data: 'content://docs/mario.nes',
          extras: {'name': 'mario.nes'},
        ),
      );
    });

    test('not installed starts nothing', () async {
      final p = FakeEmulatorPlatform();
      final r = await StandaloneAdapter(p).launch(standalone, game);
      expect(r, isA<LaunchNotInstalled>());
      expect(p.started, isEmpty);
    });

    test('a game without a content URI fails clearly', () async {
      final p = FakeEmulatorPlatform({'org.ppsspp.ppsspp'});
      final r = await StandaloneAdapter(p)
          .launch(standalone, const GameRef(systemId: 'psp', path: '/x.iso'));
      expect(r, isA<LaunchFailed>());
      expect((r as LaunchFailed).reason, contains('no content URI'));
      expect(p.started, isEmpty);
    });

    test('a platform error becomes LaunchFailed', () async {
      final p = FakeEmulatorPlatform({'org.ppsspp.ppsspp'})
        ..startError = PlatformException(code: 'launch_failed', message: 'no');
      final r = await StandaloneAdapter(p).launch(standalone, game);
      expect((r as LaunchFailed).reason, 'no');
    });

    test('an unknown placeholder fails', () async {
      final p = FakeEmulatorPlatform({'a'});
      const bad = EmulatorEntry(
        id: 'bad',
        name: 'Bad',
        kind: EmulatorKind.standalone,
        packageNames: ['a'],
        launch: {'data': '{nope}'},
        status: EmulatorStatus.stable,
      );
      expect(await StandaloneAdapter(p).launch(bad, game), isA<LaunchFailed>());
    });
  });

  group('RetroArchAdapter', () {
    test('uses the installed package, path and per-system core', () async {
      final p = FakeEmulatorPlatform({'com.retroarch.aarch64'});
      final r = await RetroArchAdapter(p).launch(retroarch, game);
      expect(r, isA<Launched>());
      expect(
        p.started.single,
        const IntentSpec(
          component: 'com.retroarch.aarch64/Activity',
          extras: {
            'ROM': '/sdcard/ROMs/mario.nes',
            'LIBRETRO': '/data/data/com.retroarch.aarch64/cores/nestopia_libretro_android.so',
          },
        ),
      );
    });

    test('a system without a core fails', () async {
      final p = FakeEmulatorPlatform({'com.retroarch'});
      final r = await RetroArchAdapter(p)
          .launch(retroarch, const GameRef(systemId: 'gb', path: '/x.gb'));
      expect((r as LaunchFailed).reason, contains('no core'));
    });
  });

  group('KindEmulatorAdapter', () {
    test('dispatches by kind; an unsupported kind fails', () async {
      final p = FakeEmulatorPlatform({'org.ppsspp.ppsspp'});
      final a = KindEmulatorAdapter({
        EmulatorKind.standalone: StandaloneAdapter(p),
      });
      expect(await a.launch(standalone, game), isA<Launched>());
      expect(await a.launch(retroarch, game), isA<LaunchFailed>());
    });
  });

  test('every bundled launch template renders for its own systems', () async {
    final c = await loadCatalogue();
    for (final s in c.systems) {
      for (final e in c.emulatorsFor(s)) {
        final p = FakeEmulatorPlatform({...e.packageNames});
        final adapter = e.kind == EmulatorKind.retroarchCore
            ? RetroArchAdapter(p)
            : StandaloneAdapter(p);
        final r = await adapter.launch(
          e,
          GameRef(
            systemId: s.id,
            path: '/g.${s.extensions.first}',
            contentUri: 'content://d/g',
          ),
        );
        expect(r, isA<Launched>(), reason: '${e.id} for ${s.id}');
      }
    }
  });
}
