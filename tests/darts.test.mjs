import test from "node:test";
import assert from "node:assert/strict";
import * as darts from "../src/qml/room/darts.mjs";
import * as room from "../src/qml/room/logic.mjs";

function dice(seed) { let s = seed; return () => { s = (s * 1664525 + 1013904223) % 4294967296; return s / 4294967296; }; }

test("a place on the board is worth what it is on a real one", () => {
  const at = (u, v) => darts.hit(u, v).name;
  assert.equal(at(0, 0), "Bull"); assert.equal(at(0, 0.012), "25"); assert.equal(at(0, 0.103), "T20"); assert.equal(at(0, 0.166), "D20");
  assert.equal(at(0, 0.134), "20"); assert.equal(at(0.134, 0), "6"); assert.equal(at(0, -0.134), "3"); assert.equal(at(-0.134, 0), "11");
  assert.equal(at(0, 0.18), "Miss"); assert.equal(at(0.3, 0), "Miss");
  assert.equal(darts.hit(0, 0).value, 50); assert.equal(darts.hit(0, 0.012).value, 25); assert.equal(darts.hit(0, 0.103).value, 60);
  assert.equal(darts.BEDS.reduce((a, b) => a + b, 0), 210);
  for (const n of darts.BEDS.concat([25])) for (const m of n === 25 ? [1, 2] : [1, 2, 3]) {
    const h = darts.hit(...darts.middle({ n, m })); assert.deepEqual([h.n, h.m], [n, m]);
  }
});

test("a turn is three darts, and too many put you back to where it began", () => {
  const T20 = darts.hit(0, 0.103), S20 = darts.hit(0, 0.134), D20 = darts.hit(0, 0.166);
  let g = darts.newGame(301, false);
  assert.equal(darts.begun(g), false);
  for (let i = 0; i < 3; i++) g = darts.threw(g, T20);
  assert.equal(g.left[0], 121); assert.equal(g.over, true); assert.equal(darts.total(g), 180); assert.deepEqual(g.lines[0], [121]);
  assert.equal(darts.threw(g, T20), g, "no fourth dart");
  g = darts.nextTurn(g); assert.equal(g.who, 0); assert.equal(g.turn.length, 0);
  g = darts.threw(darts.threw(g, T20), T20); assert.equal(g.left[0], 1); assert.equal(g.over, false);
  g = darts.threw(g, S20); assert.equal(g.bust, true); assert.equal(g.left[0], 121, "back to where the turn began");
  g = darts.nextTurn(g);
  g = darts.threw(darts.threw(g, T20), D20); assert.equal(g.left[0], 21);
  g = darts.threw(g, S20); assert.equal(g.left[0], 1); assert.equal(g.over, true); assert.equal(g.bust, false);
  g = darts.threw(darts.nextTurn(g), darts.hit(...darts.middle({ n: 1, m: 1 })));
  assert.equal(g.winner, 0); assert.equal(g.count[0], 10); assert.equal(darts.nextTurn(g), g, "it is finished");
});

test("501 is finished on a double", () => {
  const g = Object.assign(darts.newGame(501, false), { left: [40, 501], begun: 40 });
  assert.equal(darts.threw(g, darts.hit(0, 0.166)).winner, 0);
  const one = darts.threw(g, darts.hit(0, 0.134)); assert.equal(one.left[0], 20);
  assert.equal(darts.threw(one, darts.hit(0, 0.134)).bust, true, "a single does not finish it");
  const two = Object.assign(darts.newGame(501, false), { left: [21, 501], begun: 21 });
  assert.equal(darts.threw(two, darts.hit(0, 0.134)).bust, true, "one left cannot be finished");
  assert.equal(darts.threw(Object.assign({}, g, { left: [50, 501], begun: 50 }), darts.hit(0, 0)).winner, 0, "the bull is a double");
});

test("the way it names to nothing leads there", () => {
  for (const double of [false, true]) for (let left = 1; left <= 180; left++) for (let n = 1; n <= 3; n++) {
    const way = darts.finish(left, n, double);
    if (!way) continue;
    assert.ok(way.length <= n); assert.equal(way.reduce((s, h) => s + h.value, 0), left);
    if (double) assert.equal(way[way.length - 1].m, 2);
  }
  assert.deepEqual(darts.finish(170, 3, true).map((h) => h.name), ["T20", "T20", "Bull"]);
  assert.equal(darts.finish(169, 3, true), null); assert.equal(darts.finish(1, 3, true), null); assert.equal(darts.finish(41, 1, false), null);
  assert.deepEqual(darts.finish(40, 1, true).map((h) => h.name), ["D20"]); assert.deepEqual(darts.finish(20, 3, false).map((h) => h.name), ["20"]);
});

test("a hand held back is steadier, until it tires", () => {
  assert.ok(darts.shake(1.2) < darts.shake(-1) / 4); assert.ok(darts.shake(6) > darts.shake(1.2) * 2);
  for (let t = 0; t < 60; t += 0.05) { const o = darts.sway(t, 1.2); assert.ok(Math.hypot(o[0], o[1]) <= darts.shake(1.2) * 1.5); }
});

test("Bagira is nine out of ten: 301 in some eleven darts, and not every one where she wants it", () => {
  const random = dice(7); let sum = 0;
  for (let k = 0; k < 300; k++) {
    let g = Object.assign(darts.newGame(301, true), { who: 1 }), n = 0;
    while (g.winner < 0 && n++ < 400) { g = darts.threw(g, darts.hit(...darts.herDart(g, random))); if (g.over) g = darts.nextTurn(Object.assign(g, { her: false })); }
    assert.equal(g.winner, 1); sum += g.count[1];
  }
  assert.ok(sum / 300 > 9.5 && sum / 300 < 12.5, "darts to finish 301, on average: " + sum / 300);
});

test("a dart leaves the hand and ends in the board", () => {
  const to = darts.inBoard(0.05, -0.02), from = [-0.8, 1.4, 1.5];
  assert.deepEqual(darts.flight(from, to, 0), from);
  darts.flight(from, to, 1).forEach((c, i) => assert.ok(Math.abs(c - to[i]) < 1e-9));
  assert.ok(to[0] < darts.BOARD.x);
});

test("there is room to stand at the line, and a clear way to it from everywhere", () => {
  const spot = room.SPOTS.darts;
  const space = (x, z) => Math.min(x - room.ROOM.x0, room.ROOM.x1 - x, z - room.ROOM.z0, room.ROOM.z1 - z,
    ...room.SOLIDS.map((b) => Math.hypot(Math.max(b[0] - x, 0, x - b[1]), Math.max(b[2] - z, 0, z - b[3]))));
  assert.ok(space(spot.x, spot.z) > 0.7, "at the line: " + space(spot.x, spot.z));
  let starts = 0;
  for (let x = -2.7; x < 2.1; x += 0.2) for (let z = -2; z < 2.1; z += 0.2) {
    const p = Object.assign(room.newPlayer(), { x, z });
    room.collide(p);
    if (p.x !== x || p.z !== z) continue;                     // (something stands there)
    starts++;
    const glide = room.glideTo(p, "darts", 0);
    let least = 9;
    for (let t = 0; t <= glide.dur + 20; t += 20) { room.glideStep(p, glide, t); least = Math.min(least, space(p.x, p.z)); }
    assert.ok(least > 0.15, `from ${x.toFixed(1)}, ${z.toFixed(1)}: ${least}`);
    assert.ok(Math.hypot(p.x - spot.x, p.z - spot.z) < 1e-6);
  }
  assert.ok(starts > 200, "starts: " + starts);
});

test("Bagira begins looser than her best, sharpens when you win and eases off when you lose, within bounds", () => {
  assert.ok(darts.HERS_FIRST > darts.HERS_BEST && darts.HERS_LOOSE > darts.HERS_FIRST);
  let h = darts.herNext(0, true);
  assert.ok(h < darts.HERS_FIRST, "a first win makes her sharper");
  for (let i = 0; i < 40; i++) h = darts.herNext(h, true);
  assert.equal(h, darts.HERS_BEST, "never sharper than her best");
  for (let i = 0; i < 40; i++) h = darts.herNext(h, false);
  assert.equal(h, darts.HERS_LOOSE, "never looser than this");
  // at her loosest she still finishes a game, and takes more darts over it than at her best
  const play = (hers, seed) => { const random = dice(seed);
    let g = Object.assign(darts.newGame(301, true), { who: 1 }), n = 0;
    while (g.winner < 0 && n++ < 900) { g = darts.threw(g, darts.hit(...darts.herDart(g, random, hers))); if (g.over) g = darts.nextTurn(Object.assign(g, { her: false })); }
    return g.winner === 1 ? g.count[1] : 999 };
  let best = 0, loose = 0;
  for (let k = 1; k <= 30; k++) { best += play(darts.HERS_BEST, k); loose += play(darts.HERS_LOOSE, k) }
  assert.ok(loose / 30 < 200, "she finishes: " + (loose / 30).toFixed(0));
  assert.ok(loose > best * 1.25, `looser means more darts: ${(best / 30).toFixed(1)} at her best, ${(loose / 30).toFixed(1)} at her loosest`);
});
