# Commands

| Do | Command |
|---|---|
| Dependencies | `flutter pub get`, `flutter pub add <pkg>` |
| Format | `dart format .` |
| Analyze | `flutter analyze --fatal-infos` |
| One test | `flutter test test/path_test.dart` / `-n "name"` |
| All checks | `scripts/check.sh --quick` (`--strict` fails on skips) |
| Codegen | `dart run build_runner build --delete-conflicting-outputs` |
| Localization | `flutter gen-l10n` |
| Run | `flutter run -d chrome --dart-define-from-file=env/dev.json` |
| Devices | `flutter devices` |
| Integration tests | `flutter test integration_test -d <device>` |
| New task worktree | `scripts/new-worktree.sh <type>/<topic>` |
| Clean merged worktrees | `scripts/clean-worktrees.sh --yes` |
- Regenerate launcher icons from `assets/icon/*.svg`: `scripts/gen-icons.sh` (needs Google Chrome and macOS `sips`).
