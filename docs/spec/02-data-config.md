# 02 — Data & Config

## Drift tables (`lib/database/app_database.dart`, DB name `aion_library`, schemaVersion 1)
**Games**: `id` autoinc · `systemId` text · `title` text · `filePath` text UNIQUE · `coverPath` text? ·
`releaseYear` text default `'Unknown'` · `developer` text default `'Unknown Studio'` ·
`synopsis` text default `'No synopsis available. Run the Artwork Scraper or launch to play.'` ·
`isFavorite` bool false · `playCount` int 0 · `lastPlayedAt` datetime? · `emulatorOverrideId` text?

**AppSettings**: `key` text PK, `value` text.

DAO methods: `watchAllGames()` (favorites first, then title asc) · `upsertScannedGames(List<GamesCompanion>)`
(batch insert, on conflict `filePath` update title/systemId/coverPath only) · `deleteMissingGames(Set<String>)` ·
`updateScrapedMetadata({gameId, coverPath?, releaseYear?, developer?, synopsis?})` · `toggleFavorite(id, current)` ·
`setEmulatorOverride(id, emulatorId?)` · `recordGameLaunch(id, currentPlayCount)` · `getSetting` / `setSetting`.

## Settings keys
`root_rom_path`, `onboarding_complete` ('true'), `bios_dir_path`, `tgdb_api_key`, `ra_username`, `ra_api_key`,
`webdav_url`, `webdav_user`, `webdav_pass`.
(Passwords/API keys are plain text in the source; consider secure storage later.)

## Models (`lib/models/config_models.dart`) — inferred from usage
```dart
class SystemConfig { String id, name, shortName; List<String> folderNames; Color accentColor;
                     List<String> supportedExtensions; String defaultEmulatorId; }
class EmulatorProfile { String id, displayName; List<String> systemIds; String packageName,
                        intentAction; bool useDataUri; Map<String,dynamic> extras; /* may contain 'LIBRETRO' core path */ }
```
`extras` values may contain placeholders such as `{file.path}` replaced at launch.
JSON colour format: hex string `"#2563EB"` parsed to `Color`.

## assets/config/systems.json (seed values from the golden-test mocks)
| id | name | short | folders | ext | default emu | accent |
|---|---|---|---|---|---|---|
| ps2 | PlayStation 2 | PS2 | ps2 | .iso .chd (+.m3u .cso .bin) | nethersx2 | #2563EB |
| gc | Nintendo GameCube | GC | gc | .rvz .iso | dolphin_gc | #7C3AED |
| psp | PlayStation Portable | PSP | psp | .iso .cso | ppsspp | #0891B2 |
| gba | Game Boy Advance | GBA | gba | .gba | retroarch_mgba | #DB2777 |

## assets/config/emulators.json
| id | package | extras |
|---|---|---|
| nethersx2 | xyz.aethersx2.android | `bootPath: {file.path}` |
| dolphin_gc | org.dolphinemu.dolphinemu | `AutoStartFile: {file.path}` |
| ppsspp | org.ppsspp.ppsspp (gold: org.ppsspp.ppssppgold) | data URI |
| retroarch_mgba | com.retroarch.aarch64 (alt com.retroarch) | `ROM: {file.path}`, `LIBRETRO: /data/data/com.retroarch.aarch64/cores/mgba_libretro_android.so`, `CONFIGFILE` |
Intent action default `android.intent.action.MAIN`; PPSSPP uses `android.intent.action.VIEW` + `useDataUri: true`.
(Exact intent extras must be verified against each emulator; the source only shows nethersx2 and dolphin.)

## Providers (`lib/providers/app_providers.dart`)
`databaseProvider`, `launcherServiceProvider`, `scannerServiceProvider`, `scraperServiceProvider`,
`systemsConfigProvider`, `emulatorsConfigProvider`, `emulatorInstallStatusProvider` (Map<emuId,bool>),
`allGamesStreamProvider`, `selectedSystemFilterProvider` (`null`=All, `'__favorites__'`, `'__recent__'`, `'__unplayed__'`, else system id),
`searchQueryProvider`, `controllerConfigProvider` (`ControllerConfig{analogDeadzone=0.55, swapAcceptBack=false}`),
`filteredGamesProvider`, `rootRomPathProvider`, `onboardingCompleteProvider`.
Screen-local: `appearanceProvider` (`AppearanceState{gridColumns=5, oledPureBlack, showPlatformBadges, accentColor=0xFF38BDF8}`),
`saveSyncServiceProvider`.
Note: Collections introduces `'__recent__'` and `'__unplayed__'` filters, so `filteredGamesProvider` must handle them too
(source only handles favorites).
