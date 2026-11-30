# Aion status

_Shared handoff log for every coding agent. Update it at the end of each session (see AGENTS.md → Handoff)._

**Current milestone:** M0, project setup (Flutter scaffold, CI, architecture decisions).

Finished work is in `docs/HISTORY.md` (read it only when needed). When you finish something, add a bullet there with the PR number and remove it below.

## In progress

- Spec `docs/specs/emulator-frontend.md` (Android emulator frontend: catalogue, adapters, library) approved. `docs/specs/game-metadata.md` approved. Parts 1 (catalogue, #10) done; part 2 (adapter interface + detection, minSdk 26) is up as a PR. Next: part 3 (launch: standalone + RetroArch adapters, verify on a device with two real emulators). Seed catalogue launch templates are unverified; verify in parts 3 and 6.
- Agent workflow adapted from Athena (AGENTS.md, skills, hooks, scripts). Not yet run end to end: needs a git remote, `flutter create .`, and `gh` auth.

## Next

1. Flutter scaffold exists (`works.promethean.aion`); confirm target platforms, prune unused platform folders, commit it.
2. State management, routing, DB decided (see decisions.md); still decide networking, codegen; fill the TODOs in `.agents/skills/aion-recipes/SKILL.md`.
3. Done: GitHub repo, branch protection and auto-merge (see `docs/agents/tooling.md` → GitHub repo setup). Per clone: `git config core.hooksPath .githooks`.

## Open questions

- Release tooling: release-please (as in Athena) or manual tags? Recommendation: release-please.

## Blockers

None.
