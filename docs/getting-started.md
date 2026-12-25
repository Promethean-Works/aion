# Getting started

## Requirements

- An Android device, ideally a landscape handheld or a phone/tablet with a gamepad. Aion runs in landscape only.
- At least one emulator installed (see [supported emulators](configuration.md#emulator-profiles)).
- Your own ROM files, and BIOS files for systems that need them.
- To build from source: the [Flutter SDK](https://docs.flutter.dev/get-started/install), stable channel, with Dart 3.14 or newer.

## Build and install

Aion has no public release yet, so build it from source:

```sh
git clone git@github.com:PrometheanForgeStudio/aion.git
cd aion
flutter pub get
flutter run            # debug build on a connected device
flutter build apk      # or produce an APK to sideload
```

The generated database code (`lib/database/app_database.g.dart`) is committed. Regenerate it only after changing the schema:

```sh
dart run build_runner build --delete-conflicting-outputs
```

## Organize your ROMs

Create **one root folder** with **one subfolder per system**. Subfolder names are matched case-insensitively against the aliases in `systems.json`:

| System | Accepted folder names |
|---|---|
| PlayStation 2 | `ps2`, `playstation2` |
| PlayStation | `psx`, `ps1`, `playstation` |
| Super Nintendo | `snes`, `sfc`, `superfamicom` |
| Nintendo GameCube | `gc`, `gamecube` |
| Game Boy Advance | `gba` |

The full list of 52 systems and their aliases is in [`assets/config/systems.json`](../assets/config/systems.json). Files are only indexed if their extension is supported by that system (for example `.sfc`, `.smc` for SNES), and `.m3u` playlists are always accepted.

```text
ROMs/
├── ps2/
├── psx/
├── snes/
└── gba/
```

Aion adds `media/` folders (covers) inside each system folder and a hidden `.aion/` folder at the root when you scrape. See [where files are stored](configuration.md#where-aion-stores-things).

## First launch

The onboarding wizard has three steps. Use the gamepad: **A** to confirm.

1. **Storage access.** Grant "All files access". On Android 11 and newer this opens a system settings page where you switch the permission on for Aion.
2. **ROMs folder.** Pick your root folder. Aion remembers it.
3. **Emulator check.** Aion scans your folders, shows how many games it found, and lists which emulators are installed. Choose **Launch AION Library** to finish.

You can repeat any of this later from **Settings** (press **START** in the library).

## Install emulators

Aion launches emulators; it does not bundle them. Open **Settings** to see each configured emulator marked **INSTALLED** or **MISSING**. Some profiles carry a download link. Install the ones you need from their official sources.

RetroArch-based profiles also need the matching libretro **core** and, for some systems, **BIOS** files. The **Core & BIOS Manager** checks these. See the [user guide](user-guide.md#core--bios-manager).

## Get covers

From the system menu (**SELECT**) open **Artwork & Metadata Scraper** and start a scrape. You will need a free API key for TheGamesDB, or ScreenScraper credentials. Details are in [the scraper guide](user-guide.md#artwork--metadata-scraper).

## Play

Pick a system with **L1/R1**, move to a game, press **A** for its page, then **Play Game**. Press **Y** on a game to favorite it. The emulator or core can be changed on the game's page.

## Make Aion your home screen (optional)

Aion registers itself as an Android home launcher. In Android's settings, choose Aion as the default home app, and the Home button will return to the library. The **System Folder Mapping & Launcher Mode** screen in Settings also lists each system's folders.
