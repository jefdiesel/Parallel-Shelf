// Tests for the Reading Shelf's list (src/qml/catalog.js): only what you put on it yourself, kept as
// content ids on this machine.
// Run with: node --test tests/reading_shelf.test.mjs

import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import vm from "node:vm"

const strip = (t) => t.replace(/^\.import[^\n]*\n/gm, "").replace(/^\.pragma library\n/m, "")
const at = (n) => readFileSync(new URL("../src/qml/" + n, import.meta.url), "utf8")
const c = {}
vm.runInNewContext(strip(at("sign.js")) + "\n" + strip(at("catalog.js")), c)
const same = (got, want) => assert.equal(JSON.stringify(got), JSON.stringify(want))

test("what was saved is read back as plain ids, each once", () => {
  same(c.readingShelfList(JSON.stringify(["zAbc1", "zDef2", "zAbc1"])), ["zAbc1", "zDef2"])
  same(c.readingShelfList(""), [])
  same(c.readingShelfList("{broken"), [])
  same(c.readingShelfList(JSON.stringify({ a: 1 })), [])
  same(c.readingShelfList(JSON.stringify(["fine", "", 7, null, "two words", "<b>", "a".repeat(129), "a".repeat(128)])), ["fine", "a".repeat(128)])
})

test("a shelf holds no more than two hundred books", () => {
  const many = Array.from({ length: 500 }, (_, i) => "z" + i)
  assert.equal(c.readingShelfList(JSON.stringify(many)).length, 200)
  assert.equal(c.readingShelfWith(many, "zNew", true).length, 200)
  assert.equal(c.readingShelfWith(many, "zNew", true)[0], "zNew")
})

test("a book is put on, at the front, and taken off", () => {
  same(c.readingShelfWith([], "zA", true), ["zA"])
  same(c.readingShelfWith(["zA"], "zB", true), ["zB", "zA"])
  same(c.readingShelfWith(["zB", "zA"], "zA", true), ["zA", "zB"])       // put on again: it only moves to the front
  same(c.readingShelfWith(["zB", "zA"], "zB", false), ["zA"])
  same(c.readingShelfWith(["zA"], "zNotThere", false), ["zA"])
  same(c.readingShelfWith(["zA"], "not an id!", true), ["zA"])
  same(c.readingShelfWith(null, "zA", true), ["zA"])
})
