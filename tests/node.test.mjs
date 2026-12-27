import test from "node:test"
import assert from "node:assert/strict"
import * as node from "../src/qml/room/node.mjs"

const ID = "f44d00112233445566778899aabbccdd00112233445566778899aabbccdde2f5"

test("an answer comes out of whatever it was wrapped in", () => {
  const info = { height: 5, slot: 9 }
  for (const raw of [info, JSON.stringify(info), JSON.stringify(JSON.stringify(info)), { success: true, value: info, error: null }, JSON.stringify({ success: true, value: JSON.stringify(info) }), { cryptarchia_info: info }])
    assert.deepEqual(node.answer(raw), { ok: true, value: info, error: "" })
  assert.deepEqual(node.answer({ success: true, value: ID }), { ok: true, value: ID, error: "" })
  assert.deepEqual(node.answer({ success: true, value: "1250000000" }).value, "1250000000", "an amount stays written out")
  assert.deepEqual(node.answer({ success: true, value: [ID] }).value, [ID])
  assert.deepEqual(node.answer({ success: true, value: null }), { ok: true, value: null, error: "" })
  for (const raw of [{ success: false, value: null, error: "The node is not running." }, JSON.stringify({ error: "The node is not running." })])
    assert.deepEqual(node.answer(raw), { ok: false, value: null, error: "The node is not running." })
  assert.equal(node.answer("").ok, false)
  assert.equal(node.answer(undefined).ok, false)
})
test("the chain and its clock, as node 0.4.4 gives them", () => {
  const c = node.chainOf({ lib: ID, lib_slot: 90, tip: ID, slot: 100, height: 7, mode: "Online" }, null)
  assert.equal(c.state, "Online"); assert.equal(c.final, 90); assert.equal(c.tipSlot, 100); assert.equal(c.peers, -1)
  assert.equal(node.chainOf({ height: 7, mode: "NotStarted" }, null).state, "Bootstrapping")
  for (const odd of [null, [], "x", 4, {}, { height: "many" }, { height: -4 }]) assert.equal(node.chainOf(odd, null), null)
  const t = node.clockOf({ genesis_time: "2026-09-28T12:30:00Z", current_slot: 689400, current_epoch: 19, era_timings: { 0: { slot_duration_ms: 1000 }, 12: { slot_duration_ms: 2000 }, 40: { slot_duration_ms: 500 } } })
  assert.deepEqual(t, { epoch: 19, now: 689400, genesis: Date.UTC(2026, 8, 28, 12, 30), tick: 2000 }, "the tick of the era it is in")
  assert.equal(node.clockOf({ current_slot: 4, current_epoch: 0 }).tick, 1000)
  assert.equal(node.clockOf([]), null)
})
test("amounts are added and written without losing a digit", () => {
  assert.equal(node.sum(["18446744073709551615", "1"]), "18446744073709551616")
  assert.equal(node.sum(["0", "0"]), "0"); assert.equal(node.sum([]), "0")
  assert.equal(node.sum(["5", "?"]), "", "one account not read: no sum rather than a wrong one")
  assert.equal(node.tokens("1250000000"), "1.25"); assert.equal(node.tokens("1"), "0.000000001"); assert.equal(node.tokens("0"), "0")
  assert.equal(node.tokens("1234567000000000"), "1,234,567"); assert.equal(node.tokens("a"), ""); assert.equal(node.tokens(""), "")
})
test("a block, its age and what is written of it", () => {
  const b = node.blockOf({ header: { parent_block: ID, slot: 50 }, transactions: [{ mantle_tx: { ops: [{}, {}] } }, { mantle_tx: {} }, null] }, "ab", 12)
  assert.deepEqual(b, { id: "ab", height: 12, slot: 50, parent: ID, deals: 3, steps: 2 })
  for (const odd of [null, {}, { header: {} }, { header: { parent_block: "zz", slot: 1 } }]) assert.equal(node.blockOf(odd, "ab", 1), null)
  assert.equal(node.ago(5000), "5 s ago"); assert.equal(node.ago(120000), "2 min ago"); assert.equal(node.ago(7200000), "2 h ago"); assert.equal(node.ago(-5), "")
  assert.equal(node.short(ID), "f44d0011…dde2f5"); assert.equal(node.short("ab"), "ab")
})
test("mining, errors and the log are put in plain words", () => {
  assert.deepEqual(node.miningOf({ is_mining: true, are_rewards_enabled: true, auto_claim: { is_armed: false, targets: [{}] } }), { on: true, paid: true, auto: false, accounts: 1 })
  assert.equal(node.miningOf(null), null)
  assert.equal(node.plain("Failed to claim PoW rewards: NoClaimTarget").includes("NoClaimTarget"), false)
  assert.equal(node.plain("The node is not running."), "The node is not running.")
  assert.equal(node.plain("something\n  new"), "something new"); assert.ok(node.plain("x".repeat(900)).length <= 180); assert.ok(node.plain("").length)
  assert.deepEqual(node.logLine("2026-12-19T21:25:48.416280Z ERROR logos_blockchain_node: gone"), { at: "21:25:48", grade: "error", says: "logos_blockchain_node: gone" })
  assert.equal(node.logLine("2026-12-19T21:25:48Z  INFO a: b").grade, "")
  assert.deepEqual(node.logLine("no time here"), { at: "", grade: "", says: "no time here" })
})
test("a node that has every block and is not online yet says so, and for how long", () => {
  const at = (o) => ({ state: "Bootstrapping", now: 70000, tipSlot: 69900, tick: 1000, ...o })
  assert.equal(node.settling(at({})), true)
  assert.equal(node.settling(at({ tipSlot: 60000 })), false, "blocks are missing")
  assert.equal(node.settling(at({ state: "Online" })), false)
  assert.equal(node.settling(at({ now: -1 })), false); assert.equal(node.settling(at({ tipSlot: 0 })), false); assert.equal(node.settling(null), false)
  assert.equal(node.settlesIn(0, 5), 0); assert.equal(node.settlesIn(1000, 1000), 60); assert.equal(node.settlesIn(1000, 1000 + 45 * 60000), 15); assert.equal(node.settlesIn(1000, 1000 + 90 * 60000), 0)
})
test("how far the node has come, step by step", () => {
  const some = { waiting: 1, total: "5" }, none = { waiting: 0, total: "0" }, old = { total: "5", notes: 1 }, young = { total: "0", notes: 0 }
  for (const s of ["off", "away", "stopping", ""]) assert.equal(node.laneOf(s, "5", old, some), -1)
  assert.equal(node.laneOf("starting", "", null, null), 0)
  assert.equal(node.laneOf("syncing", "5", old, some), 1)
  for (const empty of ["", "0", null, undefined]) assert.equal(node.laneOf("online", empty, null, null), 2, "it waits for tokens")
  assert.equal(node.laneOf("online", "10", young, none), 3)
  assert.equal(node.laneOf("online", "10", old, none), 4)
  assert.equal(node.laneOf("online", "", old, some), 5)
  assert.equal(node.short(ID, 6, 4), "f44d00…e2f5")
})
