// Tests for the names on the room's contributors' board (scripts/contributors.mjs).
// Run with: node --test tests/contributors.test.mjs

import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import { board, file } from "../scripts/contributors.mjs"

const who = (login, added, total = 1, type = "User") => ({ author: { login, type }, total, weeks: added.map((a) => ({ a, d: 5, c: 1 })) })

test("the order is GitHub's own: the most lines added first, then the most commits", () => {
  assert.deepEqual(board([who("few", [10]), who("many", [500, 600]), who("same-less", [90], 2), who("same-more", [40, 50], 7)]),
    ["many", "same-more", "same-less", "few"])
})

test("bots and coding tools are left out, people whose names are close to one stay", () => {
  const names = ["a-reader", "claude", "Copilot", "some-bot", "my-agent", "dependabot", "robotnik", "abbot2"]
  assert.deepEqual(board(names.map((n) => who(n, [1])).concat(who("quiet", [1], 1, "Bot"), { author: null, total: 1, weeks: [] })), ["a-reader", "robotnik", "abbot2"])
})

test("only GitHub logins get onto the board, and no more than it holds", () => {
  const ok = "a".repeat(39)
  assert.deepEqual(board(["", "two words", "\"]; x", "-lead", "trail-", "dou--ble", "a".repeat(40), ok].map((n) => who(n, [1]))), [ok])
  assert.equal(board(Array.from({ length: 200 }, (_, i) => who("n" + i, [i]))).length, 60)
})

test("the file says which day the figures are from", () => {
  const text = file(["first-reader", "second-reader"], new Date("2026-02-03T23:30:00Z"))
  assert.match(text, /day: "3 February 2026"/)
  assert.match(text, /names: \["first-reader","second-reader"\]/)
})

test("the list in the package is one the script writes, and GitHub keeps it up to date", () => {
  const at = (n) => readFileSync(new URL("../" + n, import.meta.url), "utf8")
  const text = at("src/qml/room/Contributors.qml"), names = JSON.parse(/names: (\[.*\])/.exec(text)[1])
  assert.ok(names.length > 0)
  assert.deepEqual(board(names.map((n) => who(n, [1]))), names)
  assert.equal(text.replace(/day: "[^"]*"/, ""), file(names, new Date()).replace(/day: "[^"]*"/, ""))
  const yml = at(".github/workflows/contributors.yml")
  assert.match(yml, /branches: \[main\]/)
  assert.match(yml, /node scripts\/contributors\.mjs/)
  assert.match(yml, /git diff --cached --quiet/)
})

test("no name is written in the app's own files, and nobody's machine asks GitHub for them", () => {
  const at = (n) => readFileSync(new URL("../" + n, import.meta.url), "utf8")
  assert.doesNotMatch(at("src/qml/room/Room.qml"), /contributors\s*:\s*\[\s*"/)
  assert.doesNotMatch(at("core/src/free_books.h"), /api\.github\.com/)
})
