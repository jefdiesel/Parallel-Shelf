// What this machine's blockchain node says, read. No Qt in here: tests/node.test.mjs runs it as it is.

// A module's answer out of whatever it came wrapped in: { ok, value, error }.
export function answer(raw) {
  let v = raw
  for (let i = 0; i < 6; i++) {
    if (typeof v === "string") { const s = v.trim(); if (!/^[[{"]/.test(s) && !/^(true|false|null)$/.test(s)) break; try { v = JSON.parse(s) } catch (e) { break } }
    else if (v && typeof v === "object" && !Array.isArray(v)) {
      if (v.success === false || (v.error && v.success !== true)) return { ok: false, value: null, error: String(v.error || "") }
      if (v.success === true) v = v.value === undefined ? null : v.value
      else if (v.cryptarchia_info) v = v.cryptarchia_info
      else if (v.value !== undefined && Object.keys(v).length === 1) v = v.value
      else break
    } else break
  }
  return v === undefined || v === "" ? { ok: false, value: null, error: "no answer" } : { ok: true, value: v, error: "" }
}
const isThing = (v) => !!v && typeof v === "object" && !Array.isArray(v)
export function whole(n) { const k = Number(n); return n !== null && n !== undefined && n !== "" && isFinite(k) && k >= 0 && k < 1e15 ? Math.floor(k) : -1 }
export function figure(n) { return n >= 0 ? String(Math.floor(n)).replace(/\B(?=(\d{3})+(?!\d))/g, ",") : "–" }
const isId = (s) => /^[0-9a-fA-F]{64}$/.test(String(s || ""))
export function short(id, head, tail) { const s = String(id || ""), a = head || 8, b = tail || 6; return s.length > 18 ? s.slice(0, a) + "…" + s.slice(-b) : s }

// where the chain is, or null
export function chainOf(value, was) {
  if (!isThing(value) || whole(value.height) < 0) return null
  const mode = String(value.state || value.mode || "")
  return { state: mode === "Online" ? "Online" : "Bootstrapping", height: whole(value.height), slot: whole(value.slot), tipSlot: whole(value.slot), final: whole(value.lib_slot),
           tip: /^[0-9a-fA-F]{12,}$/.test(String(value.tip || "")) ? String(value.tip) : "", lib: isId(value.lib) ? String(value.lib) : "", peers: was ? was.peers : -1, links: was ? was.links : -1, epoch: was ? was.epoch : -1,
           now: was ? was.now : -1, genesis: was ? was.genesis : 0, tick: was ? was.tick : 1000 }
}
// It has every block and is still not online: for a fixed hour after that a node only listens (docs.logos.co). now: the
// slot it is by the clock; a block comes about every thirty slots, so a tip within ten minutes of now is the newest.
export const SETTLES = 60 * 60 * 1000
export function settling(chain) { return !!chain && chain.state !== "Online" && chain.now > 0 && chain.tipSlot > 0 && (chain.now - chain.tipSlot) * (chain.tick || 1000) < 600000 }
// ... and how many minutes of it are left at the most, since it was first seen so; 0: it can be any moment
export function settlesIn(since, now) { return since > 0 ? Math.max(0, Math.ceil((SETTLES - (now - since)) / 60000)) : 0 }
// the clock: { epoch, now (the slot it is), genesis (ms), tick (ms a slot) }
export function clockOf(value) {
  if (!isThing(value)) return null
  let tick = 1000, from = -1
  const eras = isThing(value.era_timings) ? value.era_timings : {}, epoch = whole(value.current_epoch)
  for (const first of Object.keys(eras)) if (whole(first) > from && whole(first) <= Math.max(0, epoch) && whole(eras[first].slot_duration_ms) > 0) { from = whole(first); tick = whole(eras[first].slot_duration_ms) }
  const genesis = Date.parse(String(value.genesis_time || ""))
  return { epoch: epoch, now: whole(value.current_slot), genesis: isFinite(genesis) ? genesis : 0, tick: tick }
}
export function miningOf(value) {
  if (!isThing(value)) return null
  const auto = isThing(value.auto_claim) ? value.auto_claim : {}
  return { on: value.is_mining === true, paid: value.are_rewards_enabled !== false, auto: auto.is_armed === true, accounts: Array.isArray(auto.targets) ? auto.targets.length : 0 }
}
// Amounts are whole lepta written out in digits, too long for a number: 10^9 of them are one token.
const digits = (s) => /^\d{1,30}$/.test(String(s)) ? String(s).replace(/^0+(?=\d)/, "") : ""
export function sum(list) {
  let a = "0"
  for (const one of list) {
    const b = digits(one)
    if (!b) return ""
    let out = "", carry = 0
    for (let i = 1; i <= Math.max(a.length, b.length) || carry; i++) { const d = Number(a[a.length - i] || 0) + Number(b[b.length - i] || 0) + carry; out = d % 10 + out; carry = d > 9 ? 1 : 0 }
    a = out
  }
  return a
}
export function tokens(lepta) {
  const s = digits(lepta)
  if (!s) return ""
  const all = s.padStart(10, "0"), rest = all.slice(-9).replace(/0+$/, "")
  return all.slice(0, -9).replace(/\B(?=(\d{3})+(?!\d))/g, ",") + (rest ? "." + rest : "")
}
// How far it has come, as the Blockchain app counts it: started, online, funded, aged, proposing, earning. The step it is on; -1: none.
export function laneOf(stage, funds, stake, rewards) {
  if (stage === "starting") return 0
  if (stage === "syncing") return 1
  if (stage !== "online") return -1
  return rewards && rewards.waiting > 0 ? 5 : stake && stake.notes > 0 ? 4 : /[1-9]/.test(String(funds || "")) ? 3 : 2
}
// one block: { id, height, slot, parent, deals: [what each of its transactions does] }, or null
export function blockOf(value, id, height) {
  if (!isThing(value) || !isThing(value.header) || !isId(value.header.parent_block)) return null
  const list = Array.isArray(value.transactions) ? value.transactions : []
  return { id: String(id), height: height, slot: whole(value.header.slot), parent: String(value.header.parent_block), deals: list.length,
           steps: list.reduce((n, t) => n + (isThing(t) && isThing(t.mantle_tx) && Array.isArray(t.mantle_tx.ops) ? t.mantle_tx.ops.length : 0), 0) }
}
export function ago(ms) {
  const s = Math.floor(ms / 1000)
  return s < 0 ? "" : s < 60 ? s + " s ago" : s < 5400 ? Math.round(s / 60) + " min ago" : s < 129600 ? Math.round(s / 3600) + " h ago" : Math.round(s / 86400) + " days ago"
}
// What went wrong, for somebody who only wants to read: the node's own words where there are none better.
export function plain(error) {
  const e = String(error || "")
  if (/not running/i.test(e)) return "The node is not running."
  if (/NoClaimTarget/.test(e)) return "Every account chosen for claims is full. Choose another in the Blockchain app."
  if (/No PoW rewards|no.*claimable|nothing to claim/i.test(e)) return "Nothing is waiting to be claimed yet."
  if (/RewardBelowFee/.test(e)) return "The reward is smaller than the fee to claim it. Wait until more is waiting."
  if (/Corruption:/.test(e)) return "The node's database is damaged. Reset it in the Blockchain app, under Settings."
  if (/unknown field|missing field|invalid type/i.test(e)) return "The node's settings are from another version. Open the Blockchain app: it brings them up to date."
  if (/timeout|timed out|no answer|call failed/i.test(e)) return "The node did not answer. It may be busy: try again in a moment."
  return e.replace(/\s+/g, " ").trim().slice(0, 180) || "That did not work. The Node log may say why."
}
// a line of the node's log: { at: "21:25:48", grade: "error" | "warn" | "", says }
export function logLine(line) {
  const m = /^\d{4}-\d\d-\d\dT(\d\d:\d\d:\d\d)\S*\s+(ERROR|WARN|INFO|DEBUG|TRACE)\s+(.*)$/.exec(String(line || ""))
  return m ? { at: m[1], grade: m[2] === "ERROR" ? "error" : m[2] === "WARN" ? "warn" : "", says: m[3] } : { at: "", grade: "", says: String(line || "") }
}
