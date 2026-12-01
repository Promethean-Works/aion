# 07 — Testing, Known Issues, Roadmap

## Golden screenshot suite (`test/golden_screenshots_test.dart`)
Mounts each screen at 1920x1080 @1.0 DPR inside a `ProviderScope` with overrides (`systemsConfigProvider`, `emulatorsConfigProvider`,
`emulatorInstallStatusProvider`, `allGamesStreamProvider`, `rootRomPathProvider`) and `ThemeData.dark(useMaterial3: true)`;
`matchesGoldenFile('goldens/NN_name.png')`. Update with `flutter test --update-goldens`. Mock data: 4 systems, 2 emulators, 2 games
(Shadow of the Colossus PS2 fav/4 plays; Metroid Prime GC).
Caveats: screens touching real `AppDatabase` (BIOS, SaveSync, Achievements) need the `databaseProvider` overridden with an in-memory DB.

## Known issues in the source spec (fix while building)
- `Colors.emeraldAccent` doesn't exist → use `Colors.greenAccent` / `Color(0xFF10B981)`.
- Several widgets in the PDF were mangled by extraction (e.g. `arts.cast>()`, `Provider>`, `FutureProvider>`): restore generics (`Map<String,bool>`, `Map<String,dynamic>`).
- `Navigator`/`ref` use after await without `mounted` checks in places.
- `AppearanceScreen` cycles `_palettes.indexOf` → -1 safe, but values should persist.
- Source `Game` constructor in tests needs all drift fields; `scanDirectory` ignores `.m3u` ext whitelist.
- `withOpacity` is deprecated in current Flutter → `withValues(alpha:)`.
- `saveSyncServiceProvider` defined twice (screen + providers) → keep one.
- ZipFileEncoder API differs across `archive` versions (check against resolved version).
- BIOS MD5 constants unverified; TheGamesDB developer lookup incomplete; RA game list hardcoded.
- Launcher intent extras for PPSSPP/RetroArch not specified.
- Mockups show features absent from source code: custom playlists, layout modes, manual match, trophies view, reboot/sleep, subfolder mapping.

## Roadmap (from source, not in the 14 screens)
1. Audio: nav ticks, launch chime, looping BGM paused on `AppLifecycleState.paused` (`audioplayers`).
2. Pre-launch ZIP/7z extraction into a cache folder (`archive`) for emulators needing raw images.
3. Video snap previews on Game Detail (`video_player`).
4. Consolidated `main.dart` router wiring all screens.

## Status (second build round)
Implemented beyond the original 14 screens: custom collections (DB schema v2, create/delete/add-to-collection),
scraper manual match + API-key dialog + ScreenScraper provider (needs dev credentials; unverified live),
UI sound effects (synthesised WAV) + optional BGM with lifecycle pause, pre-launch `.zip` extraction
(7z/rar NOT supported by `archive`), video snaps (`<sys>/media/videos/<rom>.mp4`), folder-mapping screen,
explicit emulator activity names, golden suite (`test/goldens/`, fonts loaded from the Flutter SDK).
Still not possible in pure Dart: device reboot/sleep (menu links to Android Settings instead).
Tests use `test/test_support.dart` (stub DB + config read from disk) because sqlite/asset IO stalls under FakeAsync.
