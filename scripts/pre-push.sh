#!/usr/bin/env bash
# Git pre-push hook: runs scripts/check.sh --quick when the push touches Dart/Flutter files.
# Skip once: git push --no-verify (or AION_SKIP_CHECKS=1 git push).
set -uo pipefail

[ "${AION_SKIP_CHECKS:-0}" = 1 ] && { echo "pre-push: AION_SKIP_CHECKS=1, skipping checks"; exit 0; }

cd "$(git rev-parse --show-toplevel)" || exit 1
ZERO=0000000000000000000000000000000000000000

changed=""
while read -r _local_ref local_sha _remote_ref remote_sha; do
  [ "$local_sha" = "$ZERO" ] && continue
  if [ "$remote_sha" != "$ZERO" ] && git cat-file -e "$remote_sha" 2>/dev/null; then
    base="$remote_sha"
  else
    base=$(git merge-base "$local_sha" origin/main 2>/dev/null || true)
  fi
  if [ -n "$base" ]; then changed+=$(git diff --name-only "$base" "$local_sha")$'\n'; else changed+=$'lib/\n'; fi
done

if grep -qE '(^lib/|^test/|^integration_test/|^pubspec\.|^analysis_options\.yaml|\.dart$|\.arb$)' <<<"$changed"; then
  echo "pre-push: running scripts/check.sh --quick (skip with git push --no-verify)"
  exec env -u GIT_DIR -u GIT_WORK_TREE -u GIT_INDEX_FILE scripts/check.sh --quick
fi
exit 0
