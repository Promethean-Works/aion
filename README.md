<p align="center">
  <img src="site/assets/aion-logo-dark.png" alt="Aion logo: an ouroboros around the word AION" width="160">
</p>

<h1 align="center">Aion</h1>

<p align="center">
  <strong>Every game. One endless library.</strong><br>
  A controller-first Android launcher for the games you emulate.
</p>

<p align="center">
  <a href="https://promethean-works.github.io/aion/">Website</a> ·
  <a href="docs/README.md">Documentation</a> ·
  <a href="docs/getting-started.md">Getting started</a> ·
  <a href="docs/troubleshooting.md">Troubleshooting</a>
</p>

<p align="center">
  <a href="https://github.com/Promethean-Works/aion/actions/workflows/pages.yml"><img src="https://github.com/Promethean-Works/aion/actions/workflows/pages.yml/badge.svg?branch=main" alt="Pages"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/Promethean-Works/aion" alt="License: Apache-2.0"></a>
  <a href="https://github.com/Promethean-Works/aion/stargazers"><img src="https://img.shields.io/github/stars/Promethean-Works/aion?style=social" alt="GitHub stars"></a>
</p>

<p align="center">⭐ <strong>Like it? <a href="https://github.com/Promethean-Works/aion">Star Aion on GitHub</a>.</strong> It helps other people find the project.</p>

> **Status: in development.** Aion has no public release yet. This repository is the source; you build it yourself for now.

![The Aion library: a grid of game covers, system tabs along the top and controller hints along the bottom](site/assets/library.png)

## What is Aion?

Aion is a frontend for the emulators you already use on Android. It indexes your ROM folders, fetches covers and metadata, and launches each game in the right emulator. Everything is reachable from a gamepad, so it works on handhelds (Odin, Retroid and similar) and on a TV with a controller.

It does **not** include games, BIOS files or emulators. Bring your own, legally obtained.

## Features

- **Controller first.** Shoulder buttons switch systems, **A** opens details, **Y** favorites. Button hints stay on screen.
- **52 systems and 46 emulator profiles** preconfigured, from NES to Switch, defined in editable JSON.
- **Emulator choice per system or per game.** Pick a default for a whole system, then override a single game that runs better elsewhere.
- **ROM scanner.** Recursive scan, region/revision tags stripped from titles, multi-disc games grouped into an `.m3u` playlist automatically.
- **Artwork scraper.** Covers and metadata from TheGamesDB or ScreenScraper, run as a background job that survives the app being closed and keeps going if one download fails.
- **Your files stay yours.** Covers and metadata are written next to your ROMs, so the library survives a reinstall.
- **Cores and BIOS.** See which BIOS files each system needs and verify them by MD5, before a game fails to start.
- **Collections.** Favorites, Recently Played and Backlog are built in; create your own playlists on top.
- **RetroAchievements and stats.** Connect a profile and see launches, mastered games and indexed titles.
- **Save backup.** Push emulator save folders to your own WebDAV server as a zip.
- **Android apps** appear in the same library, next to your games.
- **Home launcher.** Can be set as the default Android home screen.
- **Themes.** Five base themes and four accent colors, changed live, with adjustable grid density and optional platform badges.
- **Sound and video.** Optional UI sounds, background music and video snap previews.

More detail on each is in the [user guide](docs/user-guide.md).

## Quick start

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel, Dart 3.14 or newer) and an Android device or emulator.

```sh
git clone git@github.com:Promethean-Works/aion.git
cd aion
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # only if you change the database schema
flutter run                                                # with a device connected
```

On first launch Aion walks you through three steps: grant storage access, pick your ROMs folder, check which emulators are installed. See [Getting started](docs/getting-started.md) for the folder layout Aion expects.

## ROM folder layout

Point Aion at one root folder with one subfolder per system:

```text
ROMs/
├── ps2/            Gran Turismo 4.iso
├── gba/            Metroid Fusion.gba
├── psx/            Final Fantasy VII (Disc 1).chd
│                   Final Fantasy VII (Disc 2).chd   → grouped into Final Fantasy VII.m3u
├── snes/
│   └── media/covers/   (covers are saved here by the scraper)
└── .aion/metadata.json (year, developer and synopsis, saved by the scraper)
```

Folder names are matched case-insensitively against the aliases in [`assets/config/systems.json`](assets/config/systems.json) (for example `snes`, `sfc` and `superfamicom` all map to Super Nintendo).

## Documentation

| Guide | What is in it |
|---|---|
| [Getting started](docs/getting-started.md) | Install, first run, folder layout, first scan |
| [User guide](docs/user-guide.md) | Every screen and feature |
| [Controls](docs/controls.md) | Button map for every screen |
| [Configuration](docs/configuration.md) | `systems.json`, `emulators.json`, settings keys, where files are stored |
| [Development](docs/development.md) | Architecture, building, testing, contributing |
| [Troubleshooting](docs/troubleshooting.md) | Common problems and fixes, FAQ |
| [Specification](docs/spec/README.md) | The original design specification and mockups notes |

The same documentation is available on the [website](https://promethean-works.github.io/aion/docs.html).

## Tech

Flutter and Dart only, with no custom native code. State is managed with Riverpod, the library lives in SQLite through Drift, and emulators are launched through Android intents. See [Development](docs/development.md).

## Contributing

Issues and pull requests are welcome. Run `flutter analyze` and `flutter test` before opening a pull request, and see [Development](docs/development.md#contributing) for conventions, including how to add a system or emulator without writing any Dart.

## Support

If Aion saves you time, you can [buy Promethean Works a pizza](https://buymeacoffee.com/prometheanworks).

## Credits and licenses

Aion is made by [Promethean Works](https://promethean-works.github.io/website/) and is licensed under the Apache License 2.0 ([text](LICENSE)). Headings use Libre Baskerville, licensed under the SIL Open Font License ([text](assets/fonts/LibreBaskerville-OFL.txt)). Game metadata comes from [TheGamesDB](https://thegamesdb.net/) and [ScreenScraper](https://www.screenscraper.fr/); achievements from [RetroAchievements](https://retroachievements.org/). All trademarks belong to their owners; Aion is not affiliated with any emulator or console maker.
