# AION — Specification

AION is a controller-first Android emulator frontend / HOME launcher written in Flutter (Dart only, no custom native code).
Target: landscape Android gaming handhelds (Odin, Retroid, etc.), 1920x1080 reference layout.

The original source is [original-spec.pdf](original-spec.pdf). These files are the working, organized version of it.
Mockups live in [images/](images/).

| File | Contents |
|---|---|
| [01-architecture.md](01-architecture.md) | Stack, project layout, dependencies, build order |
| [02-data-config.md](02-data-config.md) | Drift schema, settings keys, `systems.json` / `emulators.json` schemas |
| [03-services.md](03-services.md) | Scanner (+m3u), launcher, scraper, save sync, SAF, BIOS, RetroAchievements |
| [04-input-widgets-theme.md](04-input-widgets-theme.md) | Gamepad focus model, shared widgets, theme, key mapping |
| [05-screens.md](05-screens.md) | Every screen with its mockups, behaviour, bindings |
| [06-android-platform.md](06-android-platform.md) | Manifest, permissions, HOME launcher mode, intents |
| [07-testing-roadmap.md](07-testing-roadmap.md) | Golden tests, known issues in the source spec, future features |

Mockups come in pairs (`-a` / `-b`) where the source had two generations; **`-b` is the preferred visual target** when they differ
(the `-a` set has heavier cyan glow and sometimes different layouts).
Mockups are AI-generated concept art: they contain garbled text (e.g. "Configured subfolders, configured subfolders",
"Select the root directory to persist nost storage"). Treat them as layout/mood references, not copy.
