// Tests for how the room moves (src/qml/room/logic.mjs).
// Run with: node --test tests/room.test.mjs

import { test } from "node:test"
import assert from "node:assert/strict"
import * as room from "../src/qml/room/logic.mjs"

test("drawing out the desk's chair moves that chair and nothing else", () => {
  room.setDeskChair(0)
  const before = JSON.stringify(room.SOLIDS)
  room.setDeskChair(1)
  const moved = room.SOLIDS.filter((s, i) => JSON.stringify(s) !== JSON.stringify(JSON.parse(before)[i]))
  assert.equal(moved.length, 1)
  assert.deepEqual(moved[0].map((v) => +v.toFixed(2)), [-0.76, -0.28, -1.24, -0.64])
  room.setDeskChair(0)
  assert.equal(JSON.stringify(room.SOLIDS), before)
})

test("she finds her way between all her places, and never stands in the furniture", () => {
  const places = Object.keys(room.CAT_PLACES).filter((n) => !room.CAT_PLACES[n].visit)
  for (const from of places)
    for (const to of places)
      if (from !== to) assert.ok(room.catPath(from, to).length > 0, from + " to " + to)
  const cat = room.newCat(), you = { x: 0, y: 0, z: 1.2, yaw: 0, pitch: 0 }
  let seed = 7
  const random = () => (seed = (seed * 16807) % 2147483647) / 2147483647
  let changed = 0
  for (let i = 0; i < 60 * 1200; i++) if (room.catStep(cat, 1 / 60, you, "", random)) changed++
  for (const v of [cat.x, cat.y, cat.z, cat.a]) assert.ok(Number.isFinite(v))
  console.log("she changed in " + Math.round(changed / 720) + "% of the pictures")
})

test("on the desk's chair she scratches its back, comes to an end by herself, and gives the chair up to you", () => {
  const you = { x: 0, y: 0, z: 1.85, yaw: 0, pitch: 0 }, dt = 1 / 60
  const jump = () => {
    const cat = room.newCat("mid")
    room.catPut(cat, "office0", "sit"); assert.ok(room.catSend(cat, "office", you))
    let t = 0; while (cat.claw < 1 && t < 9) { room.catStep(cat, dt, you, "", () => 0.5); t += dt }
    assert.equal(cat.claw, 1); assert.equal(cat.place, "office")
    return cat
  }
  // a bout is some seconds long and ends without anybody's doing (how the paws go: the tests of the bout itself)
  let cat = jump()
  let t = 0; while (cat.claw > 0 && t < 16) { room.catStep(cat, dt, you, "", () => 0.5); t += dt }
  assert.equal(cat.claw, 0); assert.ok(t > 3 && t < 12, "a bout of " + t.toFixed(1) + " s")
  // you want to sit there: she stops and gets off, and does not go back while you have it
  cat = jump()
  t = 0; while (cat.y > 0 && t < 4) { room.catStep(cat, dt, you, "desk", () => 0.5); t += dt }
  assert.equal(cat.y, 0); assert.ok(t < 3, "off in " + t.toFixed(1) + " s")
  for (let i = 0; i < 200; i++) assert.notEqual(room.catChoose(cat, "desk"), "office")
})

test("beside the desk's chair you still get through to the reading bookcase and the desk", () => {
  for (const name of Object.keys(room.SPOTS)) for (const from of Object.keys(room.SPOTS)) {
    const a = room.SPOTS[from], b = room.SPOTS[name]
    assert.ok(room.wayFound(a.x, a.z, b.x, b.z), from + " to " + name)
  }
})

test("called or playing by the door, she does not jump at the party switch on her way", () => {
  let came = 0
  for (let x = -2.4; x <= 2; x += 0.1) for (let z = -1.2; z <= 2; z += 0.1) {
    const from = room.CAT_PLACES.mid.at
    if (room.catVisit({}, { x, z, yaw: 0 })) { came++; assert.ok(!room.catPath("mid", "you").some(([place]) => place === "swat"), "called at " + x + ", " + z) }
    const cat = Object.assign(room.newCat("mid"), { mode: "rest", x: from[0], y: 0, z: from[2] })
    if (room.catPlay(cat, x, z)) assert.ok(!cat.path.some(([place]) => place === "swat"), "playing at " + x + ", " + z)
  }
  assert.ok(came > 1000, "she can still come nearly everywhere: " + came)
})

test("on the tour she takes the painter's chair to the party switch, wherever she starts", () => {
  for (const from of Object.keys(room.CAT_PLACES).filter((n) => !room.CAT_PLACES[n].visit && !["swat", "stool", "partyA"].includes(n))) {              // (partyA: right under it, from there she jumps straight up)
    const way = room.catPath(from, "swat", { x: 0, z: 1.85 })
    assert.deepEqual(way.slice(-2).map(([place]) => place), ["stool", "swat"], from + ": " + way.map(([place]) => place).join(" "))
  }
})

// Throws a treat from where you stand, looking that way, and lets it come to rest.
function toss(x, z, yaw, pitch, cat, dt) {
  const cp = Math.cos(pitch), eye = [x, room.EYE, z], f = [-Math.sin(yaw) * cp, Math.sin(pitch), -Math.cos(yaw) * cp]
  const from = [x + 0.6 * f[0] + 0.3 * Math.cos(yaw), Math.max(0.3, room.EYE + 0.6 * f[1] - 0.15), z + 0.6 * f[2] - 0.3 * Math.sin(yaw)]
  const b = { r: 0.013, grip: 4.5, bounce: 0.25, spin: 0 }
  room.tossTreat(b, from, eye, f, cat)
  let t = 0
  while (room.ballStep(b, dt) && t < 5) t += dt
  const far = f[1] < 0 ? -room.EYE / f[1] : 99
  return { b, t, from, look: [x + f[0] * far, z + f[2] * far] }
}
// Nothing stands on the straight way over the floor.
function open(a, b) {
  for (let i = 0; i <= 40; i++) {
    const x = a[0] + (b[0] - a[0]) * i / 40, z = a[1] + (b[1] - a[1]) * i / 40
    if (x < room.ROOM.x0 + 0.2 || x > 2.1 || Math.abs(z) > 2.1 || room.SOLIDS.some((s) => x > s[0] - 0.03 && x < s[1] + 0.03 && z > s[2] - 0.03 && z < s[3] + 0.03)) return false
    for (const t of room.TURNED) {                            // (the armchair, in its own frame)
      const lx = t.c * (x - t.x) - t.s * (z - t.z), lz = t.s * (x - t.x) + t.c * (z - t.z)
      if (Math.abs(lx) < t.hx + 0.03 && lz > t.z0 - 0.03 && lz < t.z1 + 0.03) return false
    }
  }
  return true
}
const away = { x: 9, y: 0, z: 9 }

test("the ball of wool turns the way it rolls", () => {
  const turned = (q, v) => {                                 // v, turned by q
    const c = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], t = c(q, v).map((n) => 2 * n), u = c(q, t)
    return v.map((n, i) => n + q[3] * t[i] + u[i])
  }
  for (const [dx, dz] of [[1, 0], [0, 1], [-0.6, 0.8]]) {
    const b = Object.assign(room.newBall(), { q: [0, 0, 0, 1] }), quarter = 0.05 * Math.PI / 2
    for (let i = 0; i < 90; i++) room.ballRolls(b, dx * quarter / 90, dz * quarter / 90)
    const top = turned(b.q, [0, 1, 0])                       // a quarter round: what was on top now leads
    for (const [got, want] of [[top[0], dx], [top[1], 0], [top[2], dz]]) assert.ok(Math.abs(got - want) < 1e-3, dx + ", " + dz + ": " + top)
  }
})

test("the view turns at nine speeds, the middle one as the room was built, for the mouse and the arrow keys alike", () => {
  assert.equal(room.lookPace(0), 1)
  assert.equal(room.lookPace(undefined), 1); assert.equal(room.lookPace("x"), 1)
  for (let n = -room.LOOK_STEPS; n < room.LOOK_STEPS; n++) assert.ok(Math.abs(room.lookPace(n + 1) / room.lookPace(n) - 1.25) < 1e-12, "a quarter faster each step: " + n)
  assert.equal(room.lookStep(9), room.LOOK_STEPS); assert.equal(room.lookStep(-9), -room.LOOK_STEPS); assert.equal(room.lookStep(2.4), 2)
  assert.equal(room.lookPace(99), room.lookPace(room.LOOK_STEPS), "and no further than the last")
  assert.ok(room.lookPace(-room.LOOK_STEPS) > 0.4 && room.lookPace(room.LOOK_STEPS) < 2.5, "slow enough for a fast mouse, fast enough for a slow one")
  const turned = (pace) => { const p = room.newPlayer(); const a = p.yaw; room.walk(p, { turnL: true }, 0.1, pace); return p.yaw - a }
  assert.ok(turned(1) > 0 && Math.abs(turned(1) - turned(undefined)) < 1e-12, "the arrow keys turn as before when nothing is set")
  assert.ok(Math.abs(turned(room.lookPace(2)) / turned(1) - 1.5625) < 1e-9, "and faster by the same measure as the mouse")
  const walked = (pace) => { const p = room.newPlayer(); for (let i = 0; i < 30; i++) room.walk(p, { fwd: true }, 1 / 60, pace); return Math.hypot(p.vx, p.vz) }
  assert.equal(walked(room.lookPace(4)), walked(1), "it is the turning that changes, not the walking")
})

test("a treat comes to rest where you look on the floor", () => {
  let n = 0
  for (const dt of [1 / 144, 1 / 60, 1 / 25])
    for (let x = -1.5; x <= 1.4; x += 0.4) for (let z = -1; z <= 1.9; z += 0.4)
      for (let yaw = 0; yaw < 6.2; yaw += 0.4) for (let pitch = -1.15; pitch < -0.35; pitch += 0.15) {
        const got = toss(x, z, yaw, pitch, away, dt)
        assert.ok(got.b.still && got.t < 3, "it comes to rest")
        if (!open([got.from[0], got.from[2]], got.look) || !open([x, z], got.look)) continue
        const off = Math.hypot(got.b.x - got.look[0], got.b.z - got.look[1])
        assert.ok(off < 0.3, "off by " + off + " from " + [x, z, yaw, pitch, dt])
        n++
      }
  assert.ok(n > 1000, "tried " + n)
})

test("looking at her, it lands just short of her; looking elsewhere, it does not go to her", () => {
  let n = 0
  for (let x = -1.2; x <= 1; x += 0.3) for (let z = -0.8; z <= 1.8; z += 0.3) for (let a = 0; a < 6.2; a += 0.5) {
    const cat = { x: x + 1.5 * Math.cos(a), y: 0, z: z + 1.5 * Math.sin(a) }
    const yaw = Math.atan2(-(cat.x - x), -(cat.z - z)), pitch = Math.atan2(0.2 - room.EYE, 1.5)
    const got = toss(x, z, yaw + 0.05, pitch, cat, 1 / 60)
    if (!open([got.from[0], got.from[2]], [cat.x, cat.z])) continue
    const d = Math.hypot(got.b.x - cat.x, got.b.z - cat.z)
    assert.ok(d > 0.1 && d < 0.6, "it stops " + d + " from her")
    const past = toss(x, z, yaw + 0.8, pitch, cat, 1 / 60)
    if (open([past.from[0], past.from[2]], past.look)) assert.ok(Math.hypot(past.b.x - cat.x, past.b.z - cat.z) > 0.8)
    n++
  }
  assert.ok(n > 200, "tried " + n)
})

test("looking up it goes to the foot of the wall, looking at your feet it stays near", () => {
  const up = toss(0, 1, Math.PI, 1.2, away, 1 / 60)             // the wall behind the desk's chair
  assert.ok(up.b.z > 1.9 && Math.abs(up.b.x) < 0.3, "at the wall: " + [up.b.x, up.b.z])
  const level = toss(1, 1.7, Math.PI, 0, away, 1 / 60)
  assert.ok(level.b.z > 1.9, "at the wall: " + level.b.z)
  const down = toss(0, 0.3, Math.PI, -1.45, away, 1 / 60)
  const d = Math.hypot(down.b.x, down.b.z - 0.3)
  assert.ok(d > 0.3 && d < 0.7, "half a metre off: " + d)
})

test("nothing thrown comes to rest inside the armchair", () => {
  const t = room.TURNED[0]
  let near = 0
  for (let x = -1.4; x <= 1.4; x += 0.35) for (let z = -1; z <= 1.8; z += 0.35) for (let yaw = 0; yaw < 6.2; yaw += 0.3) {
    const { b } = toss(x, z, yaw, -0.45, away, 1 / 60)
    const lx = t.c * (b.x - t.x) - t.s * (b.z - t.z), lz = t.s * (b.x - t.x) + t.c * (b.z - t.z)
    if (Math.hypot(b.x - t.x, b.z - t.z) < 0.9) near++
    assert.ok(!(Math.abs(lx) < t.hx - 0.005 && lz > t.z0 + 0.005 && lz < t.z1 - 0.005), "inside it, thrown from " + [x, z, yaw])
  }
  assert.ok(near > 20, "some came near it: " + near)
})

// One round of the game with the wool: thrown from where you stand, until it lies before you again.
const chance = (seed) => () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647 }
function game(you, place, power, mind = "", dt = 1 / 60, each = null) {
  const cat = room.newCat(), ball = room.newBall(), random = chance(7), eye = [you.x, room.EYE, you.z], seen = []
  room.catPut(cat, place, "sit")
  const hand = [you.x + 0.2 * Math.cos(you.yaw) - 0.45 * Math.sin(you.yaw), 1.4, you.z - 0.2 * Math.sin(you.yaw) - 0.45 * Math.cos(you.yaw)]
  ;[ball.x, ball.y, ball.z] = hand
  assert.ok(room.woolReady(cat, ball), place + ": she sees it in your hand")
  for (let t = 0; t < 0.8; t += dt) room.catStep(cat, dt, you, "", random)
  assert.ok(cat.stalk > 0.9 && cat.wag > 0, "down on the floor, her behind going")
  room.woolThrow(ball, hand, eye, [-Math.sin(you.yaw) * 0.94, -0.34, -Math.cos(you.yaw) * 0.94], power, mind ? cat : null, mind === "flip")
  assert.ok(room.woolSeen(cat, ball, mind), place + ": she goes after it")
  let t = 0, most = 0
  for (; t < 15 && !(cat.game.do === "wait" && ball.still) && cat.game.do !== "over"; t += dt) {
    const was = [cat.x, cat.y, cat.z], slow = dt * room.woolPace(cat)
    room.woolRun(ball, slow, cat); room.catStep(cat, slow, you, "", random)
    most = Math.max(most, Math.hypot(cat.x - was[0], cat.y - was[1], cat.z - was[2]) / dt)
    for (const s of room.SOLIDS) assert.ok(!(cat.x > s[0] - 0.05 && cat.x < s[1] + 0.05 && cat.z > s[2] - 0.05 && cat.z < s[3] + 0.05), `${place}: into the furniture at ${cat.x.toFixed(2)},${cat.z.toFixed(2)}`)
    assert.ok(room.catBones(cat, t).every(Number.isFinite))
    seen.push(...cat.game.news.splice(0))
    if (each) each(cat, ball)
  }
  return { cat, ball, t, most, seen, off: Math.hypot(ball.x - you.x, ball.z - you.z) }
}
test("the wool's loose end trails behind it, hangs in the air, and comes to rest on the floor", () => {
  const b = room.newBall(), gap = (p, q) => Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2])
  const holds = () => {
    const at = b.thread; for (let i = 1; i < at.length; i++) assert.ok(gap(at[i], at[i - 1]) < 0.0285, "no piece is stretched: " + gap(at[i], at[i - 1]))
    const d = room.threadDrawn(b); assert.equal(d.length, 32); assert.ok(d.every(Number.isFinite))
    for (let i = 0; i < 8; i++) { assert.ok(d[4 * i + 1] > 0.002, "never under the floor"); const g = 16 * Math.floor(i / 4); assert.ok(gap([d[4 * i], d[4 * i + 1], d[4 * i + 2]], [d[g + 3], d[g + 7], d[g + 11]]) < d[g + 15], "in its ball") }
  }
  room.threadStep(b, 1 / 60); holds()
  assert.equal(room.threadStep(b, 1 / 60), false, "untouched it lies still")
  Object.assign(b, { x: 0, z: 1, y: 1.3 })                    // in your hand
  for (let i = 0; i < 120; i++) { room.threadStep(b, 1 / 60); holds() }
  assert.ok(b.thread.every((p, i) => !i || p[1] < b.thread[i - 1][1]), "it hangs down")
  Object.assign(b, { vx: 0.4, vy: 0.5, vz: -2.6, still: false })
  for (let i = 0; i < 400 && room.woolRun(b, 1 / 60); i++) { room.threadStep(b, 1 / 60); holds() }
  for (let i = 0; i < 120; i++) room.threadStep(b, 1 / 60)
  assert.ok(b.thread.every((p) => p[1] < 0.01 || gap(p, [b.x, 0, b.z]) < 0.1), "on the floor again")
  assert.ok(b.thread[3][2] > b.z + 0.08, "behind the wool, the way it came")
  assert.equal(room.threadStep(b, 1 / 60), false)
})
test("it is wool: it hardly bounces, and does not roll far", () => {
  const b = Object.assign(room.newBall(), { x: 0, y: 1.2, z: 1.6, vx: 0, vy: 0, vz: -2, still: false })
  let low = false, up = 0
  for (let i = 0; i < 2000 && room.ballStep(b, 1 / 120); i++) { if (b.y < 0.0501) low = true; if (low) up = Math.max(up, b.y) }
  assert.ok(up < 0.10, "after its first landing no higher than " + up)
  assert.ok(b.still && b.z > -0.6, "it lies at " + b.z)
})
test("she digs into the wool and pulls at its loose end, and brings it back all the same", () => {
  let dug = 0, pulled = 0
  for (const power of [0, 0.3, 0.6]) for (const place of ["mid", "rug", "door"]) {
    const g = game({ x: 0.1, y: 0, z: 1.7, yaw: 0.1, sit: 0, vx: 0, vz: 0 }, place, power, "", 1 / 60, (cat, ball) => { if (cat.game.do === "dig" && ball.pull) { pulled++; assert.ok(ball.pull[1] < 0.3 && Math.hypot(ball.pull[0] - ball.x, ball.pull[2] - ball.z) < 0.25) } })
    if (g.seen.includes("dig")) { dug++; assert.ok(g.seen.includes("back"), String(g.seen)) }
    assert.equal(g.ball.pull, null, "and lets go of it")
  }
  assert.ok(dug > 1 && pulled > 10, dug + ", " + pulled)
})
test("the wool rolls the same way however long the pictures take, and stops where it was said it would", () => {
  const ends = [1 / 120, 1 / 60, 1 / 25, 0.07].map((dt) => {
    const b = Object.assign(room.newBall(), { x: 0, y: 1.2, z: 1.5, vx: 0.7, vy: 1, vz: -2.6, still: false }), said = room.ballRest(b)
    for (let i = 0; i < 2000 && room.woolRun(b, dt); i++);
    assert.ok(Math.hypot(b.x - said[0], b.z - said[1]) < 1e-9, "where it was said")
    return [b.x, b.z]
  })
  for (const e of ends) assert.deepEqual(e, ends[0])
})
test("Bagira brings the wool back, from anywhere on the floor, by no way through the furniture", () => {
  let n = 0, back = 0
  for (const you of [{ x: -0.54, z: 1.7, yaw: 0.1 }, { x: -0.64, z: 0.7, yaw: 0.6 }, { x: -0.8, z: 0.9, yaw: -0.5 }]) for (const place of ["mid", "rug", "cases", "door", "easel0"]) for (const power of [0, 0.5, 1]) {
    if (Math.hypot(room.CAT_PLACES[place].at[0] - you.x, room.CAT_PLACES[place].at[2] - you.z) < 0.4) continue
    const g = game({ ...you, y: 0, sit: 0, vx: 0, vz: 0 }, place, power)
    n++
    assert.ok(g.most < 5, "no jumps from here to there: " + g.most.toFixed(1) + " m a second")
    assert.ok(g.t < 9, `${place}, ${power}: ${g.t.toFixed(1)} s, ${g.seen}`)
    if (g.seen.includes("back") && g.off > 0.3 && g.off < 1.3) back++
  }
  assert.ok(back / n > 0.9, back + " of " + n)
})
test("thrown to her, she takes the wool out of the air, and once goes over backwards with it", () => {
  const you = { x: 0.1, y: 0, z: 1.9, yaw: 0.15, sit: 0, vx: 0, vz: 0 }
  for (const mind of ["catch", "flip"]) {
    const g = game(you, "mid", 0, mind)
    assert.ok(g.seen.includes("catch"), mind + ": " + g.seen)
    assert.equal(g.seen.includes("flip"), mind === "flip")
    assert.ok(Math.abs(g.cat.pitch) < 0.01 && g.cat.y === 0, "on her feet again")
    room.woolOver(g.cat)
    assert.equal(g.cat.mode, "rest")
    assert.ok(room.catPath("here", "door", away).length, "and her own cat")
  }
})

test("thrown to her from anywhere, she catches the wool facing you, and does not turn to run after it", () => {
  let n = 0, caught = 0, away = 0
  for (const place in room.CAT_PLACES) {
    const p = room.CAT_PLACES[place]
    if (p.at[1] !== 0 || p.visit || place === "party0") continue
    for (let x = -2.2; x <= 1.9; x += 0.7) for (let z = -1.1; z <= 1.9; z += 0.7) {
      const d = Math.hypot(x - p.at[0], z - p.at[2])
      if (d < 0.6 || d > 3.2 || !room.wayFound(x, z, x, z) || !room.catClear(p.at[0], p.at[2], x, z)) continue
      const g = game({ x, y: 0, z, yaw: Math.atan2(x - p.at[0], z - p.at[2]), sit: 0, vx: 0, vz: 0 }, place, 0, "catch", 1 / 60, (cat) => {
        if (cat.game.do !== "see" && cat.game.do !== "hop") return
        const off = Math.atan2(z - cat.z, x - cat.x) - cat.a
        if (cat.game.do === "hop" && Math.abs(Math.atan2(Math.sin(off), Math.cos(off))) > 1.2) away++
      })
      n++
      if (g.seen.includes("catch")) caught++
    }
  }
  assert.ok(n > 60 && caught / n > 0.98, caught + " of " + n)
  assert.equal(away, 0)
})

test("a game that ends in a corner: she steps back to where she came from, and the wool between her paws goes with her", () => {
  const you = { x: 0.1, y: 0, z: 1.9, yaw: 0.15, sit: 0, vx: 0, vz: 0 }
  let tried = 0
  // corners from which none of her places can be seen: found by asking (she is moved out of one, and out of no other place)
  for (let x = -2.9; x <= 2.2; x += 0.1) for (let z = -2.2; z <= 2.2; z += 0.1) {
    const g = game(you, "mid", 0, "catch"), cat = g.cat, G = cat.game, b = G.ball
    const from = [-0.20, 0.30]                                   // (her place in the middle of the floor)
    cat.x = x; cat.z = z; cat.a = 1.1; G.crumbs = [from.slice()]; G.has = true; G.prey = false
    b.x = x + 0.214 * Math.cos(cat.a); b.z = z + 0.214 * Math.sin(cat.a); b.still = true
    room.woolOver(cat)
    if (Math.hypot(cat.x - x, cat.z - z) < 1e-9) { assert.ok(Math.abs(Math.hypot(b.x - cat.x, b.z - cat.z) - 0.214) < 1e-9, "not moved, and neither is the wool"); continue }
    tried++
    assert.ok(Math.hypot(cat.x - from[0], cat.z - from[1]) < 1e-9, "back where she came from")
    assert.ok(Math.abs(Math.hypot(b.x - cat.x, b.z - cat.z) - 0.214) < 1e-9, `the wool is still between her paws (from ${x.toFixed(1)}, ${z.toFixed(1)})`)
  }
  assert.ok(tried > 3, "there are such corners: " + tried)
  // wool that lies elsewhere stays where it lies
  const g = game(you, "mid", 0, "catch"), cat = g.cat, G = cat.game, b = G.ball
  cat.x = -2.9; cat.z = -2.2; G.crumbs = [[-0.20, 0.30]]; G.has = false; b.x = 1.0; b.z = 1.0
  room.woolOver(cat)
  assert.deepEqual([b.x, b.z], [1.0, 1.0])
})

// Bagira on the desk's chair, wanting her claws on its leather, until she is at it (or has been, or 20 s are over).
function toTheLeather(seed, taken = "", you = { ...away }) {
  const cat = room.newCat(), rand = chance(seed); room.catPut(cat, "office0", "stand"); cat.urge = 1
  const step = (secs, until) => { for (let t = 0; t < secs; t += 1 / 60) { room.catStep(cat, 1 / 60, you, taken, rand); room.catBones(cat, t); if (until && until()) return true } return !until }
  room.catSend(cat, "office", you)
  return { cat, you, step }
}

test("scratching the chair is no two times the same, and never even", () => {
  const seen = new Set()
  for (let seed = 1; seed <= 60; seed++) {
    const b = room.clawBout(chance(seed * 977)), pulls = b.pulls.filter((p) => p.down > 0), gaps = pulls.slice(1).map((p, i) => p.at - pulls[i].at)
    assert.ok(pulls.length >= 6 && pulls.length <= 9, `${pulls.length} pulls`)
    assert.ok(Math.max(...gaps) > 2 * Math.min(...gaps), "long ones, quick ones, and a stop")
    assert.ok(b.end > 4 && b.end < 8, `${b.end} s`)
    for (let i = 1; i < pulls.length; i++) if (pulls[i].at < b.stop) assert.notEqual(pulls[i].paw, pulls[i - 1].paw, "one paw after the other")
    seen.add(gaps.map((g) => g.toFixed(1)).join())
  }
  assert.ok(seen.size > 50, `${seen.size} of 60 differ`)
})

test("on the chair her nose stays out of the leather, and her paws on it", () => {
  for (let seed = 3; seed < 23; seed++) {
    const { cat, step } = toTheLeather(seed * 31); let near = 9, at = 0
    step(16, () => {
      const y = cat.noseAt[1] - 0.462
      if (cat.y > 0.45 && y > 0 && y < 0.385 && Math.abs(cat.noseAt[0] + 0.52) < 0.18) near = Math.min(near, -1.21 + room.clawWall(y) - cat.noseAt[2])
      if (cat.claw > 0.98) at += 1 / 60
      return false
    })
    assert.ok(near > 0, `nose ${near.toFixed(3)} m from the leather`)
    assert.ok(at > 3, `${at.toFixed(1)} s at it`)
  }
})

test("caught at it she stops, looks at you, does one more, and is done", () => {
  const { cat, you, step } = toTheLeather(4711)
  assert.ok(!room.clawSeen(cat), "not at it yet")
  assert.ok(step(20, () => cat.clawT > 1.2))
  you.x = 0.06; you.z = 0.2
  assert.ok(room.clawSeen(cat)); assert.ok(!room.clawSeen(cat), "once is enough")
  const now = cat.clawT, to = Math.atan2(you.z - cat.z, you.x - cat.x) - cat.a
  assert.equal(cat.bout.pulls.filter((p) => p.down > 0 && p.at > now).length, 1)
  step(0.9); assert.ok(Math.abs(cat.head - to) < 0.25, `her head ${cat.head.toFixed(2)}, you ${to.toFixed(2)}`)
  assert.ok(step(4, () => cat.clawed))
})

test("walking up to her is catching her at it, standing there is not", () => {
  for (const walks of [true, false]) {
    const { cat, you, step } = toTheLeather(815); you.x = -0.04; you.z = -0.15
    assert.ok(step(20, () => cat.clawT > 0.9))
    if (walks) you.vz = -0.8
    step(0.2); assert.equal(!!cat.bout.seen, walks)
  }
})

test("she leaves the leather alone while you sit there, and lets go when the wool is in your hand", () => {
  const there = toTheLeather(99, "desk"); there.step(12); assert.equal(there.cat.claw, 0)
  const { cat, step } = toTheLeather(12)
  assert.ok(step(20, () => cat.claw > 0.98))
  cat.tour = true; assert.ok(step(1.2, () => cat.claw === 0), `claw ${cat.claw}`)
})

test("three computers stand side by side on the desk: where books are got, the wiki, the system", () => {
  const desk = room.TARGETS.find((t) => t[0] === "desk")[2], on = ["pc", "wiki", "node"].map((name) => room.TARGETS.find((t) => t[0] === name)[2])
  assert.deepEqual([...on].sort((a, b) => a[0] - b[0]), on, "from the left")
  on.forEach((b, i) => {
    assert.ok(b[0] > desk[0] && b[3] < desk[3], "it stands on the desk")
    if (i) assert.ok(b[0] - on[i - 1][3] > 0.2, "with room between it and the one before")
    const eye = { ...room.newPlayer(), x: (b[0] + b[3]) / 2, z: -0.4 }, pitch = Math.atan2((b[1] + b[4]) / 2 - room.EYE, -0.4 - b[5])
    assert.equal(room.pick({ ...eye, pitch }, 0, 0, 1.6, 0.6745)[0], ["pc", "wiki", "node"][i], "looked at, it is the one you get")
  })
})

test("from the doorway the collection and the contributors are behind you in every window, and a window nearly as high as wide cuts off what hangs furthest right", () => {
  const box = (name) => room.TARGETS.find((t) => t[0] === name)[2]
  const seen = (name, width, height) => {
    // (as the still picture has it: one unit of the view's width at arm's length, for a picture of 2.4 to 1)
    const unit = Math.max(height, width / 2.4) / 2 / 0.6745
    return room.inWindow(room.fromDoor(box(name), width, height, unit), width, height)
  }
  for (const [w, h] of [[2000, 1071], [1440, 860], [1200, 760], [1100, 720], [900, 600], [900, 560], [700, 480]]) {
    assert.equal(room.fromDoor(box("canvases"), w, h, 600), null, "the collection is behind the door: " + w + " x " + h)
    assert.equal(room.fromDoor(box("contributors"), w, h, 600), null, "and so is the board of contributors")
    assert.equal(seen("canvases", w, h), false)
    for (const name of ["chair", "painting", "artwork"]) assert.equal(seen(name, w, h), true, name + " is in the picture: " + w + " x " + h)
  }
  assert.equal(seen("artwork", 700, 760), false, "the frame on the right wall is past the window's edge")
  assert.equal(seen("painting", 700, 760), true)
  assert.equal(seen("artwork", 600, 800), false)
  assert.equal(seen("chair", 600, 800), false)
  assert.equal(seen("painting", 600, 800), true)
  // what is only just inside the window's edge is not pointed at
  assert.equal(room.inWindow([10, 100], 800, 600), false)
  assert.equal(room.inWindow([790, 100], 800, 600), false)
  assert.equal(room.inWindow([400, 590], 800, 600), false)
  assert.equal(room.inWindow([400, 100], 800, 600), true)
  assert.equal(room.inWindow(null, 800, 600), false)
})

// --- What is thrown meets the furniture as it stands, not its outline on the floor drawn up to the ceiling.
// every box a thrown thing can meet: where it stands, its turn, [x0, y0, z0, x1, y1, z1] in its own frame
function thrownBoxes() {
  const out = []
  room.SOLIDS.forEach((s, i) => out.push({ n: "solid " + i, c: 1, s: 0, x: 0, z: 0, b: [s[0], room.TOPS[i].from || 0, s[2], s[1], room.TOPS[i].top, s[3]] }))
  for (const b of room.DOORWAY) out.push({ n: "the door's frame", c: 1, s: 0, x: 0, z: 0, b })
  for (const a of room.ABOVE) out.push({ n: "something on the furniture", c: 1, s: 0, x: 0, z: 0, b: a.slice(0, 6) })
  room.TURNED.forEach((t, i) => out.push({ n: "the armchair", c: t.c, s: t.s, x: t.x, z: t.z, b: [-t.hx, 0, t.z0, t.hx, room.TURNED_TOPS[i].top, t.z1] }))
  for (const t of room.ABOVE_TURNED) if (t.within === undefined) out.push({ n: "something turned", c: t.c, s: t.s, x: t.x, z: t.z, b: t.box })
  return out
}
// how deep inside one of them a point lies (0: in none)
function insideFurniture(boxes, x, y, z) {
  let worst = 0
  for (const o of boxes) {
    const dx = x - o.x, dz = z - o.z, lx = o.c * dx - o.s * dz, lz = o.s * dx + o.c * dz, b = o.b
    worst = Math.max(worst, Math.min(lx - b[0], b[3] - lx, lz - b[2], b[5] - lz, b[4] - y, b[1] > 0 ? y - b[1] : 9))
  }
  return worst
}
// why a place on the floor is not one you can get at ("" if it is)
function offTheFloor(x, z, r) {
  const e = 2e-3
  if (x < room.ROOM.x0 + r - e || x > room.ROOM.x1 - r + e || z < room.ROOM.z0 + r - e || z > room.ROOM.z1 - r + e) return "outside the room"
  for (const [i, s] of room.SOLIDS.entries()) if (!room.TOPS[i].from && x > s[0] - r + e && x < s[1] + r - e && z > s[2] - r + e && z < s[3] + r - e) return "under piece " + i
  for (const s of room.GAPS) if (x > s[0] - r + e && x < s[1] + r - e && z > s[2] - r + e && z < s[3] + r - e) return "in a gap"
  for (const t of room.TURNED) { const lx = t.c * (x - t.x) - t.s * (z - t.z), lz = t.s * (x - t.x) + t.c * (z - t.z); if (Math.abs(lx) < t.hx + r - e && lz > t.z0 - r + e && lz < t.z1 + r - e) return "under the armchair" }
  return ""
}
function woolFrom(x, z, yaw, pitch, power) {
  const cp = Math.cos(pitch), eye = [x, room.EYE, z], f = [-Math.sin(yaw) * cp, Math.sin(pitch), -Math.cos(yaw) * cp]
  const b = room.newBall()
  room.woolThrow(b, [x + 0.35 * f[0] + 0.25 * Math.cos(yaw), room.EYE - 0.35, z + 0.35 * f[2] - 0.25 * Math.sin(yaw)], eye, f, power, null, false)
  return b
}
test("the room has a height for every piece of furniture a thrown thing can meet", () => {
  assert.equal(room.TOPS.length, room.SOLIDS.length, "one row of TOPS for each row of SOLIDS")
  assert.equal(room.TURNED_TOPS.length, room.TURNED.length)
  for (const t of [...room.TOPS, ...room.TURNED_TOPS]) { assert.ok(t.top > (t.from || 0) && t.top < room.ROOM.h, "a top between the floor and the ceiling"); assert.ok(Math.hypot(t.off[0], t.off[1]) > 0.5, "and a way off it") }
})
test("wool thrown at the door turns back from its frame, and ends where it can be got at", () => {
  const boxes = thrownBoxes(), [left, right] = room.DOORWAY
  let met = 0
  const fly = (b, how) => {
    for (let t = 0; !b.still && t < 12; t += 1 / 120) {
      room.ballStep(b, 1 / 120)
      assert.ok(insideFurniture(boxes, b.x, b.y, b.z) < 1e-6, `${how}: never inside anything (${b.x.toFixed(2)}, ${b.y.toFixed(2)}, ${b.z.toFixed(2)})`)
      if (b.z > 1.9 && [left, right].some((s) => b.y < 2.3 && insideFurniture([{ c: 1, s: 0, x: 0, z: 0, b: [s[0] - 0.06, 0, s[2] - 0.06, s[3] + 0.06, s[4], s[5]] }], b.x, b.y, b.z) > 0)) met++
    }
    assert.ok(b.still && b.y < 0.06, how + ": it comes to rest on the floor")
    assert.ok(!offTheFloor(b.x, b.z, b.y), how + ": where it can be got at")
  }
  for (const [x, z] of [[0, 1.2], [-1.1, 1.3], [0.55, 0.5], [0, -0.6], [-0.55, 1.6]]) for (let to = -0.9; to <= 0.9; to += 0.06) for (const pitch of [-0.45, -0.1, 0.15, 0.35]) for (const power of [0, 0.4, 1]) {
    const yaw = Math.atan2(-(to - x), -(2.2 - z)), how = `from ${x},${z} to ${to.toFixed(2)}, pitch ${pitch}, power ${power}`
    fly(woolFrom(x, z, yaw, pitch, power), "wool " + how)
  }
  assert.ok(met > 200, "many of them met the frame: " + met)
})
test("Bagira keeps clear of the door's frame, and still gets to the door", () => {
  for (const x of [-0.55, 0.55]) assert.equal(room.catClear(x, 1.7, x, 2.1), false)
  assert.equal(room.catClear(0, 1.85, 0, 2.1), true)
})
test("wool thrown at a screen on the desk flies over the chair, meets the glass and comes down to the floor", () => {
  const screens = room.TARGETS.filter((t) => t[2][1] > 0.8 && t[2][1] < 1 && t[2][4] - t[2][1] > 0.25 && t[2][5] < -1.5 && t[2][5] > -2)      // what stands on the desk and is tall: its computers
  assert.ok(screens.length >= 2, "the desk's computers are found")
  const boxes = thrownBoxes()
  for (const [name, , box] of screens) for (const power of [0.3, 0.6, 1]) {
    const x = (box[0] + box[3]) / 2, glass = box[5], b = woolFrom(x, glass + 1.95, 0, -0.08, power)
    let t = 0, nearest = 9, at = 0
    while (!b.still && t < 10) {
      room.ballStep(b, 1 / 120); t += 1 / 120
      if (b.z < nearest) { nearest = b.z; at = b.y }
      assert.ok(insideFurniture(boxes, b.x, b.y, b.z) < 1e-6, `${name}, power ${power}: never inside anything (${b.x.toFixed(2)}, ${b.y.toFixed(2)}, ${b.z.toFixed(2)})`)
    }
    assert.ok(Math.abs(nearest - (glass + 0.05)) < 0.03, `${name}, power ${power}: it gets as far as the glass (${glass}) and no farther: ${nearest.toFixed(3)}`)
    assert.ok(at > box[1] - 0.06 && at < box[4] + 0.06, `${name}, power ${power}: and meets it at the height of the screen (${at.toFixed(2)})`)
    assert.ok(b.still && Math.abs(b.y - 0.05) < 1e-6 && !offTheFloor(b.x, b.z, 0.05), `${name}, power ${power}: it ends on the floor, where it can be got at (${b.x.toFixed(2)}, ${b.y.toFixed(2)}, ${b.z.toFixed(2)})`)
  }
})
test("along the floor the wool turns back at the furniture's foot, as it always did", () => {
  const b = Object.assign(room.newBall(), { x: 0.1, y: 0.05, z: 0, vx: 0, vy: 0, vz: -3, still: false })
  let least = 9
  for (let i = 0; i < 2000 && room.ballStep(b, 1 / 120); i++) least = Math.min(least, b.z)
  assert.ok(Math.abs(least - (-1.41 + 0.05)) < 1e-9, "at the desk's front edge: " + least)
  assert.ok(b.still && b.z > least + 0.01, "and rolls back from it")
})
test("whatever is thrown, wherever, ends on the floor where you and the cat can get at it", () => {
  const boxes = thrownBoxes(), stands = [[0, 0.3], [-1.2, 0.6], [-2.0, 0.6], [0.6, 0.2], [0.3, 1.6], [0.9, -0.3], [-1.4, -0.9]]
  let n = 0, lain = 0, longest = 0
  for (const [x, z] of stands) for (let k = 0; k < 16; k++) for (const pitch of [-0.5, -0.08, 0.3, 0.9]) for (const power of [0.05, 0.5, 1]) {
    const b = woolFrom(x, z, k * Math.PI / 8, pitch, power), what = `from ${x}, ${z}, turn ${k}, look ${pitch}, power ${power}`
    let t = 0, top = false
    while (!b.still && t < 12) {
      room.ballStep(b, 1 / 120); t += 1 / 120
      if (b.y > 0.051 && b.vy === 0) top = true
      if (t > 0.1 && !((b.aloft || 0) > 0.7)) assert.ok(insideFurniture(boxes, b.x, b.y, b.z) < 1e-6, `${what}: never inside anything (${b.x.toFixed(2)}, ${b.y.toFixed(2)}, ${b.z.toFixed(2)})`)
    }
    n++; lain += top ? 1 : 0; longest = Math.max(longest, t)
    assert.ok(b.still, `${what}: it comes to rest`)
    assert.ok(Math.abs(b.y - 0.05) < 1e-6, `${what}: on the floor, not on anything (${b.y.toFixed(2)})`)
    assert.equal(offTheFloor(b.x, b.z, 0.05), "", `${what}: at ${b.x.toFixed(2)}, ${b.z.toFixed(2)}`)
  }
  assert.ok(lain > 60, `some of them did come down on a piece of furniture on the way (${lain} of ${n}): or this proves nothing`)
  assert.ok(longest < 8, "and none takes for ever: " + longest.toFixed(1))
  const cat = room.newCat(); room.catPut(cat, "sill", "sit")
  for (const [x, z] of stands) for (let k = 0; k < 16; k++) for (const pitch of [-0.9, -0.5, -0.25, -0.05, 0.3]) {
    const { b, t } = toss(x, z, k * Math.PI / 8, pitch, cat, 1 / 60)
    assert.ok(b.still && b.y < 0.014 && !offTheFloor(b.x, b.z, b.r), `a treat from ${x}, ${z}, turn ${k}, look ${pitch}: on the floor after ${t.toFixed(1)} s (${b.x.toFixed(2)}, ${b.y.toFixed(3)}, ${b.z.toFixed(2)})`)
  }
})

test('the still pictures show a place in the bookcases for every book, and no more', () => {
  assert.deepEqual(room.bookPlaces(0, 0, 0), []);
  const small = (...n) => room.bookPlaces(0, 0, ...n).map((r) => [r.face[0][1], Math.round((r.face[2][0] - r.face[0][0]) / 0.0314)]);
  assert.deepEqual(small(3, 0), [[0.44, 3]]); assert.deepEqual(small(3, 2), [[0.44, 3], [0.14, 2]], "what you like stands on the lower board");
  assert.deepEqual(small(0, 2), [[0.14, 2]]); assert.deepEqual(small(40, 2), [[0.44, 28], [0.14, 2]]); assert.deepEqual(small(40, 0), [[0.44, 28], [0.14, 12]]);
  const rows = (...n) => room.bookPlaces(...n).map((r) => Math.abs(r.face[2][2] - r.face[0][2]) || r.face[2][0] - r.face[0][0]);
  const near = (a, b) => { assert.equal(a.length, b.length); a.forEach((v, i) => assert.ok(Math.abs(v - b[i]) < 1e-9, a + ' ' + b)); };
  near(rows(25, 0, 0), [0.95, 0.95 / 24]);                    // a full board, and one book on the next
  near(rows(0, 12, 0), [0.475]);
  near(rows(0, 0, 30), [0.0314 * 28, 0.0314 * 2]);
  assert.equal(rows(1000, 1000, 1000).length, 17);            // three cases of five boards, one of two
  // the first book of each shelf lies in the pictures it can be seen in, inside the part that is drawn there
  for (const [name, n] of [['doorway', [1, 0, 0]], ['view-shelves', [1, 0, 0]], ['view-shelves', [0, 1, 0]], ['view-darts', [0, 1, 0]], ['view-chair', [0, 0, 1]], ['view-hatch', [0, 0, 1]]]) {
    const v = room.STILLS[name], wide = 2.4, at = room.inStill(v, room.bookPlaces(...n)[0].face[0]);
    const x = 0.5 + at[0] / 2 / wide, y = 0.5 - at[1] / 2;
    assert.ok(x > v.part[0] && x < v.part[0] + v.part[2] && y > v.part[1] && y < v.part[1] + v.part[3], name + ' ' + x + ' ' + y);
  }
});

test("what lies outside the view is known to, and nothing in it is missed", () => {
  const see = (yaw, pitch, x0, y0, z0, x1, y1, z1) => room.inView(0, 1.45, 0.5, yaw, pitch, 0.6745, 1.6, x0, y0, z0, x1, y1, z1);
  const W = room.LIVE_WALL;
  // yaw 0 looks at the desk's wall (-z): the window and the screens are before you
  assert.ok(see(0, 0, ...W), "the desk's wall, looked at");
  assert.ok(!see(Math.PI, 0, ...W), "and with your back to it");
  assert.ok(!see(-Math.PI / 2, 0, 2.0, 0, 1.0, 2.3, 2, 2.0) === see(Math.PI / 2, 0, 2.0, 0, 1.0, 2.3, 2, 2.0), "a thing at one side is seen looking that way only");
  // a box that crosses the edge of the view counts as seen, and so does one you stand in
  assert.ok(see(0, 0, -3, 0, -2.3, 3, 3, 2.3), "the room you stand in");
  assert.ok(see(0, 0, 0.9, 1.2, -1.2, 5, 1.6, -1.0), "one that reaches in from the side");
  assert.ok(!see(0, 0, -0.3, 0, 1.5, 0.3, 1, 2.2), "behind you");
  assert.ok(!see(0, 0, -0.2, 2.9, 0.2, 0.2, 3.1, 0.4), "straight above you");
  // every ray of the view that the aim can follow ends on something the test calls seen
  for (let i = 0; i < 400; i++) {
    const yaw = (i * 0.61) % (2 * Math.PI), pitch = -1.2 + ((i * 0.37) % 2.4), nx = ((i * 7) % 21) / 10 - 1, ny = ((i * 3) % 21) / 10 - 1;
    const cp = Math.cos(pitch), sp = Math.sin(pitch), cy = Math.cos(yaw), sy = Math.sin(yaw);
    const f = [-sy * cp, sp, -cy * cp], r = [cy, 0, -sy], u = [-r[2] * f[1], r[2] * f[0] - r[0] * f[2], r[0] * f[1]];
    const ax = nx * 1.6 * 0.6745, ay = ny * 0.6745, d = [f[0] + ax * r[0] + ay * u[0], f[1] + ax * r[1] + ay * u[1], f[2] + ax * r[2] + ay * u[2]];
    const p = [d[0] * 1.3, 1.45 + d[1] * 1.3, 0.5 + d[2] * 1.3];
    assert.ok(see(yaw, pitch, p[0] - 0.05, p[1] - 0.05, p[2] - 0.05, p[0] + 0.05, p[1] + 0.05, p[2] + 0.05), `a thing on a ray of the view is seen (${i})`);
  }
});

// --- your lap, at the desk's computers ---------------------------------------------------------------------
const lapYou = () => ({ x: -0.52, z: -1.03, yaw: 0, vx: 0, vz: 0, y: 0, sit: 0.30, low: 0 })
const dealt = (seed) => { let s = seed; return () => { s = (s * 48271) % 2147483647; return s / 2147483647 } }

test("you sit at the desk's computers: she comes to your lap, lies down across it and purrs; you get up and she keeps the chair", () => {
  for (const [start, seed] of [["rug", 7], ["sill", 3], ["back", 5], ["desk", 13], ["bowl", 4], ["stool", 9], ["top3", 21]]) {
    const rnd = dealt(seed), cat = room.newCat(start), you = lapYou(), dt = 1 / 60
    room.setDeskChair(1)
    let landed = -1
    for (let i = 0; i < 60 * 45 && landed < 0; i++) { room.catStep(cat, dt, you, "desk", rnd); if (cat.place === "lap" && cat.mode === "rest") landed = i * dt }
    assert.ok(landed > 5 && landed < 45, `${start}: in your lap after ${landed.toFixed(1)} s`)
    assert.deepEqual([cat.x, cat.y, cat.z], room.CAT_PLACES.lap.at, `${start}: on your thighs`)
    assert.ok(Math.hypot(cat.x - you.x, cat.z - you.z) < 0.25 && cat.y > 0.5 && cat.y < 1.15 - 0.3, "between your eyes and the chair's seat")
    for (let i = 0; i < 60 * 60; i++) {
      room.catStep(cat, dt, you, "desk", rnd)
      assert.equal(cat.place, "lap", `${start}: she stays while you sit`); assert.ok(cat.purr > 0, "and purrs")
    }
    assert.ok(cat.lie > 0.95 && cat.sit < 0.05, `${start}: lying`)
    assert.ok(Math.abs(Math.sin(cat.a)) < 0.2, "across your lap, not along it: the desk's edge is a hand away")
    you.sit = 0; room.setDeskChair(0)                           // you get up
    room.catStep(cat, dt, you, "", rnd)
    assert.equal(cat.place, "office", `${start}: left on the chair`)
    assert.equal(cat.purr, 0)
    assert.ok(cat.y < room.LAP_TOP && cat.y > room.CAT_PLACES.office.at[1], "she comes down onto the seat, not all at once")
    let last = cat.y
    for (let i = 0; i < 30; i++) { room.catStep(cat, dt, you, "", rnd); assert.ok(cat.y <= last + 1e-9, "down, and never up again"); last = cat.y }
    assert.deepEqual([cat.x, cat.y, cat.z], room.CAT_PLACES.office.at, `${start}: on the chair's seat within half a second`)
  }
})

test("in your lap she sits up to say something and does not purr over her words; then she lies down again", () => {
  const rnd = dealt(7), cat = room.newCat("rug"), you = lapYou(), dt = 1 / 60
  room.setDeskChair(1)
  room.catPut(cat, "lap", "lie", 9999)
  for (let i = 0; i < 60 * 6; i++) room.catStep(cat, dt, you, "desk", rnd)
  assert.ok(cat.lie > 0.95 && cat.purr > 0, "lying, purring")
  room.catSpeak(cat, 4)
  for (let i = 0; i < 60 * 3; i++) { room.catStep(cat, dt, you, "desk", rnd); assert.equal(cat.place, "lap"); assert.equal(cat.purr, 0, "no purr under her words") }
  assert.ok(cat.sit > 0.9 && cat.lie < 0.1, "sitting up to say it")
  for (let i = 0; i < 60 * 8; i++) { room.catStep(cat, dt, you, "desk", rnd); assert.equal(cat.place, "lap") }
  assert.ok(cat.lie > 0.95 && cat.purr > 0, "and down again, purring")
  room.setDeskChair(0)
})

test("your lap is no place of her own: not while you are on your feet or on your way down, not on her tour, never a corner of a way", () => {
  const dt = 1 / 60
  // on your way to the chair (the seat is taken, you are not down yet): she does not come
  { const rnd = dealt(5), cat = room.newCat("rug"), you = { ...lapYou(), x: -0.52, z: -0.42, sit: 0.1 }
    for (let i = 0; i < 60 * 40; i++) { room.catStep(cat, dt, you, "desk", rnd); assert.notEqual(cat.place, "lap"); assert.ok(!cat.path.some((w) => w[0] === "lap") && !(cat.leg && cat.leg.to === "lap")) } }
  // showing you round, she has other things to do
  { const rnd = dealt(6), cat = room.newCat("rug"), you = lapYou(); cat.tour = true; room.setDeskChair(1)
    for (let i = 0; i < 60 * 30; i++) { room.catStep(cat, dt, you, "desk", rnd); assert.notEqual(cat.place, "lap") }
    room.setDeskChair(0) }
  // she never picks it for herself, and no way leads over it
  { const cat = room.newCat("rug"), rnd = dealt(8)
    for (let i = 0; i < 3000; i++) assert.notEqual(room.catChoose(cat, i % 2 ? "desk" : "", rnd), "lap")
    for (const a of Object.keys(room.CAT_PLACES)) for (const b of Object.keys(room.CAT_PLACES)) {
      if (a === b || b === "lap" || room.CAT_PLACES[a].visit || room.CAT_PLACES[b].visit) continue
      assert.ok(!room.catPath(a, b, lapYou()).slice(0, -1).some((w) => w[0] === "lap"), `${a} to ${b} goes over your lap`)
    } }
})

test("she is on her way to your lap and you get up: she does not end in the air where it was", () => {
  const dt = 1 / 60
  for (const [seed, after] of [[7, 0.1], [7, 1.0], [3, 0.3], [5, 2.5], [13, 0.6], [4, 1.6]]) {
    const rnd = dealt(seed), cat = room.newCat("rug"), you = lapYou(); room.setDeskChair(1)
    const bound = () => (cat.path.length ? cat.path[cat.path.length - 1][0] : cat.leg ? cat.leg.to : cat.place) === "lap"
    let i = 0
    for (; i < 60 * 40 && !(bound() && cat.mode === "go"); i++) room.catStep(cat, dt, you, "desk", rnd)
    assert.ok(bound(), "she has set off for it")
    for (let k = 0; k < after * 60 && cat.place !== "lap"; k++) room.catStep(cat, dt, you, "desk", rnd)
    you.sit = 0; you.x = -0.52; you.z = -0.42; room.setDeskChair(0)          // you are up, and a step back from the chair
    for (let k = 0; k < 60 * 8; k++) {
      room.catStep(cat, dt, you, "", rnd)
      assert.ok(!(cat.place === "lap" && cat.mode === "rest"), `seed ${seed}, ${after} s: she rests on a lap that is not there`)
    }
    const p = room.CAT_PLACES[cat.place]
    if (cat.mode === "rest") assert.ok(Math.abs(cat.y - p.at[1]) < 1e-6, "where she rests is one of her places")
  }
})

// --- the dunk that opens a game at the hoop: three ways, by the mark the ball is thrown from ----------------
// Her leap at the ring has weight. She used to rise ever more slowly to a stand in the air beside the ring, the room slowed
// down round her, and she stood there on nothing: she floated. Now she is thrown as things are thrown, her forepaws come
// down on the rim and stay there while the rest of her swings through under it, and let go she falls as things fall.
test("her leap at the ring is thrown, held by the rim, and dropped: nothing in it floats", async () => {
  const hoop = await import("../src/qml/room/hoop.mjs")
  assert.deepEqual([room.RIM.x, room.RIM.y, room.RIM.z, room.RIM.r, room.RIM.wall], [hoop.RING.x, hoop.RING.y, hoop.RING.z, hoop.RING.r, hoop.BOARD.z], "the ring she leaps at is the ring the ball goes through")
  const dt = 1 / 120, G = room.LEAP_G
  assert.ok(G > 9 && G < 10.5, "she weighs what a cat weighs")
  const world = (cat, x, y, z) => { const cp = Math.cos(cat.pitch), sp = Math.sin(cat.pitch), u = cp * x - sp * (y - 0.17), v = sp * x + cp * (y - 0.17) + 0.17, ca = Math.cos(cat.a), sa = Math.sin(cat.a); return [cat.x + ca * u - sa * z, cat.y + v, cat.z + sa * u + ca * z] }
  for (const how of Object.keys(room.DUNKS).filter((h) => !room.DUNKS[h].dives)) {
    const d = room.DUNKS[how], sp = room.SPOTS[d.spot], you = { x: sp.x, z: sp.z, yaw: sp.yaw, vx: 0, vz: 0, y: 0, sit: 0, low: 0 }, rnd = dealt(11)
    const cat = room.newCat(d.wait); room.catPut(cat, d.wait, "sit"); cat.tour = true
    room.catDunk(cat, how)
    let was = null, fly = 0, hang = 0, fall = 0, pressed = 0, sank = 0, upright = 0, landed = 0, t = 0, deep = -9, kept = 0
    for (; t < 8 && !(cat.place === "door" && !cat.leg); t += dt) {
      const before = cat.leg && cat.leg.heavy
      room.catStep(cat, dt, you, "", rnd)
      const l = room.catLeap(cat), g = cat.leg, O = room.catBones(cat, t)
      const state = l && l.hangs ? "hangs" : l && l.u > 0 && l.u < 1 ? "flies" : g && g.heavy ? "falls" : l && l.u === 0 && g && g.turned ? "gathers" : ""
      if (state === "gathers") pressed = Math.max(pressed, cat.land)
      const v = was && was.state === state ? [(cat.x - was.x) / dt, (cat.y - was.y) / dt, (cat.z - was.z) / dt] : null
      if (state === "flies" || state === "falls") {
        if (state === "flies") fly += dt; else fall += dt
        // (the first step of a fall is half a step short, and the last of a leap ends on the rim: the steps between)
        if (v && was.v && !(state === "flies" && l.u > 0.97)) {
          const pull = (v[1] - was.v[1]) / dt
          assert.ok(Math.abs(pull + G) < 0.35, `${how}, ${state}: she falls as things fall: ${pull.toFixed(2)} m/s2 after ${t.toFixed(2)} s`)
          if (state === "flies") { assert.ok(Math.abs(Math.hypot(v[0], v[2]) - Math.hypot(was.v[0], was.v[2])) < 0.02, how + ": and goes on evenly across"); assert.ok(Math.hypot(v[0], v[1], v[2]) > 1.0, `${how}: nothing in her leap waits: ${Math.hypot(v[0], v[1], v[2]).toFixed(2)} m/s`) }
        }
      }
      if (state === "hangs") {
        hang += dt
        for (const i of [0, 1]) {
          const j = (10 + 9 * i + 2) * 4, paw = world(cat, O[j], O[j + 1], O[j + 2])
          assert.ok(Math.abs(Math.hypot(paw[0] - room.RIM.x, paw[2] - room.RIM.z) - room.RIM.r) < 0.003 && Math.abs(paw[1] - room.RIM.y - 0.016) < 0.003, `${how}: her forepaws are on the rim while she hangs: ${paw.map((q) => q.toFixed(3))}`)
          const k = (10 + 9 * i) * 4, shoulder = world(cat, O[k], O[k + 1], O[k + 2])
          assert.ok(Math.hypot(paw[0] - shoulder[0], paw[1] - shoulder[1], paw[2] - shoulder[2]) < 0.185, how + ": and no farther from her shoulders than her forelegs are long")
        }
        if (hang < 0.02) kept = cat.y
        sank = Math.max(sank, kept - cat.y); upright = Math.max(upright, cat.pitch)
      }
      if (state) for (let i = 0; i < 37; i++) if (i < 7 || i >= 10) { const q = world(cat, O[i * 4], O[i * 4 + 1], O[i * 4 + 2]); if (q[1] > 0.3) deep = Math.max(deep, q[2] + (i === 6 ? 0.055 : i < 6 ? O[i * 4 + 3] : 0.016) - room.RIM.wall) }
      if (before && !cat.leg) landed = cat.land
      was = { x: cat.x, y: cat.y, z: cat.z, state, v }
    }
    assert.equal(cat.place, "door", how + ": she comes down before the door"); assert.ok(cat.y < 0.02)
    assert.ok(pressed > 0.6, `${how}: she presses herself down before she leaps: ${pressed.toFixed(2)}`)
    assert.ok(fly > 0.4 && fly < 0.9, `${how}: a leap as long as a leap is: ${fly.toFixed(2)} s`)
    assert.ok(hang > 0.3 && hang < 0.6, `${how}: she hangs from the rim for a moment, not for long: ${hang.toFixed(2)} s`)
    assert.ok(sank > 0.10, `${how}: her forelegs let her down under the rim: ${sank.toFixed(3)} m`); assert.ok(upright > 1.4, `${how}: and she hangs upright: ${upright.toFixed(2)}`)
    assert.ok(Math.abs(fall - Math.sqrt(2 * kept / G)) < 0.12, `${how}: the fall takes what a fall takes: ${fall.toFixed(2)} s`)
    assert.ok(deep < 0, `${how}: nothing of her is in the door: ${(deep * 1000).toFixed(0)} mm`)
    assert.ok(landed > 0.8, `${how}: she lands hard: ${landed.toFixed(2)}`)
    assert.equal(cat.paws, null, "her paws are her own again"); assert.ok(!cat.dunks); assert.equal(room.catLeap(cat), null)
  }
})
test("the frame of the door stays clear of you, and you slide along it", () => {
  const toPost = (x, z) => Math.min(...room.DOORWAY.slice(0, 2).map((s) => Math.hypot(Math.max(s[0] - x, 0, x - s[3]), Math.max(s[2] - z, 0))))
  let free = 0
  for (let x = room.ROOM.x0; x <= room.ROOM.x1; x += 0.03) for (let z = 1.2; z <= room.ROOM.z1; z += 0.03) {
    const p = { x, z, vx: 0, vz: 0 }; for (let i = 0; i < 4; i++) room.collide(p)
    free++; assert.ok(toPost(p.x, p.z) > 0.28, `at ${p.x.toFixed(2)}, ${p.z.toFixed(2)} your boots are ${toPost(p.x, p.z).toFixed(3)} m from a post`)
  }
  assert.ok(free > 1000)
  const door = { ...room.SPOTS.door, vx: 0, vz: 0 }; room.collide(door); assert.equal(door.z, room.SPOTS.door.z, "your place at the door is where it was"); assert.equal(door.x, 0)
  // pressed against the wall of the door and walking along it, both ways: never held, and never thrown
  for (const dir of [1, -1]) {
    const p = { x: -0.95 * dir, z: 1.9, vx: 0, vz: 0 }
    for (let i = 0; i < 200; i++) { const x = p.x; p.x += 0.012 * dir; p.z += 0.012; room.collide(p); assert.ok((p.x - x) * dir > 0.011, "held at " + p.x.toFixed(2)); if (p.x * dir > 0.95) break }
    assert.ok(p.x * dir > 0.95, "past the door")
  }
  for (const n of Object.keys(room.SPOTS)) if (n !== "door") assert.ok(room.wayFound(0, 1.85, room.SPOTS[n].x, room.SPOTS[n].z) || room.SPOTS[n].seat || !room.wayFound(0, 1.5, room.SPOTS[n].x, room.SPOTS[n].z), "from the door to " + n)
})
test("for a dunk she waits until you are on your mark, and never asks you to move", () => {
  const dt = 1 / 50, starts = Object.keys(room.CAT_PLACES).filter((n) => { const p = room.CAT_PLACES[n]; return p.rest && !p.visit && !p.lap && !p.top && n !== "you" && n !== "here" })
  for (const how of Object.keys(room.DUNKS)) for (const s of [...starts, "feet"]) {
    const d = room.DUNKS[how], you = { x: 0.50, z: 1.52, yaw: 0.5, pitch: -0.3, vx: 0, vz: 0, y: 0, sit: 0, low: 0 }, cat = room.newCat("rug"), at = room.SPOTS[d.spot]
    if (s === "feet") { room.CAT_PLACES.here.at = [0.25, 0, 1.05]; room.catPut(cat, "here", "sit") } else room.catPut(cat, s, room.CAT_PLACES[s].rest[0])
    cat.tour = cat.heeds = true
    const was = [cat.x, cat.z]; let now = 1e6, walk = room.glideTo(you, d.spot, now, null), ask = 0, t = 0
    for (; t < 20 && !(!walk && cat.mode === "rest" && cat.place === (d.warm || d.wait)); t += dt) {
      now += dt * 1000; if (walk && room.glideStep(you, walk, now)) walk = null
      ask -= dt; if (cat.mode === "rest" && ask <= 0) { ask = 0.6; cat.hurry = cat.fast = true; room.catSend(cat, d.warm || d.wait, you) }
      room.catStep(cat, dt, you, "", () => 0.5)
      assert.equal(cat.inWay, "", `${how} from ${s}: she asks you to move after ${t.toFixed(1)} s`)
      if (walk) assert.ok(Math.hypot(cat.x - was[0], cat.z - was[1]) < 0.05, `${how} from ${s}: she waits while you walk`)
    }
    assert.ok(t < 14, `${how} from ${s}: she gets there: ${t.toFixed(1)} s`); assert.ok(Math.hypot(you.x - at.x, you.z - at.z) < 0.01)
  }
  const c = room.SPOTS.dunkC, w = room.CAT_PLACES[room.DUNKS.chair.wait].at
  assert.ok(Math.hypot(c.x - w[0], c.z - w[2]) > 1.2, "you do not stand where she starts")
})
test("off the chair she runs, jumps and goes through the ring herself, the ball first, and touches neither chair, ring nor door", () => {
  const dt = 1 / 240, R = room.RIM, G = room.LEAP_G, d = room.DUNKS.chair, sp = room.SPOTS[d.spot], you = { x: sp.x, z: sp.z, yaw: sp.yaw, vx: 0, vz: 0, y: 0, sit: 0, low: 0 }
  const world = (cat, x, y, z) => { const cp = Math.cos(cat.pitch), sq = Math.sin(cat.pitch), u = cp * x - sq * (y - 0.17), v = sq * x + cp * (y - 0.17) + 0.17, ca = Math.cos(cat.a), sa = Math.sin(cat.a); return [cat.x + ca * u - sa * z, cat.y + v, cat.z + sa * u + ca * z] }
  const cat = room.newCat(d.wait); room.catPut(cat, d.wait, "sit"); cat.tour = true; room.catDunk(cat, "chair")
  const legs = [0.028, 0.020, 0.017, 0.014, 0.046, 0.034, 0.017, 0.017, 0.015], through = [], went = []
  // the back of the painter's chair, in the chair's own frame, as room.body.glsl has it (woodChair): two posts, the rail and the slat
  const inChair = ([x, y, z]) => { const c = -0.258819, s = 0.965926, u = x - 1.05, w = z - 1.18; return [c * u - s * w, y, s * u + c * w] }
  const toPost = (p, x) => { const k = Math.max(0, Math.min(1, (p[1] - 0.44) / 0.44)); return Math.hypot(p[0] - x, p[1] - 0.44 - 0.44 * k, p[2] + 0.197 + 0.027 * k) - 0.017 }
  const toBar = (p, y, z, h, r) => Math.hypot(Math.max(0, Math.abs(p[0]) - 0.165), Math.max(0, Math.abs(p[1] - y) - h), Math.max(0, Math.abs(p[2] - z) - 0.004)) - r
  const offBack = (p) => Math.min(toPost(p, -0.165), toPost(p, 0.165), toBar(p, 0.835, -0.221, 0.036, 0.008), toBar(p, 0.670, -0.211, 0.020, 0.006))
  let fast = 0, before = null, ball = 0, was = null, landed = 0, high = 0, open = 0, end = 0
  for (let t = 0; t < 8 && !(cat.place === "door" && !cat.leg); t += dt) {
    room.catStep(cat, dt, you, "", () => 0.5); end = t
    const O = room.catBones(cat, t), g = cat.leg, on = [], step = g ? g.to + " " + g.how : ""
    if (step && went[went.length - 1] !== step) went.push(step)
    if (g && g.to === "stoolA") fast = Math.max(fast, cat.speed)
    const all = [["ball", room.catJaws(cat), 0.045]]
    for (let i = 0; i < 36; i++) if (i < 7 || i > 9) all.push([i, world(cat, O[i * 4], O[i * 4 + 1], O[i * 4 + 2]), i < 4 ? O[i * 4 + 3] : i < 7 ? [0.050, 0.036, 0.052][i - 4] : i < 28 ? legs[(i - 10) % 9] : 0.012])
    if (g && (g.to === "stool" || g.dive)) for (const [n, q, r] of all) assert.ok(offBack(inChair(q)) > r, `${n} is clear of the back of the chair: ${((offBack(inChair(q)) - r) * 1000).toFixed(0)} mm after ${t.toFixed(2)} s`)
    if (g && g.dive && g.dive.t > 0) {
      const v = was ? (cat.y - was.y) / dt : null
      if (was && was.v !== null && g.dive.t > 0.02) assert.ok(Math.abs((v - was.v) / dt + G) < 0.35, "she flies and falls as things do")
      was = { y: cat.y, v }; high = Math.max(high, cat.y); open = Math.max(open, room.catNet(cat))
      const jaws = room.catJaws(cat); assert.ok(jaws, "the ball is in her teeth all the way")
      on.push(...all)
      for (const [n, q, r] of on) if (q[1] > 0.3) assert.ok(q[2] + r < (q[1] > 1.705 && q[1] < 1.985 ? R.wall : 2.3), `${n} is not in the door: ${q[2].toFixed(3)}`)
      if (before) on.forEach(([n, q, r], k) => {
        const p = before[k][1]; if (!(p[1] >= R.y && q[1] < R.y)) return
        const f = (p[1] - R.y) / (p[1] - q[1]), off = Math.hypot(p[0] + (q[0] - p[0]) * f - R.x, p[2] + (q[2] - p[2]) * f - R.z)
        through.push(n); assert.ok(off + r < R.r + 0.002, `${n} passes inside the ring: ${((off + r - R.r) * 1000).toFixed(0)} mm`)
        if (n === "ball") ball = through.length
      })
      before = on
    }
    if (cat.place === "here" && !landed) landed = cat.land
  }
  assert.deepEqual(went, ["stoolA walk", "stool jump", "dunkC jump", "dunkB walk", "door walk"])
  assert.ok(fast > 2, "she runs: " + fast.toFixed(2)); assert.equal(new Set(through).size, 34, "all of her goes through"); assert.ok(ball > 0 && ball < 6, "the ball among the first")
  assert.ok(high > R.y + 0.3 && high < room.ROOM.h - 0.4, "high over the ring: " + high.toFixed(2)); assert.ok(open > 0.95, "the net gives way to her"); assert.equal(room.catNet(cat), 0)
  assert.ok(landed > 0.8, "she lands hard"); assert.ok(end < 6.5, "and it is soon over: " + end.toFixed(1)); assert.ok(!cat.dunks && !cat.dive && !cat.gallop && cat.paws === null && cat.y < 0.02)
})
test("each of her three dunks ends with her mouth over the ring; one has a whole turn in it; none is a way of her own", () => {
  const RING = [0, 1.72, 2.125], dt = 1 / 120
  assert.deepEqual(Object.keys(room.DUNKS).sort(), ["chair", "shelf", "spin"])
  for (const how of Object.keys(room.DUNKS)) for (const start of ["rug", "top1", "bowl", "seat"]) {
    const d = room.DUNKS[how], sp = room.SPOTS[d.spot], you = { x: sp.x, z: sp.z, yaw: sp.yaw, vx: 0, vz: 0, y: 0, sit: 0, low: 0 }, rnd = dealt(7)
    assert.ok(room.CAT_PLACES[d.wait].rest.includes("sit"), how + ": she sits where she waits for the ball")
    assert.ok(room.wayFound(0.50, 1.52, sp.x, sp.z), how + ": there is a way for you from the ball to its mark")
    const cat = room.newCat(start), offYou = () => { const o = Math.atan2(you.z - cat.z, you.x - cat.x) - cat.a; return Math.abs(Math.atan2(Math.sin(o), Math.cos(o))) }; cat.tour = cat.heeds = true
    // to where there is room to stretch; the stretch, in all her hurry; and to where she takes the ball
    let t = 0, asked = 0, warm = 0, bowed = 0
    for (; t < 30 && !(warm === 2 && cat.mode === "rest" && cat.place === d.wait && cat.sit > 0.6); t += dt) {
      asked -= dt
      const to = warm < 2 ? d.warm || d.wait : d.wait
      if (warm === 0 && cat.mode === "rest" && cat.place === to) { assert.ok(room.catWarm(cat)); assert.equal(room.catWarm(cat), false, "once"); warm = 1 }
      else if (warm === 1 && cat.mode === "rest") warm = 2
      else if (warm !== 1 && cat.mode === "rest" && cat.place !== to && asked <= 0) { asked = 0.6; cat.hurry = cat.fast = true; room.catSend(cat, to, you) }
      room.catStep(cat, dt, you, "", rnd)
      if (warm === 1) { bowed = Math.max(bowed, cat.bow); assert.equal(cat.place, d.warm || d.wait, "she stretches on the spot") }
    }
    assert.ok(offYou() < 0.12, `${how} from ${start}: she sits facing you for the ball: ${offYou().toFixed(2)}`)
    assert.ok(Math.abs(cat.head) < 0.25, `${how} from ${start}: and her head is not turned aside: ${cat.head.toFixed(2)}`)
    assert.ok(bowed > 0.95, `${how}: she stretched: ${bowed.toFixed(2)}`); assert.ok(!cat.warm && cat.bow < 0.3)
    assert.ok(room.CAT_PLACES[d.warm || d.wait].at[1] < 0.02 || !room.CAT_PLACES[d.warm || d.wait].seat, how + ": not on the seat of a chair")
    assert.ok(t < 15, `${how} from ${start}: she is where she starts from after ${t.toFixed(1)} s`)
    assert.equal(room.catLeap(cat), null)
    room.catDunk(cat, how)
    let jaws = null, turned = 0, from = null, peak = 0, near = 9, last = -1
    for (let tl = 0; tl < 8 && !jaws; tl += dt) {
      room.catStep(cat, dt, you, "", rnd); room.catBones(cat, tl)                // (the room draws her after every step: that is where her mouth is known from)
      const l = room.catLeap(cat); peak = Math.max(peak, cat.y); near = Math.min(near, Math.hypot(cat.x - you.x, cat.z - you.z))
      if (l) { assert.ok(l.u >= last - 1e-9, "her leap only goes forward"); last = l.u }
      if (l && l.u > 0 && l.u < 1) { if (from === null) from = cat.a; turned = Math.max(turned, Math.abs(cat.a - from)) }
      if (l && l.u >= 1) jaws = room.catJaws(cat)
    }
    assert.ok(jaws, how + ": she gets to the ring")
    assert.ok(Math.hypot(jaws[0] - RING[0], jaws[2] - RING[2]) < 0.06 && jaws[1] > RING[1] + (d.dives ? -0.06 : 0.05) && jaws[1] < RING[1] + (d.dives ? 0.06 : 0.2), `${how}: her mouth is over the ring: ${jaws.map((v) => v.toFixed(2))}`)
    assert.ok(d.turn ? Math.abs(turned - 2 * Math.PI) < 0.05 : turned < (d.dives ? 1.4 : 0.3), `${how}: turned ${turned.toFixed(2)}`)
    assert.ok(peak < room.ROOM.h - 0.4, how + ": under the ceiling: " + peak.toFixed(2))
    assert.ok(near > 0.6, how + ": not through you: " + near.toFixed(2))
    const facing = cat.a
    for (let tl = 0; tl < 4 && !(cat.place === "door" && !cat.leg); tl += dt) room.catStep(cat, dt, you, "", rnd)
    assert.equal(cat.place, "door", how + ": and she comes down before the door"); assert.ok(cat.y < 0.02)
    assert.equal(cat.leapSpin, 0)
    assert.ok(Number.isFinite(facing))
  }
  // left to herself she never leaps at the ring: not as a place to go to, and not as a short cut on her way anywhere
  const tops = Object.keys(room.CAT_PLACES).filter((n) => room.CAT_PLACES[n].top)
  assert.deepEqual(tops.sort(), ["dunk", "dunkC", "dunkS"])
  const cat = room.newCat("top3"), rnd = dealt(3)
  for (let i = 0; i < 2000; i++) assert.ok(!tops.includes(room.catChoose(cat, "", rnd)))
  for (const a of Object.keys(room.CAT_PLACES)) for (const b of Object.keys(room.CAT_PLACES)) {
    if (a === b || room.CAT_PLACES[a].visit || room.CAT_PLACES[b].visit || tops.includes(a) || tops.includes(b) || room.CAT_PLACES[b].lap || room.CAT_PLACES[a].lap) continue
    assert.ok(!room.catPath(a, b, { x: 9, z: 9 }).some((w) => tops.includes(w[0])), `${a} to ${b} goes over the ring`)
  }
})

// The number keys and a click on a place walk you there by `wayFound`. From every place your feet can reach, it has
// to find a way: where it finds none you would be walked straight through the furniture. (One pocket between the
// armchair and the small bookcase has no way out; it has no way in either, and this test keeps it so: a step of the
// room is never longer than a twentieth of a second, and with such steps nothing carries you into it.)
test("from every place you can walk to, a way is found to the rest of the room", () => {
  const S = 0.05, H = 2.4, n = Math.round(2 * H / S) + 1, at = (i) => -H + i * S
  const free = (x, z) => { const p = { x, z, y: 0, vx: 0, vz: 0, yaw: 0, pitch: 0 }; room.collide(p); return Math.hypot(p.x - x, p.z - z) < 1e-9 }
  const grid = new Uint8Array(n * n), seen = new Uint8Array(n * n)
  for (let i = 0; i < n; i++) for (let k = 0; k < n; k++) grid[i * n + k] = free(at(i), at(k)) ? 1 : 0
  const start = [Math.round(H / S), Math.round((1.2 + H) / S)], todo = [start]
  assert.ok(grid[start[0] * n + start[1]], "you can stand inside the door")
  seen[start[0] * n + start[1]] = 1
  while (todo.length) {
    const [i, k] = todo.pop()
    for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const x = i + a, z = k + b
      if (x < 0 || z < 0 || x >= n || z >= n || !grid[x * n + z] || seen[x * n + z]) continue
      seen[x * n + z] = 1; todo.push([x, z])
    }
  }
  const goals = [[0, 1.2], [-1.6, 0.4], [0.6, 0.2], [0.2, -0.4], [-0.6, 1.6]]
  goals.forEach((g) => assert.ok(seen[Math.round((g[0] + H) / S) * n + Math.round((g[1] + H) / S)], "the goal " + g + " is a place you can walk to"))
  let reached = 0, cut = 0
  for (let i = 0; i < n; i++) for (let k = 0; k < n; k++) {
    if (!grid[i * n + k]) continue
    if (!seen[i * n + k]) { cut++; continue }
    reached++
    for (const g of goals) assert.ok(room.wayFound(at(i), at(k), g[0], g[1]), "no way from " + at(i).toFixed(2) + ", " + at(k).toFixed(2) + " to " + g)
  }
  assert.ok(reached > 3500, "most of the floor: " + reached)
  assert.ok(cut <= 12, "what your feet cannot reach is one small pocket: " + cut)
  // and no walk carries you into that pocket, at the room's longest step or its usual one
  const inPocket = (x, z) => x > 0.80 && x < 1.03 && z > -1.73 && z < -1.47 && free(x, z)
  for (const dt of [1 / 60, 1 / 20]) for (let x = 0.3; x <= 2.0; x += 0.2) for (let z = -2.1; z <= -0.7; z += 0.2) {
    if (!free(x, z) || inPocket(x, z)) continue
    for (let h = 0; h < 24; h++) for (const keys of [{ fwd: true }, { fwd: true, right: true }, { back: true, left: true }]) {
      const p = { x, z, y: 0, vx: 0, vz: 0, yaw: h * Math.PI / 12, pitch: 0 }
      for (let t = 0; t < 3; t += dt) { room.walk(p, keys, dt); room.collide(p); assert.ok(!inPocket(p.x, p.z), "walked into the pocket from " + x.toFixed(1) + ", " + z.toFixed(1) + " heading " + h) }
    }
  }
})

test("her Christmas hat: on until the thirteenth of January is over, off for good from the fourteenth", () => {
  assert.ok(room.hatDay(new Date(2026, 11, 26, 12)))
  assert.ok(room.hatDay(new Date(2027, 0, 13, 23, 59, 59, 999)), "the whole of the thirteenth")
  assert.ok(!room.hatDay(new Date(2027, 0, 14, 0, 0, 0, 0)), "and not a moment of the fourteenth")
  assert.ok(!room.hatDay(new Date(2027, 6, 1)) && !room.hatDay(new Date(2027, 11, 25)))
})

test("the hat is written down for the shader only while she has it on", () => {
  const cat = room.newCat("back"); let O = room.catBones(cat, 0)
  assert.deepEqual([O[27], O[47], O[51], O[55]], [0, 0, 0, 0])
  const bare = Array.from(O); cat.hat = true; O = room.catBones(cat, 0)
  assert.equal(O[27], 1); assert.ok(Math.hypot(O[47], O[51], O[55]) > 0.08)
  O.forEach((v, i) => { if (![27, 47, 51, 55].includes(i)) assert.equal(v, bare[i], "nothing else of her changes: " + i) })
  cat.hat = false; O = room.catBones(cat, 0.1); assert.equal(O[27], 0)
})

// Walked, sent, put down and turned about for a minute and a half: the end of the hat hangs at its length from the bend of the
// cone, never in her head or her ears, never out of the ball round her head that she is looked for in; and it comes to rest.
test("the end of her hat swings and stays where a hat's end can be", () => {
  const cat = room.newCat("back"), you = { x: 0, z: 1.9, y: 0, yaw: 0, pitch: 0 }, bend = [-0.0130, 0.0870, -0.0190]; cat.hat = true
  let out = -9, far = 0, near = 9, moved = 0, last = null, off = 0, t = 0, r = 1; const rnd = () => (r = (r * 16807) % 2147483647) / 2147483647
  const see = (dt) => {
    const O = room.catBones(cat, t += dt), e = [O[47], O[51], O[55]], l = Math.hypot(...e); assert.ok(e.every(Number.isFinite))
    far = Math.max(far, l); near = Math.min(near, l); off = Math.max(off, Math.abs(Math.hypot(e[0] - bend[0], e[1] - bend[1], e[2] - bend[2]) - 0.032))
    for (let j = 0; j < 3; j++) { const v = O[24 + j] + O[28 + j] * e[0] + O[32 + j] * e[1] + O[36 + j] * e[2]; out = Math.max(out, v + 0.0115 - O[168 + j], O[164 + j] - v + 0.0115) }
    const d = last ? Math.hypot(e[0] - last[0], e[1] - last[1], e[2] - last[2]) : 0; last = e; moved = Math.max(moved, d); return d
  }
  const places = Object.keys(room.CAT_PLACES).filter((p) => room.CAT_PLACES[p].rest && !room.CAT_PLACES[p].tour)
  for (let i = 0; i < 90 * 60; i++) { if (i % 480 === 0) room.catSend(cat, places[Math.floor(rnd() * places.length)], you); room.catStep(cat, 1 / 60, you, [], rnd); see(1 / 60) }
  assert.ok(moved > 0.0005, "it moves as she does: " + moved)
  assert.ok(near > 0.078, "clear of her head and ears: " + near); assert.ok(far + 0.0098 < 0.150 && out < 0, "inside the box she is drawn in: " + far + ", " + out)
  assert.ok(off < 0.004, "the thread neither stretches nor shrinks: " + off)
  see(3); assert.ok(last.every(Number.isFinite), "a picture after a long while")
  const still = room.newCat("back"); still.hat = true; let a = null, b = null
  for (let i = 0; i < 300; i++) { const O = room.catBones(still, i / 60); b = a; a = [O[47], O[51], O[55]] }
  assert.ok(Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]) < 0.00005, "and hangs still when she does")
})

// You step in front of her, anywhere on her way: she goes round you, or soon thinks of somewhere else to go. She used to
// stand before you for up to eight seconds, since she knew only the ways between her places and not the floor beside you.
test("she goes round you, and does not stay at your heels", () => {
  const P = room.CAT_PLACES, all = Object.keys(P).filter((n) => P[n].rest && !P[n].visit && !P[n].lap && !P[n].tour);
  let seed = 11, words = 0;
  const random = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  for (let run = 0; run < 12; run++) {
    const cat = room.newCat(all[Math.floor(random() * all.length)]), you = { x: 0, z: 0.4, y: 0, sit: 0, yaw: 0 };
    let goal = [0, 0.4], rest = 0.5, trip = 0, last = -99, going = false;
    room.catPut(cat, cat.place, "sit", 2);
    for (let t = 0; t < 180; t += 1 / 30) {                      // you keep stepping in front of her
      const d = Math.hypot(goal[0] - you.x, goal[1] - you.z);
      if (d < 0.05) { if ((rest -= 1 / 30) <= 0) { rest = 0.4 + random() * 2; const a = 0.7 + random() * 0.6, p = { x: cat.x + a * Math.cos(cat.a), z: cat.z + a * Math.sin(cat.a) }; room.collide(p); goal = [p.x, p.z]; } }
      else { const p = { x: you.x + (goal[0] - you.x) / d * Math.min(d, 0.037), z: you.z + (goal[1] - you.z) / d * Math.min(d, 0.037), y: 0 }; room.collide(p); if (Math.hypot(p.x - you.x, p.z - you.z) < 0.01) goal = [p.x, p.z]; you.x = p.x; you.z = p.z; }
      room.catStep(cat, 1 / 30, you, "", random);
      if (cat.mode === "go" && !going) trip = 0;
      going = cat.mode === "go";
      if (!cat.inWay) continue;
      cat.inWay = ""; words++; trip++;
      assert.ok(t - last > 59, `she says it again after ${(t - last).toFixed(0)} seconds`); last = t;
    }
    assert.ok(cat.tries <= 2, `round you ${cat.tries} times on one way`);
  }
  assert.ok(words > 0);
});

test("she does not freeze before you", () => {
  const P = room.CAT_PLACES, all = Object.keys(P).filter((n) => P[n].rest && !P[n].visit && !P[n].lap && !P[n].tour);
  let seed = 11, met = 0, came = 0;
  const random = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  for (let k = 0; k < 500; k++) {
    const from = all[Math.floor(random() * all.length)], to = all[Math.floor(random() * all.length)], cat = room.newCat(from), you = { x: 9, z: 9, y: 0, sit: 0, yaw: 0 };
    room.catPut(cat, from, "sit", 9999);
    if (from === to || !room.catSend(cat, to, you)) continue;
    cat.free = true;
    const when = random() * 2.5, ahead = 0.4 + random() * 0.8, side = (random() - 0.5) * 0.4;
    let on = false, gone = 0, still = 0, way = "";
    for (let t = 0; t < 45 && cat.mode !== "rest"; t += 1 / 30) {
      if (!on && cat.mode === "go" && cat.y < 0.02 && cat.leg && cat.leg.how === "walk" && (gone += 1 / 30) > when) {
        const x = cat.x + ahead * Math.cos(cat.a) - side * Math.sin(cat.a), z = cat.z + ahead * Math.sin(cat.a) + side * Math.cos(cat.a);
        if (room.catClear(x, z, x, z)) { you.x = x; you.z = z; on = true; met++; }
      }
      const was = [cat.x, cat.y, cat.z, cat.a], d = Math.hypot(cat.x - you.x, cat.z - you.z);
      room.catStep(cat, 1 / 30, you, "", random);
      if (cat.inWay) { way = cat.inWay; cat.inWay = ""; }
      if (!on || cat.claw > 0.02 || cat.bout) continue;                    // (at the leather she stands still, and is busy)
      const now = Math.hypot(cat.x - you.x, cat.z - you.z);
      if (cat.y < 0.3 && now < d - 1e-4) assert.ok(now > 0.24, `${from} to ${to}: over your feet, ${now.toFixed(2)}`);
      still = cat.mode === "go" && Math.hypot(cat.x - was[0], cat.y - was[1], cat.z - was[2]) < 0.0015 && Math.abs(cat.a - was[3]) < 0.004 ? still + 1 / 30 : 0;
      assert.ok(still < 1.5, `${from} to ${to}: she stands before you at ${cat.x.toFixed(2)}, ${cat.z.toFixed(2)} (you: ${you.x.toFixed(2)}, ${you.z.toFixed(2)})`);
      if (still > 0.9) assert.ok(way, "and only where there is no room, and she has said so");
    }
    if (on && cat.place === to) came++;
  }
  assert.ok(met > 300 && came / met > 0.88, `${came} of ${met}`);
});
