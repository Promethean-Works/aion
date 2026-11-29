---
name: aion-ui-verify
description: Verifies an Aion UI change by running the app - simulator/emulator/Chrome, screenshots, widget and golden tests, light/dark, small and large screens, text scaling. Use after changing screens, widgets, themes, navigation, or an API the UI uses, before saying "done".
---

# Verify a UI change

Not for docs, comments or test-only changes. Report what you verified, what you couldn't and why, and bugs found.

1. **Tests first:** `flutter test` (add or update a widget test for the new behavior; goldens only where the repo already uses them: `flutter test --update-goldens` only for an intended visual change, and say so).
2. **Run it:** pick the cheapest target that shows the change: `flutter run -d chrome` (fast, web-safe code only), then an iOS simulator / Android emulator (`flutter devices`) for anything platform-specific. Use the Dart MCP server (`launch_app`, `get_app_logs`, `hot_reload`, `get_widget_tree`) when available. Use `--dart-define-from-file=env/dev.json` for config.
3. **Exercise the change as a user:** the happy path, then empty, loading, error and offline states; rotate/resize.
4. **Check across:**
   - light and dark theme;
   - small phone and tablet/wide widths (no overflow: watch the console for `RenderFlex overflowed`);
   - text scale 1.0 and 2.0;
   - TalkBack/VoiceOver labels on new controls (`Semantics`), tap targets ≥ 48dp.
5. **Console:** no new exceptions or "setState called after dispose" in the run logs.
6. **Screenshots:** take them where useful (`flutter screenshot` or the MCP) and attach to the PR body.
7. **Report** each platform actually run. A platform you didn't run is "not verified", not "should work".

Gotchas for this area: `docs/agents/gotchas/flutter.md`.
