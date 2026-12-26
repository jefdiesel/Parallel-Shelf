// The small hoop on the door, and the game at it against Bagira: how the ball flies and bounces, what goes in, and the
// score. Nothing in here draws or keeps time; Hoop.qml does. Metres; x right, y up, z toward the door.
export const RING = { x: 0, y: 1.72, z: 2.125, r: 0.105, t: 0.005 };        // the middle of the ring, its radius, half its thickness (HOOP in room.body.glsl)
export const BOARD = { y0: 1.705, y1: 1.985, hx: 0.20, z: 2.262 };          // the plate behind it
export const BALL_R = 0.045, HOME = [0.76, BALL_R, 2.17];                    // where it lies when nobody plays
const G = 9.8, NET = 0.17, DOOR_Z = 2.3, CEILING = 2.88;
const FRAME = [[-0.61, 0, 2.1, -0.49, 2.32, 2.3], [0.49, 0, 2.1, 0.61, 2.32, 2.3], [-0.61, 2.2, 2.1, 0.61, 2.32, 2.3]];      // the door's, which stands out into the room
const PLATE = [-BOARD.hx, BOARD.y0, BOARD.z, BOARD.hx, BOARD.y1, DOOR_Z];

// --- a throw: how it must leave the hand to come down on a place, thrown up at an angle of which `steep` is the tangent
export function throwTo(from, to, steep) {
  const dx = to[0] - from[0], dz = to[2] - from[2], far = Math.hypot(dx, dz), t = Math.sqrt(Math.max(0.01, 2 * (far * steep - (to[1] - from[1])) / G));
  return [dx / t, steep * far / t, dz / t];
}
export const STEEP = 1.50, HER_STEEP = 2.6;
// Your strength: the bar fills and empties while you hold; at the mark the ball goes where you point.
export const MARK = 0.70;
export function strength(held) { const t = held / 1.05 % 2; return t < 1 ? t : 2 - t; }
export function pushed(v, s) { const k = 0.72 + 0.4 * s; return v.map((c) => c * k); }
export function aimed(x, y) { const k = Math.max(0, Math.min(1, (y - RING.y - 0.04) / 0.08)); return [x, y, RING.z + (BOARD.z - BALL_R - RING.z) * k]; }      // you point at the ring, or over it at the board
export function sway(clock) { return [0.010 * Math.sin(clock * 1.7) + 0.005 * Math.sin(clock * 3.9 + 1), 0.006 * Math.sin(clock * 2.3 + 2)]; }

// --- the ball
export function newBall(at, v) { return { x: at[0], y: at[1], z: at[2], vx: v[0], vy: v[1], vz: v[2], q: [0, 0, 0, 1], spin: [v[2] < 0 ? 4 : -6, 0, 0], hit: "", in: false, down: 0, net: 0, news: [] }; }
function off(b, nx, ny, nz, deep, bounce, what) {            // it has met something: out of it again, and back
  b.x += nx * deep; b.y += ny * deep; b.z += nz * deep;
  const v = b.vx * nx + b.vy * ny + b.vz * nz; if (v >= 0) return;
  const k = v < -0.25 ? 1 + bounce : 1; b.vx -= k * v * nx; b.vy -= k * v * ny; b.vz -= k * v * nz;
  if (v < -0.35) { b.news.push([what, Math.min(1, -v / 4)]); b.vx *= 0.97; b.vz *= 0.97; }
  if (what !== "floor" && !b.in) b.hit = what;
  // what it rolls on turns it: the floor under it, the ring it creeps over
  b.spin = [(ny * b.vz - nz * b.vy) / BALL_R * 0.9, (nz * b.vx - nx * b.vz) / BALL_R * 0.9, (nx * b.vy - ny * b.vx) / BALL_R * 0.9];
}
function box(b, s, bounce, what) {
  const x = b.x - Math.max(s[0], Math.min(s[3], b.x)), y = b.y - Math.max(s[1], Math.min(s[4], b.y)), z = b.z - Math.max(s[2], Math.min(s[5], b.z)), d = Math.hypot(x, y, z);
  if (d < BALL_R && d > 1e-9) off(b, x / d, y / d, z / d, BALL_R - d, bounce, what);
}
export function ballStep(b, dt) {
  const n = Math.max(1, Math.ceil(dt * 480)), h = dt / n;
  for (let i = 0; i < n; i++) {
    const was = b.y;
    b.vy -= G * h; b.x += b.vx * h; b.y += b.vy * h; b.z += b.vz * h;
    if (b.y < BALL_R) { off(b, 0, 1, 0, BALL_R - b.y, 0.66, "floor"); b.down = b.down || 1e-6; const k = Math.exp(-h * 0.9); b.vx *= k; b.vz *= k; }
    if (b.y > CEILING - BALL_R) off(b, 0, -1, 0, b.y - CEILING + BALL_R, 0.5, "wall");
    if (b.z > DOOR_Z - BALL_R) off(b, 0, 0, -1, b.z - DOOR_Z + BALL_R, 0.5, "wall");
    if (b.z > 1.9) { for (const s of FRAME) box(b, s, 0.5, "wall"); box(b, PLATE, 0.62, "board"); }
    const x = b.x - RING.x, z = b.z - RING.z, far = Math.hypot(x, z) || 1e-9, u = far - RING.r, v = b.y - RING.y, d = Math.hypot(u, v);
    if (d < BALL_R + RING.t && d > 1e-9) off(b, x / far * u / d, v / d, z / far * u / d, BALL_R + RING.t - d, 0.42, "ring");
    if (!b.in && was >= RING.y && b.y < RING.y && far < RING.r) { b.in = true; b.net = 1; b.news.push(["net", 1]); }
    if (b.in && b.y < RING.y && b.y > RING.y - NET && far < RING.r) {                 // the net holds on to it for a moment
      const k = Math.exp(-h * 16); b.vx *= k; b.vz *= k; if (b.vy < -1.5) b.vy += (-1.5 - b.vy) * (1 - Math.exp(-h * 22));
      if (far > 0.035) { b.x -= x / far * (far - 0.035) * h * 14; b.z -= z / far * (far - 0.035) * h * 14; }
    }
  }
  if (b.down) b.down += dt;
  b.net = b.in && b.y > RING.y - NET ? 1 : Math.max(0, b.net - dt * 2.6);
  const s = Math.hypot(...b.spin), a = s * dt / 2, w = s > 1e-6 ? Math.sin(a) / s : 0, [px, py, pz] = b.spin.map((c) => c * w), pw = Math.cos(a), [x, y, z, r] = b.q;
  const q = [pw * x + px * r + py * z - pz * y, pw * y - px * z + py * r + pz * x, pw * z + px * y - py * x + pz * r, pw * r - px * x - py * y - pz * z], l = Math.hypot(...q);
  b.q = q.map((c) => c / l);
}
// What a throw is worth: a clean one, that touched neither ring nor board, counts for two.
export function worth(b) { return b.in ? b.hit ? 1 : 2 : 0; }
export function settled(b) { return b.in ? b.y < RING.y - NET - 0.25 : b.down > 0; }        // nothing more can come of it

// --- the game: a ball each by turns, Bagira first; to seven, but you both have thrown as often when it ends
export const TO = 7;
export function newGame() { return { who: 1, points: [0, 0], thrown: [0, 0], row: [0, 0], last: -1, winner: -1 }; }
export function threw(g, value) {
  const n = { who: 1 - g.who, points: g.points.slice(), thrown: g.thrown.slice(), row: g.row.slice(), last: value, winner: -1 }, me = g.who;
  n.points[me] += value; n.thrown[me] += 1; n.row[me] = value ? g.row[me] + 1 : 0;
  if (n.thrown[0] === n.thrown[1] && Math.max(...n.points) >= TO && n.points[0] !== n.points[1]) { n.winner = n.points[0] > n.points[1] ? 0 : 1; n.who = me; }
  return n;
}
export function lastBall(g) { return g.who === 0 && g.winner < 0 && g.points[1] >= TO && g.points[1] > g.points[0]; }

export const SLAM = [0, -6.0, 0], DROP = [0, -2.6, 0];                     // how the ball leaves her mouth over the ring: slammed, or let fall

// --- Bagira's throw: how far it strays from the middle of the ring, in metres. She plays about as well as you do.
export const HERS_FIRST = 0.075, HERS_BEST = 0.040, HERS_LOOSE = 0.125;
export function herNext(aim, youWon) { return Math.max(HERS_BEST, Math.min(HERS_LOOSE, aim * (youWon ? 0.86 : 1.13))); }
export function strays(by, random = Math.random) { const r = by * Math.sqrt(-2 * Math.log(1 - random() * 0.999)), a = 6.2832 * random(); return [r * Math.cos(a), r * Math.sin(a)]; }
export function herThrow(from, aim, random = Math.random) { const s = strays(aim, random); return throwTo(from, [RING.x + s[0], RING.y, RING.z + 0.01 + s[1]], HER_STEEP); }
