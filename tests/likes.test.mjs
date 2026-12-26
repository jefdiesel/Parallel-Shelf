// Tests for src/qml/likes.js: what a like for a shared picture is, and which
// picture hangs by the door. Run with: node --test tests/likes.test.mjs

import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import vm from "node:vm"
import { createHash } from "node:crypto"

const strip = (t) => t.replace(/^\.import[^\n]*\n/gm, "").replace(/^\.pragma library\n/m, "")
const at = (n) => readFileSync(new URL("../src/qml/" + n, import.meta.url), "utf8")
const Catalog = {}
vm.runInNewContext(strip(at("sign.js")) + "\n" + strip(at("catalog.js")), Catalog)
const l = { Catalog }
vm.runInNewContext(strip(at("likes.js")), l)

const md5 = (t) => createHash("md5").update(t).digest("hex")
const NOW = 1800000000000, DAY = 86400000
const like = (k, art, extra) => Object.assign({ id: md5("id " + k), art: md5(art), said: l.said(md5(art)), at: NOW - 100000 + k }, extra || {})
const same = (got, want) => assert.equal(JSON.stringify(got), JSON.stringify(want))

test("likes go on their own topic, and a test run's stay beside its test catalog", () => {
  assert.equal(l.topicFor(""), "/parallel-shelf/1/likes/json")
  assert.equal(l.topicFor("/parallel-shelf-test/run-7/catalog/json"), "/parallel-shelf-test/run-7/likes/json")
  assert.equal(l.topicFor("/somewhere/else"), "/parallel-shelf/1/likes/json")
})

test("a like says which picture and nothing about who, and is read back as written", () => {
  const e = like(1, "a"), doc = l.likeDocument(e, md5("by"))
  same(Object.keys(JSON.parse(doc)).sort(), ["art", "at", "by", "id", "kind", "v"])
  for (const body of [doc, Buffer.from(doc).toString("base64")]) {
    const got = l.read(body)
    assert.deepEqual([got.id, got.by, got.art, got.said, got.at], [e.id, md5("by"), e.art, "like|" + e.art, e.at])
  }
  same(l.read(l.doneDocument(e.id, md5("s"))), { done: true, id: e.id, secret: md5("s") })
  for (const no of ["", "{", "[]", JSON.stringify({ kind: "art-like", id: "x", by: md5("b"), art: md5("a"), at: 1 }), doc.replace(md5("a"), "../../x"), doc.replace(/"at":\d+/, '"at":-4'), doc.replace(md5("by"), "me")])
    assert.equal(l.read(no), null, no.slice(0, 60))
})

test("one like is counted once, yours once for each picture, and not after thirty days", () => {
  const one = l.withLike([], [], like(1, "a"), NOW)
  assert.equal(l.withLike(one, [], like(1, "a"), NOW), null)
  assert.equal(l.withLike([], [md5("id 1")], like(1, "a"), NOW), null, "taken back: an old copy does not bring it again")
  assert.equal(l.withLike([], [], like(1, "a", { at: NOW - 31 * DAY }), NOW), null)
  assert.equal(l.withLike([], [], like(1, "a", { at: NOW + 9 * DAY }), NOW)[0].at, NOW, "a clock ahead of ours")
  const mine = l.withLike(one, [], like(2, "a", { mine: true, secret: md5("s"), sentAt: 0 }), NOW)
  assert.equal(mine.length, 2)
  assert.equal(l.withLike(mine, [], like(3, "a", { mine: true, secret: md5("t"), sentAt: 0 }), NOW), null)
  assert.equal(l.fresh(mine, NOW), mine)
  assert.equal(l.fresh(mine, NOW + 31 * DAY).length, 0)
})

test("a flood for one picture neither grows the list without end nor pushes yours out", () => {
  let list = l.withLike([], [], like(0, "mine", { mine: true, secret: md5("s"), sentAt: 0, at: NOW - 5 * DAY }), NOW)
  for (let k = 1; k < 1500; k++) list = l.withLike(list, [], like(k, "p" + (k % 5)), NOW) || list
  assert.equal(list.length, 600)
  assert.ok(list.some((e) => e.mine))
  const n = l.counts(list)
  assert.ok(Object.values(n).every((c) => c <= 200))
  assert.ok(list.every((e, i) => !i || list[i - 1].at >= e.at), "newest first")
})

test("the most liked of the pictures that went out hangs by the door; of two alike the newer", () => {
  const pic = (name, at, extra) => Object.assign({ id: md5(name), at, shared: true }, extra || {})
  const pics = [pic("a", NOW - 3000), pic("b", NOW - 2000), pic("c", NOW - 1000), pic("home", NOW, { shared: false }), pic("old", NOW - 40 * DAY)]
  const n = (o) => Object.fromEntries(Object.entries(o).map(([k, v]) => [md5(k), v]))
  assert.equal(l.best(pics, {}, NOW), null)
  assert.equal(l.best([], n({ a: 3 }), NOW), null)
  assert.equal(l.best(pics, n({ a: 3, b: 2 }), NOW), pics[0])
  assert.equal(l.best(pics, n({ a: 3, b: 3, c: 1 }), NOW), pics[1])
  assert.equal(l.best(pics, n({ a: 1, home: 9, old: 9 }), NOW), pics[0])
})

test("what is saved comes back, secrets only for your own", () => {
  let list = l.withLike([], [], like(1, "a"), NOW)
  list = l.withLike(list, [], like(2, "b", { mine: true, secret: md5("s"), sentAt: 7 }), NOW)
  const back = l.readSaved(l.saveText(list, [md5("gone")]), NOW)
  same(back.list, list); same(back.gone, [md5("gone")])
  assert.equal(back.list.filter((e) => e.secret).length, 1)
  for (const bad of ["", "{broken", "[]", '{"list":7,"gone":{}}', '{"list":[null,7,{"id":"x"}],"gone":[3]}']) same(l.readSaved(bad, NOW), { list: [], gone: [] })
})
