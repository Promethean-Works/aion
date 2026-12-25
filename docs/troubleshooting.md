# Troubleshooting and FAQ

## My games do not show up

- Check that the ROM root is set in Settings and that each system has its own subfolder directly inside it.
- Folder names must match an alias for the system. Open **System Folder Mapping & Launcher Mode** to see whether each folder is **FOUND** or **NOT FOUND**, and edit the names if yours differ.
- The file extension must be one the system supports. Compressed or unusual formats are skipped.
- Hidden files (names starting with a dot) are ignored.
- Rescan from Settings after adding files.

## Aion cannot read my storage

Grant **All files access**: Android Settings, Apps, Aion, Permissions, then allow management of all files. For an SD card that is still unreachable, use the [SAF manager](user-guide.md#scoped-storage-saf-manager).

## An emulator shows MISSING but it is installed

Aion detects emulators by package name. If your build uses a different package (a gold or fork build, for example), add or edit its profile in `emulators.json` and add the package to `<queries>` in the manifest, then rebuild. Android 11 and newer hide apps that are not declared there.

## An emulator shows MISSING on Windows, Linux or macOS

Aion looks for the program in the folders listed in its profile and on your `PATH`. If yours is somewhere else, open **Settings**, press **A** on the emulator and choose **Choose program…** (on macOS, pick the `.app`). Flatpak builds can only read folders they were granted access to, so a Flatpak emulator may not see your ROM folder.

## The game does not start, or the emulator opens to its menu

Launch intents differ by emulator and version. Check the profile's `activity` and `extras` in `emulators.json` against your emulator's documentation. For RetroArch, make sure the core in the `LIBRETRO` extra is installed and the path matches your device. Try a different core or emulator from the game's page.

## "Archives are not supported"

Only `.zip` is extracted. Extract 7z and rar files yourself, or use a format your emulator reads directly (`.chd` and `.rvz` are good choices).

## Covers are not downloading

- Make sure an API key is saved under **API Keys** and the provider is enabled.
- The scraper needs a network connection and, while running, shows a notification. Some devices stop background work aggressively; exclude Aion from battery optimization.
- Without an API key you get a placeholder preview only.
- Use **Manual Match** (**X**) for titles that are not recognized.
- You can place images in `<system>/media/covers/` yourself.

## A BIOS shows MD5 MISMATCH

The file is a different dump or revision than the one Aion expects, or is corrupt. Replace it with a correct dump.

## Controller buttons are swapped or wrong

Open the **Controller & Hotkey Mapper** and switch the face button layout. Use the input tester to see what your pad reports. Pairing is done in Android's Bluetooth settings (available from the system menu).

## The stick drifts or is too sensitive

Change the **Analog Deadzone** in the Controller & Hotkey Mapper (35% to 75%).

## FAQ

**Does Aion include games or BIOS files?**
No. Bring your own legally obtained files.

**Does it include emulators?**
No. Aion launches emulators you install and helps with cores and BIOS files.

**Where do I get it?**
There is no public release yet. Build it from source ([Getting started](getting-started.md)) and follow the [GitHub repository](https://github.com/PrometheanForgeStudio/aion).

**Does it need internet?**
Only for scraping, RetroAchievements and save sync. Playing and browsing work offline.

**Does it work on a phone or TV?**
It runs on any Android device but is designed for landscape handhelds and gamepads.

**Is my data uploaded anywhere?**
No, except what you configure yourself: scraper lookups (game titles go to your chosen provider), RetroAchievements sync, and the WebDAV server you point it at.

**Why "Aion"?**
In Greek myth, Aion is the god of unbounded, cyclical time, drawn as a youth inside a ring or as the serpent that bites its own tail. A game library is like that: you finish a game and years later start it again.
