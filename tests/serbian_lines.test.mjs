// Tests for Bagira's Serbian lines (src/qml/room/serbian-lines.mjs).
// Run with: node --test tests/serbian_lines.test.mjs

import { test } from "node:test"
import assert from "node:assert/strict"
import fs from "node:fs"
import { LINES, GAP, serbian, allSerbian, spoken, seconds, ofThese } from "../src/qml/room/serbian-lines.mjs"
import { SAID, pick } from "../src/qml/room/comebacks.mjs"

const read = (f) => fs.readFileSync(new URL("../src/qml/room/" + f, import.meta.url), "utf8")
const plain = (s) => s.replace(/\\"/g, '"').replace(/\\u2026/g, "…")

test("every line is whole, there once, in Latin letters", () => {
  for (const at of [0, 2, 3]) assert.equal(new Set(LINES.map((l) => l[at])).size, LINES.length)
  for (const [id, secs, en, sr] of LINES) {
    assert.match(id, /^[A-Za-z0-9-]{1,24}$/)
    assert.ok(secs > 0.4 && secs < 16, id)
    for (const t of [en, sr]) assert.ok(t.trim() === t && t.length > 3 && !/[Ѐ-ӿ]|\s\s|[|*`]/.test(t), id)
    assert.match(sr, /[.!?…“]$/, id)
  }
})

test("she still says each of the English lines they stand for", () => {
  const all = plain(["Room.qml", "comebacks.mjs", "lessons.mjs", "books.mjs", "mouse.mjs", "Banter.qml"].map(read).join("\n"))
  const gone = LINES.filter((l) => !all.includes(l[2])).map((l) => l[0] + " " + l[2])
  assert.deepEqual(gone, [])
})

test("a line, two lines together, a whole speech or none of it", () => {
  const [a, b, c] = LINES
  assert.equal(serbian(a[2]), a[3])
  assert.equal(serbian(a[2] + " " + b[2]), a[3] + " " + b[3])
  assert.equal(serbian("Nothing she has in Serbian."), null)
  assert.equal(serbian(a[2] + " And more."), null)
  assert.deepEqual(allSerbian([a[2], c[2]]), [a[3], c[3]])
  assert.equal(allSerbian([a[2], "Nothing she has in Serbian."]), null)
  assert.equal(allSerbian([]), null)
})

test("what is played for a text, and how long it takes", () => {
  for (const l of LINES) { assert.deepEqual(spoken(l[3]), [l[0]]); assert.equal(seconds(l[3]), l[1]) }
  const [a, b] = LINES
  assert.deepEqual(spoken(a[3] + " " + b[3]), [a[0], b[0]])
  assert.ok(Math.abs(seconds(a[3] + " " + b[3]) - a[1] - b[1] - GAP) < 1e-9)
  assert.equal(spoken(a[2]), null); assert.equal(seconds(a[2]), 0)
})

test("she takes the lines she has in Serbian first", () => {
  const own = LINES.slice(0, 3).map((l) => l[2])
  assert.deepEqual(ofThese(["No.", ...own]), own)
  assert.deepEqual(ofThese(["No.", "Yes.", own[0], "Perhaps."]), ["No.", "Yes.", own[0], "Perhaps."], "one alone would be all she ever says")
  const has = (l) => serbian(l) !== null
  for (const kind of Object.keys(SAID)) {
    const mine = SAID[kind].filter(has), told = {}
    if (!mine.length) continue
    const first = []
    for (let i = 0; i < SAID[kind].length; i++) first.push(pick(kind, told, Math.random, has))
    assert.deepEqual(new Set(first.slice(0, mine.length)), new Set(mine), kind)
    assert.equal(new Set(first).size, SAID[kind].length, kind + ": then the others, none twice")
  }
})
