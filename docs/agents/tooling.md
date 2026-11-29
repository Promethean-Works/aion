# Agent tooling

- `AGENTS.md`: rules for every agent; `CLAUDE.md` imports it.
- `.claude/settings.json`: permissions (deny: secrets, force/main pushes, hand-edits of `pubspec.lock`/`CHANGELOG.md`), SessionStart hook (loads STATUS), PreToolUse guard.
- `scripts/agent-guard.mjs`: refuses reads of secrets and edits in the base checkout or of protected files. Self-test: `node scripts/agent-guard.mjs --self-test`. Override once: `AION_ALLOW_BASE_EDIT=1`.
- `.claude/agents/`: `reviewer` (read-only diff review), `ui-verify`. `.claude/commands/`: `/next /ship /check-prs /review-diff /handoff`. These are thin wrappers over the skills.
- `.agents/skills/<name>/SKILL.md`: the procedures (`.claude/skills` is a symlink to it).
- `.mcp.json`: `dart mcp-server` (analyze, run, hot reload, widget tree, pub.dev) and Context7 (library docs). Needs Dart 3.9+.
- Git hooks: `git config core.hooksPath .githooks`.
