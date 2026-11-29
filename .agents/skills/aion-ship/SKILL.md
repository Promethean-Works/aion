---
name: aion-ship
description: Takes an Aion change from "code written" to an open PR with auto-merge - branch, local checks, commit, PR, the CI triage table, and the STATUS handoff. Never waits for CI. Use whenever you are about to commit, push, open or update a pull request, when a CI check failed, or when finishing a task or session.
---

# Ship an Aion change

Follow these steps in order. Run what the diff needs, not everything. Every PR still needs the title check and auto-merge.

## 1. Be on the right branch

```bash
git status -sb
```

- **Always work in your own worktree, never in the base checkout** (it stays on `main`; `scripts/agent-guard.mjs` refuses edits there and the pre-commit hook rejects commits). If you're in the base checkout or a worktree for another task: `scripts/new-worktree.sh <type>/<topic>` and work in the folder it prints.
- Edited in the base checkout by mistake: `git stash`, create the worktree, then `git -C ../worktrees/aion-<topic> stash pop`.
- Types: `feat`, `fix`, `perf`, `docs`, `refactor`, `test`, `build`, `ci`, `chore`, `revert`.

## 2. Run the local checks

```bash
scripts/check.sh --quick   # format, analyze, unit + widget tests, generated-code drift
scripts/check.sh           # also integration tests: before pushing UI/navigation/platform changes
```

Done when it prints "All checks passed". If `build_runner`/`gen-l10n` regenerated files, commit them. `git config core.hooksPath` must print `.githooks` (else set it): it enables the pre-commit guard and the pre-push check.

Also, depending on what changed:
- **Something users see or do:** verify running with `aion-ui-verify` (the `ui-verify` subagent). Required before saying "done". Not for docs/test-only changes.
- **A new dependency:** `flutter pub add`, then add its license to `docs/design/licenses.md`.
- **A design change:** update `docs/design/` and add a row to `docs/design/decisions.md`.

## 3. Review

When the diff changes code (`lib/`, `test/`, `scripts/`, workflows) or is over ~100 lines, have it reviewed first: the `reviewer` subagent (`/review-diff`). Skip for small docs-only diffs. Give it the diff, not your conclusions. Fix what's real; say in the PR body what you didn't fix and why.

## 4. Commit

- Conventional Commit messages (`feat(auth): add biometric login`), explain _why_ in the body.
- Don't touch `CHANGELOG.md`, `version.txt` or `pubspec.lock` by hand.
- Never commit to `main`, never force-push. To bring in `main`: `git merge origin/main`, not a rebase.
- Conflict in `pubspec.lock` or generated files: don't hand-merge. Take either side, run `flutter pub get` / `dart run build_runner build --delete-conflicting-outputs`, commit. Check for markers: `git grep -n '^<<<<<<< '`.

## 5. Open the PR and turn on auto-merge

```bash
git push -u origin HEAD
gh pr create --title "<type>(<scope>): <summary>" --body "<what, why, how it was verified, what wasn't>"
gh pr merge <n> --squash --auto --delete-branch      # always, without asking
```

State in the body what was verified and how (tests, device/simulator, which platforms) and what wasn't. Exceptions to auto-merge: release PRs, and PRs whose base isn't `main`.

## 6. Don't wait for CI

Once the PR is open with auto-merge on, stop: no `gh pr checks --watch`, no polling or sleep loops. Report the PR as open with auto-merge on; say "merged" only after `gh pr view` shows `MERGED`. Failures are handled on "check" (`aion-check-prs`).

```bash
gh pr checks <n>
gh run view <run-id> --log-failed | tail -80
gh pr view <n> --json state,mergeStateStatus,mergedAt
```

| Symptom | Likely cause | Action |
|---|---|---|
| `format` step fails | Unformatted Dart | `dart format .`, commit |
| `analyze` fails only in CI | Different Flutter version than local | Match the version pinned in `.fvmrc`/CI; fix the lint, don't ignore it |
| Generated-code drift | Changed a model/l10n without regenerating | Run the generators, commit |
| Only one OS job fails | Platform-specific code or path | `docs/agents/gotchas/flutter.md` |
| A job was **cancelled** | Runner capacity | `gh run rerun <run-id> --failed` |
| `pr-title` fails | Title isn't `type(scope): summary` | `gh pr edit <n> --title "..."` |
| `BEHIND` / `DIRTY` | `main` moved (often STATUS.md) | `git merge origin/main`, resolve, push |

## 7. Hand off

Follow `aion-handoff`: STATUS/HISTORY updated, gotchas recorded, then report PRs opened (links, auto-merge on), what was verified and what wasn't, and bugs fixed along the way.
