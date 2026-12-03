# 08: Cross-platform (draft)

Status: proposal. The types exist in `lib/platform/` and `lib/library/` but are not wired in yet.

## Two seams

| Interface | File | Android | Desktop |
| --- | --- | --- | --- |
| `EmulatorLauncher` | `lib/platform/emulator_launcher.dart` | intents + `installed_apps` (today's `AndroidEmulatorLauncherService`) | find executable, `Process.start` |
| `LibrarySource` | `lib/library/library_source.dart` | ROMs, Android apps, GameNative | ROMs, Steam, Epic, GOG |

`resolveEmulator` is pure and now lives next to the interface.

## `emulators.json`

Shared fields stay at the top level. Launch details move under `platforms`.

```json
{
  "id": "dolphin_gc",
  "displayName": "Dolphin Emulator",
  "systemIds": ["gc"],
  "platforms": {
    "android": {
      "packageName": "org.dolphinemu.dolphinemu",
      "intentAction": "android.intent.action.MAIN",
      "activity": "org.dolphinemu.dolphinemu.ui.main.MainActivity",
      "extras": { "AutoStartFile": "{file.path}" }
    },
    "windows": {
      "executable": "Dolphin.exe",
      "searchPaths": ["%LOCALAPPDATA%\\Dolphin Emulator", "C:\\Program Files\\Dolphin"],
      "args": ["--batch", "--exec={file.path}"],
      "downloadUrl": "https://dolphin-emu.org/download/"
    },
    "linux": {
      "flatpak": "org.DolphinEmu.dolphin-emu",
      "executable": "dolphin-emu",
      "args": ["--batch", "--exec={file.path}"]
    },
    "macos": {
      "macApp": "Dolphin",
      "executable": "Dolphin",
      "args": ["--batch", "--exec={file.path}"]
    }
  }
}
```

Rules:
- A profile without `platforms` is the legacy flat Android format and parses as Android only, so profiles migrate one at a time.
- A profile with no entry for the running platform is hidden there.
- `args` is a list: one item is one argv entry, so paths with spaces need no quoting. Tokens: `{file.path}`, `{file.dir}`, `{home}` (the user's home folder).
- Executable lookup order: user-set path (Settings), Flatpak (Linux), `searchPaths`, `PATH`.
- Desktop argument lists above are examples and must be checked against each emulator's CLI before shipping.

## Not in this draft
- `EmulatorProfile` still holds the flat Android fields. The next step is to give it `Map<String, LaunchSpec> launch` from `parseLaunchSpecs`.
- The `Games` table is keyed on `filePath`. Store games need `sourceId` and `externalId` columns plus a migration.
- The existing `AndroidEmulatorLauncherService` should implement `EmulatorLauncher` unchanged in behavior.

## Store libraries (Steam, Epic, GOG)

`LibrarySyncService` (`lib/library/library_sync_service.dart`) runs each supported `LibrarySource` and reconciles the `Games` table, like Playnite's library plugins. It runs when the library screen opens.

| Source | Platforms | Detection (local files only, no login) | Launch |
| --- | --- | --- | --- |
| `SteamSource` | Windows, Linux, macOS | `libraryfolders.vdf` + `appmanifest_*.acf` | `steam://rungameid/<id>` |
| `EpicSource` | Windows, macOS | `Data/Manifests/*.item` | `com.epicgames.launcher://apps/<name>?action=launch&silent=true` |
| `GogSource` | Windows | registry `GOG.com\Games` | the game's own executable |

Sync rules:
- New games are inserted. Known games (matched by source and external id) keep favorites, play counts, collections and scraped metadata.
- Games a source stops reporting are flagged `isInstalled = false`, not deleted, and are hidden from the library. They return intact after a reinstall.
- A source whose scan throws is left untouched, so a failure never looks like an uninstall.
- ROM scans only delete `roms` rows.
- Store games use the tabs `steam`, `epic`, `gog` (`storeSystems`), no emulator, and a synthetic `filePath` of `<source>:<externalId>`.

Not implemented: itch.io, EA app, Ubisoft Connect, Xbox/Microsoft Store, Battle.net, Heroic/Legendary, GameNative; owned-but-not-installed games (needs store login); a manual "Sync now" button and per-source enable switches.
