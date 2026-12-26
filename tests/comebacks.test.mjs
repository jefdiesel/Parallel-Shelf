// Tests for what Bagira says over a game of darts (src/qml/room/comebacks.mjs).
// Run with: node --test tests/comebacks.test.mjs

import { test } from "node:test"
import assert from "node:assert/strict"
import { SAID, ONCE, onDart, onTurn, pick } from "../src/qml/room/comebacks.mjs"
import * as Game from "../src/qml/room/darts.mjs"

const T20 = Game.hit(0, 0.103), S1 = Game.hit(...Game.middle({ n: 1, m: 1 })), S20 = Game.hit(0, 0.134)
const after = (g, ...darts) => darts.reduce((s, h) => Game.threw(s, h), g)
const her = (left) => Object.assign(Game.newGame(301, true), { who: 1, left: [left, left], begun: left })

test("every line fits the card and is there once", () => {
  const all = Object.values(SAID).flat()
  assert.equal(new Set(all).size, all.length)
  for (const l of all) { assert.ok(l.length <= 62, l); assert.match(l, /[.?!]$/) }
  for (const k in SAID) assert.ok(SAID[k].length >= 2, k)
  for (const k of ONCE) assert.ok(SAID[k], k)
})

test("each dart is met with what fits it", () => {
  const g = Game.newGame(301, true), kind = (s) => { const a = onDart(s); if (a) assert.ok(SAID[a[0]] && a[1] > 0 && a[1] <= 1); return a && a[0] }
  assert.equal(kind(after(g, T20)), null, "the turn is not over yet")
  assert.equal(kind(after(g, Game.MISS)), "youMiss")
  assert.equal(kind(after(g, T20, T20, T20)), "youMost")
  assert.equal(kind(after(g, T20, T20, S1)), "youGreat")
  assert.equal(kind(after(g, S20, S20, S20)), "youGood")
  assert.equal(kind(after(g, S20, S20, S1)), "youFair")
  assert.equal(kind(after(g, S1, S1, S1)), "youLow")
  const low = Object.assign({}, g, { left: [20, 301], begun: 20 })
  assert.equal(kind(after(low, T20)), "youBust")
  assert.equal(kind(after(low, S20)), "youWon")
  assert.equal(kind(after(her(301), T20, T20, T20)), "herGreat")
  assert.equal(kind(after(her(301), S20, S20, S1)), null)
  assert.equal(kind(after(her(301), S1, S1, S1)), "herLow")
  assert.equal(kind(after(her(301), Game.MISS)), "herMiss")
  assert.equal(kind(after(her(20), T20)), "herBust")
  assert.equal(kind(after(her(20), S20)), "herWon")
})

test("your turn begins with how the game stands", () => {
  const at = (a, b) => onTurn(Object.assign(Game.newGame(301, true), { left: [a, b], begun: a }))
  assert.equal(at(301, 301), null)
  assert.equal(at(40, 200)[0], "youNear"); assert.equal(at(301, 40)[0], "herNear")
  assert.equal(at(185, 301)[0], "youLead"); assert.equal(at(301, 190)[0], "herLead")
  assert.equal(onTurn(her(40)), null, "not while it is hers")
})

test("she goes through all her lines before one comes back, and never says one twice running", () => {
  for (const kind in SAID) {
    const told = {}, n = SAID[kind].length, said = Array.from({ length: n * 6 }, () => pick(kind, told))
    assert.equal(new Set(said.slice(0, n)).size, n, kind)
    for (let i = 1; i < said.length; i++) assert.notEqual(said[i], said[i - 1], kind)
    for (const l of said) assert.ok(SAID[kind].includes(l))
  }
  assert.ok(SAID.start.includes(pick("start", {}, () => 1)))
})
