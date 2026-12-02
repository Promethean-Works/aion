# Development

## Stack

- **Flutter** (stable) and **Dart 3.14+**, Material 3, dark theme, landscape-only.
- **State:** `flutter_riverpod`.
- **Persistence:** `drift` with SQLite (`drift_flutter`). Generated code is in `app_database.g.dart`.
- **Android integration through Dart plugins only:** `android_intent_plus` (launch emulators), `installed_apps`, `file_picker`, `permission_handler`, `saf_util` and `saf_stream` (scoped storage), `workmanager` (background scraping).
- **Other:** `archive` (zip), `crypto` (MD5), `http`, `audioplayers`, `video_player`.

There is no custom native code.

## Project layout

```text
aion/
├── assets/config/       systems.json, emulators.json
├── assets/fonts/        Libre Baskerville (OFL)
├── android/             Android project and manifest
├── docs/                these guides, plus spec/
├── site/                the website (static HTML and CSS)
├── test/                unit, widget and golden tests
└── lib/
    ├── main.dart
    ├── models/          SystemConfig, EmulatorProfile
    ├── database/        Drift tables and DAO methods
    ├── providers/       Riverpod providers
    ├── services/        scanner, launcher, scraper, save sync, SAF, audio, media
    ├── widgets/         gamepad focus card, legend bar, stick navigator, dialogs
    ├── screens/         one file per screen
    └── theme/           base themes and accent colors
```

## How it fits together

1. `main.dart` sets landscape and immersive mode, starts audio and WorkManager, and shows onboarding or the library depending on `onboarding_complete`.
2. `ConfigLoaderService` reads the two JSON files into `SystemConfig` and `EmulatorProfile`.
3. `RomScannerService` walks the ROM root, matches folders to systems, groups multi-disc games into `.m3u` and writes rows to the `Games` table.
4. The library screen watches `allGamesStreamProvider` and filters it with `filteredGamesProvider`.
5. `EmulatorLauncherService` resolves the emulator (game override, then system choice, then system default), substitutes `{file.path}` in the extras, builds an Android intent and records the launch.
6. `ScrapeWorker` fetches covers and metadata in a loop. `LibraryMediaService` writes results into the ROM folder. `background_scrape.dart` runs the worker in a WorkManager job with a foreground notification, resuming from a checkpoint.

### Database

Schema version 2. Tables: `Games` (path is unique; includes favorite, play count, last played, emulator override), `AppSettings` (key/value), `Collections` and `CollectionGames` (cascade deletes). On rescan, existing rows keep their favorites and play counts; only title, system and cover are updated, and rows for missing files are removed.

### Navigation and input

The library is the root screen and everything else is pushed on the navigator, with **B** popping. Focus is handled with `GamepadFocusCard`; `AnalogStickNavigator` turns the left stick into directional focus moves; `ControllerLegendBar` renders the bottom hints and also binds the buttons, so hints and behavior stay in sync.

## Build and run

```sh
flutter pub get
flutter run
```

VS Code launch configurations for debug, profile and release are in `.vscode/launch.json`.

After changing a Drift table, bump `schemaVersion`, add a migration in `onUpgrade` and run:

```sh
dart run build_runner build --delete-conflicting-outputs
```

## Testing

```sh
flutter analyze
flutter test
flutter test --tags golden_test          # visual suite only
flutter test --update-goldens            # refresh screenshots after intended UI changes
```

- `test/golden_screenshots_test.dart` renders each screen at 1920x1080 using the [`golden_test`](https://pub.dev/packages/golden_test) package. Images are written to `test/goldens/screens/en/dark/`.
- Other tests cover the scraper worker, background scraping, library media storage and a smoke test of the app.
- `test/test_support.dart` supplies a stub database and reads the config from disk, because SQLite and asset I/O stall under Flutter's fake async.
- Screens that touch the real database need `databaseProvider` overridden with an in-memory database in tests.

## Contributing

- Run `flutter analyze` and `flutter test` before opening a pull request.
- Keep every feature reachable from a gamepad: focusable widgets, a legend entry, **B** to go back.
- **To add a system or emulator, edit the JSON** in `assets/config/`; no Dart is needed (see [Configuration](configuration.md)).
- Edit the guides in `docs/`, never `site/docs.html`. Regenerate the website page with `pip install markdown && python3 tools/build_site_docs.py` and commit both.

## Known limitations

- 7z and rar archives are not extracted; only zip.
- Only upload is implemented for save sync; there is no restore.
- RetroAchievements shows your points and basic stats; a full per-game list is not complete.
- ScreenScraper support needs developer credentials and has not been verified against the live API.
- TheGamesDB returns publisher IDs, so developer names can be incomplete.
- Scanning SAF folders into the main library is unfinished.
- API keys and passwords are stored unencrypted.
- Device reboot and sleep cannot be done from pure Dart.
- Some emulator intent extras are best-effort and unverified for every emulator version.

## The original specification

[`docs/spec/`](spec/README.md) holds the design spec the project started from. It is useful background but has fallen behind the code (for example it lists four systems; the app ships 52). When they disagree, the code and these guides win.
