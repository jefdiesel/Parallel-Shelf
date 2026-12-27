// Tests for the names on the room's contributors' board (scripts/contributors.mjs).
// Run with: node --test tests/contributors.test.mjs

import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import { board, count, file, history } from "../scripts/contributors.mjs"

const who = (name, lines, commits = 1) => ({ name, lines, commits })
const commit = (sha, name, files, by = []) => ({ sha, name, with: by, files })

test("the most lines added come first, then the most commits", () => {
  assert.deepEqual(board([who("few", 10), who("many", 1100), who("same-less", 90, 2), who("same-more", 90, 7)]), ["many", "same-more", "same-less", "few"])
})

test("bots and coding tools are left out, people whose names are close to one stay", () => {
  const names = ["a-reader", "claude", "Copilot", "some-bot", "my-agent", "dependabot", "robotnik", "abbot2"]
  assert.deepEqual(board(names.map((n) => who(n, 1))), ["a-reader", "robotnik", "abbot2"])
})

test("only GitHub logins get onto the board, and no more than it holds", () => {
  const ok = "a".repeat(39)
  assert.deepEqual(board(["", "two words", "\"]; x", "-lead", "trail-", "dou--ble", "a".repeat(40), ok].map((n) => who(n, 1))), [ok])
  assert.equal(board(Array.from({ length: 200 }, (_, i) => who("n" + i, i))).length, 60)
})

test("a lock file counts for nobody", () => {
  const people = count([commit("1", "Ann", [[70000, "flake.lock"], [500, "core/flake.lock"], [9, "package-lock.json"], [3, "a.qml"], [2, "locks.md"]])], { 1: "ann" }, {}, "owner")
  assert.deepEqual(people, [who("ann", 5)])
})

test("a commit goes to its account; a tool's goes to the person it names, else to the one whose pull request it came in by", () => {
  const people = count([
    commit("1", "Ann", [[1, "a"]], ["ben"]), commit("2", "Tool", [[10, "a"]], ["some-bot", "ben"]), commit("3", "Tool", [[100, "a"]]),
  ], { 1: "ann", 2: "cursoragent", 3: "cursoragent" }, { 1: "cid", 3: "cid" }, "owner")
  assert.deepEqual(Object.fromEntries(people.map((p) => [p.name, p.lines])), { ann: 1, ben: 10, cid: 100 })
})

test("a commit without an account goes where the others under its name went, else to the owner; a bot's to nobody", () => {
  const people = count([
    commit("1", "Laptop", [[1, "a"]]), commit("2", "Laptop", [[10, "a"]]), commit("3", "Laptop", [[20, "a"]]), commit("4", "Laptop", [[40, "a"]]),
    commit("5", "Other", [[100, "a"]]), commit("6", "github-actions[bot]", [[1000, "a"]]),
  ], { 6: "github-actions[bot]" }, { 1: "ann", 2: "ann", 3: "ben" }, "owner")
  assert.deepEqual(Object.fromEntries(people.map((p) => [p.name, p.lines])), { ann: 51, ben: 20, owner: 100 })
})

test("one account written two ways is one person", () => {
  assert.deepEqual(count([commit("1", "A", [[1, "a"]]), commit("2", "T", [[2, "a"]], ["ANN"])], { 1: "Ann", 2: "cursoragent" }, {}, "owner"), [who("Ann", 3, 2)])
})

test("the history is read: lines added, pictures without any, and co-authors' accounts but not their addresses", () => {
  const text = "\x01abc\x02Ann\x02Ben <12+ben-b@users.noreply.github.com>,Cid <cid@example.com>\n\n5\t2\tsrc/a b.qml\n-\t-\tpic.jpg\n\x01def\x02Ben\x02\n\n0\t3\tx\n"
  assert.deepEqual(history(text), [commit("abc", "Ann", [[5, "src/a b.qml"]], ["ben-b"]), commit("def", "Ben", [[0, "x"]])])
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
  assert.deepEqual(board(names.map((n) => who(n, 1))), names)
  assert.equal(text.replace(/day: "[^"]*"/, ""), file(names, new Date()).replace(/day: "[^"]*"/, ""))
  const yml = at(".github/workflows/contributors.yml")
  assert.match(yml, /branches: \[main\]/)
  assert.match(yml, /fetch-depth: 0/)
  assert.match(yml, /node scripts\/contributors\.mjs/)
  assert.match(yml, /git diff --cached --quiet/)
})

test("no name is written in the app's own files, and nobody's machine asks GitHub for them", () => {
  const at = (n) => readFileSync(new URL("../" + n, import.meta.url), "utf8")
  assert.doesNotMatch(at("src/qml/room/Room.qml"), /contributors\s*:\s*\[\s*"/)
  assert.doesNotMatch(at("core/src/free_books.h"), /api\.github\.com/)
})
