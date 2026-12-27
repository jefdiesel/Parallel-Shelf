// Writes src/qml/room/Contributors.qml, the names on the room's contributors' board: the people whose commits are on main,
// the one that added the most lines first. .github/workflows/contributors.yml runs it after every merge.
//   node scripts/contributors.mjs [branch]        (in a clone with the whole history)
// The lines come from the history itself, without lock files, which a program writes. GitHub says whose account a commit is.
// Where that is a coding tool's, or none at all, the commit goes to the person named as its co-author, else to whoever
// opened the pull request it came in by, else to where the others under that name went, else to the owner.
import { execFileSync } from "node:child_process"
import { existsSync, readFileSync, writeFileSync } from "node:fs"
import { pathToFileURL } from "node:url"

const REPO = "uNexpectedR/Parallel-Shelf", API = "https://api.github.com/repos/" + REPO
const LOGIN = /^[A-Za-z0-9](?:[A-Za-z0-9]|-(?=[A-Za-z0-9])){0,38}$/
// The board thanks people: bots, and the accounts coding tools commit under, are left off.
const TOOL = /bot$|^bot|-bot-|agent|assistant|copilot|claude|codex|gpt|gemini|devin|cursor|aider|codegen|renovate|actions?-user|^github-actions/i
const LOCK = /(^|\/)([^/]*\.lock|package-lock\.json|pnpm-lock\.yaml)$/
const person = (login) => !!login && LOGIN.test(login) && !TOOL.test(login)

// commits: [{ sha, name, with: [co-authors' accounts], files: [[added, path]] }]; accounts and pulls: sha -> account
export function count(commits, accounts, pulls, owner) {
  const of = (c) => [accounts[c.sha], ...c.with, pulls[c.sha]].find(person) || ""
  const named = new Map(), all = new Map()
  for (const c of commits) { const who = of(c); if (who && !person(accounts[c.sha])) { const n = named.get(c.name) || new Map(); n.set(who, (n.get(who) || 0) + 1); named.set(c.name, n) } }
  const mostly = (name) => { const n = [...(named.get(name) || [])].sort((a, b) => b[1] - a[1])[0]; return n ? n[0] : owner }
  for (const c of commits) {
    if (/\[bot\]$/.test(c.name) && !of(c)) continue
    const name = of(c) || mostly(c.name), key = name.toLowerCase(), was = all.get(key) || { name, lines: 0, commits: 0 }
    was.commits++
    for (const [added, path] of c.files) if (!LOCK.test(path)) was.lines += added
    all.set(key, was)
  }
  return [...all.values()].filter((s) => person(s.name))
}
export function board(people) {
  return [...people].filter((s) => person(s.name)).sort((a, b) => b.lines - a.lines || b.commits - a.commits).slice(0, 60).map((s) => s.name)
}

export function file(names, at) {
  const day = at.toLocaleDateString("en-GB", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" })
  return "import QtQuick\n\n// Written by scripts/contributors.mjs, not by hand.\nQtObject {\n"
    + `    readonly property string day: "${day}"\n    readonly property var names: ${JSON.stringify(names)}\n}\n`
}

// what `git log --numstat` says in the format below, read
export function history(text) {
  const commits = []
  for (const line of text.split("\n")) {
    if (line.startsWith("\x01")) {
      const [sha, name, by] = line.slice(1).split("\x02")
      commits.push({ sha, name, with: [...by.matchAll(/<(?:\d+\+)?([^@<>]+)@users\.noreply\.github\.com>/g)].map((m) => m[1]), files: [] })
    } else {
      const m = /^(\d+)\t\d+\t(.+)$/.exec(line)                    // (a picture has no lines: "-")
      if (m && commits.length) commits[commits.length - 1].files.push([Number(m[1]), m[2]])
    }
  }
  return commits
}
const git = (...args) => execFileSync("git", args, { encoding: "utf8", maxBuffer: 1 << 28 })

async function pages(path) {
  const headers = { Accept: "application/vnd.github+json" }, token = process.env.GITHUB_TOKEN, all = []
  if (token) headers.Authorization = "Bearer " + token
  for (let n = 1; n <= 200; n++) {
    const r = await fetch(API + path + "&per_page=100&page=" + n, { headers })
    if (!r.ok) throw new Error("GitHub answered " + r.status)
    const page = await r.json()
    all.push(...page)
    if (page.length < 100) return all
  }
  throw new Error("GitHub's list does not end")
}

async function main() {
  const branch = process.argv[2] || "HEAD"
  if (git("rev-parse", "--is-shallow-repository").trim() !== "false") throw new Error("this clone has only a part of the history")
  const accounts = {}, pulls = {}
  for (const c of await pages("/commits?sha=main")) if (c.author) accounts[c.sha] = c.author.login
  for (const p of await pages("/pulls?state=closed&base=main")) {
    if (!p.merged_at || !p.merge_commit_sha || !p.user) continue
    let came = []
    try { came = git("rev-list", p.merge_commit_sha, "^" + p.merge_commit_sha + "^1").trim().split("\n") } catch { continue }        // (its commits are not in this history)
    for (const sha of came) if (sha && !pulls[sha]) pulls[sha] = p.user.login
  }
  const commits = history(git("log", "--no-merges", "--numstat", "--format=%x01%H%x02%an%x02%(trailers:key=Co-authored-by,valueonly,separator=%x2C)", branch))
  const people = count(commits, accounts, pulls, REPO.split("/")[0]), names = board(people)
  if (!names.length) throw new Error("nobody was found")
  const to = new URL("../src/qml/room/Contributors.qml", import.meta.url), text = file(names, new Date())
  const changed = !existsSync(to) || readFileSync(to, "utf8") !== text            // (the day too: the board shows when it was last counted)
  if (changed) writeFileSync(to, text)
  for (const n of names) { const s = people.find((p) => p.name === n); console.log(n + ": " + s.lines + " lines, " + s.commits + " commits") }
  console.log(names.length + " names, " + (changed ? "written" : "as before"))
}
if (import.meta.url === pathToFileURL(process.argv[1] || "").href) main().catch((e) => { console.error(e.message); process.exit(1) })
