---
name: aion-check-prs
description: Checks Aion's open pull requests - CI, auto-merge, merge conflicts - fixes failures on the PR branch and reports what merged and what didn't. One pass, never waiting on running checks. Use when the maintainer says "check", "check now" or "check the PRs".
---

# Check the PRs

1. List them: `gh pr list --state open --json number,title,headRefName,autoMergeRequest,mergeStateStatus`. Skip release PRs (the maintainer merges those).
2. For each PR:
   - `gh pr checks <n>`; for a failure, `gh run view <run-id> --log-failed | tail -80`. The triage table is in `aion-ship` (step 6) and `docs/agents/gotchas/git-ci.md`.
   - Fix it in that PR's worktree (`git worktree list`; create one from the PR branch if needed: `git worktree add ../worktrees/aion-<topic> <branch>`). Never fix on `main`.
   - Behind `main` or conflicting: `git merge origin/main` (no rebase; force pushes are blocked). Regenerate `pubspec.lock`/generated files, don't hand-merge.
   - Auto-merge off on a PR to `main`: `gh pr merge <n> --squash --auto --delete-branch`.
3. One pass only: read each PR's state as it is now, fix what failed, and report. Never wait for running checks, even when asked to "keep observing": report them as pending; the maintainer checks again later.
4. Report per PR: merged / waiting (on what) / failing (why, what you pushed). Never say merged without seeing `MERGED` in `gh pr view <n> --json state`. After a merge, remove its worktree and move its STATUS item to HISTORY (`aion-handoff`).
