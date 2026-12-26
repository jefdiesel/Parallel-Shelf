// Snowflake, the white mouse who lives in the left wall, between the last bookcase and Bagira's bowls (his hole: musHole in the room's shader).
// Now and then he puts his nose out, runs a little way into the room, finds a crumb and sits up to eat it. Bagira
// knows (mouseSeen and catMouse in logic.mjs): almost every time she has him under her paws, holds him for as long as it
// takes to be admired, and lets him run home. What the room must know of is in m.news.
export const HOLE = { x: -3.000, z: 1.010 };
export const FRONT = [-2.42, 1.010];                        // the open floor before it, clear of the bookcase
const HID = -3.17, NOSE = -3.020;                           // where he is when he is not to be seen, and with only his face out
const turn = (from, to, most) => { const d = Math.atan2(Math.sin(to - from), Math.cos(to - from)); return Math.abs(d) <= most ? to : from + Math.sign(d) * most; };
const ease = (from, to, rate, dt) => { const v = from + (to - from) * Math.min(1, dt * rate); return Math.abs(to - v) < 0.002 ? to : v; };

export function newMouse(random = Math.random) {
  return { x: HID, y: 0, z: HOLE.z, a: 0, phase: 0, up: 0, flat: 0, do: "home", t: 0, wait: 45 + 55 * random(), stay: 0, way: [], rest: 0, crumb: 0, scared: false, thanked: false, cheered: false, still: true, vx: 0, vz: 0, news: [] };
}
export const mouseOut = (m) => m.do !== "home";
// out on the floor, where a cat can get at him
export const mouseLoose = (m) => m.do === "dash" || m.do === "eat";
function does(m, what) { m.do = what; m.t = 0; }
export function mouseFlees(m) { if (m.do === "home" || m.do === "flee") return; does(m, m.x < HOLE.x + 0.06 ? "duck" : "flee"); m.way = []; }
// He goes a stretch of his way. True when he is there.
function runs(m, dt, to, speed, cat, you) {
  const dx = to[0] - m.x, dz = to[1] - m.z, left = Math.hypot(dx, dz);
  if (left < 0.012) return true;
  m.a = turn(m.a, Math.atan2(dz, dx) + 0.16 * Math.sin(m.phase * 0.21) * Math.min(1, left * 4), dt * 15);
  const off = Math.abs(Math.atan2(Math.sin(Math.atan2(dz, dx) - m.a), Math.cos(Math.atan2(dz, dx) - m.a))), step = Math.min(left, speed * dt * Math.max(0.15, 1 - off));
  if (left < 0.10) { m.x += dx / left * step; m.z += dz / left * step; } else { m.x += Math.cos(m.a) * step; m.z += Math.sin(m.a) * step; }
  m.phase += step * 95;
  if (m.x > FRONT[0] - 0.05) for (const [who, r] of [[cat, 0.17], [you, 0.17]]) {          // round her, and round your feet
    if (!who || who.y > 0.05 || who.sit > 0.1 && who !== cat) continue;
    const ux = m.x - who.x, uz = m.z - who.z, d = Math.hypot(ux, uz) || 1e-3;
    if (d < r) { const out = Math.min(r, d + 1.6 * dt); m.x = who.x + ux / d * out - uz / d * dt * 0.8; m.z = who.z + uz / d * out + ux / d * dt * 0.8; }
  }
  return false;
}
// Where he goes for his crumb: open floor, with room round it for a cat to land, and nobody near. clear: whether she can
// go from one point of the floor to another (catClear in logic.mjs). Null when there is none just now.
export function mouseSpot(clear, cat, you, random = Math.random) {
  for (let i = 0; i < 40; i++) {
    const x = -2.05 + 1.75 * random(), z = -0.95 + 1.75 * random();
    if (!clear(FRONT[0] + 0.12, FRONT[1], x, z) || Math.hypot(x - you.x, z - you.z) < 1.0 || Math.hypot(x - cat.x, z - cat.z) < 0.8) continue;
    let room = true; for (let k = 0; k < 8 && room; k++) room = clear(x, z, x + 0.24 * Math.cos(k * Math.PI / 4), z + 0.24 * Math.sin(k * Math.PI / 4));
    if (room) return [x, z];
  }
  return null;
}
// One moment of his life. may: the room has nothing else going on; hunted: she has seen him (he stays out a little
// longer: he has not seen her). Says whether he can be seen, so the room knows to draw itself.
export function mouseStep(m, dt, may, hunted, clear, cat, you, random = Math.random) {
  if (m.do === "home") {
    if (may && (m.wait -= dt) <= 0) { m.x = HID; m.z = HOLE.z; m.a = 0; m.up = m.flat = 0; m.scared = m.thanked = m.cheered = false; m.stay = 1.6 + 1.8 * random(); does(m, "peek"); m.news.push("squeak1"); }
    return m.do !== "home";
  }
  m.t += dt;
  m.up = ease(m.up, m.do === "eat" && m.crumb > 0 || m.do === "free" && m.t > 0.9 && m.t < 4 ? 1 : 0, 9, dt); m.flat = ease(m.flat, m.do === "held" ? 1 : 0, 14, dt);
  const near = Math.hypot(you.x - m.x, you.z - m.z), home = (wait) => { m.x = HID; m.wait = wait; does(m, "home"); m.news.push("home"); };
  if (m.do === "peek") {                                    // his nose first
    m.x += (NOSE - m.x) * Math.min(1, dt * 3.5); m.a = 0.32 * Math.sin(m.t * 2.3) * Math.min(1, m.t);
    if (Math.hypot(you.x - FRONT[0], you.z - FRONT[1]) < 0.85 || Math.hypot(cat.x - FRONT[0], cat.z - FRONT[1]) < 0.60 && cat.y < 0.3) { m.scared = true; does(m, "duck"); }
    else if (m.t > m.stay) {
      const to = mouseSpot(clear, cat, you, random); if (!to) { m.scared = true; does(m, "duck"); return true; }
      const at = (k) => [FRONT[0] + (to[0] - FRONT[0]) * k + 0.05 * (random() - 0.5), FRONT[1] + (to[1] - FRONT[1]) * k + 0.05 * (random() - 0.5)];
      m.way = [FRONT, at(0.35 + 0.25 * random()), to]; m.rest = 0; does(m, "dash"); m.news.push("out");
    }
  } else if (m.do === "duck") {                             // no, not now
    m.a = turn(m.a, 0, dt * 6); m.x -= dt * 0.7; if (m.x <= HID) home(m.scared ? 25 + 20 * random() : 170 + 200 * random());
  } else if (m.do === "dash") {                             // in short runs, stopping to listen
    if (near < 0.55 || m.t > 9) { mouseFlees(m); return true; }          // (or she sits where he was going)
    if (m.rest > 0) m.rest -= dt;
    else if (runs(m, dt, m.way[0], 1.15, cat, you)) { m.way.shift(); m.rest = 0.25 + 0.45 * random(); if (!m.way.length) { m.stay = 7 + 4 * random(); m.crumb = 1.6 + random(); does(m, "eat"); } }
  } else if (m.do === "eat") {                              // up with the crumb in his paws; then a step or two to the next one
    if (near < 0.60) { mouseFlees(m); return true; }
    if (m.crumb > 0) { m.crumb -= dt; if (m.crumb <= 0) { m.rest = 0.5 + 0.4 * random(); m.way = [[m.x + 0.05 * (random() - 0.5), m.z + 0.05 * (random() - 0.5)]]; } }
    else if (m.way.length && runs(m, dt, m.way[0], 0.16, null, null)) m.way = [];
    else if ((m.rest -= dt) <= 0) m.crumb = 1.4 + 1.6 * random();
    if (m.t > m.stay + (hunted ? 14 : 0)) mouseFlees(m);
  } else if (m.do === "held") { if (m.t > 0.8 && !m.cheered) { m.cheered = true; m.news.push("trill"); } m.phase += dt * 5 * (Math.sin(m.t * 3.1) > 0.75 ? 6 : 0); }          // (under her paws: he goes where they go. See catMouse)
  else if (m.do === "free") {                               // she has let go. He turns round to her, sits up and hears her out
    if (m.t > 0.5) m.a = turn(m.a, Math.atan2(cat.z - m.z, cat.x - m.x), dt * 7);
    if (m.t > 3.7 && !m.thanked) { m.thanked = true; m.news.push("squeak3"); }
    if (m.t > 4.2) mouseFlees(m);
  } else if (m.do === "flee") {
    if (!m.way.length) m.way = m.x > FRONT[0] + 0.05 ? [FRONT, [HOLE.x, HOLE.z], [HID, HOLE.z]] : [[HOLE.x, HOLE.z], [HID, HOLE.z]];
    if (m.t > 6 || runs(m, dt, m.way[0], 1.75, m.t < 2.5 ? cat : null, m.t < 2.5 ? you : null)) { if (m.t > 6) { home(120); return false; } m.way.shift(); if (!m.way.length) home(170 + 200 * random()); }
  }
  return mouseOut(m);
}
