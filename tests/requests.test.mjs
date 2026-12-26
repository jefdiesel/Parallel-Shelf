// Tests for src/qml/requests.js: what a book request is, and how the ledger
// keeps its lines. Run with: node --test tests/requests.test.mjs

import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import vm from "node:vm"
import { createHash } from "node:crypto"

const strip = (t) => t.replace(/^\.import[^\n]*\n/gm, "").replace(/^\.pragma library\n/m, "")
const at = (n) => readFileSync(new URL("../src/qml/" + n, import.meta.url), "utf8")
const Catalog = {}
vm.runInNewContext(strip(at("sign.js")) + "\n" + strip(at("catalog.js")), Catalog)
const r = { Catalog }
vm.runInNewContext(strip(at("requests.js")), r)

const md5 = (s) => createHash("md5").update(s).digest("hex")
const secret = (n) => md5("secret " + n)
const NOW = 1800000000000
const line = (n, text, extra) => Object.assign({ id: md5(secret(n)), text, at: NOW - n * 1000 }, extra || {})
const same = (got, want) => assert.equal(JSON.stringify(got), JSON.stringify(want))

test("requests go on their own topic, and a test run's stay beside its test catalog", () => {
  assert.equal(r.topicFor(""), "/parallel-shelf/1/requests/json")
  assert.notEqual(r.topicFor(""), Catalog.topicFor(""))
  assert.equal(r.topicFor("/parallel-shelf-test/run-7/catalog/json"), "/parallel-shelf-test/run-7/requests/json")
  assert.equal(r.topicFor("/somewhere/else"), "/parallel-shelf/1/requests/json")
})

test("a request is read back as written, from plain JSON or base64", () => {
  const doc = r.askDocument(md5("s"), md5("by"), "  The Machine\n Stops  ", NOW)
  same(r.read(doc), { ask: true, id: md5("s"), by: md5("by"), text: "The Machine Stops", at: NOW })
  same(r.read(Buffer.from(doc).toString("base64")), { ask: true, id: md5("s"), by: md5("by"), text: "The Machine Stops", at: NOW })
  const done = r.doneDocument(md5(secret(1)), secret(1))
  same(r.read(done), { done: true, id: md5(secret(1)), secret: secret(1) })
})

test("what is not a request is refused", () => {
  for (const body of ["", "nonsense", "{}", JSON.stringify({ kind: "shelf", cid: "z" }),
    JSON.stringify({ kind: "book-request", id: "short", text: "x", at: NOW }),
    JSON.stringify({ kind: "book-request", id: md5("a"), by: md5("by"), text: "   ", at: NOW }),
    JSON.stringify({ kind: "book-request", id: md5("a"), by: md5("by"), text: "...", at: NOW }),
    JSON.stringify({ kind: "book-request", id: md5("a"), by: md5("by"), text: "x", at: 0 }),
    JSON.stringify({ kind: "book-request", id: md5("a"), by: md5("by"), text: { a: 1 }, at: NOW }),
    JSON.stringify({ kind: "book-request", id: md5("a"), text: "nobody's", at: NOW }),
    JSON.stringify({ kind: "book-request-done", id: md5("a"), secret: "nope" })])
    assert.equal(r.read(body), null, body)
})

test("a long request is cut to the ledger's line length and keeps no control characters", () => {
  const got = r.read(r.askDocument(md5("a"), md5("by"), "x".repeat(500) + "\u0007", NOW))
  assert.equal(got.text.length, r.TEXT_MAX)
  assert.equal(r.read(JSON.stringify({ kind: "book-request", id: md5("a"), by: md5("by"), text: "a\u0000b\tc", at: NOW })).text, "ab c")
})

test("lines stay newest first, and the same words are written once", () => {
  let list = []
  list = r.withLine(list, [], line(30, "Utopia"), NOW)
  list = r.withLine(list, [], line(10, "Leviathan"), NOW)
  list = r.withLine(list, [], line(20, "Common Sense"), NOW)
  same(list.map((e) => e.text), ["Leviathan", "Common Sense", "Utopia"])
  assert.equal(r.withLine(list, [], line(5, "  common   SENSE! "), NOW), null)
  assert.equal(r.withLine(list, [], line(10, "Another"), NOW), null, "the same id twice")
})

test("a line from a clock ahead of ours counts as now; one past its time is not kept", () => {
  const ahead = r.withLine([], [], { id: md5("a"), text: "Ahead", at: NOW + 9e9 }, NOW)
  assert.equal(ahead[0].at, NOW)
  assert.equal(r.withLine([], [], { id: md5("b"), text: "Old", at: NOW - r.KEEP_MS - 1 }, NOW), null)
  const list = [{ id: md5("c"), text: "Old", at: NOW - r.KEEP_MS - 1 }, { id: md5("d"), text: "New", at: NOW }]
  same(r.fresh(list, NOW).map((e) => e.text), ["New"])
})

test("a crossed-out line is gone for good, even when an old copy arrives later", () => {
  let list = r.withLine([], [], line(1, "Utopia"), NOW)
  const id = list[0].id
  list = r.withoutLine(list, id)
  const gone = r.withGone([], id)
  assert.equal(list.length, 0)
  assert.equal(r.withLine(list, gone, line(1, "Utopia"), NOW), null)
  same(r.withGone(gone, id), gone)
})

test("the ledger stops at its limit: the oldest lines of others go, your own stay", () => {
  let list = r.withLine([], [], line(9000, "Mine, and old", { mine: true, secret: secret(9000), sent: true }), NOW)
  for (let i = 0; i < r.KEEP_MAX + 20; i++)
    list = r.withLine(list, [], line(i + 1, "Book number " + i), NOW) || list
  assert.equal(list.length, r.KEEP_MAX)
  assert.ok(list.some((e) => e.mine && e.text === "Mine, and old"))
  assert.equal(list[0].text, "Book number 0")
})

test("the saved ledger comes back as it was, and only your own lines keep a secret", () => {
  let list = r.withLine([], [], line(2, "Theirs"), NOW)
  list = r.withLine(list, [], line(1, "Mine", { mine: true, secret: secret(1), sent: false }), NOW)
  const text = r.saveText(list, [md5("gone")])
  const back = r.readSaved(text, NOW)
  same(back.list, list)
  same(back.gone, [md5("gone")])
  assert.equal(JSON.parse(text).list[1].secret, undefined)
  same(r.readSaved("not json", NOW), { list: [], gone: [] })
  same(r.withSent(back.list, back.list[0].id)[0].sent, true)
})

test("your own lines are counted apart from other readers'", () => {
  assert.equal(r.countMine([{ mine: true }, { mine: false }, { mine: true }]), 2)
})

// The one who has the secret can take a note or a picture down, so it must not be guessable.
test("secrets come from the core's secure random source, never from Math.random", () => {
  for (const f of ["SharedList.qml", "Requests.qml", "Gallery.qml", "requests.js", "art.js"])
    assert.doesNotMatch(at(f), /Math\.random/, f)
  assert.match(at("SharedList.qml"), /"newSeed"/)
})
