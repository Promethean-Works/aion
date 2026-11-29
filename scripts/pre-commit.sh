#!/usr/bin/env bash
# Git pre-commit hook: scans staged changes for secrets (gitleaks, when installed), forbids
# committing to main/master and committing from the base checkout. Every task gets its own
# worktree on a feature branch (AGENTS.md → Git workflow).
set -uo pipefail

if [ "${AION_ALLOW_MAIN_COMMIT:-0}" = 1 ]; then
  echo "pre-commit: AION_ALLOW_MAIN_COMMIT=1, skipping branch/worktree checks"
  exit 0
fi

cd "$(git rev-parse --show-toplevel)" || exit 1

if command -v gitleaks >/dev/null 2>&1; then
  if ! gitleaks git --pre-commit --staged --redact --no-banner --log-level warn .; then
    echo "pre-commit: ERROR: gitleaks found a secret in the staged changes (above)."
    echo "Remove it (use --dart-define-from-file with a git-ignored env/*.json). False positive: add an allowlist to .gitleaks.toml."
    exit 1
  fi
else
  echo "pre-commit: gitleaks not installed, secret scan skipped (brew install gitleaks)"
fi

branch=$(git symbolic-ref --short HEAD 2>/dev/null || true)
git_dir=$(cd "$(git rev-parse --git-dir)" && pwd -P)
common_dir=$(cd "$(git rev-parse --git-common-dir)" && pwd -P)

fix_hint() {
  echo "Move your changes to a worktree instead:"
  echo "  git stash"
  echo "  git fetch origin && git worktree add ../worktrees/aion-<topic> -b <type>/<topic> origin/main"
  echo "  git -C ../worktrees/aion-<topic> stash pop"
  echo "Skip once (emergency only): AION_ALLOW_MAIN_COMMIT=1 git commit ..."
}

case "$branch" in
  main|master)
    echo "pre-commit: ERROR: committing directly to '$branch' is not allowed."
    fix_hint
    exit 1
    ;;
esac

if [ -n "$branch" ] && [ "$git_dir" = "$common_dir" ]; then
  echo "pre-commit: ERROR: committing in the base checkout is not allowed (branch '$branch')."
  echo "The base checkout stays on main; every task works in its own git worktree."
  fix_hint
  exit 1
fi
exit 0
