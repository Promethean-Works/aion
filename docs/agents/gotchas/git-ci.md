# Git and CI gotchas

- The pre-commit hook refuses commits on `main` and in the base checkout; work in a worktree (`scripts/new-worktree.sh`).
- `pubspec.lock` conflicts: never hand-merge; take either side and run `flutter pub get`.
- CI must pin the same Flutter version as local (`.fvmrc` or the workflow's `flutter-version`), or analyzer results differ.
- A required check that is skipped counts as missing: keep `ci-ok` as the single required job that depends on the rest.
