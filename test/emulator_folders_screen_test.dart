import 'package:aion_launcher/providers/app_providers.dart';
import 'package:aion_launcher/screens/emulator_folders_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_support.dart';

void main() {
  setUpAll(loadTestConfig);

  test('search roots round-trip and ignore blank lines', () {
    expect(parseSearchRoots(null), isEmpty);
    expect(parseSearchRoots(' /a \n\n/b\n'), ['/a', '/b']);
    expect(parseSearchRoots(encodeSearchRoots(['/a b', '/c'])), ['/a b', '/c']);
  });

  testWidgets('lists the user folders and the add/rescan actions', (t) async {
    t.view.physicalSize = const Size(1920, 1080);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(),
          emulatorSearchRootsProvider.overrideWith(
            (ref) async => ['/mnt/batocera/emulators'],
          ),
        ],
        child: const MaterialApp(home: EmulatorFoldersScreen()),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('/mnt/batocera/emulators'), findsOneWidget);
    expect(find.text('Add folder'), findsOneWidget);
    expect(find.text('Rescan'), findsOneWidget);
  });
}
