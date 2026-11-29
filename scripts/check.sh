#!/usr/bin/env bash
# The checks CI runs. Usage: scripts/check.sh [--quick] [--strict]
#   --quick   skip integration tests
#   --strict  fail (instead of skip) when a tool is missing
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1

quick=0; strict=0
for a in "$@"; do case "$a" in --quick) quick=1 ;; --strict) strict=1 ;; *) echo "unknown option: $a" >&2; exit 2 ;; esac; done

failed=(); skipped=()
step() { # name command...
  local name="$1"; shift
  echo "==> $name"
  if "$@"; then echo "    ok"; else echo "    FAILED: $name"; failed+=("$name"); fi
}
need() { command -v "$1" >/dev/null 2>&1 || { echo "==> skip $2 ($1 not installed)"; skipped+=("$2"); return 1; }; }

if [ ! -f pubspec.yaml ]; then
  echo "no pubspec.yaml yet (run: flutter create .); only repo checks run"
else
  if need flutter "flutter checks"; then
    step "pub get" flutter pub get
    step "format" dart format --output=none --set-exit-if-changed lib test integration_test 2>/dev/null
    step "analyze" flutter analyze --fatal-infos
    if [ -d test ]; then step "unit + widget tests" flutter test; fi
    if grep -q build_runner pubspec.yaml; then
      step "codegen" dart run build_runner build --delete-conflicting-outputs
      step "codegen drift" git diff --exit-code -- '*.g.dart' '*.freezed.dart'
    fi
    if [ -f l10n.yaml ]; then
      step "l10n" flutter gen-l10n
      step "l10n drift" git diff --exit-code -- lib/l10n
    fi
    if [ "$quick" = 0 ] && [ -d integration_test ]; then
      echo "==> integration tests need a device: run 'flutter test integration_test -d <device>' (CI runs them)"
    fi
  fi
fi

if need node "agent-guard self-test"; then step "agent-guard" node scripts/agent-guard.mjs --self-test; fi
if need shellcheck "shellcheck"; then step "shellcheck" shellcheck scripts/*.sh .githooks/*; fi

echo
[ ${#skipped[@]} -gt 0 ] && echo "Skipped: ${skipped[*]}"
if [ ${#failed[@]} -gt 0 ]; then echo "FAILED: ${failed[*]}"; exit 1; fi
if [ "$strict" = 1 ] && [ ${#skipped[@]} -gt 0 ]; then echo "--strict: skipped steps count as failures"; exit 1; fi
echo "All checks passed"
