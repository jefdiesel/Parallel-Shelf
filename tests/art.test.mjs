// Tests for the room's paint tool: what a picture is (src/qml/room/paint.mjs)
// and how the gallery keeps and shares them (src/qml/art.js).
// Run with: node --test tests/art.test.mjs

import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import vm from "node:vm"
import { createHash } from "node:crypto"
import * as Paint from "../src/qml/room/paint.mjs"
import * as Lessons from "../src/qml/room/lessons.mjs"

const strip = (t) => t.replace(/^\.import[^\n]*\n/gm, "").replace(/^\.pragma library\n/m, "")
const at = (n) => readFileSync(new URL("../src/qml/" + n, import.meta.url), "utf8")
const Catalog = {}
vm.runInNewContext(strip(at("sign.js")) + "\n" + strip(at("catalog.js")), Catalog)
const a = { Catalog }
vm.runInNewContext(strip(at("art.js")), a)

const md5 = (s) => createHash("md5").update(s).digest("hex")
const secret = (n) => md5("secret " + n)
const NOW = 1800000000000
const DAY = 86400000
const same = (got, want) => assert.equal(JSON.stringify(got), JSON.stringify(want))
const pic = (n) => Paint.join("0", [Paint.stroke("3", "1", [10 * n, 20, 300, 400 + n])])
const row = (n, extra) => Object.assign({ id: md5(secret(n)), art: pic(n), at: NOW - n * 1000 }, extra || {})

test("a stroke is written down and read back", () => {
  const s = Paint.stroke("3", "2", [0, 0, 1483, 1000, 741.4, 499.6])
  assert.equal(s.length, 2 + 3 * 4)
  const art = Paint.join("1", [s, Paint.stroke("Z", "0", [5, 5])])
  assert.ok(Paint.valid(art))
  assert.equal(Paint.paperOf(art), "1")
  same(Paint.strokesOf(art), [s, s.length ? Paint.stroke("Z", "0", [5, 5]) : ""])
  assert.equal(Paint.points(art), 4)
  assert.equal(Paint.colourOf("Z", "1"), Paint.PAPERS[1])          // the eraser paints in the paper's colour
  assert.equal(Paint.colourOf("3", "1"), Paint.COLOURS[3])
  assert.equal(Paint.stroke("0", "0", [-50, 99999]), Paint.stroke("0", "0", [0, Paint.H]))   // kept on the sheet
})

test("the gallery takes the same shape the easel writes, and nothing else", () => {
  assert.equal(a.clean(pic(1)), pic(1))
  for (const bad of ["", "0", "0.", "0.31", "0.31abc", "0.31abcd.", "<svg>", "0.31ab cd", 7, null, pic(1) + "\n"])
    assert.equal(a.clean(bad), "", JSON.stringify(bad))
  const long = Paint.join("0", [Paint.stroke("0", "0", Array.from({ length: 2 * 4100 }, (_, i) => i % 900))])
  assert.ok(long.length > a.ART_MAX)
  assert.equal(a.clean(long), "")
  assert.equal(Paint.ART_MAX, a.ART_MAX)
  const full = Paint.join("0", [Paint.stroke("0", "0", Array.from({ length: 2 * Paint.POINTS_MAX }, (_, i) => i % 900))])
  assert.equal(a.clean(full), full)                                   // a sheet filled to the limit still fits
})

test("pictures go on their own topic, and a test run's stay beside its test catalog", () => {
  assert.equal(a.topicFor(""), "/parallel-shelf/1/art/json")
  assert.equal(a.topicFor("/parallel-shelf-test/run-7/catalog/json"), "/parallel-shelf-test/run-7/art/json")
  assert.equal(a.topicFor("/somewhere/else"), "/parallel-shelf/1/art/json")
})

test("a shared picture is read back as sent, from plain JSON or base64, with no name in it", () => {
  const doc = a.artDocument(md5(secret(1)), md5("by"), pic(1), NOW)
  same(Object.keys(JSON.parse(doc)).sort(), ["art", "at", "by", "id", "kind", "v"])
  same(a.read(doc), { picture: true, id: md5(secret(1)), by: md5("by"), art: pic(1), at: NOW })
  same(a.read(Buffer.from(doc).toString("base64")), { picture: true, id: md5(secret(1)), by: md5("by"), art: pic(1), at: NOW })
  assert.equal(a.read(JSON.stringify({ kind: "art", v: 1, id: md5("x"), by: md5("by"), art: "<b>", at: NOW })), null)
  assert.equal(a.read(JSON.stringify({ kind: "art", v: 1, id: "short", art: pic(1), at: NOW })), null)
  assert.equal(a.read(JSON.stringify({ kind: "book-request", v: 1, id: md5("x"), text: "x", at: NOW })), null)
  same(a.read(a.doneDocument(md5(secret(1)), secret(1))), { done: true, id: md5(secret(1)), secret: secret(1) })
})

test("pictures are listed newest first; the same picture twice, a taken-down one and an old one are refused", () => {
  let list = a.withPicture([], [], row(5), NOW)
  list = a.withPicture(list, [], row(2), NOW)
  list = a.withPicture(list, [], row(9), NOW)
  same(list.map(e => e.at), [NOW - 2000, NOW - 5000, NOW - 9000])
  assert.equal(a.withPicture(list, [], row(2), NOW), null)                                   // the same id
  assert.equal(a.withPicture(list, [], { id: md5("other"), art: pic(2), at: NOW }, NOW), null)   // the same picture
  assert.equal(a.withPicture(list, [md5(secret(7))], row(7), NOW), null)                      // taken down
  assert.equal(a.withPicture(list, [], { id: md5(secret(8)), art: pic(8), at: NOW - 31 * DAY }, NOW), null)
  assert.ok(a.withPicture(list, [], { id: md5(secret(8)), art: pic(8), at: NOW - 400 * DAY, mine: true, secret: secret(8) }, NOW))   // your own never grows old
  assert.equal(a.withPicture(list, [], { id: md5(secret(6)), art: pic(6), at: NOW + DAY }, NOW)[0].at, NOW)   // a clock ahead counts as now
})

test("past the limit the oldest pictures of others go; your own stay", () => {
  let list = []
  list = a.withPicture(list, [], row(9000, { mine: true, secret: secret(9000) }), NOW)
  for (let i = 1; i <= a.KEEP_MAX + 5; i++) list = a.withPicture(list, [], row(i), NOW) || list
  assert.equal(list.filter(e => !e.mine).length, a.KEEP_MAX)
  assert.equal(list.filter(e => e.mine).length, 1)
  assert.equal(list[0].at, NOW - 1000)
})

test("a kept picture is private until shared; what is saved comes back the same", () => {
  let list = a.withPicture([], [], row(1, { mine: true, shared: false, sent: false, secret: secret(1) }), NOW)
  list = a.withPicture(list, [], row(2), NOW)
  assert.equal(list[0].shared, false)
  assert.equal(list[0].sent, false)
  let marked = a.withMark(list, md5(secret(1)), true, false)
  assert.equal(marked[0].shared, true); assert.equal(marked[0].sent, false)
  marked = a.withMark(marked, md5(secret(1)), true, true)
  assert.equal(marked[0].sent, true)
  assert.equal(a.withMark(list, md5(secret(2)), true, true)[1].mine, false)                   // another reader's is never marked yours
  const back = a.readSaved(a.saveText(marked, [md5("gone")], pic(1)), NOW)
  same(back.list, marked)
  same(back.gone, [md5("gone")])
  assert.equal(back.hung, pic(1))
  same(a.readSaved("", NOW), { list: [], gone: [], hung: "" })
  same(a.readSaved("{broken", NOW), { list: [], gone: [], hung: "" })
  assert.equal(a.readSaved(JSON.stringify({ list: [{ id: md5("z"), art: "<img>", at: NOW }], hung: "<img>" }), NOW).list.length, 0)
})

test("other readers' pictures drop off after a month; yours do not", () => {
  const list = [row(1, { mine: true, secret: secret(1) }), row(2, { mine: false })]
  list[0].at = NOW - 90 * DAY; list[1].at = NOW - 31 * DAY
  same(a.fresh(list, NOW).map(e => e.mine), [true])
  const young = [row(3, { mine: false })]
  assert.equal(a.fresh(young, NOW), young)
})

test("a stroke carries its tool: old pictures are brush strokes, shapes are two points", () => {
  for (const w of "0123") assert.equal(Paint.toolOf(w), 0)                 // what was painted before the tools came
  for (let tool = 0; tool < Paint.TOOLS.length; tool++) for (let size = 0; size < Paint.WIDTHS.length; size++) {
    const w = Paint.brushChar(tool, size)
    assert.equal(Paint.toolOf(w), tool); assert.equal(Paint.sizeOf(w), size); assert.equal(Paint.widthOf(w), Paint.WIDTHS[size])
  }
  assert.equal(Paint.isShape(3), false); assert.equal(Paint.isShape(4), true)
  const box = Paint.stroke("c", Paint.brushChar(7, 1), [100, 100, 900, 700])
  assert.equal(box.length, 10)                                             // a filled box across the sheet: ten characters
  const art = Paint.join("0", [box, Paint.stroke("f", Paint.brushChar(3, 2), [10, 10, 40, 40, 80, 60])])
  assert.ok(Paint.valid(art)); assert.equal(a.clean(art), art)             // the Shelf keeps and sends it as it is
  // every tool draws without a canvas feature the room's Canvas lacks, and leaves the brush opaque again
  const calls = {}
  const ctx = new Proxy({ globalAlpha: 1 }, { get: (t, k) => k in t ? t[k] : (...args) => { calls[k] = (calls[k] || 0) + 1 }, set: (t, k, v) => { t[k] = v; return true } })
  const all = Paint.join("1", Paint.TOOLS.map((_, tool) => Paint.stroke("3", Paint.brushChar(tool, 2), [100, 100, 300, 260, 500, 180, 700, 400])))
  Paint.draw(ctx, 742, 500, all)
  assert.equal(ctx.globalAlpha, 1)
  assert.ok(calls.fillRect === 1 && calls.stroke >= 4 && calls.fill >= 4 && calls.rect > 20)
  for (const k of Object.keys(calls)) assert.ok(["clearRect", "fillRect", "beginPath", "moveTo", "lineTo", "quadraticCurveTo", "closePath", "stroke", "fill", "rect", "arc", "save", "restore", "translate", "scale", "fillText"].includes(k), k)
  const before = { ...calls }
  Paint.drawMore(ctx, 500, all + "." + box, all.length)                    // one stroke more costs one stroke
  assert.equal(calls.fillRect, before.fillRect); assert.equal(calls.fill, before.fill + 1); assert.equal(calls.clearRect, before.clearRect)
})

test("the room paints with strokes only: no image file is written or read by the studio", () => {
  const room = at("room/Room.qml")
  assert.doesNotMatch(room, /toDataURL|\.save\(|loadImage/)
  assert.match(at("Library.qml"), /property QtObject gallery: Gallery \{ library: lib; store: saved \}/)
  assert.match(at("Gallery.qml"), /shared: false, sent: false/)       // keeping does not share
})

test("words are a stroke: the point they are set on, then two characters a letter", () => {
  assert.equal(Paint.TOOLS[Paint.WORDS], "Words"); assert.equal(Paint.isShape(Paint.WORDS), false)
  assert.equal(Paint.TOOLS.indexOf("Filled round"), 8)                     // new tools went on the end: old pictures keep theirs
  const pts = Paint.wordPoints(700.4, 500, "  Build   the Parallel λ Ж \u0007")
  assert.equal(Paint.wordsOf(pts), "Build the Parallel λ Ж")               // spaces closed up, what cannot be printed dropped
  const s = Paint.wordStroke("3", Paint.brushChar(Paint.WORDS, 2), pts)
  assert.equal(s.length, 2 + 4 + 2 * 22)
  const art = Paint.join("0", [Paint.stroke("1", "1", [5, 5, 9, 9]), s])
  assert.ok(Paint.valid(art)); assert.equal(a.clean(art), art)             // the Shelf keeps and sends it as any other picture
  assert.equal(Paint.points(art), 2 + 12)
  assert.equal(Paint.wordsOf(Paint.pointsOf(s)), "Build the Parallel λ Ж")
  assert.deepEqual([...Paint.pointsOf(s).slice(0, 2)].join(","), "700,500")
  const odd = Paint.wordStroke("0", Paint.brushChar(Paint.WORDS, 0), Paint.wordPoints(10, 10, "abc"))
  assert.equal((odd.length - 2) % 4, 0); assert.equal(Paint.wordsOf(Paint.pointsOf(odd)), "abc")       // an odd letter is padded, and the padding is not a letter
  assert.equal(Paint.wordsOf(Paint.wordPoints(0, 0, "x".repeat(200))).length, Paint.WORDS_MAX)
  assert.ok(Paint.isLine(9) && Paint.isLine(13) && Paint.isLine(4) && !Paint.isLine(12))
  let said = ""
  const ctx = new Proxy({ globalAlpha: 1 }, { get: (t, k) => k in t ? t[k] : (...args) => { if (k === "fillText") said = args[0] }, set: (t, k, v) => { t[k] = v; return true } })
  Paint.setFace("Some Serif"); Paint.draw(ctx, 742, 500, art)
  assert.equal(said, "Build the Parallel λ Ж"); assert.equal(ctx.font, '92px "Some Serif"')
})

test("the Logos picture on the art page is a picture like any other: it can be kept, hung and drawn", () => {
  assert.equal(a.clean(Lessons.HOUSE), Lessons.HOUSE)
  assert.ok(Lessons.HOUSE.length < 24000, "and does not take long to draw")
})
