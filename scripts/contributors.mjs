// Writes src/qml/room/Contributors.qml, the names on the room's contributors' board: the accounts GitHub lists for this
// repository, the one that added the most lines first. .github/workflows/contributors.yml runs it after every merge.
import { existsSync, readFileSync, writeFileSync } from "node:fs"
import { pathToFileURL } from "node:url"

const STATS = "https://api.github.com/repos/uNexpectedR/Parallel-Shelf/stats/contributors"
const LOGIN = /^[A-Za-z0-9](?:[A-Za-z0-9]|-(?=[A-Za-z0-9])){0,38}$/
// The board thanks people: bots, and the accounts coding tools commit under, are left off.
const TOOL = /bot$|^bot|-bot-|agent|assistant|copilot|claude|codex|gpt|gemini|devin|cursor|aider|codegen|renovate|actions?-user|^github-actions/i

export function board(stats) {
  const lines = (s) => (s.weeks || []).reduce((n, w) => n + Math.max(0, Number(w.a) || 0), 0)
  return stats.filter((s) => s.author && s.author.type !== "Bot" && LOGIN.test(s.author.login) && !TOOL.test(s.author.login))
    .map((s) => ({ name: s.author.login, lines: lines(s), commits: s.total || 0 }))
    .sort((a, b) => b.lines - a.lines || b.commits - a.commits)
    .slice(0, 60).map((s) => s.name)
}

export function file(names, at) {
  const day = at.toLocaleDateString("en-GB", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" })
  return "import QtQuick\n\n// Written by scripts/contributors.mjs, not by hand.\nQtObject {\n"
    + `    readonly property string day: "${day}"\n    readonly property var names: ${JSON.stringify(names)}\n}\n`
}

const namesIn = (text) => (/names: (\[.*\])/.exec(text) || [])[1]

async function main() {
  const headers = { Accept: "application/vnd.github+json" }, token = process.env.GITHUB_TOKEN
  if (token) headers.Authorization = "Bearer " + token
  for (let i = 0; i < 24; i++) {
    const r = await fetch(STATS, { headers })
    if (r.status === 202) { await new Promise((next) => setTimeout(next, 5000)); continue }      // (GitHub is still counting)
    if (!r.ok) throw new Error("GitHub answered " + r.status)
    const names = board(await r.json())
    if (!names.length) throw new Error("GitHub listed nobody")
    const to = new URL("../src/qml/room/Contributors.qml", import.meta.url), text = file(names, new Date())
    const changed = !existsSync(to) || namesIn(readFileSync(to, "utf8")) !== namesIn(text)            // (the day alone is no change)
    if (changed) writeFileSync(to, text)
    console.log(names.length + " names, " + (changed ? "written" : "as before"))
    return
  }
  throw new Error("GitHub is still counting: try again in a minute")
}
if (import.meta.url === pathToFileURL(process.argv[1] || "").href) main().catch((e) => { console.error(e.message); process.exit(1) })
