# 01 — Architecture

## Stack
- Flutter (stable), Dart 3.4+, Material 3 dark theme, landscape-only (`sensorLandscape`).
- State: `flutter_riverpod` 2.x (`Provider`, `StateProvider`, `FutureProvider`, `StreamProvider`).
- Persistence: `drift` + `drift_flutter` (SQLite). Codegen via `build_runner` / `drift_dev` → `app_database.g.dart`.
- Android integration only through Dart plugins: `android_intent_plus` (launch emulators, open settings),
  `installed_apps` (installed check + Android Apps tab), `file_picker`, `permission_handler`,
  `gamepads` (declared in source, unused — optional), `saf_util`/`saf_stream` (scoped storage),
  `archive` (zip + extraction), `crypto` (MD5), `http`, `path`, `path_provider`.
- Later (not in the 14 core screens): `audioplayers`, `video_player`.

## Project layout
```
aion/
├── pubspec.yaml
├── android/app/src/main/AndroidManifest.xml
├── assets/config/{systems.json,emulators.json}
├── docs/spec/                      (this spec)
├── test/golden_screenshots_test.dart
└── lib/
    ├── main.dart
    ├── models/config_models.dart
    ├── database/app_database.dart (+ .g.dart)
    ├── services/
    │   ├── config_loader_service.dart
    │   ├── emulator_launcher_service.dart
    │   ├── rom_scanner_service.dart
    │   ├── metadata_scraper_service.dart
    │   ├── save_sync_service.dart
    │   └── saf_storage_service.dart
    ├── providers/app_providers.dart
    ├── widgets/
    │   ├── gamepad_focus_card.dart
    │   ├── analog_stick_navigator.dart
    │   ├── controller_legend_bar.dart
    │   └── system_menu_overlay.dart
    └── screens/
        onboarding, library_home, game_detail, settings, scraper, controller_mapper,
        core_bios_manager, achievements, collections, appearance, save_sync,
        saf_manager (SAF UI), android_apps
```

## Screen inventory (14 screens)
1 Library Home · 2 Game Detail · 3 Settings/Library Manager · 4 Onboarding Wizard · 5 Artwork Scraper ·
6 Controller & Hotkey Mapper · 7 System Menu overlay · 8 Core & BIOS Manager · 9 RetroAchievements ·
10 Collections · 11 Appearance · 12 Cloud Save Sync · 13 SAF Manager · 14 Android Apps tab.

## Navigation
- `main.dart`: init DB, read `onboarding_complete`; show `OnboardingScreen` or `LibraryHomeScreen`.
- Library is the root. Everything else is pushed with `Navigator.push(MaterialPageRoute)`; **B** pops.
- **SELECT** opens the System Menu overlay (dialog). **START** opens Settings. **A** details/activate, **Y** quick options.
- **L1/R1** cycle the system filter tabs.

## Build order
1. Scaffold + pubspec + manifest + assets  2. models + config loader  3. database (codegen)  4. services
5. providers  6. shared widgets  7. screens (onboarding → library → detail → settings → rest)  8. main.dart wiring  9. golden tests.
