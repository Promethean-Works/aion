# Configuration

Aion ships with two JSON files in `assets/config/`. Editing them adds systems or emulators without any Dart code. They are bundled into the app, so rebuild after changing them.

## Systems

`assets/config/systems.json` is a list of systems. Aion ships 52, from NES to Switch.

```json
{
  "id": "snes",
  "name": "Super Nintendo",
  "shortName": "SNES",
  "folderNames": ["snes", "sfc", "superfamicom"],
  "accentColor": "#9333EA",
  "supportedExtensions": [".sfc", ".smc", ".swc", ".fig"],
  "defaultEmulatorId": "retroarch_snes9x",
  "screenscraperId": 4
}
```

| Field | Meaning |
|---|---|
| `id` | Unique key used in the database and by `emulators.json` |
| `name`, `shortName` | Shown in the UI; the short name appears on tabs and badges |
| `folderNames` | Folder names, matched case-insensitively against subfolders of your ROM root |
| `accentColor` | Hex color used for this system's accents |
| `supportedExtensions` | File extensions indexed for this system (include the dot) |
| `defaultEmulatorId` | The `id` of an emulator profile |
| `screenscraperId` | ScreenScraper's numeric system ID, used when scraping |

`.m3u` playlists are accepted for every system.

## Emulator profiles

`assets/config/emulators.json` describes how to launch each emulator. Aion ships 47 profiles.

```json
{
  "id": "retroarch_mgba",
  "displayName": "RetroArch (mGBA Core)",
  "systemIds": ["gba"],
  "packageName": "com.retroarch.aarch64",
  "intentAction": "android.intent.action.MAIN",
  "useDataUri": false,
  "readsZip": true,
  "extras": {
    "ROM": "{file.path}",
    "LIBRETRO": "/data/data/com.retroarch.aarch64/cores/mgba_libretro_android.so",
    "CONFIGFILE": "/storage/emulated/0/Android/data/com.retroarch.aarch64/files/retroarch.cfg"
  },
  "activity": "com.retroarch.browser.retroactivity.RetroActivityFuture",
  "downloadUrl": "https://buildbot.libretro.com/stable/1.22.2/android/RetroArch_aarch64.apk"
}
```

| Field | Meaning |
|---|---|
| `id` | Unique key |
| `displayName` | Shown in the UI |
| `systemIds` | Systems this emulator can run |
| `packageName` | Android package, used to check whether it is installed |
| `intentAction` | Intent action, usually `android.intent.action.MAIN` or `android.intent.action.VIEW` |
| `activity` | Activity class to launch |
| `useDataUri` | If true, the ROM is passed as the intent's data URI instead of an extra |
| `extras` | Intent extras. `{file.path}` is replaced with the game's path at launch |
| `readsZip` | If true, `.zip` ROMs are passed as is, without extraction |
| `downloadUrl` | Optional page opened when the emulator is missing |

### Desktop profiles

On Windows, Linux and macOS a profile launches a program instead of an Android intent. Launch details go under `platforms`, one block per platform (`android`, `windows`, `linux`, `macos`); a profile without a block for the running platform is hidden there. A profile with no `platforms` key is read as the older Android-only format.

```json
"platforms": {
  "android": { "packageName": "org.dolphinemu.dolphinemu", "intentAction": "android.intent.action.MAIN", "...": "..." },
  "linux": {
    "executable": "dolphin-emu",
    "flatpak": "org.DolphinEmu.dolphin-emu",
    "args": ["--batch", "--exec={file.path}"],
    "downloadUrl": "https://dolphin-emu.org/download/"
  }
}
```

| Field | Meaning |
|---|---|
| `executable` | File name to look for |
| `searchPaths` | Extra folders to check. `~` and `%VAR%` are expanded |
| `flatpak` | Flatpak id (Linux); used first when installed |
| `macApp` | macOS app name, started with `open -a` |
| `args` | Arguments, one list item per argument. `{file.path}`, `{file.dir}` and `{home}` are replaced |
| `downloadUrl` | Page opened when the emulator is missing |

Aion looks for the program in this order: the executable chosen in settings, Flatpak, the macOS app, `searchPaths`, then `PATH`.

Bundled desktop profiles: Dolphin (GameCube, Wii), PCSX2 (PS2) and every RetroArch core. RetroArch cores are loaded from `cores\` next to `retroarch.exe` on Windows, from `~/.config/retroarch/cores` on Linux and from `~/Library/Application Support/RetroArch/cores` on macOS. If your cores live elsewhere, or you use a Flatpak or distro package with a different folder, edit the profile. Windows has no standard install folder for Dolphin, PCSX2 or RetroArch, so put the emulator on `PATH` or choose its executable in settings.

### Adding an emulator

1. Find the emulator's package name and the intent extras it accepts for launching a game. These differ per emulator and are usually in its documentation or source.
2. Add a profile with a new `id` and list the `systemIds` it supports.
3. Optionally set it as a system's `defaultEmulatorId`, or choose it later per system or per game in the app.
4. Add its package to the `<queries>` block in `android/app/src/main/AndroidManifest.xml`. Without that, Android 11+ hides the app from the installed check.

### Bundled emulators

NetherSX2/AetherSX2, Dolphin (GameCube and Wii), PPSSPP, DuckStation, melonDS, Azahar (3DS), Eden (Switch), Vita3K, Yaba Sanshiro 2, Flycast and RetroArch with many cores: mGBA, gpSP, Nestopia, FCEUmm, Snes9x, bsnes, Mupen64Plus-Next, Gambatte, Genesis Plus GX, PicoDrive, PCSX ReARMed, Beetle PCE, Beetle VB, FBNeo, NeoCD, Stella, Handy, Opera, blueMSX, VICE, PUAE, DOSBox Pure, ScummVM and more. Intent details for some profiles are best-effort and may need adjusting for your emulator version.

## Settings

User settings are stored in the local database as key/value pairs and edited through the app.

| Key | Purpose |
|---|---|
| `root_rom_path` | Root ROM folder |
| `onboarding_complete` | Set after the first-run wizard |
| `bios_dir_path` | BIOS folder |
| `emulator_<systemId>` | Emulator chosen for a whole system |
| `tgdb_api_key` | TheGamesDB API key |
| `ss_user`, `ss_pass`, `ss_devid`, `ss_devpassword` | ScreenScraper credentials |
| `scrape_thegamesdb`, `scrape_screenscraper` | Which providers are enabled |
| `scrape_boxart`, `scrape_screenshots`, `scrape_fanart`, `scrape_synopsis` | Which assets to fetch |
| `ra_username`, `ra_api_key` | RetroAchievements |
| `webdav_url`, `webdav_user`, `webdav_pass` | Save sync server |
| `sfx_enabled`, `bgm_enabled`, `bgm_path` | Sound |
| `saf_tree_uri` | Folder granted through SAF |

API keys and passwords are stored as plain text in the app's private database. Do not reuse important passwords here; use an app-specific password for WebDAV.

## Where Aion stores things

**Inside your ROM root** (survives reinstalling Aion):

```text
ROMs/
├── <system>/media/covers/<rom name>.jpg    scraped covers
├── <system>/media/videos/<rom name>.mp4    video snaps (yours)
├── <system>/<Game>.m3u                     generated multi-disc playlists
└── .aion/metadata.json                     year, developer, synopsis, keyed by relative path
```

**In the app's private storage** (removed on uninstall):

- The SQLite database `aion_library`: games, favorites, play counts, collections, settings.
- A cover cache, used only when a cover cannot be written to the ROM folder.
- Extracted `.zip` files, as a temporary cache.

Rescanning relinks covers and restores metadata from the ROM folder, so a reinstall followed by a scan brings back everything except favorites, play counts, collections and settings.

## Android permissions

| Permission | Why |
|---|---|
| `INTERNET` | Scraping, achievements, save sync |
| `MANAGE_EXTERNAL_STORAGE` | Scan ROM folders anywhere on the device |
| `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE` (up to Android 10) | Storage on older Android versions |
| `QUERY_ALL_PACKAGES` | The Android Apps tab and emulator install checks |

The app is landscape-only and registers both as a normal launcher app and as a home screen.
