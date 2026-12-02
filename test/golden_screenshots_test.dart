// One golden per AION screen, rendered on handheld (1920x1080), phone and tablet (see flutter_test_config.dart).
// Images land in test/goldens/screens/<device>/en/dark/.
// Update: flutter test --update-goldens test/golden_screenshots_test.dart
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
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_test/golden_test.dart';
import 'package:material_ui/material_ui.dart';

import 'flutter_test_config.dart';
import 'test_support.dart';

void main() {
  // Real file IO only completes outside FakeAsync, so load config here.
  setUpAll(loadTestConfig);

  final screens = <String, Widget>{
    'Library home': const LibraryHomeScreen(),
    'Game detail': const GameDetailScreen(gameId: 1),
    'Settings': const SettingsScreen(),
    'Onboarding': const OnboardingScreen(),
    'Scraper': const ScraperScreen(),
    'Controller mapper': const ControllerMapperScreen(),
    'Core and BIOS manager': const CoreBiosManagerScreen(),
    'Achievements': const AchievementsScreen(),
    'Collections': const CollectionsScreen(),
    'Appearance': const AppearanceScreen(),
    'Save sync': const SaveSyncScreen(),
    'SAF manager': const SafManagerScreen(),
    'Folder mapping': const FolderMappingScreen(),
  };

  final devices = <String, Device>{
    'handheld': aionHandheld,
    'phone': aionPhone,
    'tablet': aionTablet,
  };

  for (final d in devices.entries) {
    for (final e in screens.entries) {
      goldenTest(
        name: e.key,
        subdirectory: 'screens/${d.key}',
        supportedDevices: [d.value],
        tags: 'golden_test',
        builder: (_) =>
            ProviderScope(overrides: testOverrides(), child: e.value),
      );
    }
  }
}
