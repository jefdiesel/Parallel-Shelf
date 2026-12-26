// Tests for the mouse and Bagira's hunt for him (src/qml/room/mouse.mjs, and mouseSeen in logic.mjs).
import test from "node:test"
import assert from "node:assert/strict"
import * as Logic from "../src/qml/room/logic.mjs"
import * as Mouse from "../src/qml/room/mouse.mjs"

const dice = (seed) => () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff }
const PLACES = Object.keys(Logic.CAT_PLACES).filter((n) => Logic.CAT_PLACES[n].rest && !Logic.CAT_PLACES[n].visit && !Logic.CAT_PLACES[n].tour)
// one visit, as the room runs it (musStep and musHunt in Room.qml)
function visit(place, you, random, miss) {
    const cat = Logic.newCat("rug"), m = Mouse.newMouse(random), dt = 1 / 60, seen = []
    Logic.catPut(cat, place, Logic.CAT_PLACES[place].rest[0], 9999); m.wait = 0
    let hunt = 0, end = "", T = 0
    for (; T < 60; T += dt) {
        if (!hunt && Mouse.mouseLoose(m)) hunt = 6
        if (hunt === 6 && !Mouse.mouseLoose(m)) hunt = 8
        else if (hunt === 6) { if (Logic.mouseSeen(cat, m, miss)) hunt = 7; else if (cat.mode === "rest") { cat.fast = cat.hurry = cat.tour = true; Logic.catPlay(cat, m.x, m.z, 0.9) } }
        else if (hunt === 7) {
            while (cat.game.news.length) { const w = cat.game.news.shift(); if (w === "bolt") Mouse.mouseFlees(m); if (w === "caught" || w === "missed") end = w }
            if (cat.game.do === "over") { Logic.woolOver(cat); hunt = 8 }
        }
        Logic.catStep(cat, dt, you, "", random); Mouse.mouseStep(m, dt, true, hunt === 6 || hunt === 7, Logic.catClear, cat, you, random)
        for (const v of [m.x, m.z, m.a, m.up, m.flat, cat.x, cat.y, cat.z]) assert.ok(isFinite(v), place)
        if (m.do !== seen[seen.length - 1]) seen.push(m.do)
        if (m.do === "home" && T > 1 && hunt !== 7) break
    }
    return { end, m, cat, seen, T }
}
const at = (x, z) => ({ x, z, y: 0, sit: 0, low: 0, vx: 0, vz: 0, yaw: 0 })

test("she catches him wherever she rested, and he gets home", () => {
    const random = dice(7), spots = [[0, 1.4], [0.9, 0.0], [-0.4, 0.6], [-1.2, 1.5]]
    let caught = 0, visits = 0
    for (let i = 0; i < PLACES.length * 8; i++) {
        const place = PLACES[i % PLACES.length]
        const r = visit(place, at(...spots[i % 4]), random, false)
        assert.ok(r.T < 50, `${place}: done in time (${r.seen.join(" ")})`)
        assert.equal(r.m.do, "home"); assert.ok(r.m.wait >= 20); assert.equal(r.cat.game, null)
        if (r.seen.includes("eat")) { visits++; if (r.end === "caught") { caught++; assert.ok(r.seen.includes("held") && r.seen.includes("free")) } }
    }
    assert.ok(visits > 100 && caught > visits * 0.9, `${caught} of ${visits}`)
})
test("when he is quicker she is left with the hole", () => {
    const random = dice(3); let missed = 0
    for (let i = 0; i < 12; i++) { const r = visit(["mid", "rug", "door"][i % 3], at(0.9, 1.5), random, true); assert.ok(!r.seen.includes("held")); if (r.end === "missed") missed++ }
    assert.ok(missed >= 9, String(missed))
})
test("he stays in when somebody is at his door", () => {
    const random = dice(5)
    const you = visit("top3", at(-2.0, 1.0), random, false), her = visit("water", at(0.9, 1.5), random, false)
    for (const r of [you, her]) { assert.deepEqual(r.seen.filter((s) => s !== "home"), ["peek", "duck"]); assert.ok(r.m.wait < 60, "he tries again soon") }
})
test("he has no words, only small sounds", () => {
    const random = dice(9), m = Mouse.newMouse(random), cat = Logic.newCat("rug"); m.wait = 0; Logic.catPut(cat, "top3", "lie", 9999)
    Mouse.mouseStep(m, 1 / 60, true, false, Logic.catClear, cat, at(1, 1.6), random); assert.deepEqual(m.news, ["squeak1"], "who is there?")
    m.x = 0; m.z = 0.4; m.do = "free"; m.t = 0; m.news = []
    for (let i = 0; i < 240; i++) Mouse.mouseStep(m, 1 / 60, true, false, Logic.catClear, cat, at(1, 1.6), random)
    assert.deepEqual(m.news, ["squeak3"], "thank you, once")
})
test("the room's business keeps him in", () => {
    const m = Mouse.newMouse(dice(1)), cat = Logic.newCat("rug"); m.wait = 0.01
    for (let i = 0; i < 600; i++) assert.equal(Mouse.mouseStep(m, 1 / 60, false, false, Logic.catClear, cat, at(0, 1)), false)
    Mouse.mouseFlees(m); assert.equal(m.do, "home")
})
