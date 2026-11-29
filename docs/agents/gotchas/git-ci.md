# Git and CI gotchas

- The pre-commit hook refuses commits on `main` and in the base checkout; work in a worktree (`scripts/new-worktree.sh`).
- `pubspec.lock` conflicts: never hand-merge; take either side and run `flutter pub get`.
- CI must pin the same Flutter version as local (`.fvmrc` or the workflow's `flutter-version`), or analyzer results differ.
- A required check that is skipped counts as missing: keep `ci-ok` as the single required job that depends on the rest.
- Git hooks export `GIT_DIR` (and friends). Flutter finds its own version through git, so under a hook it reports SDK `0.0.0-unknown` and `pub get` fails on every package that needs a minimum Flutter version. `scripts/pre-push.sh` unsets them before running `check.sh`; do the same in any new hook that runs Flutter.
