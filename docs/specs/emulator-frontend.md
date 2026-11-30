# Emulator frontend

Status: Approved (2026-11-30, all open questions accepted as recommended)

## Goal

Aion is an Android frontend that organises a user's game library across as many systems as possible (consoles, handhelds, arcade, computers, native Android games) and launches each game in an emulator the user has installed. Aion does no emulation itself.

## Non-goals

- Emulating anything in-process.
- Shipping or downloading ROMs, BIOS files, firmware or keys.
- Installing emulators (v1 only links to their store/project page).
- Cloud sync, accounts, netplay.
- Box-art scraping (second spec).

## Platforms

Android only (launch intents and SAF are Android-specific). The iOS folder was pruned (no web or desktop folders exist).

## Design

Four layers, feature-first under `lib/features/library/` and `lib/core/platform/`:

1. **System registry** (domain). Data-driven catalogue bundled as an asset (`assets/catalogue/systems.json`), parsed into immutable models. Independent of UI so it can be updated without UI changes.
   - `System`: `id`, `name`, `manufacturer`, `extensions[]`, `emulators[]` (ordered refs), `group` (nintendo, sony, sega, arcade, computer, other).
   - `EmulatorEntry`: `id`, `name`, `kind` (`retroarchCore | standalone | pcCompat | streaming | nativeAndroid`), `packageNames[]`, `launch` template, `status` (`stable | experimental | discontinued | unavailable`), `homepage`, `notes`.
   - A system is listed even when no emulator for it is installed.
2. **Emulator adapters** (`lib/core/platform/emulators/`). One interface:
   - `Future<InstallState> detect(EmulatorEntry)`
   - `Future<LaunchResult> launch(EmulatorEntry, GameRef)`
   - Implementations: `RetroArchAdapter` (core + content intent), `StandaloneAdapter` (per-emulator intent template), `PcCompatAdapter`, `StreamingAdapter`, `NativeAndroidAdapter`. New emulator = catalogue entry, plus an adapter only if its launch mechanism is new.
   - Platform channel (Kotlin) behind a Dart interface so it is fakeable in tests.
3. **Library** (data/domain). SAF folder grants per system or one root; scan by extension (plus folder-name hints); local DB (decide in decisions.md) for games, favourites, collections, play history. Per-system and per-game preferred emulator.
4. **UI** (presentation). Systems grid, game list, game detail with "play with…" emulator chooser, settings for folders and emulator preferences. All strings via l10n, colors via theme tokens.

Catalogue content: our own, written from the research in the maintainer's brief. ES-DE definitions are a reference only; copy nothing until its licence is checked and recorded in `docs/design/licenses.md`. Package names and intents must be verified per emulator against its source/docs, not taken from the brief. Contested-legality emulators (Switch forks) are not in the default catalogue.

## Parts (one PR each)

1. **Catalogue models + loader**: `System`/`EmulatorEntry`, JSON schema, loader, ~10 seed systems, unit tests.
2. **Adapter interface + Android detection**: Kotlin channel, `detect`, fakes, tests. Manifest `<queries>` for emulator packages.
3. **Launch**: standalone + RetroArch adapters, verified on a device with two real emulators.
4. **Library scan**: SAF grant, scanner, storage, tests.
5. **Library UI**: systems, games, chooser, settings; `aion-ui-verify`.
6. **v1 catalogue fill**: NES to PS2, PSP, DS, 3DS, N64, Dreamcast, GameCube/Wii, Mega Drive, arcade, DOS, native Android; each entry verified.
7. Later specs: artwork/metadata, PC compat and streaming, remaining systems.

## Acceptance checks

- Catalogue loads and validates in unit tests; an invalid entry fails loudly.
- Adding a catalogue entry for an existing launch kind needs no Dart changes (test).
- With an emulator installed, a game launches in it on a real Android device; with none installed, the UI shows the system and an install hint.
- Scanner assigns files to systems by extension, including ambiguous extensions (e.g. `.bin`, `.iso`) via folder hint.
- Every platform-specific call is behind `lib/core/platform/` and faked in tests.

## Decisions (2026-11-30)

Recorded in `docs/design/decisions.md`: Android only; JSON catalogue; Riverpod + go_router; drift; minimum API 26 (confirm against SAF/intent needs in part 2); ES-DE as reference only; Switch forks excluded by default; artwork/metadata is a separate spec (`game-metadata.md`).

## Decision (2026-11-30, part 4): Play Store target, SAF only

Aion targets the Play Store, so it holds no all-files access. The library is SAF-only. Stable RetroArch appears to launch content only from a real file path (libretro CLI docs; a Foldcade PR reports content URIs work only on nightly builds), so Aion derives a real path from the SAF tree URI (external-storage provider only: `primary:` -> `/storage/emulated/0`, other volumes -> `/storage/<id>`) and passes it; RetroArch reads it with its own permission. Not yet confirmed on a device. Games on other providers have a null path and cannot launch in RetroArch.
