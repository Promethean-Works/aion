# User guide

A tour of every screen. Button names are for a standard gamepad; see [Controls](controls.md) for the full map.

## Library

The home screen. A tab bar along the top shows **All Games**, one tab per system that has games, and **Android Apps**. Switch tabs with **L1/R1**.

- Games are shown as a grid of covers. Each card can show a platform badge and a heart if the game is a favorite.
- Games with several discs appear once, as a single `.m3u` entry.
- Press **X** to search, **A** to open a game, **Y** to favorite it, **SELECT** for the system menu and **START** for Settings.
- An empty library prompts you to scan.

Appearance options (grid density, badges, theme) are covered under [Theme & Appearance](#theme--appearance).

## Game detail

Opens with **A** from the library. It shows a blurred cover backdrop, the box art, system, title, release year, developer, how many times you have played, and the synopsis. If the game has a video snap, it plays here (see [Video snaps](#video-snaps)).

- **Play Game** launches the game in its emulator.
- **Emulator / core** shows the resolved emulator and lets you change it. The dialog offers two scopes: **This game only**, or **Apply to all *system* games**. You can also clear a game's override.
- The heart toggles favorite.

If the emulator is not installed, Aion tells you and offers its download page or, if another installed emulator supports the system, to switch to that one.

### How the emulator is chosen

1. The game's own override, if set.
2. Otherwise the choice you made for the whole system, if any.
3. Otherwise the system's default in `systems.json`.

RetroArch entries are separate profiles per core (for example *RetroArch (mGBA Core)*), so choosing a core is the same as choosing an emulator.

### Zipped ROMs

For emulators that cannot read archives, Aion extracts `.zip` files to a cache folder before launching. Only `.zip` is supported. 7z and rar must be extracted by hand. Profiles marked `readsZip` are given the archive untouched.

## Settings & Library Manager

Press **START** in the library.

- **Select Root ROMs Directory.** Choose the folder that holds your system folders.
- **Rescan All Configured Systems.** Scans recursively, drops tags such as `(USA)` or `[!]` from titles, groups multi-disc games and removes entries whose files no longer exist.
- **System Folder Mapping & Launcher Mode.** Lists each system with its default emulator and supported extensions, and whether its folder was found. Press **A** to edit the folder names for a system (comma separated).
- **Configured Emulators.** Each emulator shows **INSTALLED** or **MISSING**. On Windows, Linux and macOS, press **A** on an emulator to see which program Aion will launch. **Choose program…** lets you pick the emulator's executable (on macOS, its `.app`), **Use automatic detection** goes back to searching, and **Download page** opens the emulator's site. The picker is the system file dialog, so it needs a mouse or keyboard.
- **Tools.** Links to the scraper, controller mapper, core and BIOS manager, achievements, collections, appearance and cloud save sync.

### Multi-disc games

If a folder has files like `Game (Disc 1).chd` and `Game (Disc 2).chd`, Aion writes `Game.m3u` listing them in disc order, and shows only the playlist. It recognizes `Disc`, `Disk` and `CD` followed by a number, optionally with `of N`, in parentheses or brackets. A game with only one disc is left alone.

## Artwork & Metadata Scraper

Fetches covers, year, developer and synopsis.

1. Press **Y** to open **API Keys** and enter credentials:
   - **TheGamesDB**: a free API key from thegamesdb.net.
   - **ScreenScraper**: your ScreenScraper user and password, plus the developer ID and password issued by screenscraper.fr. ScreenScraper support is implemented but has not been verified against the live service.
2. In the scraper settings pick the provider(s) and the assets you want (box art, screenshots, fan art, synopsis).
3. Press **A** to start. The scraper processes games that have no cover yet.

Key behaviors:

- It runs as a **background job** with a persistent notification, resumes from a checkpoint after the app is closed, and needs a network connection.
- A cover that fails to download does not stop the run.
- Results are saved inside your ROM folder (see [storage](configuration.md#where-aion-stores-things)), so a reinstall keeps them.
- Press **X** for **Manual Match** to search by hand when a title is not recognized.
- Without any API key, the scraper only shows a placeholder preview and fetches nothing.

You can also add covers yourself: put images in `<system>/media/covers/` named after the ROM file. Aion also finds covers in `covers`, `images` and `boxart` folders, as `png`, `jpg`, `jpeg` or `webp`.

## Core & BIOS Manager

- **System BIOS Verification.** Checks the BIOS files each system needs by MD5 and reports **VERIFIED**, **MD5 MISMATCH** or **MISSING**. Press **A** to verify and **X** to scan the BIOS folder.
- **Libretro Cores.** Lists the RetroArch cores that your emulator profiles use.

The default BIOS folder is `/storage/emulated/0/RetroArch/system`. Aion never downloads BIOS files.

## Collections

Four collections exist from the start: **Favorites**, **Recently Played**, **Backlog** (never played) and **Full Library**. Opening one filters the library to it.

Press **Y** to create your own playlist, and add games to it from the add-to-collection dialog. Collections are stored in the local database.

## Theme & Appearance

- **Layout Mode**: Cover Grid, Carousel or Compact List.
- **Grid Density**: number of columns.
- **Theme Palette** and **Color Theme**: accent color and base theme.
- **Show Box Art Badges**: platform chips on covers.
- **UI Sound Effects**, **Background Music** and **Choose Music File**.

Press **Y** to reset the theme. Changes apply live and are saved.

| Base theme | Background |
|---|---|
| Midnight | `#0B0F19` |
| OLED Black | `#000000` |
| Slate | `#161A1F` |
| Plum | `#130E1C` |
| Forest | `#0A130F` |

Accent colors: Midnight Cyan `#38BDF8` (default), Neon Violet `#A855F7`, Emerald Handheld `#10B981`, Crimson Arcade `#F43F5E`.

### Sound

Sound effects are generated in code, so no audio files are needed. Background music plays a file you choose and pauses when Aion leaves the foreground.

### Video snaps

Place `.mp4` previews in `<system>/media/videos/`, named after the ROM. Aion also looks in `videos`, `snaps` and `media/snaps`. They play on the game detail screen.

## RetroAchievements & Stats

Enter your RetroAchievements username and web API key. **Y** syncs your profile and shows your points. Stat tiles show total launches, mastered games and indexed titles. The per-game progress list is limited; see the [roadmap](development.md#known-limitations).

## Cloud Save & State Sync

Backs up emulator save folders to a **WebDAV** server you control.

1. Enter the server URL, username and an app password.
2. Press **A** on a folder to zip it and upload it as `aion_save_<name>.zip`.

Built-in folders: RetroArch (`/storage/emulated/0/RetroArch/saves`), PPSSPP (`/storage/emulated/0/PSP/SAVEDATA`) and Dolphin (`/storage/emulated/0/dolphin-emu/GC`). Only upload (push) is implemented; restoring is manual. The WebDAV password is stored unencrypted in the local database.

## Controller & Hotkey Mapper

Shows a live input tester, the current hotkeys, the analog deadzone and the face button layout (Xbox or Nintendo). See [Controls](controls.md).

## Scoped Storage (SAF) Manager

For storage that "All files access" cannot reach, such as some SD cards, grant a folder through Android's Storage Access Framework. Aion keeps the permission and lists the ROMs it finds with their `content://` URIs. Scanning SAF folders into the main library is not complete yet.

## Android Apps

The **Android Apps** tab lists installed launchable apps. **A** launches one and **Y** opens its App Info.

## System menu

Press **SELECT**. It links to favorites and collections, the scraper, the controller mapper, Wi-Fi settings and Bluetooth settings (both open Android settings), and the other tools. Device reboot and sleep are not possible from an app without special permissions, so they are not offered.
