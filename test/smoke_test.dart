import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aion_launcher/main.dart';
import 'package:aion_launcher/providers/app_providers.dart';
import 'package:aion_launcher/screens/collections_screen.dart';
import 'package:aion_launcher/screens/settings_screen.dart';

import 'test_support.dart';

void main() {
  setUpAll(loadTestConfig);

  void bigScreen(WidgetTester t) {
    t.view.physicalSize = const Size(1920, 1080);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('library shows games, system badges and Android Apps tab', (
    tester,
  ) async {
    bigScreen(tester);
    await tester.pumpWidget(
      ProviderScope(overrides: testOverrides(), child: const AionApp()),
    );
    await settle(tester);
    expect(find.text('Shadow of the Colossus'), findsWidgets);
    expect(find.text('Android Apps'), findsOneWidget);
    expect(find.text('PS2'), findsWidgets);
  });

  testWidgets('favorites filter narrows the grid', (tester) async {
    bigScreen(tester);
    late WidgetRef r;
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(),
        child: Consumer(
          builder: (c, ref, _) {
            r = ref;
            return const AionApp();
          },
        ),
      ),
    );
    await settle(tester);
    r.read(selectedSystemFilterProvider.notifier).state = kFavoritesFilter;
    await settle(tester);
    expect(find.text('Resident Evil 4'), findsNothing);
    expect(find.text('Shadow of the Colossus'), findsWidgets);
  });

  testWidgets('settings and collections render', (tester) async {
    bigScreen(tester);
    for (final screen in [const SettingsScreen(), const CollectionsScreen()]) {
      await tester.pumpWidget(
        ProviderScope(
          overrides: testOverrides(),
          child: MaterialApp(home: screen),
        ),
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
    }
  });
}
