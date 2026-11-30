# Decisions

| Date | Decision | Why | Alternatives |
|---|---|---|---|
| 2026-11-29 | Flutter app, agent workflow ported from Athena | Same worktree/PR/handoff discipline | - |
| 2026-11-30 | Android only; prune iOS/web/desktop folders | Launch intents and SAF are Android-specific | iOS + Android |
| 2026-11-30 | Catalogue as bundled JSON asset | No extra dependency | YAML |
| 2026-11-30 | Riverpod + go_router | Common, testable defaults | Bloc, auto_route |
| 2026-11-30 | drift for local DB | Typed, migrations, good for library queries | isar, sqflite |
| 2026-11-30 | Minimum Android API 26 | Reasonable SAF/intent baseline; confirm in spec part 2 | Lower |
| 2026-11-30 | ES-DE definitions are reference only | Licence unchecked; copy nothing | Bundle them |
| 2026-11-30 | Switch emulator forks excluded from default catalogue | Contested legal status | Include |
| 2026-11-30 | Artwork/metadata is a separate spec | Licensing and quota questions need their own design | Part of v1 |
| 2026-11-30 | App is free, open source, Apache-2.0 | Maintainer decision | Commercial/closed |
| 2026-11-30 | Metadata: user-supplied provider credentials in v1, videos out, hash matching after title matching | No secrets in APK; keep v1 small | Proxy backend |
| 2026-11-30 | Catalogue models use plain classes with hand-written `fromJson`, no codegen | Small schema; strict parsing gives path-bearing errors without build_runner | freezed + json_serializable |
| 2026-11-30 | minSdk pinned to 26; emulator packages declared in manifest `<queries>` (test keeps it in sync with the catalogue) | Spec asked to confirm in part 2; package visibility on Android 11+ | flutter default minSdk |
| 2026-11-30 | Launch = catalogue `launch` template (`{path}` `{uri}` `{package}` `{fileName}` placeholders) rendered to an intent; RetroArch adds per-system `cores` | New standalone emulator needs a catalogue entry only | Per-emulator Dart adapters |
| 2026-11-30 | Target Play Store. Library uses SAF only; for RetroArch, Aion derives a real path from the tree URI (external-storage provider) and passes it; RetroArch reads it with its own permission. No `MANAGE_EXTERNAL_STORAGE` in Aion | Play policy restricts all-files access; Aion only passes a string | All files access |
