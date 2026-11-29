# Contributing to Aion

`main` is protected: every change goes through a branch and a pull request. Agents follow [AGENTS.md](AGENTS.md); it has the same workflow.

```bash
git clone <repo> aion && cd aion
git config core.hooksPath .githooks         # once per clone
scripts/new-worktree.sh feat/my-change      # never work in the base checkout
cd ../worktrees/aion-my-change && flutter pub get
scripts/check.sh --quick                    # what CI runs
git add -A && git commit -m "feat(scope): summary"
git push -u origin HEAD
gh pr create --fill && gh pr merge --squash --auto --delete-branch
```

PR titles are Conventional Commits (`feat`, `fix`, `perf`, `docs`, `refactor`, `test`, `build`, `ci`, `chore`, `revert`); CI checks them, and the title becomes the squash commit.
