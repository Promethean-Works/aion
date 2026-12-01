# 05 — Screens

Legend: **Mockups** → files in `images/` (one per screen).

## 1. Library Home — `library_home_screen.dart`
Mockup: ![](images/library-ps2.jpg) · multi-disc ![](images/library-multidisc.jpg)
- Header: controller icon + AION wordmark; pill tab bar `All Games | PS2 | GC | PSP | GBA | (Android Apps)`; wifi/bluetooth/battery.
- Body: grid of cover cards (column count from `appearanceProvider.gridColumns`). Card: console banner (e.g. "PlayStation 2"),
  cover, platform badge chip (toggle), heart for favorites, title below. Focused card = cyan glow. Multi-disc card shows "3 DISCS • .M3U".
- Legend: `L1/R1 Switch System · A Details · Y Quick Options · START Settings`.
- Bindings: L1/R1 cycle `selectedSystemFilterProvider`; A → GameDetail; Y → quick options (favorite toggle, emulator override);
  START → Settings; SELECT → System Menu. Data from `filteredGamesProvider`; empty state → prompt to scan.

## 2. Game Detail & Launch — `game_detail_screen.dart` (`GameDetailScreen(gameId)`)
Mockup: ![](images/game-detail.jpg)
Blurred cover backdrop, box art left, console chip, title, chips (year, developer, "Played Nx"), synopsis,
buttons: **Play Game** (autofocus), emulator override selector (shows resolved emulator, cycles installed ones), heart (favorite).
Legend `A Confirm · B Back to Library`. Play → launcher service.

## 3. Settings & Library Manager — `settings_screen.dart`
Mockup: ![](images/settings-library-manager.jpg)
Left: status banner ("Scan complete: N games indexed"), *Storage & ROM Scanner*: Select Root ROMs Directory (shows path),
Rescan All Configured Systems. Right: *Configured Emulators* with INSTALLED (green) / MISSING (yellow) badges from
`emulatorInstallStatusProvider`; *System Folder Mapping & Launcher Mode* (subfolders row → chevron).
Additional links (my addition): Scraper, Mapper, Core/BIOS, Achievements, Collections, Appearance, Cloud Sync, SAF, HOME-launcher toggle.
Legend `A Activate · B Back`.

## 4. Onboarding Wizard — `onboarding_screen.dart`
Mockup: ![](images/onboarding.jpg)
3-step stepper pills "1. Storage Access → 2. ROMs Folder → 3. Emulator Check". Step 1 card "Grant All Files Access" (A);
step 2 folder picker; step 3 scan progress + count + "Launch AION Library" (sets `onboarding_complete`).
Footer note: "This allows the frontend to detect and organize ROMs and bios files across your device." Legend `A Confirm · B Exit`.
(Source code also shows `Y Skip Setup`; the mockups don't.) Step 3 should also show emulator install check.

## 5. Artwork & Metadata Scraper — `scraper_screen.dart`
Mockup: ![](images/scraper.jpg)
Left: progress card "Scraping PS2 Library (42/85)" + current title; *Scraper Settings* — providers (ScreenScraper API, TheGamesDB toggles),
asset checkboxes (Box Art, Screenshots, Fanart, Synopsis). Right: *Scraper Preview* with status chip (FETCHING SUCCEEDED),
cover, title, "PS2 | 2005", developer, genre, synopsis, LIVE PREVIEW tag. Legend `A Start Scrape · X Manual Match · B Back`.
Source code only implements: scrape all games with `coverPath == null`, start/stop, latest preview. Manual match & asset toggles = to build.

## 6. Controller & Hotkey Mapper — `controller_mapper_screen.dart`
Mockup: ![](images/controller-mapper.jpg)
Left: handheld illustration with labelled buttons (L1,R1,A,B,D-pad,sticks) / live input tester showing last pressed key.
Right: *Hotkeys & Inputs* list: Cycle System (L1/R1), Quick Options (Y), Power Menu (SELECT), Analog Deadzone (55%, A cycles 35–75%),
Face button layout (Xbox A/B vs Nintendo B/A). Legend `A Rebind · Y Reset Defaults · B Back`. State: `controllerConfigProvider`.

## 7. System Menu overlay — `widgets/system_menu_overlay.dart`
Mockup: ![](images/system-menu.jpg). See 04.

## 8. Core & BIOS Manager — `core_bios_manager_screen.dart`
Mockup: ![](images/core-bios-manager.jpg)
Two columns: *System BIOS Verification (MD5)* (PS2/PS1/GBA rows with VERIFIED / MD5 MISMATCH / MISSING) and *Libretro Cores (.so)*
(INSTALLED badges in mockup; source only lists names). Legend `A Verify MD5 · X Scan BIOS Folder · B Back`. Default BIOS dir
`/storage/emulated/0/RetroArch/system`.

## 9. RetroAchievements & Stats — `achievements_screen.dart`
Mockup: ![](images/achievements.jpg)
Profile pill (user • points • Hardcore Mode, avatar), stat tiles (Total Playtime, Mastered Games, Unlocked Badges / source: Total Launches, Mastered Sets, Indexed Titles),
*Recent Games* rows with progress bar, % and trophy icons; mastered row gold. Legend `A View Trophies · Y Sync Profile · B Back`.

## 10. Collections & Smart Playlists — `collections_screen.dart`
Mockup: ![](images/collections.jpg)
2-col grid of cards with stacked cover previews: Favorites, Recently Played, Backlog/Never Played, Full library, custom playlists
(e.g. "RPG Backlog (18)", "2-Player Co-op (9)") and a dashed "+ Create New Collection". Source implements only the 4 smart ones
(sets `selectedSystemFilterProvider` then pops). Custom playlists need a table (`Collections`, `CollectionGames`) — future DB v2.
Legend `A Open Collection · Y New Playlist · B Back`.

## 11. Appearance — `appearance_screen.dart`
Mockup: ![](images/appearance.jpg)
Left options: Layout Mode (Cover Grid / Carousel / Compact List), Grid Density (4–6), Theme Palette, OLED Pure Black toggle,
Show Box Art Badges toggle. Right: live preview of the library grid. Legend `A Toggle/Cycle · Y Reset Theme · B Back`.
Source covers density/accent/OLED/badges; layout mode is a mockup-only addition. Persist to settings.

## 12. Cloud Save & State Sync — `save_sync_screen.dart`
Mockup: ![](images/cloud-save-sync.jpg)
Status bar (progress + "Synced RetroArch Saves & States (428.5 KB)"), left WebDAV form (URL, username, app password),
right *Synced Directories* with PUSH ZIP badge on focused one. Legend `A Backup Save Folder · B Back`.

## 13. Scoped Storage / SAF Manager — `saf_manager_screen.dart` (UI for SafStorageService)
Mockup: ![](images/saf-manager.jpg)
Left: "Grant SAF Tree Access (content://)" card + persisted-read badge + help text. Right: *Scanned SAF Content* rows with "URI READY".
Legend `A Pick SAF Folder · Y Rescan Tree · B Back`.

## 14. Android Apps tab — `android_apps_screen.dart`
Mockup: ![](images/android-apps-tab.jpg) (mockup shows the tab bar duplicated — a rendering glitch; one bar only)
Tab "Android Apps" in the library tab bar. Grid of installed non-system launchable apps (`InstalledApps.getInstalledApps`),
icons + names, star = pinned. Legend `L1/R1 Switch System · A Launch App · Y App Info · START Settings`.
`InstalledApps.startApp(package)`; Y opens app info (`android.settings.APPLICATION_DETAILS_SETTINGS`).

## App icon
![](images/app-icon.jpg) — ouroboros with "AION" on indigo (#3A32B0-ish) rounded square. Use for launcher icon (flutter_launcher_icons or manual mipmaps).
