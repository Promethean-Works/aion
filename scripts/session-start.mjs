#!/usr/bin/env node
// Claude Code SessionStart hook (.claude/settings.json): whatever this prints is added to
// the session's context. It puts docs/STATUS.md there (AGENTS.md step 1, without a tool
// call) and warns when machine setup is missing. Always exits 0: it must never block a session.
import { spawnSync } from "node:child_process"
import { readFileSync } from "node:fs"
import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

const root = join(dirname(fileURLToPath(import.meta.url)), "..")
try {
  console.log("docs/STATUS.md, loaded at session start (no need to read it again):\n")
  console.log(readFileSync(join(root, "docs", "STATUS.md"), "utf8"))
} catch {}

const missing = []
for (const [cmd, args] of [["flutter", ["--version"]], ["dart", ["--version"]], ["gh", ["--version"]]]) {
  if (spawnSync(cmd, args, { stdio: "ignore" }).status !== 0) missing.push(cmd)
}
const hooks = spawnSync("git", ["config", "core.hooksPath"], { cwd: root, encoding: "utf8" }).stdout.trim()
if (hooks !== ".githooks") missing.push("git hooks (run: git config core.hooksPath .githooks)")
if (missing.length) console.log(`\nSetup missing: ${missing.join(", ")}`)
process.exit(0)
