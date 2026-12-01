// Renders every AION screen at 1920x1080 into test/goldens/.
// Update: flutter test --update-goldens test/golden_screenshots_test.dart
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aion_launcher/screens/achievements_screen.dart';
import 'package:aion_launcher/screens/appearance_screen.dart';
import 'package:aion_launcher/screens/collections_screen.dart';
import 'package:aion_launcher/screens/controller_mapper_screen.dart';
import 'package:aion_launcher/screens/core_bios_manager_screen.dart';
import 'package:aion_launcher/screens/folder_mapping_screen.dart';
import 'package:aion_launcher/screens/game_detail_screen.dart';
import 'package:aion_launcher/screens/library_home_screen.dart';
import 'package:aion_launcher/screens/onboarding_screen.dart';
import 'package:aion_launcher/screens/saf_manager_screen.dart';
import 'package:aion_launcher/screens/save_sync_screen.dart';
import 'package:aion_launcher/screens/scraper_screen.dart';
import 'package:aion_launcher/screens/settings_screen.dart';
import 'package:aion_launcher/theme/aion_theme.dart';
import 'test_support.dart';

Future<void> _loadFonts() async {
  final dir = Directory('${Platform.environment['FLUTTER_ROOT'] ?? '/opt/homebrew/share/flutter'}/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) return;
  Future<void> load(String family, String prefix) async {
    final files = dir.listSync().whereType<File>().where((f) => f.path.split('/').last.startsWith(prefix)).toList();
    if (files.isEmpty) return;
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
    }
    await loader.load();
  }
  await load('Roboto', 'Roboto');
  await load('MaterialIcons', 'MaterialIcons');
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    await loadTestConfig();
  });

  final screens = <String, Widget>{
    '01_library_home': const LibraryHomeScreen(),
    '02_game_detail': const GameDetailScreen(gameId: 1),
    '03_settings': const SettingsScreen(),
    '04_onboarding': const OnboardingScreen(),
    '05_scraper': const ScraperScreen(),
    '06_controller_mapper': const ControllerMapperScreen(),
    '07_core_bios': const CoreBiosManagerScreen(),
    '08_achievements': const AchievementsScreen(),
    '09_collections': const CollectionsScreen(),
    '10_appearance': const AppearanceScreen(),
    '11_save_sync': const SaveSyncScreen(),
    '12_saf_manager': const SafManagerScreen(),
    '13_folder_mapping': const FolderMappingScreen(),
  };

  for (final e in screens.entries) {
    testWidgets('golden ${e.key}', (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(ProviderScope(
        overrides: testOverrides(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAionTheme().copyWith(),
          home: e.value,
        ),
      ));
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 300));
      }

      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${e.key}.png'));
    });
  }
}
