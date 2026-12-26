// Tests for the pictures to learn to draw with (src/qml/room/lessons.mjs).
// Run with: node --test tests/lessons.test.mjs

import { test } from "node:test"
import assert from "node:assert/strict"
import * as Lessons from "../src/qml/room/lessons.mjs"
import * as Paint from "../src/qml/room/paint.mjs"

test("there are fifteen pictures, five of them with the lambda and these last, and each has a name of its own", () => {
  assert.equal(Lessons.ALL.length, 15)
  assert.deepEqual(Lessons.ALL.map((l) => l.mark), Array(10).fill(false).concat(Array(5).fill(true)))
  assert.equal(new Set(Lessons.ALL.map((l) => l.key)).size, 15)
  assert.equal(new Set(Lessons.ALL.map((l) => l.name)).size, 15)
  for (const l of Lessons.ALL) assert.equal(l.areas.some((a) => a.name === "The lambda"), l.mark, l.key)
})

test("a finished picture is one the easel can hold, with room left to paint on", () => {
  for (const l of Lessons.ALL) {
    const art = Lessons.artOf(l)
    assert.ok(Paint.valid(art), l.key)
    assert.ok(Paint.fullness(art, Paint.effort(art)) < 0.4, l.key + " leaves room")
    assert.equal(Lessons.doneOf(l, Paint.strokesOf(art)), l.areas.length)
  }
})

test("the lambda keeps its own shape and proportions wherever it stands", () => {
  const plain = Lessons.lambda(700, 500, 900)
  const span = (e) => { const x = [], y = []; for (let i = 0; i < e.length; i += 2) { x.push(e[i]); y.push(e[i + 1]) } return { w: Math.max(...x) - Math.min(...x), h: Math.max(...y) - Math.min(...y), n: x.length } }
  const want = span(plain).w / span(plain).h
  assert.ok(Math.abs(want - 0.7338) < 0.004, "as wide as in tex/lambda.png")
  for (const l of Lessons.ALL.filter((l) => l.mark)) {
    const mark = l.areas.find((a) => a.name === "The lambda"), s = span(mark.edge)
    assert.ok(Math.abs(s.w / s.h - want) < 0.01, l.key)
    assert.ok([0, 1, 2].includes(mark.paint), l.key + ": in ink, paper or yellow")
  }
})

test("how far a picture has come is read off its strokes, whatever colour they were given", () => {
  const l = Lessons.byKey("boat")
  let strokes = []
  assert.equal(Lessons.doneOf(l, strokes), 0)
  strokes = strokes.concat(Lessons.strokesOf(l.areas[0]))
  assert.equal(Lessons.doneOf(l, strokes), 1)
  strokes = strokes.concat(Lessons.strokesOf(l.areas[1], "4", "#123456"))
  assert.equal(Lessons.doneOf(l, strokes), 2)
  assert.equal(Lessons.doneOf(l, strokes.concat([Paint.stroke("3", "0", [10, 10, 300, 300])])), 2, "a stroke of yours is not an area")
  assert.equal(Lessons.doneOf(l, Lessons.strokesOf(l.areas[1])), 0, "they come in their order")
})

test("following the dot fills every area of every picture", () => {
  for (const l of Lessons.ALL) for (const a of l.areas) {
    const cells = Lessons.squares(a.edge), on = new Uint8Array(cells.length), wide = Lessons.brushFor(cells)
    assert.ok(Lessons.count(cells) > 10, l.key + ", " + a.name + ": there is something to fill")
    let share = 0, rounds = 0
    while (!Lessons.enough(a, on) && rounds < 4) {
      const ways = Lessons.wayThrough(cells, on, wide)
      assert.ok(ways.length > 0 && ways.length < 30, l.key + ", " + a.name + ": " + ways.length + " ways")
      for (const w of ways) Lessons.dab(on, w, wide, 1)
      share = Lessons.share(cells, on); rounds++
    }
    assert.ok(rounds <= 2 && Lessons.enough(a, on) && share > 0.86, l.key + ", " + a.name + ": " + share.toFixed(2) + " after " + rounds)
  }
})

test("what you paint in a lesson stays as you painted it, and each area is full where your strokes have covered it", () => {
  for (const l of Lessons.ALL) {
    let strokes = []; const ends = []
    for (const a of l.areas) {
      const wide = Lessons.brushFor(Lessons.squares(a.edge)), n = ends.length
      for (let tries = 0; tries < 60 && Lessons.doneOf(l, strokes) === n; tries++) {
        const on = Lessons.paint(new Uint8Array(Lessons.ACROSS * Lessons.DOWN), strokes.slice(n ? ends[n - 1] : 0), l.paper)
        strokes = strokes.concat([Paint.setting({ width: wide }), Paint.stroke("3", "0", Lessons.wayThrough(Lessons.squares(a.edge), on, wide)[0])])
      }
      ends.push(strokes.length)
      assert.deepEqual(Lessons.endsOf(l, strokes), ends, l.key + ", " + a.name)
    }
    assert.ok(Paint.fullness(Paint.join(l.paper, strokes), Paint.effort(Paint.join(l.paper, strokes))) < 0.5, l.key + ": painted by hand it still leaves room on the sheet")
    // Undo and Redo, a stroke at a time, and then all at once as when it is read for the first time
    for (let n = strokes.length; n >= 0; n -= 2) assert.equal(Lessons.doneOf(l, strokes.slice(0, n)), ends.filter((e) => e <= n).length, l.key + ": " + n)
    for (let n = 0; n <= strokes.length; n += 2) assert.equal(Lessons.doneOf(l, strokes.slice(0, n)), ends.filter((e) => e <= n).length, l.key + ": " + n)
    Lessons.doneOf(Lessons.ALL[l === Lessons.ALL[0] ? 1 : 0], []); assert.deepEqual(Lessons.endsOf(l, strokes), ends)
    // another picture on the sheet: nothing is left of what was known
    assert.equal(Lessons.doneOf(l, ["30"].concat([Paint.stroke("1", "0", [5, 5, 9, 9])])), 0)
  }
})

test("a hole is a hole, two edges the same way are one area, and the eraser takes paint off", () => {
  const l = Lessons.byKey("mug"), handle = Lessons.squares(l.areas.find((a) => a.name === "The handle").edge)
  const at = (c, x, y) => c[Math.floor(y / Lessons.CELL) * Lessons.ACROSS + Math.floor(x / Lessons.CELL)]
  assert.equal(at(handle, 1040, 580), 0)
  assert.equal(at(handle, 1140, 560), 1)
  const trees = Lessons.squares(Lessons.byKey("sunrise").areas[4].edge)
  assert.equal(at(trees, 1245, 845), 1, "where two trees overlap")
  const box = Lessons.squares([100, 100, 500, 100, 500, 300, 100, 300]), line = [100, 200, 500, 200]
  const on = Lessons.paint(new Uint8Array(box.length), [Paint.setting({ width: 240 }), Paint.stroke("3", "0", line)], "4")
  assert.equal(Lessons.share(box, on), 1)
  Lessons.paint(on, [Paint.setting({ width: 100 }), Paint.stroke(Paint.ERASER, "0", line)], "4")
  assert.ok(Lessons.share(box, on) < 0.6)
})

test("another one is never the one you had, and one you have not finished while there is any", () => {
  const all = Lessons.ALL.map((l) => l.key)
  for (let i = 0; i < 40; i++) {
    const r = () => i / 40
    assert.notEqual(Lessons.another([], "cat", r), "cat")
    assert.equal(Lessons.another(all.filter((k) => k !== "fish"), "cat", r), "fish")
    assert.notEqual(Lessons.another(all, "cat", r), "cat")
  }
})

test("Bagira has a line for every area and one for the finished picture, short enough for her card, and none twice", () => {
  assert.deepEqual(Object.keys(Lessons.SAID), Lessons.ALL.map((l) => l.key))
  const all = []
  for (const l of Lessons.ALL) {
    assert.equal(Lessons.SAID[l.key].length, l.areas.length + 1, l.key)
    for (const said of Lessons.SAID[l.key]) { assert.ok(said.length <= 70, said); all.push(said) }
  }
  assert.equal(new Set(all).size, all.length)
})
