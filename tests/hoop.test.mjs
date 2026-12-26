// The hoop on the door: src/qml/room/hoop.mjs. Run: node --test tests/hoop.test.mjs
import test from "node:test"
import assert from "node:assert/strict"
import * as H from "../src/qml/room/hoop.mjs"
import { onBall, SAID } from "../src/qml/room/comebacks.mjs"

const HAND = [-0.05, 1.39, 0.66], PAWS = [0.06, 0.24, 0.41]
function thrown(from, v, dt = 1 / 60) {
  const b = H.newBall(from, v); let t = 0
  while (!H.settled(b) && t < 8) { H.ballStep(b, dt); t += dt; assert.ok([b.x, b.y, b.z, ...b.q].every(Number.isFinite)) }
  assert.ok(t < 5, "a throw comes to an end: " + t.toFixed(1)); return b
}
const yours = (s, x = 0, y = H.RING.y, dt) => H.worth(thrown(HAND, H.pushed(H.throwTo(HAND, H.aimed(x, y), H.STEEP), s), dt))

test("let go at the mark, the ball goes where you point: clean through the ring", () => {
  assert.equal(yours(H.MARK), 2)
  for (const dt of [1 / 30, 1 / 60, 1 / 120]) assert.equal(yours(H.MARK, 0, H.RING.y, dt), 2, "however fast the pictures come")
  assert.equal(yours(H.MARK, 0, H.RING.y + 0.14), 1, "or in off the board")
  assert.equal(yours(H.MARK, 0.14), 0); assert.equal(yours(H.MARK, -0.14), 0)
  assert.equal(yours(0.4), 0, "too weak"); assert.equal(yours(1), 0, "and a full bar is too much")
  let good = 0; for (let s = 0; s <= 1.0001; s += 0.01) good += yours(s) > 0
  assert.ok(good > 12 && good < 40, "you have to let go at the right moment, but not to the hundredth: " + good)
})
test("the bar fills, empties, and fills again", () => {
  assert.equal(H.strength(0), 0); assert.ok(Math.abs(H.strength(1.05) - 1) < 1e-9); assert.ok(H.strength(2.1) < 1e-9); assert.ok(H.strength(1.4) < 1 && H.strength(1.4) > H.strength(1.8))
})
test("the ball is never in the door, the board, the ring or the floor, and never gains by a bounce", () => {
  for (let i = 0; i < 400; i++) {
    const a = i * 2.4, b = H.newBall(HAND, [Math.sin(a) * 1.2, 1 + 3.5 * ((i * 0.618) % 1), 1.2 + 3 * ((i * 0.414) % 1)]); let most = 9.8 * b.y + (b.vx ** 2 + b.vy ** 2 + b.vz ** 2) / 2
    for (let k = 0; k < 300; k++) {
      H.ballStep(b, 1 / 60)
      assert.ok(b.y > H.BALL_R - 1e-3 && b.z < 2.3 - H.BALL_R + 1e-3, "in the room")
      const e = 9.8 * b.y + (b.vx ** 2 + b.vy ** 2 + b.vz ** 2) / 2; assert.ok(e < most + 0.35, e + " " + most); most = Math.min(most, e)
      const far = Math.hypot(Math.hypot(b.x, b.z - H.RING.z) - H.RING.r, b.y - H.RING.y); assert.ok(far > H.BALL_R - 0.004, "not through the ring's bar: " + far)
    }
  }
})
test("Bagira has the first ball, and you have thrown as often when somebody wins", () => {
  let g = H.newGame(); assert.equal(g.who, 1)
  for (const v of [2, 0, 2, 1, 2, 0]) g = H.threw(g, v)
  assert.deepEqual(g.points, [1, 6]); assert.equal(g.winner, -1)
  g = H.threw(g, 1); assert.equal(g.winner, -1, "seven, but you have a ball left"); assert.ok(H.lastBall(g)); assert.deepEqual(onBall(g, "")[0], "hoopLast")
  g = H.threw(g, 2); assert.equal(g.winner, 1); assert.equal(onBall(g, "ring")[0], "hoopHerWon")
  g = Object.assign(H.newGame(), { points: [6, 6], thrown: [5, 5] }); g = H.threw(H.threw(g, 1), 1); assert.equal(g.winner, -1, "level: another ball each"); assert.equal(g.who, 1)
  g = H.threw(H.threw(g, 0), 1); assert.equal(g.winner, 0); assert.equal(onBall(g, "")[0], "hoopWon")
})
test("she plays about as well as you do", () => {
  let n = 0; const random = () => { n = (n * 16807 + 11) % 2147483647; return n / 2147483647 }
  const share = (aim) => { let c = 0; for (let i = 0; i < 400; i++) c += H.worth(thrown(PAWS, H.herThrow(PAWS, aim, random))) > 0; return c / 400 }
  const best = share(H.HERS_BEST), first = share(H.HERS_FIRST), loose = share(H.HERS_LOOSE)
  assert.ok(best > 0.65 && best < 0.95 && first > 0.3 && first < 0.6 && loose > 0.1 && loose < 0.4, [best, first, loose].join(" "))
  assert.ok(H.herNext(0.08, true) < 0.08 && H.herNext(0.08, false) > 0.08)
  let a = H.HERS_FIRST; for (let i = 0; i < 40; i++) a = H.herNext(a, true); assert.equal(a, H.HERS_BEST)
})
test("what she says fits the ball", () => {
  const after = (who, last, hit = "", row = [0, 0]) => onBall({ who: 1 - who, points: [1, 1], thrown: [2, 2], row, last, winner: -1 }, hit)[0]
  assert.equal(after(0, 2), "hoopClean"); assert.equal(after(0, 1), "hoopIn"); assert.equal(after(0, 0, "ring"), "hoopMiss"); assert.equal(after(0, 0), "hoopAir"); assert.equal(after(0, 1, "", [3, 0]), "hoopRow")
  assert.equal(after(1, 2), "hoopHerClean"); assert.equal(after(1, 1), "hoopHerIn"); assert.equal(after(1, 0), "hoopHerMiss")
  for (const k of ["hoopStart", "hoopSlow"]) assert.ok(SAID[k].length > 1)
})

// Her dunk: the ball leaves her mouth right over the ring, slammed or let fall (how goes by the dunk: logic.mjs DUNKS).
test("the ball of a dunk goes clean through the ring, slammed or let fall, and she has a word for each dunk", () => {
  for (const v of [H.SLAM, H.DROP]) {
    assert.ok(v[1] < 0 && v[0] === 0 && v[2] === 0, "straight down")
    const b = thrown([H.RING.x, H.RING.y + 0.06, H.RING.z], v)
    assert.ok(b.in, "through the ring"); assert.equal(H.worth(b), 2, "and it touched nothing on its way")
  }
  assert.ok(H.SLAM[1] < 2 * H.DROP[1], "a slam is a good deal harder")
  for (const k of ["hoopSpin", "hoopChair", "hoopShelf"]) { assert.ok(SAID[k].length >= 3, k); for (const l of SAID[k]) assert.match(l, /One (to me|point)|my point/, l) }
  assert.ok(SAID.hoopWarm.includes("Let me stretch a bit.") && SAID.hoopWarm.includes("Let me warm up."))
  for (const l of SAID.hoopWarm) assert.ok(!/point|One to me/.test(l), "before the dunk nothing is won yet: " + l)
})
