#!/usr/bin/env node
// Claude Code PreToolUse guard (.claude/settings.json): node scripts/agent-guard.mjs claude
//   - secret files (.env, env/*.json, keystores, signing keys, service configs) are never read;
//   - CHANGELOG.md, version.txt and pubspec.lock are never edited by hand;
//   - nothing is edited in the base checkout (AGENTS.md → Git workflow: it stays on a clean
//     main; every task works in its own worktree).
// Any error lets the call through: the guard must never break a session (permission deny
// rules, the pre-commit hook and GitHub branch protection still apply).
// Edit in the base checkout on purpose: AION_ALLOW_BASE_EDIT=1.
//   node scripts/agent-guard.mjs --self-test
import { execFileSync } from "node:child_process"
import { existsSync, readFileSync } from "node:fs"
import { basename, dirname, isAbsolute, resolve } from "node:path"
import { fileURLToPath } from "node:url"

export const SECRET_GLOBS = [".env", ".env.*", "*.pem", "*.p8", "*.p12", "*.jks", "*.keystore", "*.mobileprovision", "key.properties", "google-services.json", "GoogleService-Info.plist", "id_rsa*", "id_ed25519*"]
export const SECRET_DIRS = ["env"] // env/*.json holds --dart-define-from-file values; env/example.json is safe but still skipped
export const PROTECTED_FILES = ["CHANGELOG.md", "version.txt", "pubspec.lock"]

const READ_TOOLS = new Set(["Read", "Grep", "Glob"])
const EDIT_TOOLS = new Set(["Edit", "Write", "NotebookEdit", "MultiEdit"])

const globToRegExp = (g) => new RegExp("^" + g.replace(/[.+^${}()|[\]\\]/g, "\\$&").replace(/\*/g, ".*").replace(/\?/g, ".") + "$")
const secretNames = SECRET_GLOBS.map(globToRegExp)

export function isSecret(path) {
  if (typeof path !== "string" || /^[a-z][a-z0-9+.-]*:\/\//i.test(path)) return false
  const parts = path.replace(/:\d[\d,+-]*$/, "").split(/[\\/]+/).filter(Boolean)
  if (parts.at(-1) === "example.json" && parts.at(-2) === "env") return false
  return parts.slice(0, -1).some((p) => SECRET_DIRS.includes(p)) || secretNames.some((r) => r.test(parts.at(-1) ?? ""))
}

export function toolPaths(input) {
  if (!input || typeof input !== "object") return []
  return [input.file_path, input.notebook_path, input.path].filter((p) => typeof p === "string" && p)
}

// Without GIT_* variables: inside a git hook GIT_DIR would point at the hook's repository.
const gitEnv = Object.fromEntries(Object.entries(process.env).filter(([k]) => !k.startsWith("GIT_")))
const git = (cwd, ...args) => execFileSync("git", args, { cwd, env: gitEnv, encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] }).trim()
const HERE = dirname(fileURLToPath(import.meta.url))
let ownCommonDir
const commonDir = (dir) => git(dir, "rev-parse", "--path-format=absolute", "--git-common-dir")

// "base" = the checkout that owns .git; "worktree" = a linked worktree; null = other/no repo.
export function checkoutKind(file) {
  let dir = dirname(file)
  while (!existsSync(dir) && dirname(dir) !== dir) dir = dirname(dir)
  try {
    ownCommonDir ??= commonDir(HERE)
    if (commonDir(dir) !== ownCommonDir) return null
    return git(dir, "rev-parse", "--path-format=absolute", "--git-dir") === ownCommonDir ? "base" : "worktree"
  } catch {
    return null
  }
}

export function verdict(tool, input, cwd = process.cwd()) {
  const paths = toolPaths(input).map((p) => (isAbsolute(p) ? p : resolve(cwd, p.replace(/^~(?=$|[\\/])/, process.env.HOME ?? "~"))))
  if (READ_TOOLS.has(tool)) {
    const secret = paths.find(isSecret)
    return secret ? `Aion: ${secret} is a secret file (keys, .env, env/*.json, signing files); agents may not read it.` : null
  }
  if (!EDIT_TOOLS.has(tool)) return null
  for (const p of paths) {
    const kind = checkoutKind(p)
    if (!kind) continue
    if (PROTECTED_FILES.includes(basename(p))) return `Aion: ${basename(p)} is written by tooling only (release tooling / flutter pub); don't edit it by hand.`
    if (kind === "base" && process.env.AION_ALLOW_BASE_EDIT !== "1") {
      return `Aion: ${p} is in the base checkout, which stays on a clean main. Work in your own worktree (AGENTS.md → Git workflow), e.g. scripts/new-worktree.sh <type>/<topic>.`
    }
  }
  return null
}

function selfTest() {
  const cases = [
    [isSecret("android/key.properties"), true],
    [isSecret("env/dev.json"), true],
    [isSecret("env/example.json"), false],
    [isSecret("ios/Runner/GoogleService-Info.plist"), true],
    [isSecret("a/b/id_ed25519.pub"), true],
    [isSecret("lib/main.dart"), false],
    [isSecret("https://example.com/.env"), false],
    [toolPaths({ file_path: "x" }).join(), "x"],
    [verdict("Read", { file_path: "/tmp/.env" }) !== null, true],
    [verdict("Edit", { file_path: "/tmp/not-a-repo/CHANGELOG.md" }), null],
    [verdict("Bash", { command: "ls" }), null],
  ]
  const failed = cases.filter(([got, want]) => got !== want)
  for (const [got, want] of failed) console.error(`agent-guard self-test: got ${JSON.stringify(got)}, want ${JSON.stringify(want)}`)
  console.log(failed.length ? "" : `agent-guard: ${cases.length} self-test cases pass`)
  process.exit(failed.length ? 1 : 0)
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const mode = process.argv[2]
  if (mode === "--self-test") selfTest()
  try {
    const event = JSON.parse(readFileSync(0, "utf8") || "{}")
    const reason = verdict(event.tool_name, event.tool_input, event.cwd)
    if (reason && mode === "claude") {
      console.log(JSON.stringify({ hookSpecificOutput: { hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: reason } }))
    }
  } catch {}
  process.exit(0)
}
