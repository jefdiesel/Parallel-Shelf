// The game of darts: where on the board a dart is and what it is worth, how a turn goes, how the hand shakes, how a
// dart flies. Nothing in here draws anything. Places on the board are metres from its middle: u to the right as you
// face it, v up. The shader draws the board to the same measures (DART in room.body.glsl).

export const BEDS = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5];      // from the top, round with the clock
export const RINGS = { bull: 0.00635, outer: 0.0159, treble: [0.099, 0.107], double: [0.162, 0.170], edge: 0.2255 };
export const BOARD = { x: -2.945, y: 1.73, z: 1.575 };       // the middle of the bull, in the room
export const SLATE = { u: 0.4215, w: 0.231, h: 0.576 };      // the slates in the cabinet's doors: how far out their middles are, and their size
export const FACE = 0.018;                                   // how deep a point goes in

const named = (n, m) => ({ n, m, value: n * m, name: n === 25 ? (m === 2 ? "Bull" : "25") : (m === 3 ? "T" : m === 2 ? "D" : "") + n });
export const MISS = { n: 0, m: 0, value: 0, name: "Miss" };
export function hit(u, v) {
  const r = Math.hypot(u, v);
  if (r <= RINGS.bull) return named(25, 2);
  if (r <= RINGS.outer) return named(25, 1);
  if (r > RINGS.double[1]) return MISS;
  const n = BEDS[((Math.round(Math.atan2(u, v) / (Math.PI / 10)) % 20) + 20) % 20];
  return named(n, r >= RINGS.double[0] ? 2 : r >= RINGS.treble[0] && r <= RINGS.treble[1] ? 3 : 1);
}
// the middle of a bed: where to aim for it
export function middle(h) {
  if (h.n === 25) return [0, h.m === 2 ? 0 : 0.011];
  const a = BEDS.indexOf(h.n) * Math.PI / 10, r = h.m === 3 ? 0.103 : h.m === 2 ? 0.166 : 0.134;
  return [Math.sin(a) * r, Math.cos(a) * r];
}

// A game: 301 is finished by any dart, 501 as in a club, by a double or the bull. who: 0 you, 1 Bagira.
export function newGame(from, withHer) {
  return { from, double: from === 501, her: !!withHer, left: [from, from], who: 0, turn: [], begun: from, count: [0, 0], lines: [[], []], all: [[], []], over: false, bust: false, winner: -1 };
}
export const begun = (g) => g.count[0] + g.count[1] > 0;
// One dart. The turn is over after three, when nothing is left, or when it was too much: then the turn counts for nothing.
export function threw(g, h) {
  if (g.over || g.winner >= 0) return g;
  const w = g.who, left = g.left[w] - h.value, n = Object.assign({}, g, { left: g.left.slice(), count: g.count.slice(), turn: g.turn.concat([h]) });
  n.count[w]++; n.all = g.all.slice(); n.all[w] = g.all[w].concat([h.value ? h.name : "0"]);
  if (left === 0 && (!g.double || h.m === 2)) { n.left[w] = 0; n.winner = w; n.over = true; }
  else if (left < (g.double ? 2 : 1)) { n.left[w] = g.begun; n.bust = true; n.over = true; }
  else { n.left[w] = left; n.over = n.turn.length === 3; }
  if (n.over) { n.lines = g.lines.slice(); n.lines[w] = g.lines[w].concat([n.left[w]]); }
  return n;
}
export function nextTurn(g) {
  if (!g.over || g.winner >= 0) return g;
  const who = g.her ? 1 - g.who : g.who;
  return Object.assign({}, g, { who, turn: [], begun: g.left[who], over: false, bust: false });
}
export const thrown = (g) => g.all[0].join(" ");             // your darts, one by one, as the leaderboard counts them (scores.js)
export const total = (g) => g.turn.reduce((s, h) => s + h.value, 0);

// The way to nothing with the darts that are left of the turn: the names of the beds, or null.
const ONES = Array.from({ length: 20 }, (_, i) => named(20 - i, 1)), TWOS = [20, 16, 18, 12, 10, 8, 14, 6, 4, 2, 19, 17, 15, 13, 11, 9, 7, 5, 3, 1].map((n) => named(n, 2)), THREES = ONES.map((h) => named(h.n, 3));
const BULLS = [named(25, 2)], LAST = { any: ONES.concat([named(25, 1)], TWOS, THREES, BULLS), double: TWOS.concat(BULLS) };
const FIRST = ONES.concat(THREES, [named(25, 1)], BULLS, TWOS);
export function finish(left, darts, double) {
  const last = LAST[double ? "double" : "any"], one = (n) => last.find((h) => h.value === n);
  if (left < 1 || darts < 1) return null;
  if (one(left)) return [one(left)];
  if (darts > 1) for (const a of FIRST) { const b = one(left - a.value); if (b) return [a, b]; }
  if (darts > 2) for (const a of THREES.concat(FIRST)) for (const b of FIRST) { const c = one(left - a.value - b.value); if (c) return [a, b, c]; }
  return null;
}

// How far off your aim the hand is, `t` seconds on, drawn back for `held` seconds (below 0: it hangs loose). It
// steadies in the first second, stays so for a while, and then the arm gets tired.
const smooth = (a, b, x) => { const v = Math.max(0, Math.min(1, (x - a) / (b - a))); return v * v * (3 - 2 * v); };
export function shake(held) { return held < 0 ? 0.030 : 0.030 - 0.024 * smooth(0, 0.9, held) + 0.018 * smooth(2.4, 6, held); }
export function sway(t, held) {
  const a = shake(held) / 1.5;
  return [a * (Math.sin(1.9 * t) + 0.5 * Math.sin(3.1 * t + 1)), a * (Math.cos(1.6 * t + 0.4) + 0.4 * Math.sin(4.3 * t))];
}
export function scatter(size, random = Math.random) {
  const r = size * Math.sqrt(-2 * Math.log(1 - random() * 0.999)), a = 2 * Math.PI * random();
  return [r * Math.cos(a), r * Math.sin(a)];
}
// What Bagira aims at, and how well: at her best nine out of ten. One dart in fifteen she throws while looking at something else.
// She begins a good deal looser than that and sharpens with every game you win from her; one you lose, and she eases off again.
const HERS = 0.0085, IDLY = 0.026;
export const HERS_BEST = HERS, HERS_FIRST = 0.016, HERS_LOOSE = 0.020;
export function herNext(hers, youWon) { return Math.max(HERS_BEST, Math.min(HERS_LOOSE, (hers > 0 ? hers : HERS_FIRST) * (youWon ? 0.92 : 1.08))); }
export function herDart(g, random = Math.random, hers = HERS) {
  const way = finish(g.left[1], 3 - g.turn.length, g.double), at = middle(way ? way[0] : named(20, 3)), off = scatter(random() < 1 / 15 ? IDLY : hers, random);
  return [at[0] + off[0], at[1] + off[1]];
}

// A dart on its way from the hand to its place in the board, k 0..1: [x, y, z] of its point. rise: how high a curve it takes.
export function inBoard(u, v) { return [BOARD.x - FACE, BOARD.y + v, BOARD.z - u]; }
export function flight(from, to, k, rise = 0.30) {
  return [from[0] + (to[0] - from[0]) * k, from[1] + (to[1] - from[1]) * k + rise * k * (1 - k), from[2] + (to[2] - from[2]) * k];
}
