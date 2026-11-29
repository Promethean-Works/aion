---
name: aion-review
description: Reviews an Aion diff for bugs and rule breaks - Flutter/Dart correctness, state, platform, security, tests, docs - without editing anything. Use before opening a PR, when asked to review a change or PR, or as the reviewer subagent.
---

# Review a change

Read-only: report, don't edit.

1. **Get the diff and the goal:** `git diff origin/main...HEAD` (or `gh pr diff <n>`), plus what the change is meant to do (issue, spec part, PR body). Write down its acceptance criteria; if none are stated, infer them and say so. Review the whole final diff, including fixes after an earlier review.
2. **Load the rules for the touched areas only:** `AGENTS.md` → Rules and the matching `docs/agents/gotchas/<area>.md`. The gotchas list real bugs from earlier sessions: check the diff against each relevant one.
3. **Check, in this order:**
   - **Goal:** each acceptance criterion is met; nothing unrelated slipped in (refactors, dependency bumps, formatting churn).
   - **Correctness:** logic errors, unhandled errors and edge cases (empty, loading, error, offline, permission denied), race conditions in async code, `BuildContext` used across `await` gaps (`mounted` check), controllers/streams/subscriptions/focus nodes not disposed, work done in `build()`, missing `const`/keys on lists, unbounded rebuilds.
   - **State & architecture:** feature-first layering respected (presentation doesn't reach into data), state handled the project's way, no business logic in widgets, no globals/singletons added without reason.
   - **Security & privacy:** no secrets, keys or tokens in code, logs or assets; secure storage for credentials; no cleartext HTTP; user input validated; deep links and platform-channel arguments treated as untrusted; permissions requested minimally with rationale.
   - **Platform:** platform code behind an interface; behavior checked on each shipped platform (iOS/Android/web/desktop: e.g. `dart:io` imports break web); Info.plist / AndroidManifest changes justified.
   - **UI:** theme tokens and l10n only (no hard-coded colors/strings), responsive at phone and tablet widths, dark mode, text scaling, accessibility (`Semantics`, tap target ≥ 48dp, contrast).
   - **APIs and dependencies:** every package call exists in the version in `pubspec.lock` (check the source, not memory). New or upgraded dependencies are justified, open source, and in `docs/design/licenses.md`; `pubspec.lock` changed only via the tool.
   - **Generated code:** no hand edits to `*.g.dart` / `*.freezed.dart`; sources and output agree.
   - **Tests and verification:** new behavior has a test that would fail without the change (bug fix → regression test); no test, lint or `// ignore:` added to pass; UI changes verified running (`aion-ui-verify`); claimed results match what ran (run the focused tests yourself when you can); the PR body says what wasn't verified.
   - **Docs:** design changes in `docs/design/` and `decisions.md`; renames reflected in agent docs.
4. **Report** findings ordered by severity (blocker, should fix, nit), each with `file:line`, why it's wrong, the evidence, and a concrete fix. Only report what you can back with evidence; mark unconfirmed suspicions as such. Say what you didn't check and which commands you ran. If nothing is wrong, say so plainly; don't invent findings.
