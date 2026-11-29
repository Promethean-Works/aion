# Agent tooling

- `AGENTS.md`: rules for every agent; `CLAUDE.md` imports it.
- `.claude/settings.json`: permissions (deny: secrets, force/main pushes, hand-edits of `pubspec.lock`/`CHANGELOG.md`), SessionStart hook (loads STATUS), PreToolUse guard.
- `scripts/agent-guard.mjs`: refuses reads of secrets and edits in the base checkout or of protected files. Self-test: `node scripts/agent-guard.mjs --self-test`. Override once: `AION_ALLOW_BASE_EDIT=1`.
- `.claude/agents/`: `reviewer` (read-only diff review), `ui-verify`. `.claude/commands/`: `/next /ship /check-prs /review-diff /handoff`. These are thin wrappers over the skills.
- `.agents/skills/<name>/SKILL.md`: the procedures (`.claude/skills` is a symlink to it).
- `.mcp.json`: `dart mcp-server` (analyze, run, hot reload, widget tree, pub.dev) and Context7 (library docs). Needs Dart 3.9+.
- Git hooks: `git config core.hooksPath .githooks`.

## GitHub repo setup (one-time, already done for `Promethean-Works/aion`)

Needed so `gh pr merge <n> --squash --auto --delete-branch` works (AGENTS.md → Git workflow). Needs admin rights and `gh auth login`.

```sh
# Squash-only merges, auto-merge allowed, branches deleted after merge
gh repo edit Promethean-Works/aion --enable-auto-merge --enable-squash-merge \
  --delete-branch-on-merge --enable-merge-commit=false --enable-rebase-merge=false

# Protect main: PRs only through the required checks; admins can still bypass in an emergency
echo '{"required_status_checks":{"strict":false,"contexts":["ci-ok","pr-title"]},"enforce_admins":false,"required_pull_request_reviews":null,"restrictions":null,"allow_force_pushes":false,"allow_deletions":false}' \
  | gh api -X PUT repos/Promethean-Works/aion/branches/main/protection --input -
```

Per clone: `git config core.hooksPath .githooks`. If the check names in `.github/workflows` change, update the `contexts` list. A required check only counts once a workflow job with that exact name has run.
