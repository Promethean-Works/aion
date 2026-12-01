# 03 — Services

## ConfigLoaderService
Static `loadSystems()` / `loadEmulators()` parse the JSON assets via `rootBundle`.

## EmulatorLauncherService (`AndroidEmulatorLauncherService`)
- `checkAllEmulatorsInstalled(List<EmulatorProfile>) → Map<String,bool>` using `InstalledApps.isAppInstalled(package)`
  (needs the `<queries>` entries in the manifest).
- `launch(game, emulator)`: build `AndroidIntent(action, package, data (if useDataUri → file:// or content:// URI), arguments(extras))`
  with `{file.path}` substituted; then `database.recordGameLaunch`. Emulator choice: `game.emulatorOverrideId ?? system.defaultEmulatorId`.
- For zipped ROMs: pre-launch extraction to cache (roadmap, see 07).

## RomScannerService
- `requestStoragePermissions()`: `MANAGE_EXTERNAL_STORAGE` → fallback `storage`.
- `sanitizeTitle(filename)`: basename w/o ext, strip `(...)`/`[...]` tags, collapse spaces.
- `scanDirectory({rootRomDirectory, systems, database}) → ScanReport{totalFound, m3uPlaylistsCreated, countsBySystem, errors}`:
  1. index root subfolders (lowercased); match each system's `folderNames`.
  2. recursive list; skip dotfiles, existing `.m3u`, unsupported extensions.
  3. Multi-disc detection regex `[(\[]\s*(?:disc|disk|cd)\s*(\d+)\s*(?:of\s*\d+)?\s*[)\]]` (case-insens.); group by sanitized title.
     Groups with ≥2 discs → write `<Title>.m3u` in the system dir (relative paths, sorted by disc), index only the `.m3u`
     (UI badge "3 DISCS • .M3U", see [library-multidisc](images/library-multidisc.jpg)). Single-disc group → normal file.
  4. Local cover lookup in `media/covers`, `covers`, `images`, `boxart` with png/jpg/jpeg/webp.
  5. `upsertScannedGames` then `deleteMissingGames(validPaths)`.
- Since the `.m3u` extension must be accepted by systems that use it, add `.m3u` handling regardless of `supportedExtensions`.

## MetadataScraperService
- `searchCandidates(gameTitle, systemId, apiKey?) → List<ScrapeCandidate{title,releaseYear,developer,synopsis,boxArtUrl?}>`.
  No key → single placeholder candidate (offline preview). With key → TheGamesDB `v1.1/Games/ByGameName`
  (`fields=overview,developers,release_date`, `include=boxart`), 12 s timeout, front boxart via `base_url.medium`.
  Developer is currently a publisher *ID* (TGDB returns IDs; a lookup to `/v1/Developers` is a TODO).
- `applyCandidateToGame`: download art → `<appSupport>/covers/<systemId>/<gameId>.jpg`, then `updateScrapedMetadata`.
- ScreenScraper is shown as a provider toggle in the mockups but only TheGamesDB is implemented in the source.

## SaveSyncService
`defaultTargets`: RetroArch `/storage/emulated/0/RetroArch/saves`, PPSSPP `/storage/emulated/0/PSP/SAVEDATA`,
Dolphin `/storage/emulated/0/dolphin-emu/GC`.
`pushSaveBundleToWebDav(target, baseUrl, username, password)`: zip dir (archive `ZipFileEncoder`) to temp →
HTTP `PUT {base}/aion_save_<slug>.zip` with Basic auth → returns "Synced <label> (<KB> KB)". Throws on non-2xx.
(Pull/restore and `states` folder not in source.)

## SafStorageService
`pickSafRomTree()` (SAF picker, persistable read) and recursive `scanSafTree(treeUri, supportedExtensions) → SafRomEntry{title, contentUri, fileName}`
using `saf_util`. Launch with `useDataUri` content:// URIs. Not yet integrated with the DB scan (needs a Games row keyed by URI).

## BIOS verification (inside CoreBiosManagerScreen)
Streams the file through `md5.bind(file.openRead())`; statuses `verified | hashMismatch | missing`.
Requirements in source: PS2 `scph39001.bin`, PS1 `scph5501.bin` (md5 `490f666e1afb15b7362b406ed1cea246` — correct for scph5501),
GBA `gba_bios.bin`. The PS2 and GBA hashes in the source must be re-verified before shipping.
Lists LIBRETRO cores from emulators.json `extras['LIBRETRO']` (`basename`).

## RetroAchievements
`GET https://retroachievements.org/API/API_GetUserSummary.php?z=<user>&y=<apiKey>&u=<user>&g=10` → `TotalPoints`.
Per-game progress list is hardcoded sample data in the source; real implementation should parse `RecentlyPlayed`/`Awarded`.
