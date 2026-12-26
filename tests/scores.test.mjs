// Tests for src/qml/scores.js: what a line of the darts leaderboard is, and
// which one stands first. Run with: node --test tests/scores.test.mjs

import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import vm from "node:vm"
import { createHash } from "node:crypto"
import * as game from "../src/qml/room/darts.mjs"

const strip = (t) => t.replace(/^\.import[^\n]*\n/gm, "").replace(/^\.pragma library\n/m, "")
const at = (n) => readFileSync(new URL("../src/qml/" + n, import.meta.url), "utf8")
const Catalog = {}
vm.runInNewContext(strip(at("sign.js")) + "\n" + strip(at("catalog.js")), Catalog)
const s = { Catalog }
vm.runInNewContext(strip(at("scores.js")), s)

const md5 = (t) => createHash("md5").update(t).digest("hex")
const NOW = 1800000000000
const NINE = "T20 T20 T20 T20 T20 T20 T20 T19 D12"
const TEN = "T20 T20 T20 T20 T20 T20 T20 T19 0 D12"
const line = (k, name, darts, extra) => Object.assign({ id: md5("id " + k), name, darts, n: s.count(darts), said: s.said(name, darts), at: NOW - 1000 + k }, extra || {})
const same = (got, want) => assert.equal(JSON.stringify(got), JSON.stringify(want))

test("scores go on their own topic, and a test run's stay beside its test catalog", () => {
  assert.equal(s.topicFor(""), "/parallel-shelf/1/darts/json")
  assert.equal(s.topicFor("/parallel-shelf-test/run-7/catalog/json"), "/parallel-shelf-test/run-7/darts/json")
  assert.equal(s.topicFor("/somewhere/else"), "/parallel-shelf/1/darts/json")
})

test("only a whole game of 501 that ends on a double counts", () => {
  assert.equal(s.count(NINE), 9); assert.equal(s.count(TEN), 10)
  for (const no of ["", "D12", "T20 T20 T20", NINE + " 20", NINE.replace("D12", "T8"), NINE.replace("D12", "12 12"), NINE.replace("T19", "T21"), "Bull Bull", null, "T20  T20", Array(400).fill("0").join(" ")])
    assert.equal(s.count(no), 0, String(no).slice(0, 40))
  assert.equal(s.count("T20 T20 T20 T20 T20 T20 T20 T20 D20 T20 T19 D12"), 12, "too many: back to where the turn began")
  assert.equal(s.count("T20 T20 T20 T20 T20 T20 T20 T20 D20 T19 D12"), 0, "(and there 141 are left, not 81)")
})

test("it counts every game the board lets you finish as the board does", () => {
  let seed = 5
  const random = () => { seed = (seed * 1664525 + 1013904223) % 4294967296; return seed / 4294967296 }
  let done = 0
  for (let k = 0; k < 120; k++) {
    let g = game.newGame(501, false), n = 0
    while (g.winner < 0 && n++ < 150) {
      const way = game.finish(g.left[0], 3 - g.turn.length, true), to = game.middle(way ? way[0] : { n: 20, m: 3 }), off = game.scatter(0.012, random)
      g = game.nextTurn(game.threw(g, game.hit(to[0] + off[0], to[1] + off[1])))
    }
    if (g.winner < 0) { assert.equal(s.count(game.thrown(g)), 0); continue }
    done++
    assert.equal(s.count(game.thrown(g)), g.count[0])
  }
  assert.ok(done > 60, "games finished: " + done)
})

test("a line is read back as written, from plain JSON or base64, and nothing else is", () => {
  const e = line(1, "Ada", NINE), doc = s.scoreDocument(e, md5("by"))
  for (const body of [doc, Buffer.from(doc).toString("base64")]) {
    const got = s.read(body)
    assert.deepEqual([got.id, got.by, got.name, got.n, got.said, got.at], [e.id, md5("by"), "Ada", 9, "Ada|" + NINE, e.at])
  }
  same(s.read(s.doneDocument(md5("a"), md5("b"))), { done: true, id: md5("a"), secret: md5("b") })
  const o = JSON.parse(doc)
  for (const bad of [{ name: "" }, { name: "x".repeat(21) }, { name: "a|b" }, { name: 7 }, { darts: "D12" }, { darts: 9 }, { id: "x" }, { by: "x" }, { at: 0 }, { kind: "book-request" }])
    assert.equal(s.read(JSON.stringify(Object.assign({}, o, bad))), null, JSON.stringify(bad))
  assert.equal(s.read("nonsense"), null)
})

test("the fewest darts stand first, then who did it first", () => {
  let list = []
  for (const e of [line(3, "Cy", TEN), line(2, "Bo", TEN), line(4, "Ada", NINE)]) list = s.withLine(list, [], e, NOW)
  same(list.map((e) => e.name), ["Ada", "Bo", "Cy"])
  assert.equal(s.withLine(list, [], line(3, "Cy", TEN), NOW), null, "it is here already")
  assert.equal(s.withLine(list, [], line(9, "Cy", TEN), NOW), null, "the same game under the same name, sent once more")
  assert.equal(s.withLine(list, [md5("id 5")], line(5, "Di", NINE), NOW), null, "it was taken down")
  assert.equal(s.withLine([], [], line(1, "Ed", NINE, { at: NOW + 9e9 }), NOW)[0].at, NOW, "a clock ahead of ours is now")
})

test("a name stands on the board once, with its best game", () => {
  let list = s.withLine([], [], line(1, "Ana", TEN), NOW)
  for (const same of ["ana", "ANA", " A.n a ".trim()]) assert.equal(s.withLine(list, [], line(2, same, TEN), NOW), null, same)
  list = s.withLine(list, [], line(3, "ana", NINE), NOW)
  same(list.map((e) => [e.name, e.n]), [["ana", 9]])
  assert.equal(s.withLine(list, [], line(4, "Ana", TEN), NOW), null, "a worse one that comes late")
  assert.equal(s.withLine(list, [], line(5, "Anna", TEN), NOW).length, 2)
  assert.notEqual(s.nameKey("\u2660"), s.nameKey("\u2665"), "a name of signs alone is a name")
  const own = s.withLine([], [], line(6, "Bo", TEN, { mine: true, secret: md5("s"), sentAt: 0 }), NOW)
  assert.equal(s.withLine(own, [], line(7, "bo", NINE), NOW), null, "yours is not pushed off your own board")
})

test("a full board drops its last line, never yours", () => {
  let list = s.withLine([], [], line(0, "Me", TEN, { mine: true, secret: md5("s"), sentAt: 0 }), NOW)
  for (let k = 1; k < 90; k++) list = s.withLine(list, [], line(k, "P" + k, k % 2 ? NINE : TEN), NOW) || list
  assert.equal(list.length, s.KEEP_MAX); assert.ok(s.mine(list)); assert.equal(list[0].n, 9)
})

test("what is saved comes back, and a line nobody could have thrown does not", () => {
  let list = s.withLine([], [], line(1, "Me", TEN, { mine: true, secret: md5("s"), sentAt: 5 }), NOW)
  list = s.withLine(list, [], line(2, "Ada", NINE), NOW)
  const back = s.readSaved(s.saveText(list, [md5("g")], "Me"), NOW)
  same(back.list, list); same(back.gone, [md5("g")]); assert.equal(back.name, "Me")
  const forged = JSON.parse(s.saveText(list, [], "")); forged.list[0].darts = "D12"
  assert.equal(s.readSaved(JSON.stringify(forged), NOW).list.length, 1)
  same(s.readSaved("nonsense", NOW), { list: [], gone: [], name: "" })
})
