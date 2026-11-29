#!/usr/bin/env bash
# Start a new agent task on its own worktree + feature branch from origin/main,
# leaving the base checkout on main (see AGENTS.md -> Git workflow). Usage:
#   scripts/new-worktree.sh <type>/<topic>
# Creates ../worktrees/aion-<topic> (next to the base checkout) on branch <type>/<topic>.
set -euo pipefail

if [ $# -ne 1 ]; then
  echo "usage: $0 <type>/<topic>   (example: $0 feat/login-screen)" >&2
  exit 1
fi

branch="$1"
case "$branch" in
  */*) ;;
  *) echo "error: branch must be type/topic (e.g. feat/foo, fix/bar)" >&2; exit 1 ;;
esac
topic="${branch#*/}"
topic="${topic//\//-}"

base="$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")"
cd "$base"

worktree_dir="$(cd .. && pwd)/worktrees/aion-$topic"
[ -e "$worktree_dir" ] && { echo "error: worktree dir already exists: $worktree_dir" >&2; exit 1; }

echo "==> creating worktree at $worktree_dir on $branch from origin/main"
git fetch origin
mkdir -p "$(dirname "$worktree_dir")"
git worktree add "$worktree_dir" -b "$branch" origin/main

echo
echo "==> work in $worktree_dir, then run: flutter pub get"
echo "==> after the PR merges: scripts/clean-worktrees.sh --yes"
