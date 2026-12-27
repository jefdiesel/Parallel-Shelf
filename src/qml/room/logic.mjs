// How you move through the room: walking, collisions with walls and furniture, jumping,
// the menu walks between spots, and what you are aiming at. Plain JavaScript, shared by
// the Basecamp app (Main.qml) and the browser preview, so both behave the same.
// Metres; x right, y up, z toward the door; yaw 0 looks at the back wall.

export const ROOM = { x0: -3.0, x1: 2.3, z0: -2.3, z1: 2.3, h: 3.1 };
export const EYE = 1.45;          // your eyes: low enough that the desk, the table and the books sit across from you, not below
const RADIUS = 0.26;
export const WALK = 2.3;                                  // (a brisk walk across a room, not a jog)
const SLOW = 1.25, ACCEL = 14, FRICTION = 11, JUMP = 3.1, GRAVITY = 9.8, TURN = 2.4;

// a table without one of its keys, as a new table (Qt 6.8 and 6.9 can crash on `delete` in a kept one)
export function without(table, key) {
  const next = {};
  for (const k of Object.keys(table)) if (k !== key) next[k] = table[k];
  return next;
}

const DESK_CHAIR = 9;               // its row in the list below
// furniture seen from above: [x min, x max, z min, z max] (the same boxes the shader draws)
export const SOLIDS = [
  [-3.0, -2.62, -2.25, 0.85],      // the three bookcases
  [-1.59, -0.91, -1.99, -1.39],    // the delivery hatch, under the desk, and the cable box on its side
  [-3.0, -2.65, 1.20, 2.14],       // the cat's bowls and her tray
  [-1.91, 0.56, -2.3, -1.41],      // the desk and computers
  [0.72, 1.68, -2.3, -1.98],       // the reading bookcase, against the back wall beside the chair
  [1.54, 2.22, -0.40, 0.28],       // the small table
  [1.77, 2.13, -2.13, -1.77],      // the reading lamp, in the corner
  [1.42, 2.21, 0.50, 1.36],        // the easel
  [0.83, 1.27, 0.96, 1.40],        // the chair in front of it
  [-0.76, -0.28, -1.41, -0.94],    // the chair at the desk: in its place (see setDeskChair)
  [1.05, 1.43, 0.53, 0.91],        // the stool at the painter's left hand, on the side away from the door
  [2.0, 2.3, 1.34, 2.3],           // the canvases stood against the wall, in the corner by the door
];
// The desk's chair stands at the desk and is rolled out when you sit down: `out` runs 0 to 1, as the shader's
// chairOut does, and the chair's box here follows it.
export function setDeskChair(out) {
  const box = SOLIDS[DESK_CHAIR];
  box[2] = -1.41 + (-1.24 + 1.41) * out; box[3] = -0.94 + (-0.64 + 0.94) * out;
}
// things that stand at an angle: where, half its width, how far back and forward it reaches, cos and sin of its turn
export const TURNED = [
  { x: 1.55, z: -1.13, hx: 0.52, z0: -0.44, z1: 0.42, c: 0.764842, s: -0.644218 },   // the armchair
];

// what you can use: name, the shader's id for it, and its box [x0, y0, z0, x1, y1, z1]
export const TARGETS = [
  ["shelves",  1, [-3.0, 0.0, -2.25, -2.62, 2.15, -0.25]],        // the right-hand bookcases, as you face them: the Parallel Shelf
  ["mine",    16, [-3.0, 0.0, -0.15, -2.62, 2.15, 0.85]],          // the left-hand one: Your Shelf
  ["desk",     2, [-1.91, 0.0, -2.3, 0.56, 1.22, -1.41]],
  ["desk",     2, [-0.79, 0.0, -1.41, -0.25, 0.88, -0.94]],        // and its chair
  ["pc",       2, [-1.38, 0.83, -2.26, -0.98, 1.20, -1.74]],      // the left computer: where the Shelf reaches out for books,
  ["pc",       2, [-1.41, 0.80, -1.70, -0.95, 0.83, -1.54]],      // and its keyboard
  ["wiki",     2, [-0.72, 0.83, -2.26, -0.32, 1.20, -1.74]],      // the black one in the middle: the wiki,
  ["wiki",     2, [-0.75, 0.80, -1.70, -0.29, 0.83, -1.54]],      // and its keyboard
  ["node",     2, [-0.06, 0.83, -2.26, 0.34, 1.20, -1.74]],       // the right one, the system: this machine's node, its dashboard and logs
  ["painting", 3, [0.66, 1.41, -2.3, 1.78, 2.29, -2.22]],
  ["chair",    4, [0.88, 0.0, -1.8, 2.23, 1.06, -0.47]],
  ["yours",    4, [0.72, 0.0, -2.3, 1.68, 0.81, -1.98]],          // the small bookcase by the chair: the Reading Shelf
  ["walkman",  5, [1.767, 0.72, -0.299, 1.898, 0.95, -0.165]],     // the cassette player on the small table, in four lengths,
  ["walkman",  5, [1.706, 0.72, -0.224, 1.838, 0.95, -0.091]],
  ["walkman",  5, [1.646, 0.72, -0.149, 1.778, 0.95, -0.016]],
  ["walkman",  5, [1.586, 0.72, -0.075, 1.717, 0.95, 0.059]],
  ["walkman",  5, [1.836, 0.72, -0.388, 2.047, 0.77, -0.179]],       // its headphones,
  ["walkman",  5, [1.62, 0.28, -0.33, 2.14, 0.41, 0.21]],       // and the cassettes on the shelf under it
  ["",         0, [1.996, 0.72, -0.236, 2.182, 0.98, -0.099]],   // the frame on the small table: nothing to open, and it hides what is behind it
  ["artwork",  7, [2.24, 1.28, -1.45, 2.3, 2.31, -0.25]],
  ["requests", 8, [-2.62, 0.86, -2.3, -1.91, 2.06, -2.24], 4.6], // the notes board on the wall by the desk: readers' requests (and the wall round it; from across the room too)
  ["weblink", 21, [-1.585, 0.23, -1.95, -1.45, 0.67, -1.56]],      // the box on the hatch's side, in under the desk, where the cables from the computer end
  ["weblink", 21, [-1.57, 0.80, -1.93, -1.39, 1.06, -1.66]],       // and the one they come from
  ["mixnet",  20, [-2.64, 1.07, -0.28, -2.49, 1.43, -0.12]],       // the cable box between the shelves,
  ["mixnet",  20, [-2.68, 0.0, -0.25, -2.61, 1.90, -0.15]],        // and its cables
  ["requests", 8, [-1.91, 0.0, -2.24, -1.585, 1.26, -1.41]],      // and that whole end of the desk: the pad of notes, the pen, the table round and under them, the air above
  ["delivery", 9, [-1.45, 0.0, -1.99, -0.91, 0.74, -1.385]],      // the hatch under the desk where books you asked for arrive
  ["privacy", 10, [-0.90, 1.22, 2.245, -0.70, 1.44, 2.3]],        // the privacy switch by the door, on her bowls' side, and its plate
  ["party", 11, [0.70, 1.22, 2.245, 0.90, 1.44, 2.3]],            // the party switch, on the door's other side
  ["liked", 18, [1.02, 1.28, 2.24, 2.22, 2.31, 2.3]],             // the picture most readers like, on the wall by the door, past the party switch
  ["contributors", 12, [-2.34, 1.18, 2.25, -1.36, 2.52, 2.3], 4.6],    // the contributors' board, on the wall by the door (the side of her bowls)
  ["darts", 17, [-3.0, 1.40, 1.00, -2.76, 2.17, 2.15], 4.6],         // the dartboard in its cabinet, on the wall between the bookcases and the door
  ["hoop", 19, [-0.21, 1.53, 1.99, 0.21, 2.0, 2.3]],                 // the small hoop on the door,
  ["hoop", 19, [0.70, 0.0, 2.10, 0.82, 0.11, 2.23]],                // and its ball, on the floor under the party switch
  ["walkman",  5, [1.562, 0.72, -0.20, 1.652, 0.795, -0.105]],   // and the UNDER CONSTRUCTION card in front of it
  ["easel", 14, [1.54, 0.86, 0.46, 1.82, 1.60, 1.38]],            // the paint station: the canvas on the easel,
  ["easel", 14, [1.05, 0.0, 0.53, 1.43, 0.86, 0.91]],             // and the stool with the palette and brushes
  ["canvases", 15, [2.0, 0.0, 1.34, 2.3, 0.80, 2.3]],            // the newest pictures, stood against the wall
  ["rakija", 13, [1.655, 0.72, 0.045, 1.832, 1.03, 0.23]],         // the bottle and its two glasses: E drinks one
  // ... and the whole strip they stand in, from the cassette player's end to the easel, the floor to well above
  // the bottle, the table's near edge to the wall: the bottle alone was a small thing to find with the middle of
  // your view. (A wide place: anything else your eye is on comes before it.)
  ["rakija", 13, [1.40, 0.0, 0.06, 2.30, 1.75, 0.46], 0, true],
];
export const NAMES = { hoop: "Bagira's hoop", darts: "Darts", privacy: "Privacy Switch", party: "Party Switch", contributors: "The Contributors", rakija: "Rakija", shelves: "Parallel Shelf", mine: "Your Shelf", yours: "Reading Shelf", desk: "Desk", pc: "Get books", wiki: "Parallel Wiki", node: "System", painting: "Farewell to Westphalia", chair: "The Corner",
                       easel: "The Art", canvases: "The Art", walkman: "Audiobooks", artwork: "Share Your Art", liked: "The Most Liked Picture", requests: "Requests", delivery: "The Hatch",
                       mixnet: "Private P2P Downloads", weblink: "Private Downloads From the Web: under construction" };

// Declared up here because functions further up than their own chapters use them (Qt warns of a constant used before it is declared).
export const DOORWAY = [[-0.61, 0, 2.1, -0.49, 2.32, 2.3], [0.49, 0, 2.1, 0.61, 2.32, 2.3], [-0.61, 2.2, 2.1, 0.61, 2.32, 2.3], [-0.20, 1.705, 2.262, 0.20, 1.985, 2.3]];
export const RIM = { x: 0, y: 1.72, z: 2.125, r: 0.105, wall: 2.262 };       // the ring, and the plate behind it (hoop.mjs RING and BOARD)
export const LEAP_G = 9.8;
const SLAM_CROUCH = 0.24, SWING = 7.5, GRIP = 0.35, REACH = 0.164, SHX = 0.098, SHY = 0.184;      // how long she gathers; how fast she swings; how far round the rim each paw holds; her foreleg, out; her shoulder, in her own frame
export const LEAP_TURN = [0.10, 0.88];           // of her leap to the ring: where the turn in the air begins and ends

// where each menu button takes you: position, and where you look
export const SPOTS = {
  door:    { x: 0,     z: 1.85,  yaw: 0,     pitch: -0.02 },
  shelves: { x: -1.3,  z: -0.70, yaw: 1.5708, pitch: -0.05, show: "shelves" },
  hatch:   { x: -1.18, z: 0.0,   yaw: 0,     pitch: -0.46, show: "delivery" },
  easel:   { x: 0.56,  z: 1.04,  yaw: -1.39, pitch: -0.15, show: "collection" },
  darts:   { x: -0.46, z: 1.575, yaw: 1.5708, pitch: 0.080, show: "darts" },
  hoop:    { x: 0,     z: 0.05,  yaw: Math.PI, pitch: 0.045, show: "hoop", full: true },    // (full: only in the room you walk in, so there is no still picture of it)
  // The three marks you can carry the ball to, for the dunk that opens a game at the hoop. How she dunks goes by the mark
  // (DUNKS): a run-up and a turn in the air, off the painter's chair, from the top of the bookcases. Each mark is where
  // that dunk is best seen from: the place she starts from and the ring are both before you.
  dunk:    { x: -0.95,  z: 0.75,  yaw: -2.54, pitch: -0.12, full: true },   // to one side of her run-up to the hoop
  dunkC:   { x: -0.40,  z: -0.10, yaw: 4.40,  pitch: -0.18, full: true },   // well out of her way: her run-up passes before you, from the armchair to the painter's chair; the door is on the right
  dunkPick: { x: 0.50,  z: 1.52,  yaw: 0.50,  pitch: -0.30, full: true },   // with the ball in your hand, turned to the room: the three marks before you
  dunkS:   { x: -1.15,  z: 0.05,  yaw: 1.85,  pitch: 0.30,  full: true },   // before the bookcases, looking up to the top of the last bookcase: her whole way to the ring crosses before you
  desk:    { x: -0.68, z: 0.05,  yaw: 0,     pitch: -0.04, show: "desk" },
  chair:   { x: 0.75,  z: -0.03,  yaw: -0.63, pitch: -0.20, show: "chair" },
};
// Seen from the doorway, as the still picture shows the room and as the full room opens: where the middle of a box
// of TARGETS lies in a window of this size, `unit` pixels to one unit of the view's width at arm's length. [x, y],
// or null for what is behind you (or too near beside you to have a place in the view).
export function fromDoor(b, width, height, unit) {
  const eye = SPOTS.door, c = Math.cos(eye.pitch), s = Math.sin(eye.pitch), up = (b[1] + b[4]) / 2 - EYE, on = eye.z - (b[2] + b[5]) / 2;
  const deep = on * c + up * s;
  return deep > 0.2 ? [width / 2 + unit * ((b[0] + b[3]) / 2 - eye.x) / deep, height / 2 - unit * (up * c - on * s) / deep] : null;
}
// ... and whether that place is far enough inside the window to be pointed at: the picture has a small lamp there.
export function inWindow(at, width, height) { return !!at && at[0] > 16 && at[0] < width - 16 && at[1] < height - 16; }

// The still pictures in which bookcases are seen: where the eye is, the tangent of half the view's height, and which
// part of the picture the one with the full cases covers (from the left, from the top, how wide, how high, of 1).
export const STILLS = {
  "doorway":      { eye: SPOTS.door,    fov: 0.6745, part: [0, 0.21875, 0.630498, 0.78125] },
  "view-shelves": { eye: SPOTS.shelves, fov: 0.6745, part: [0.137891, 0.107678, 0.725, 0.892322], sides: true },
  "view-hatch":   { eye: SPOTS.hatch,   fov: 0.6745, part: [0, 0, 0.903906, 1] },
  "view-darts":   { eye: SPOTS.darts,   fov: 0.235,  part: [0.800391, 0.0730337, 0.199609, 0.926966] },
  "view-desk":    { eye: SPOTS.desk,    fov: 0.6745, part: [0, 0.131086, 0.841016, 0.868914] },
  "view-chair":   { eye: SPOTS.chair,   fov: 0.6745, part: [0.290625, 0.606742, 0.149609, 0.282772] },
};
// Where a point of the room lies in such a picture, from its middle, in halves of its height; null behind you.
export function inStill(view, p) {
  const e = view.eye, sy = Math.sin(e.yaw), cy = Math.cos(e.yaw), sp = Math.sin(e.pitch), cp = Math.cos(e.pitch);
  const x = p[0] - e.x, y = p[1] - EYE, z = p[2] - e.z, on = -x * sy - z * cy, deep = on * cp + y * sp;
  return deep > 0.05 ? [(x * cy - z * sy) / deep / view.fov, (y * cp - on * sp) / deep / view.fov] : null;
}
// Which places in the bookcases have a book (room.body.glsl, bookcase and readingBooks): a list of boards that are not
// bare. face: the opening from the board's left end to its last book; side: that book's cover, from its spine back.
const CASES = [[-0.275, -1.225], [-1.275, -2.225], [0.825, -0.125]], BOARDS = [3, 2, 4, 1, 0];
// (The small bookcase: what you mean to read on the upper board, what you like on the lower; liking none, the first goes on there.)
export function bookPlaces(others, yours, reading, liked = 0) {
  const out = [], x = -2.62;
  [Math.min(120, others), Math.min(120, others - 120), Math.min(120, yours)].forEach((n, c) => BOARDS.forEach((j, row) => {
    const here = Math.min(24, n - 24 * row);
    if (here <= 0) return;
    const from = CASES[c][0], to = from + (CASES[c][1] - from) * here / 24, y = 0.08 + 0.413 * j, up = y + 0.388;
    out.push({ face: [[x, y, from], [x, up, from], [x, up, to], [x, y, to]],
               side: here < 24 ? [[x - 0.012, y, to + 0.003], [x - 0.20, y, to + 0.003], [x - 0.20, y + 0.235, to + 0.003], [x - 0.012, y + 0.235, to + 0.003]] : null });
  }));
  for (let row = 0; row < 2; row++) {
    const here = Math.min(28, row && liked ? liked : reading - 28 * row), y = row ? 0.14 : 0.44, up = row ? 0.42 : 0.692, z = -2.002, to = 0.757 + 0.0314 * here;
    if (here > 0) out.push({ face: [[0.757, y, z], [0.757, up, z], [to, up, z], [to, y, z]], side: null });
  }
  return out;
}

// Where you sit down: where your head is then, where you look, how far your eyes come down, and where you
// stand when you get up again. `listen`: turned to the player on the small table.
export const SEATS = {
  easel: { x: 1.05, z: 1.18, yaw: -1.309, pitch: 0.09, drop: 0.30, up: { x: 0.50, z: 1.18 } },
  chair: { x: 1.479, z: -1.047, yaw: 2.44, pitch: -0.16, drop: 0.36, up: { x: 0.94, z: -0.40 }, listen: { yaw: -2.84, pitch: -0.34 } },
  desk:  { x: -0.52, z: -1.03, yaw: 0, pitch: -0.20, drop: 0.30, up: { x: -0.52, z: -0.42 } },
};
// a walk to a seat, or up from one: quicker than a walk across the room
// Sitting down is three things, in order, as a person does them: you walk to the front of the seat, you
// turn your back to it, and you lower yourself into it, leaning forward a little as you go down.
export function glideToSeat(p, s, now, look) {
  const yaw = look ? look.yaw : s.yaw, pitch = look ? look.pitch : s.pitch;
  let dyaw = yaw - p.yaw; dyaw = Math.atan2(Math.sin(dyaw), Math.cos(dyaw));
  const way = glideWay(p, s.up.x, s.up.z), dist = way.len;
  const walk = Math.max(120, Math.min(1300, dist * 430)), turn = Math.max(0, Math.min(620, Math.abs(dyaw) * 260 - walk * 0.4)), lower = 880;
  return { name: "", t0: now, dur: walk + turn + lower, way: way, walk: walk, turn: turn, lower: lower, sitK: 0, via: { x: s.up.x, z: s.up.z },
           from: { x: p.x, z: p.z, yaw: p.yaw, pitch: p.pitch }, to: { x: s.x, z: s.z, yaw: p.yaw + dyaw, pitch: pitch } };
}
export function glideUp(p, s, now) {
  return { name: "", t0: now, dur: 520, from: { x: p.x, z: p.z, yaw: p.yaw, pitch: p.pitch }, to: { x: s.up.x, z: s.up.z, yaw: p.yaw, pitch: p.pitch } };
}

export function newPlayer() { return { x: 0, y: 0, z: SPOTS.door.z, vx: 0, vz: 0, vy: 0, yaw: 0, pitch: SPOTS.door.pitch }; }

// keep you inside the room and out of the furniture, sliding along whatever you walk into
// Is the floor clear for you, in a straight line? (You are wider than she is.)
// How far you go toward the door (x across it): your boots reach further than you are wide, and the posts of its frame stand
// out into the room. No corner in it, so you slide along and nothing holds you.
export function doorEdge(x) {
  const a = Math.abs(x);
  return a < 0.90 ? 1.85 - 0.07 * smooth01((a - 0.10) / 0.20) : Math.min(ROOM.z1 - RADIUS, 1.78 + (a - 0.90) * 2);
}
function footClear(ax, az, bx, bz, R = RADIUS - 0.01) {
  const n = Math.max(2, Math.ceil(Math.hypot(bx - ax, bz - az) / 0.06));
  for (let i = 0; i <= n; i++) {
    const x = ax + (bx - ax) * i / n, z = az + (bz - az) * i / n;
    if (z > doorEdge(x) + RADIUS - R) return false;
    for (const s of SOLIDS) if (x > s[0] - R && x < s[1] + R && z > s[2] - R && z < s[3] + R) return false;
    for (const t of TURNED) {
      const lx = t.c * (x - t.x) - t.s * (z - t.z), lz = t.s * (x - t.x) + t.c * (z - t.z);
      if (Math.abs(lx) < t.hx + R && lz > t.z0 - R && lz < t.z1 + R) return false;
    }
  }
  return true;
}
// Your way to a spot: straight there, or by one or two corners of the open floor when something stands
// between, the shortest that is clear. null: there is no clear way. (Which corners see each other is worked
// out once: the floor between them does not change.)
const CORNERS = [[-0.2, 0.3], [0, 0.95], [0.7, 0.2], [-1.4, -0.5], [-1.9, 0.8], [0.6, 1.75], [-1.7, 1.6], [0.12, -0.6], [-0.7, 0.0], [-0.9, 0.9], [0.75, -0.35], [0.3, 1.35], [0.45, 0.6], [1.3, 1.72], [1.15, 0.05], [0.63, -1.0], [-2.17, -1.15]];
let cornersSee = null;
export function wayFound(ax, az, bx, bz) { return waySought(ax, az, bx, bz, RADIUS - 0.01) || waySought(ax, az, bx, bz, RADIUS - 0.08); }      // (out of a tight place you squeeze)
function waySought(ax, az, bx, bz, R) {
  if (footClear(ax, az, bx, bz, R)) return [[bx, bz]];
  if (!cornersSee) cornersSee = CORNERS.map((c) => CORNERS.map((d) => c !== d && footClear(c[0], c[1], d[0], d[1])));
  const far = (c, x, z) => Math.hypot(c[0] - x, c[1] - z);
  const out = CORNERS.map((c) => footClear(ax, az, c[0], c[1], R)), into = CORNERS.map((c) => footClear(c[0], c[1], bx, bz));
  let best = null, bestD = 1e9;
  for (let i = 0; i < CORNERS.length; i++) {
    if (!out[i]) continue;
    const di = far(CORNERS[i], ax, az);
    if (into[i] && di + far(CORNERS[i], bx, bz) < bestD) { bestD = di + far(CORNERS[i], bx, bz); best = [CORNERS[i], [bx, bz]]; }
    for (let k = 0; k < CORNERS.length; k++) {
      if (!into[k] || !cornersSee[i][k]) continue;
      const d = di + far(CORNERS[i], CORNERS[k][0], CORNERS[k][1]) + far(CORNERS[k], bx, bz);
      if (d < bestD - 0.05) { bestD = d; best = [CORNERS[i], CORNERS[k], [bx, bz]]; }
    }
  }
  return best;
}
export function wayTo(ax, az, bx, bz) { return wayFound(ax, az, bx, bz) || [[bx, bz]]; }
export function collide(p) {
  if (p.cat && p.cat.y < 0.3 && p.cat.mode !== "rub") {                             // she is as solid as you are: you go round her
    const dx = p.x - p.cat.x, dz = p.z - p.cat.z, d = Math.hypot(dx, dz);
    if (d < 0.38 && d > 1e-4) { p.x = p.cat.x + dx / d * 0.38; p.z = p.cat.z + dz / d * 0.38; }
  }
  p.x = Math.max(ROOM.x0 + RADIUS, Math.min(ROOM.x1 - RADIUS, p.x));
  p.z = Math.max(ROOM.z0 + RADIUS, Math.min(ROOM.z1 - RADIUS, p.z));
  for (const [a, b, c, d] of SOLIDS) {
    const ax = a - RADIUS, bx = b + RADIUS, cz = c - RADIUS, dz = d + RADIUS;
    if (p.x > ax && p.x < bx && p.z > cz && p.z < dz) {
      const out = [[p.x - ax, "x", ax], [bx - p.x, "x", bx], [p.z - cz, "z", cz], [dz - p.z, "z", dz]];
      out.sort((u, v) => u[0] - v[0]);
      p[out[0][1]] = out[0][2];
      if (out[0][1] === "x") p.vx = 0; else p.vz = 0;
    }
  }
  for (const t of TURNED) {                                 // the same, in the thing's own frame
    const dx = p.x - t.x, dz = p.z - t.z;
    let lx = t.c * dx - t.s * dz, lz = t.s * dx + t.c * dz;
    const ax = -t.hx - RADIUS, bx = t.hx + RADIUS, cz = t.z0 - RADIUS, ez = t.z1 + RADIUS;
    if (lx > ax && lx < bx && lz > cz && lz < ez) {
      const out = [[lx - ax, 0, ax], [bx - lx, 0, bx], [lz - cz, 1, cz], [ez - lz, 1, ez]];
      out.sort((u, v) => u[0] - v[0]);
      let vx = t.c * p.vx - t.s * p.vz, vz = t.s * p.vx + t.c * p.vz;
      if (out[0][1] === 0) { lx = out[0][2]; vx = 0; } else { lz = out[0][2]; vz = 0; }
      p.x = t.x + t.c * lx + t.s * lz; p.z = t.z - t.s * lx + t.c * lz;
      p.vx = t.c * vx + t.s * vz; p.vz = -t.s * vx + t.c * vz;
    }
  }
  const edge = doorEdge(p.x);
  if (p.z > edge) { p.z = edge; p.vz = Math.min(0, p.vz); }
}

// one frame of walking. keys: { fwd, back, left, right, turnL, turnR, slow } (true / false)
export function walk(p, keys, dt, turn = 1) {
  const f = (keys.fwd ? 1 : 0) - (keys.back ? 1 : 0), s = (keys.right ? 1 : 0) - (keys.left ? 1 : 0);
  p.yaw += ((keys.turnL ? 1 : 0) - (keys.turnR ? 1 : 0)) * TURN * turn * dt;
  const speed = keys.slow ? SLOW : WALK;
  const fx = -Math.sin(p.yaw), fz = -Math.cos(p.yaw), rx = Math.cos(p.yaw), rz = -Math.sin(p.yaw);
  let tx = fx * f + rx * s, tz = fz * f + rz * s;
  const n = Math.hypot(tx, tz);
  // nobody walks backwards or sideways as fast as forwards
  if (n > 0) { const pace = speed * (f < 0 ? 0.78 : 1) * (f === 0 ? 0.72 : 1); tx = tx / n * pace; tz = tz / n * pace; }
  const k = Math.min(1, dt * (n > 0 ? ACCEL : FRICTION));
  p.vx += (tx - p.vx) * k; p.vz += (tz - p.vz) * k;
  if (n === 0 && Math.abs(p.vx) + Math.abs(p.vz) < 0.03) { p.vx = 0; p.vz = 0; }     // come to rest: a still view is not drawn again
  p.x += p.vx * dt; p.z += p.vz * dt;
  collide(p);
}
// A walk that is not yours to steer (she is showing you round): toward a spot, slowly, easing in to it.
export function stroll(p, tx, tz, dt, speed) {
  const dx = tx - p.x, dz = tz - p.z, d = Math.hypot(dx, dz);
  const want = d > 0.05 ? Math.min(speed, 0.14 + d * 1.7) : 0;
  const k = Math.min(1, dt * (want > 0 ? 3.2 : FRICTION));
  p.vx += ((d > 0 ? dx / d : 0) * want - p.vx) * k; p.vz += ((d > 0 ? dz / d : 0) * want - p.vz) * k;
  if (want === 0 && Math.abs(p.vx) + Math.abs(p.vz) < 0.004) { p.vx = 0; p.vz = 0; }
  p.x += p.vx * dt; p.z += p.vz * dt;
  collide(p);
  return d <= 0.05;
}
export function jump(p) { if (p.y <= 0) p.vy = JUMP; }
export function fall(p, dt) {
  if (p.y > 0 || p.vy > 0) { p.vy -= GRAVITY * dt; p.y = Math.max(0, p.y + p.vy * dt); if (p.y === 0) p.vy = 0; }
}
// Seated, you can turn your head and shoulders, not your chair: as far round as you can look over your
// shoulder in comfort, the last of it slowly, as a neck goes. neck(): how much of a turn that leaves.
export const NECK = 1.22, NECK_EASY = 0.85;
export function neck(p, turn) {
  if ((p.sit || 0) <= 0.15 || p.seatYaw === undefined) return turn;
  let off = p.yaw - p.seatYaw; off = Math.atan2(Math.sin(off), Math.cos(off));
  if (turn * off > 0 && Math.abs(off) > NECK_EASY) turn *= Math.max(0, (NECK - Math.abs(off)) / (NECK - NECK_EASY));
  return Math.max(-NECK, Math.min(NECK, off + turn)) - off;
}
// How far down you can look: on your feet, to the floor before them; seated, to your lap, and the further
// your head is turned the less far, as nobody sees their own hip over their shoulder.
export function lowest(p) {
  if ((p.sit || 0) <= 0.15) return -1.45;
  if (p.seatYaw === undefined) return -1.0;
  let off = p.yaw - p.seatYaw; off = Math.abs(Math.atan2(Math.sin(off), Math.cos(off)));
  const t = Math.max(0, Math.min(1, (off - 0.45) / (NECK - 0.45)));
  return -1.0 + 0.50 * t * t * (3 - 2 * t);
}
// How fast the view turns, for the mouse, two fingers and the arrow keys alike: nine steps, -4 to 4. The middle
// one is the room as it was built; each step is a quarter faster than the one below it (0.41 to 2.44 times).
export const LOOK_STEPS = 4;
export function lookStep(n) { return Math.max(-LOOK_STEPS, Math.min(LOOK_STEPS, Math.round(Number(n) || 0))); }
export function lookPace(n) { return Math.pow(1.25, lookStep(n)); }

export function look(p, dx, dy, sens = 0.0024) {
  p.yaw += neck(p, -dx * sens);
  p.pitch = Math.max(lowest(p), Math.min(1.45, p.pitch - dy * sens));
}

// a menu walk: straight across the room to a spot, turning the short way
// The way a glide takes you: round the furniture, as your own feet would. up: you are in a seat, and get out
// of it first. A place on it, by how much of its length is behind you.
function glideWay(p, x, z, up) {
  const a = up ? [up.x, up.z] : [p.x, p.z], pts = [[p.x, p.z]];
  if (up) pts.push(a);
  for (const c of wayTo(a[0], a[1], x, z)) pts.push(c);
  let len = 0; const at = [0];
  for (let i = 1; i < pts.length; i++) { len += Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]); at.push(len); }
  return { pts, at, len };
}
function onWay(w, k) {
  const d = k * w.len;
  for (let i = 1; i < w.pts.length; i++) if (d <= w.at[i] || i === w.pts.length - 1) {
    const part = w.at[i] - w.at[i - 1], e = part > 1e-6 ? Math.min(1, (d - w.at[i - 1]) / part) : 1;
    return [w.pts[i - 1][0] + (w.pts[i][0] - w.pts[i - 1][0]) * e, w.pts[i - 1][1] + (w.pts[i][1] - w.pts[i - 1][1]) * e];
  }
  return w.pts[w.pts.length - 1];
}
export function glideTo(p, name, now, up) {
  const s = SPOTS[name];
  let dyaw = s.yaw - p.yaw; dyaw = Math.atan2(Math.sin(dyaw), Math.cos(dyaw));
  const way = glideWay(p, s.x, s.z, up), dist = way.len;
  return { name, way, t0: now, dur: Math.max(900, Math.min(2600, 600 + dist * 420)),
           from: { x: p.x, z: p.z, yaw: p.yaw, pitch: p.pitch }, to: { x: s.x, z: s.z, yaw: p.yaw + dyaw, pitch: s.pitch } };
}
const ease = t => t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2;
// moves along the walk; returns true when it has arrived
export function glideStep(p, g, now) {
  if (g.via) {                                                 // sitting down (see glideToSeat)
    const ms = now - g.t0, t = Math.min(1, ms / g.dur);
    const a = ease(Math.min(1, ms / g.walk)), b = ease(Math.min(1, ms / (g.walk + g.turn)));
    const c = ease(Math.max(0, Math.min(1, (ms - g.walk - g.turn) / g.lower)));
    const on = onWay(g.way, a);
    p.x = on[0] + (g.to.x - g.via.x) * c;
    p.z = on[1] + (g.to.z - g.via.z) * c;
    p.yaw = g.from.yaw + (g.to.yaw - g.from.yaw) * b;
    p.pitch = g.from.pitch + (g.to.pitch - g.from.pitch) * b - 0.20 * Math.sin(Math.PI * c);
    g.sitK = c; p.vx = p.vz = 0;
    return t >= 1;
  }
  const t = Math.min(1, (now - g.t0) / g.dur), e = ease(t);
  if (g.way) { const on = onWay(g.way, e); p.x = on[0]; p.z = on[1]; }
  else { p.x = g.from.x + (g.to.x - g.from.x) * e; p.z = g.from.z + (g.to.z - g.from.z) * e; }
  p.yaw = g.from.yaw + (g.to.yaw - g.from.yaw) * e; p.pitch = g.from.pitch + (g.to.pitch - g.from.pitch) * e;
  p.vx = p.vz = 0;
  if (p.cat && p.cat.y < 0.3 && t < 0.96) { const dx = p.x - p.cat.x, dz = p.z - p.cat.z, d = Math.hypot(dx, dz); if (d < 0.34 && d > 1e-4) { p.x = p.cat.x + dx / d * 0.34; p.z = p.cat.z + dz / d * 0.34; } }      // (round her, too)
  return t >= 1;
}

// what the pointer is on: [name, id] or null. nx, ny: the pointer across the view, -1..1, up positive
// (0, 0 is the middle). Of the things the ray passes through, the smallest wins, so the ledger on
// the desk can be picked apart from the desk.
// Whether any of a box can be in the view (the eye, the way it looks, the view's width as the shader has it). It says no
// only when the whole box lies beyond one edge of the view or behind the eye, so it errs on the side of seeing: it is
// for what need not be drawn again while nobody can see it.
export function inView(ex, ey, ez, yaw, pitch, tanFov, aspect, x0, y0, z0, x1, y1, z1, pad = 0.05) {
  const cp = Math.cos(pitch), sp = Math.sin(pitch), cy = Math.cos(yaw), sy = Math.sin(yaw);
  const fx = -sy * cp, fy = sp, fz = -cy * cp, rx = cy, rz = -sy;
  const ux = -rz * fy, uy = rz * fx - rx * fz, uz = rx * fy;
  const kx = aspect * tanFov * 1.1, ky = tanFov * 1.1;
  let behind = 0, left = 0, right = 0, below = 0, above = 0;
  for (let i = 0; i < 8; i++) {
    const dx = (i & 1 ? x1 + pad : x0 - pad) - ex, dy = (i & 2 ? y1 + pad : y0 - pad) - ey, dz = (i & 4 ? z1 + pad : z0 - pad) - ez;
    const z = dx * fx + dy * fy + dz * fz, x = dx * rx + dz * rz, y = dx * ux + dy * uy + dz * uz;
    if (z < 0.02) behind++;
    if (x > z * kx) right++; else if (x < -z * kx) left++;
    if (y > z * ky) above++; else if (y < -z * ky) below++;
  }
  return behind < 8 && left < 8 && right < 8 && above < 8 && below < 8;
}
// What moves by the clock alone, all on the desk's wall: the city in the window, the three screens, the lamp of the hatch.
export const LIVE_WALL = [-1.95, 0, ROOM.z0, 0.60, 2.85, -0.9];

export function pick(p, nx, ny, aspect, tanFov, reach = 7) {
  const cp = Math.cos(p.pitch), sp = Math.sin(p.pitch), cy = Math.cos(p.yaw), sy = Math.sin(p.yaw);
  const f = [-sy * cp, sp, -cy * cp], r = [cy, 0, -sy];
  const u = [r[1] * f[2] - r[2] * f[1], r[2] * f[0] - r[0] * f[2], r[0] * f[1] - r[1] * f[0]];
  const ax = nx * aspect * tanFov, ay = ny * tanFov;
  let dx = f[0] + ax * r[0] + ay * u[0], dy = f[1] + ax * r[1] + ay * u[1], dz = f[2] + ax * r[2] + ay * u[2];
  const len = Math.hypot(dx, dy, dz); dx /= len; dy /= len; dz /= len;
  const ox = p.x, oy = p.y + EYE - (p.sit || 0) - (p.low || 0), oz = p.z;      // (low: down on your heels)
  let best = null, bestSize = Infinity;
  for (const [name, id, b, far, wide] of TARGETS) {          // far: a thing read from a distance can be used from further off. wide: a place round a thing, last in line
    // (the three ways through the box written out: this runs for every picture, and makes nothing to throw away)
    let tn = -Infinity, tf = Infinity;
    if (Math.abs(dx) < 1e-9) { if (ox < b[0] || ox > b[3]) continue; }
    else { const p = (b[0] - ox) / dx, q = (b[3] - ox) / dx; tn = Math.max(tn, Math.min(p, q)); tf = Math.min(tf, Math.max(p, q)); }
    if (Math.abs(dy) < 1e-9) { if (oy < b[1] || oy > b[4]) continue; }
    else { const p = (b[1] - oy) / dy, q = (b[4] - oy) / dy; tn = Math.max(tn, Math.min(p, q)); tf = Math.min(tf, Math.max(p, q)); }
    if (Math.abs(dz) < 1e-9) { if (oz < b[2] || oz > b[5]) continue; }
    else { const p = (b[2] - oz) / dz, q = (b[5] - oz) / dz; tn = Math.max(tn, Math.min(p, q)); tf = Math.min(tf, Math.max(p, q)); }
    const size = (b[3] - b[0]) * (b[4] - b[1]) * (b[5] - b[2]) * (wide ? 1e3 : 1);
    if (tn <= tf && tf > 0 && tn < Math.max(reach, far || 0) && size < bestSize) { bestSize = size; best = [name, id]; }
  }
  return best && best[0] ? best : null;
}
// --- the cat ------------------------------------------------------------------------------------------
// She has places she likes (on the floor, and up on things) and ways between them: a walk across the
// floor or along the top of the bookcases, a jump up or down. She picks a place, goes there, settles, and
// after a while picks another. All of it is worked out here; the shader only draws her as she is told.
// A place: where (x, height, z); which way she settles (the angle of her nose in x, z), how (sit, lie);
// where she looks when nobody is near; whether her tail has to hang; a seat of yours it shares.
const HALF = Math.PI / 2;
export const LAP_TOP = 0.585;                 // the top of your thighs when you sit at the desk: the chair's seat, and you on it
export const CAT_PLACES = {
  mid:   { at: [-0.20, 0, 0.30], rest: ["sit", "lie"] },
  desk0: { at: [-1.45, 0, -1.00] },                                       // on the floor in front of the desk: where she jumps up from
  cases: { at: [-2.20, 0, -0.40], rest: ["sit", "lie"] },                  // in front of the bookcases
  nook:  { at: [-2.20, 0, 1.68], rest: ["sit", "lie"], face: 0.35 },       // on the floor in her corner, by her bowls
  door:  { at: [0.00, 0, 1.85], rest: ["sit"], face: -HALF },              // by the door, looking into the room
  easel0: { at: [0.56, 0, 1.18], rest: ["sit"], face: 0 },                 // beside the painter's chair
  stoolA: { at: [0.86, 0, 0.72] },                                        // at the open side of the painter's chair: where she jumps up onto it (not through its back)
  // Places of her tour only (she does not wander to them): under the privacy switch; a step inside the
  // door; and the party switch, which she jumps at: off the painter's chair (or, when you are in it, from a
  // run-up on the floor), the top of the jump with a paw on the switch, and where she comes down under it.
  // (last: a place she takes only when there is no better way; how many seconds it counts for)
  switch0: { at: [-0.80, 0, 1.95], rest: ["sit"], face: -1.03, tour: true },
  tour0: { at: [0.00, 0, 0.75], rest: ["sit"], face: HALF, tour: true },
  partyA: { at: [0.74, 0, 1.52], last: 9 },
  swat: { at: [0.80, 0.98, 2.04], high: true },
  party0: { at: [0.80, 0, 2.00], rest: ["sit"], face: -2.40, tour: true },
  // ... and of the dunk that opens a game at the hoop: where she waits for the ball, where she leaps from, and the top of it, her mouth over the ring
  dunk0: { at: [0.55, 0, 0.10], rest: ["sit"], face: 2.73, tour: true },
  dunkA: { at: [0, 0, 1.10], last: 9 },
  dunkR: { at: [0.68, 0, -0.80], rest: ["sit"], face: 3.00, tour: true },      // (where her run-up to the painter's chair begins)
  dunkB: { at: [-0.52, 0, 1.86], last: 9 },                                    // (and where she runs out to, when she has come down through the ring)
  dunk:  { at: [0, 1.54, 1.90], high: true, top: true },
  dunkC: { at: [0.137, 1.54, 1.963], high: true, top: true, last: 99 },   // (the same, come at from the painter's chair: through it ...)
  dunkS: { at: [-0.165, 1.54, 2.00], high: true, top: true, last: 99 },   // (... and from the top of the bookcases. last: no way of her own goes over either)
  you:   { at: [0, 0, 0.9], rest: ["sit"], visit: true },                  // at your feet, wherever you are standing (see catVisit)
  here:  { at: [0, 0, 0], rest: ["sit"], visit: true },                    // wherever she is on the floor, when she is turned round in the middle of a walk (see catRedirect)
  beside:  { at: [0, 0, 0], rest: ["sit"], visit: true }, beside2: { at: [0, 0, 0], rest: ["sit"], visit: true },      // on her way round you (see catBeside)
  chair0: { at: [0.92, 0, -0.52], rest: ["sit"], face: -0.75, tour: true },    // in front of the armchair (she sits here, looking up at you, when you are in it)
  bowls0: { at: [-2.16, 0, 0.95] },                                       // a step back from her water: her way out to the bookcases
  bowl:  { at: [-2.555, 0, 1.495], rest: ["stand"], face: Math.PI, dish: "food" },      // at her bowls, her head over the food,
  water: { at: [-2.555, 0, 1.285], rest: ["stand"], face: Math.PI, dish: "water" },     // and over the water
  rug:   { at: [0.60, 0, 0.22], rest: ["lie", "sit"] },
  desk:  { at: [-1.50, 0.80, -1.56], rest: ["sit", "lie"], face: HALF, high: true },                 // on the desk, at its left end, beside the first keyboard
  sill:  { at: [-1.65, 1.32, -2.315], rest: ["sit"], face: 0, look: -1.15, high: true },             // on the window sill, watching the city
  top1:  { at: [-2.80, 2.15, -1.85], rest: ["lie", "sit"], face: HALF, look: -0.9, high: true },      // on top of the bookcases
  top2:  { at: [-2.80, 2.15, -0.55], rest: ["lie"], face: HALF, look: -0.9, high: true },
  top3:  { at: [-2.80, 2.15, 0.52], rest: ["lie", "sit"], face: -HALF, look: 0.9, high: true },
  seat:  { at: [1.511, 0.485, -1.084], rest: ["lie", "sit"], face: 2.270, seat: "chair", high: true },   // in the armchair
  back:  { at: [1.743, 1.035, -1.359], rest: ["lie"], face: 0.700, look: 0.6, hang: true, high: true },  // along the top of its back
  stool: { at: [1.05, 0.468, 1.18], rest: ["sit", "lie"], face: 0, seat: "easel", high: true },  // on the painter's chair
  office0: { at: [-1.14, 0, -1.16] },                                     // beside the desk's chair: she jumps up over the arm rest (over: so much higher)
  office: { at: [-0.52, 0.462, -1.21], rest: ["sit", "lie"], face: -1.05, claws: HALF, over: 0.12, seat: "desk", high: true },    // on the desk's chair. First of all she scratches the leather of its back (claws: where that is)
  // In your lap, while you sit at the desk's computers: across your thighs, between you and the desk. It is there
  // only for as long as you sit (lapOpen in catStep); she comes of her own accord, and when you get up she is left
  // on the chair's seat, which is where your lap was. (over: she comes in over the arm rest, or down off the desk.)
  lap: { at: [-0.52, LAP_TOP, -1.19], rest: ["sit", "lie"], face: 0, over: 0.14, lap: true, high: true },
};
// ways: a walk (both ways), a jump (both ways), a drop (one way: down), a fall (one way: straight down from
// where she hangs, with no squaring up and no gathering first). A fourth entry of 1 makes any way one way.
const CAT_WAYS = [
  ["mid", "desk0", "walk"], ["mid", "cases", "walk"], ["mid", "nook", "walk"], ["mid", "door", "walk"], ["mid", "easel0", "walk"],
  ["mid", "chair0", "walk"], ["mid", "rug", "walk"], ["cases", "desk0", "walk"], ["cases", "nook", "walk"], ["nook", "door", "walk"], ["nook", "bowl", "walk"], ["cases", "bowl", "walk"], ["nook", "water", "walk"], ["bowls0", "water", "walk"], ["bowls0", "bowl", "walk"], ["bowls0", "cases", "walk"],
  ["door", "easel0", "walk"], ["rug", "chair0", "walk"],
  ["desk0", "office0", "walk"], ["mid", "office0", "walk"], ["office0", "office", "jump"],
  ["office0", "lap", "jump"], ["desk", "lap", "jump"],                    // into your lap: over the arm rest, or down off the desk
  ["desk0", "desk", "jump"], ["desk", "sill", "jump"], ["sill", "top1", "jump"], ["top1", "top2", "walk"], ["top2", "top3", "walk"],
  ["top3", "cases", "drop"], ["chair0", "seat", "jump"], ["seat", "back", "jump"], ["stoolA", "stool", "jump"],
  ["chair0", "back", "jump"],
  ["switch0", "tour0", "walk"], ["switch0", "nook", "walk"], ["switch0", "door", "walk"], ["switch0", "cases", "walk"],
  ["tour0", "partyA", "walk"], ["mid", "partyA", "walk"], ["door", "partyA", "walk"],
  ["stool", "swat", "jump", 1], ["partyA", "swat", "jump", 1], ["swat", "party0", "fall"], ["party0", "switch0", "walk", 1],      // (so the only way to stand under the party switch is to jump at it)
  ["dunkR", "chair0", "walk"], ["dunkR", "rug", "walk"], ["dunkR", "mid", "walk"],
  ["dunkA", "dunk", "jump", 1], ["dunk", "door", "fall"],
  ["stool", "dunkC", "jump", 1], ["dunkC", "door", "fall"], ["top3", "dunkS", "jump", 1], ["dunkS", "door", "fall"],      // (her other two dunks: off the painter's chair, and from the top of the bookcases)
  ["desk0", "chair0", "walk"], ["chair0", "easel0", "walk"],              // round the room without going back through the middle
  ["tour0", "mid", "walk"], ["tour0", "door", "walk"], ["tour0", "nook", "walk"], ["tour0", "easel0", "walk"],
  ["you", "mid", "walk"],                                                  // (the last one: rewritten each time she comes to you)
];
// Is the floor clear in a straight line between two points? (her walks must not cross furniture)
export function catClear(ax, az, bx, bz, less = 0) {              // less: how much nearer to things than usual she may come
  const n = Math.max(2, Math.ceil(Math.hypot(bx - ax, bz - az) / 0.05));
  for (let i = 0; i <= n; i++) {
    const x = ax + (bx - ax) * i / n, z = az + (bz - az) * i / n;
    if (x < ROOM.x0 + 0.15 - less || x > ROOM.x1 - 0.15 + less || z < ROOM.z0 + 0.15 - less || z > ROOM.z1 - 0.15 + less) return false;
    for (const s of SOLIDS) if (x > s[0] - 0.10 + less && x < s[1] + 0.10 - less && z > s[2] - 0.10 + less && z < s[3] + 0.10 - less) return false;
    if (z > DOORWAY[0][2] - 0.10 + less) for (let k = 0; k < 2; k++) if (x > DOORWAY[k][0] - 0.10 + less && x < DOORWAY[k][3] + 0.10 - less) return false;
    for (const t of TURNED) if (Math.hypot(x - t.x, z - t.z) < 0.66 - less) return false;
  }
  return true;
}
// She comes to you: a spot on the floor half a metre in front of where you stand (or to one side, if
// furniture is in the way), and the walk to it from the nearest of her places. False if there is no way.
export function catVisit(cat, you) {
  for (const turn of [0, 0.7, -0.7, 1.4, -1.4]) {
    const a = you.yaw + turn, x = you.x - Math.sin(a) * 0.55, z = you.z - Math.cos(a) * 0.55;
    if (!catClear(x, z, x, z)) continue;
    let best = null, bestD = 1e9;
    for (const n of Object.keys(CAT_PLACES)) {
      const p = CAT_PLACES[n];
      if (p.visit || p.tour || p.at[1] !== 0) continue;
      const d = Math.hypot(p.at[0] - x, p.at[2] - z);
      if (d < bestD && catClear(p.at[0], p.at[2], x, z)) { best = n; bestD = d; }
    }
    if (!best) continue;
    CAT_PLACES.you.at = [x, 0, z];
    CAT_WAYS[CAT_WAYS.length - 1] = ["you", best, "walk"];
    return true;
  }
  return false;
}
// The open floor. Wherever nothing stands in a straight line between two of her places on the floor she
// can walk it, so her way across the room is the short one and not a round of her usual corners. (Not to
// the spot under the party switch: the only way to stand there is to jump at it. Away from it, yes.)
// Worked out once for each of her places and kept (the desk's chair moves when you sit down: then again).
// Only the places that move themselves, you and where she turned, are looked at anew, and only when they
// are the end of the way that is wanted: a look along the floor is the dear part of finding a way.
const waysKnown = new Map();
let waysKnownFor = null;
function catFixed(from) {                                 // the ways out of a place that stay as they are
  const chair = SOLIDS[DESK_CHAIR][3];
  if (chair !== waysKnownFor) { waysKnown.clear(); waysKnownFor = chair; }
  let out = waysKnown.get(from);
  if (out) return out;
  out = []; const has = {};
  for (const [a, b, how, oneWay] of CAT_WAYS) {
    if (CAT_PLACES[a].visit || CAT_PLACES[b].visit) continue;
    if (a === from) { out.push([b, how === "drop" ? "jump" : how]); has[b] = 1; }
    else if (b === from && how !== "drop" && how !== "fall" && !oneWay) { out.push([a, how]); has[a] = 1; }
  }
  const p = CAT_PLACES[from];
  if (p.at[1] === 0) for (const n in CAT_PLACES) {
    const q = CAT_PLACES[n];
    if (n !== from && !has[n] && !q.visit && q.at[1] === 0 && n !== "party0" && catClear(p.at[0], p.at[2], q.at[0], q.at[2])) out.push([n, "walk"]);
  }
  waysKnown.set(from, out);
  return out;
}
export function catWays(from, to) {
  const p = CAT_PLACES[from], out = p.visit ? [] : catFixed(from).slice();
  const moving = (n) => { const q = CAT_PLACES[n]; return n !== from && q.at[1] === 0 && p.at[1] === 0 && n !== "party0" && catClear(p.at[0], p.at[2], q.at[0], q.at[2]); };
  if (p.visit) { for (const n in CAT_PLACES) if ((!CAT_PLACES[n].visit || n === to) && moving(n)) out.push([n, "walk"]); }
  else if (to !== undefined && CAT_PLACES[to].visit) { if (moving(to)) out.push([to, "walk"]); }
  for (const [a, b, how] of CAT_WAYS) {                   // (the way that was found for her to you, or to her ball)
    const n = a === from ? b : b === from ? a : "";
    if (n && (p.visit || (CAT_PLACES[n].visit && n === to)) && !out.some((w) => w[0] === n)) out.push([n, how]);
  }
  return out;
}
// Would this way take her through you? (Not along the top of the bookcases: you are not up there. And
// coming to sit down beside you, or setting off from beside you, is not going through you.)
function catThrough(p, q, you, near = 0.42) {                    // near: how far from your middle she keeps
  if (!you || (p[1] > 1.6 && q[1] > 1.6)) return false;
  const dx = q[0] - p[0], dz = q[2] - p[2], l = dx * dx + dz * dz;
  const t = l > 0 ? Math.max(0, Math.min(1, ((you.x - p[0]) * dx + (you.z - p[2]) * dz) / l)) : 0;
  return t >= 0.001 && Math.hypot(you.x - p[0] - dx * t, you.z - p[2] - dz * t) < (t > 0.999 ? Math.min(0.28, near) : near);
}
// how long a way takes her, roughly, in seconds: what "shortest" is measured in
function catTakes(p, q, how) {
  const far = Math.hypot(q[0] - p[0], q[2] - p[2]);
  return how === "walk" ? 0.06 + far / (p[1] > 1 ? 0.8 : 1.2) : how === "fall" ? 0.5 : 1.0 + 0.13 * Math.abs(q[1] - p[1]) + 0.16 * far;
}
// The quickest way from one place to another: a list of [place, how]. With `you` given it is the quickest
// that does not go through you; if every way does, the list comes back marked `through` and she waits.
export function catPath(from, to, you) {
  if (from === to) return [];
  const cost = { [from]: 0 }, back = {}, done = {};
  for (;;) {
    let at = null;
    for (const n in cost) if (!done[n] && (at === null || cost[n] < cost[at])) at = n;
    if (at === null || at === to) break;
    done[at] = true;
    const p = CAT_PLACES[at].at;
    for (const [next, how] of catWays(at, to)) {
      if (done[next] || ((CAT_PLACES[next].visit || CAT_PLACES[next].lap) && next !== to)) continue;       // (your feet, your lap, and where she turned, are ends of a way, never a corner of one)
      const q = CAT_PLACES[next].at;
      const c = cost[at] + catTakes(p, q, how) + (CAT_PLACES[next].last || 0) + (!CAT_PLACES[at].lap && !CAT_PLACES[next].lap && catThrough(p, q, you) ? 1000 : 0);      // (into your lap and out of it is no way through you)
      if (!(next in cost) || c < cost[next]) { cost[next] = c; back[next] = [at, how]; }
    }
  }
  if (!(to in cost)) return [];
  const path = [];
  for (let at = to; back[at]; at = back[at][0]) path.unshift([at, back[at][1]]);
  if (cost[to] >= 1000) path.through = true;
  return path;
}
// Her places are few, and the floor is wider than the ways between them. Where you stand in a walk of hers she goes round
// you: by a spot beside you, or by two. Closer than she would pass by choice, but not over your feet.
const BESIDE = 0.31, catNear = (from, to) => /^beside/.test(from) || /^beside/.test(to) ? BESIDE - 0.02 : 0.42;
function catBeside(a, b, you) {                                    // from a to b (x, z): the spots to go by, or null
  for (const less of [0, 0.05]) {
    const ok = (p, q) => !catThrough([p[0], 0, p[1]], [q[0], 0, q[1]], you, BESIDE) && catClear(p[0], p[1], q[0], q[1], less), long = (p, q) => Math.hypot(q[0] - p[0], q[1] - p[1]);
    const out = [], home = [];
    let best = null, least = 1e9;
    for (const r of [0.46, 0.58]) for (let k = 0; k < 24; k++) {
      const p = [you.x + r * Math.cos(k * Math.PI / 12), you.z + r * Math.sin(k * Math.PI / 12)], from = ok(a, p), on = ok(p, b);
      if (from) out.push(p);
      if (on) home.push(p);
      if (from && on && long(a, p) + long(p, b) < least) { least = long(a, p) + long(p, b); best = [p]; }
    }
    if (!best) for (const p of out) for (const q of home) {
      const l = long(a, p) + long(p, q) + long(q, b);
      if (l < least && ok(p, q)) { least = l; best = [p, q]; }
    }
    if (best) return best;
  }
  return null;
}
// The rest of a way (`path`, from `at` on), with the spots beside you in it; null where you leave her no room.
function catPast(at, path, you) {
  for (let i = 0; i < path.length && i < 4 && path[i][1] === "walk"; i++) {
    const p = CAT_PLACES[path[i][0]];
    if (p.visit && path[i][0] !== "here" && i === path.length - 1 || p.lap) return null;
    const by = catBeside([at[0], at[2]], [p.at[0], p.at[2]], you);       // (you may be standing on this corner of her way: then on to the next)
    if (!by) continue;
    return by.map((q, k) => { const n = k ? "beside2" : "beside"; CAT_PLACES[n].at = [q[0], 0, q[1]]; return [n, "walk"]; }).concat(path.slice(i));
  }
  return null;
}
function catLasts(at, path) { let t = 0; for (const [n, how] of path) { t += catTakes(at, CAT_PLACES[n].at, how); at = CAT_PLACES[n].at; } return t; }
// You have come to stand in her way: round you, or by another way if that is quicker; null: there is none.
function catRounds(cat, from, path, you) {
  const at = [cat.x, cat.y, cat.z], other = catPath(from, path[path.length - 1][0], you), past = cat.y < 0.02 ? catPast(at, path, you) : null, free = other.length > 0 && !other.through;
  return past && free ? (catLasts(at, past) <= catLasts(at, other) ? past : other) : past || (free ? other : null);
}
// She speaks of it once, and to somebody who stands there: not to one who is walking past, and not again for a minute.
const WAY_REST = 60, ROUNDS = 2;
function catSays(cat, how) { if (cat.heeds || cat.dunks || cat.wayRest > 0 || cat.still < 0.2) return; cat.wayRest = WAY_REST; cat.inWay = how; }
// You keep coming in her way: after ROUNDS times round you she leaves it at that. For a while she does not come to you then, and goes
// where you are not: a place of hers that is not near you, by a way that is not either. [] where there is none: she stays where she is.
function catGivesUp(cat) { cat.leg = null; cat.path = []; cat.leaves = true; cat.shy = 25; }
function catAway(cat, taken, you, random) {
  const far = (p, q) => Math.hypot(p[0] - q.x, p[2] - q.z), ways = [];
  for (const n of Object.keys(CAT_PLACES)) {
    const p = CAT_PLACES[n];
    if (!p.rest || p.visit || p.lap || p.tour || n === cat.place || taken && p.seat === taken || far(p.at, you) < 1.3) continue;
    const way = catPath(cat.place, n, you);
    if (!way.length || way.through) continue;
    let at = [cat.x, cat.y, cat.z], ok = true;
    for (const [to] of way) { const b = CAT_PLACES[to].at; if (far(b, you) < Math.min(0.75, far(at, you))) ok = false; at = b; }
    if (ok) ways.push(way);
  }
  return ways.length ? ways[Math.floor(random() * ways.length)] : [];
}
// The way she sets out on. One that goes through you is only taken where she can go round you.
function catFinds(cat, to, you) {
  const way = catPath(cat.place, to, you);
  if (!way.through || to === "you" || to === "lap" || CAT_PLACES[cat.place].lap) return way;
  const plain = catPath(cat.place, to);
  let at = [cat.x, cat.y, cat.z];
  for (let i = 0; i < plain.length; i++) {
    const next = CAT_PLACES[plain[i][0]].at;
    if (catThrough(at, next, you)) { const past = at[1] < 0.02 ? catPast(at, plain.slice(i), you) : null; return past ? plain.slice(0, i).concat(past) : way; }
    at = next;
  }
  return way;
}
// Gaps too tight for a hand: along the floor the wool and a treat do not get in, or nobody could ever get them back. They
// stop there and do not bounce, for there is nothing to bounce off. What falls in from above rolls out again (ballStepOne).
export const GAPS = [[1.54, 2.3, 0.28, 0.50], [0.56, 0.72, -2.3, -1.98]];                                                                   // between the small table and the easel; between the desk and the reading bookcase
export const GAPS_TURNED = [{ x: 1.55, z: -1.13, hx: 0.86, z0: -1.60, z1: -0.20, c: 0.764842, s: -0.644218 }];     // behind the armchair, to the corner
// For what is thrown the furniture has a height too, or the wool would turn back in mid-air over a chair's seat
// on its way to the computer. Each row of SOLIDS stands from the floor (or from `from`) up to `top`, in the
// measures the shader draws; what comes down on it bounces, and then rolls off along `off`, toward open floor:
// nothing thrown stays where the cat and you cannot get at it.
export const TOPS = [
  { top: 2.15, off: [1, 0] },                 // the bookcases
  { top: 0.74, off: [0, 1] },                 // the hatch, under the desk
  { top: 0.10, off: [1, 0] },                 // her bowls and her tray
  { top: 0.80, off: [0, 1] },                 // the desk
  { top: 0.72, off: [0, 1] },                 // the reading bookcase
  { top: 0.72, off: [-1, 0] },                // the small table
  { top: 1.67, off: [-0.6, 0.8] },            // the reading lamp, to the top of its shade
  { top: 0.92, off: [-1, 0] },                // the easel, to the ledge the canvas stands on
  { top: 0.462, off: [0, 1] },                // the painter's chair: its seat
  { top: 0.46, off: [-1, 0] },                // the desk's chair: its seat
  { top: 0.55, off: [-1, 0] },                // the stool
  { top: 0.76, off: [-1, 0] },                // the canvases against the wall
];
export const TURNED_TOPS = [{ top: 0.46, off: [-0.644218, 0.764842] }];      // the armchair's seat: off it to the front
// And what stands on them or rises from them: [x0, y0, z0, x1, y1, z1], and the way off its top.
export const ABOVE = [
  [-1.40, 0.80, -2.29, -0.96, 1.205, -1.74, 0, 1],           // the three computers on the desk,
  [-0.74, 0.80, -2.29, -0.30, 1.205, -1.74, 0, 1],
  [-0.08, 0.80, -2.29, 0.36, 1.205, -1.74, 0, 1],
  [-1.775, 0.80, -1.915, -1.709, 0.905, -1.855, 0, 1],       // and the lambda
  [1.73, 0.72, 0.135, 1.82, 1.02, 0.225, -1, 0],             // on the small table: the bottle,
  [1.955, 0.72, 0.04, 2.075, 1.05, 0.16, -1, 0],             // the vase and its flowers
  [1.295, 0.55, 0.605, 1.375, 0.66, 0.685, -1, 0],           // the jar of brushes on the stool
];
// The door's frame, which stands out into the room, and the plate of the hoop on the door (hoop.mjs has the same for its own ball).
const DESK_CHAIR_BACK = [0, 0.46, 0, 0, 0.89, 0, -1, 0];     // the back of the desk's chair: it goes where the chair goes (see ballStep)
// the same for what stands at an angle: where, cos and sin of its turn, the box in its own frame, the way off (in the room)
export const ABOVE_TURNED = [
  { x: 1.7421, z: -0.12, c: -0.628174, s: -0.778073, box: [-0.20, 0.72, -0.05, 0.20, 0.945, 0.05], off: [-1, 0] },        // the cassette player
  { x: 2.0868, z: -0.1705, c: -0.830054, s: -0.557684, box: [-0.10, 0.72, -0.045, 0.10, 0.974, 0.035], off: [-1, 0] },    // the small frame
  { x: 1.68, z: 0.92, c: 0.258819, s: -0.965926, box: [-0.70, 0.92, -0.80, 0.70, 1.53, 0.02], within: 7, off: [-0.965926, 0.258819] },   // the canvas on the easel, and all that is behind it (as far as the easel's own outline goes)
  { x: 1.05, z: 1.18, c: -0.258819, s: 0.965926, box: [-0.19, 0.462, -0.27, 0.19, 0.88, -0.19], off: [0, 1] },            // the back of the painter's chair
  { x: 1.55, z: -1.13, c: 0.764842, s: -0.644218, box: [-0.52, 0.46, -0.44, -0.31, 0.655, 0.40], off: [-0.644218, 0.764842] },   // the armchair: its two arms
  { x: 1.55, z: -1.13, c: 0.764842, s: -0.644218, box: [0.31, 0.46, -0.44, 0.52, 0.655, 0.40], off: [-0.644218, 0.764842] },
  { x: 1.55, z: -1.13, c: 0.764842, s: -0.644218, box: [-0.52, 0.46, -0.44, 0.52, 1.03, -0.19], off: [-0.644218, 0.764842] },    // and its back
];
const SLOT = 0.18;                            // between a piece of furniture and the wall, anything narrower than this is closed from above: what fell in there would be gone
const STEP_MOST = 1 / 100;                    // a step no longer than this, or a quick thing would be through a chair's back between two of them
// One box against the ball, in the box's own frame (p: the ball's place there, v: its speed; both are changed).
// Says what it met: 0 nothing, 1 a side, 2 its top. `back`: how much of its speed a side gives back.
function ballBox(b, p, v, x0, y0, z0, x1, y1, z1, R, back, hit) {
  const a = p[0] - (x0 - R), c = (x1 + R) - p[0], d = p[2] - (z0 - R), e = (z1 + R) - p[2], up = (y1 + R) - p[1], dn = y0 > 0 ? p[1] - (y0 - R) : Infinity;
  if (a <= 0 || c <= 0 || d <= 0 || e <= 0 || up <= 0 || dn <= 0) return 0;
  const least = Math.min(a, c, d, e, up, dn);
  if (least === up) { p[1] = y1 + R; if (v[1] < 0) v[1] = v[1] < -0.7 ? -v[1] * (b.bounce || 0.42) : 0; return 2; }
  if (least === dn) { p[1] = y0 - R; v[1] = -Math.abs(v[1]) * back; return 1; }
  if (least === a) { p[0] = x0 - R; v[0] = -Math.abs(v[0]) * back; hit[0] = -1; hit[1] = 0; }
  else if (least === c) { p[0] = x1 + R; v[0] = Math.abs(v[0]) * back; hit[0] = 1; hit[1] = 0; }
  else if (least === d) { p[2] = z0 - R; v[2] = -Math.abs(v[2]) * back; hit[0] = 0; hit[1] = -1; }
  else { p[2] = z1 + R; v[2] = Math.abs(v[2]) * back; hit[0] = 0; hit[1] = 1; }
  return 1;
}
// Her ball of wool. Thrown, it flies, bounces, rolls and comes to rest; it comes to rest on the floor you can
// walk on, turning back from the walls and from the furniture as that stands: off the glass of a computer, down
// onto the desk and off its edge.
// (q: how it has turned, as a quaternion x y z w: it rolls the way it goes)
export function newBall() { return { x: -1.70, y: 0.05, z: 1.36, vx: 0, vy: 0, vz: 0, q: [0.23, -0.35, 0.12, 0.90], still: true, grip: 2.4, bounce: 0.14, wall: 0.24 }; }
// Its loose end, a hand's breadth of it: a chain of places, each no farther from the one before than THREAD_STEP. What pulls at one end draws the rest along behind it; what nothing holds up falls to the floor and lies there.
const THREAD = 4, THREAD_STEP = 0.028, THREAD_ROOT = 0.062, THREAD_Y = 0.0022;
function threadLaid(b) {                                     // before anybody has touched it: in a loose curl beside the wool
  return Array.from({ length: THREAD }, (_, i) => { const a = -1.2 + i * 0.42; return [b.x + 0.058 * Math.cos(-0.35) + 0.052 * (Math.cos(a) - Math.cos(-1.2)), THREAD_Y, b.z - 0.020 + 0.052 * (Math.sin(a) - Math.sin(-1.2)), 0]; });
}
export function threadStep(b, dt) {                          // true while it moves. b.pull: where a paw has hold of its end
  const T = b.thread || (b.thread = threadLaid(b)), from = [b.x, Math.max(THREAD_Y, b.y - 0.030), b.z];
  let moved = !b.threadAt; b.threadAt = 1;
  const draw = (p, to, most) => { const x = p[0] - to[0], y = p[1] - to[1], z = p[2] - to[2], d = Math.hypot(x, y, z); if (d <= most + 1e-6) return; const k = most / d; p[0] = to[0] + x * k; p[1] = Math.max(THREAD_Y, to[1] + y * k); p[2] = to[2] + z * k; moved = true; };
  for (const p of T) if (p[1] > THREAD_Y) { p[3] += 9.8 * dt; p[1] = Math.max(THREAD_Y, p[1] - p[3] * dt); moved = true; } else p[3] = 0;
  if (b.pull) {
    const p = T[3]; p[0] = b.pull[0]; p[1] = b.pull[1]; p[2] = b.pull[2]; draw(p, from, THREAD_ROOT + 3 * THREAD_STEP);
    for (let i = 0; i < 3; i++) for (let k = 0; k < 3; k++) T[i][k] = from[k] + (p[k] - from[k]) * (i + 1) / 4;
    for (const p of T) p[3] = Math.min(p[3], 0.4);
    moved = true;
  }
  for (let i = b.pull ? THREAD : 0; i < THREAD; i++) { const was = T[i][1]; draw(T[i], i ? T[i - 1] : from, i ? THREAD_STEP : THREAD_ROOT); if (T[i][1] > was) T[i][3] = 0; }
  return moved;
}
// As the shader takes it: eight places along it, rounded; twice four, and in the fourth numbers of each four the ball that
// holds them and the next one (its middle and how far it reaches).
export function threadDrawn(b) {
  const T = b.thread || (b.thread = threadLaid(b)), P = [[b.x, Math.max(THREAD_Y, b.y - 0.030), b.z]].concat(T), at = [], n = P.length - 1;
  for (let i = 0; i < 8; i++) {
    const u = i / 7 * n, k = Math.min(n - 1, Math.floor(u)), f = u - k, a = P[Math.max(0, k - 1)], p = P[k], q = P[k + 1], e = P[Math.min(n, k + 2)];
    const r = [0, 1, 2].map((j) => 0.5 * (2 * p[j] + (q[j] - a[j]) * f + (2 * a[j] - 5 * p[j] + 4 * q[j] - e[j]) * f * f + (3 * p[j] - a[j] - 3 * q[j] + e[j]) * f * f * f));
    at.push([r[0], Math.max(THREAD_Y, r[1]), r[2]]);
  }
  const out = [];
  for (let g = 0; g < 2; g++) {
    const own = at.slice(4 * g, 4 * g + 5), c = [0, 1, 2].map((j) => (Math.min(...own.map((p) => p[j])) + Math.max(...own.map((p) => p[j]))) / 2);
    const s = c.concat([Math.max(...own.map((p) => Math.hypot(p[0] - c[0], p[1] - c[1], p[2] - c[2]))) + 0.006]);
    for (let i = 0; i < 4; i++) out.push(at[4 * g + i][0], at[4 * g + i][1], at[4 * g + i][2], s[i]);
  }
  return out;
}
export function ballRolls(b, dx, dz) {                      // so far along the floor: turned about the level axis across its way
  const far = Math.hypot(dx, dz); if (!b.q || far < 1e-7) return;
  const h = far / (b.r || 0.05) / 2, s = Math.sin(h) / far, x = dz * s, z = -dx * s, w = Math.cos(h), q = b.q;
  const n = [w * q[0] + x * q[3] - z * q[1], w * q[1] + z * q[0] - x * q[2], w * q[2] + z * q[3] + x * q[1], w * q[3] - x * q[0] - z * q[2]], l = Math.hypot(n[0], n[1], n[2], n[3]);
  b.q = [n[0] / l, n[1] / l, n[2] / l, n[3] / l];
}
export function ballStep(b, dt, cat) {                       // cat: she is in the room too, and it does not go through her
  if (b.still) return false;
  const n = Math.max(1, Math.ceil(dt / STEP_MOST - 1e-9));
  for (let i = 0; i < n && !b.still; i++) ballStepOne(b, dt / n, cat);
  return true;
}
function ballStepOne(b, dt, cat) {
  const R = b.r || 0.05, WALL = b.wall || 0.5;
  b.vy -= 9.8 * dt; b.x += b.vx * dt; b.y += b.vy * dt; b.z += b.vz * dt;
  if (b.y < R) { b.y = R; b.vy = b.vy < -0.7 ? -b.vy * (b.bounce || 0.42) : 0; }
  const down = b.y <= R + 1e-4 && b.vy === 0;
  if (down) {
    const sp = Math.hypot(b.vx, b.vz), less = (b.grip || 1.25) * dt;
    if (sp <= less) { b.vx = 0; b.vz = 0; } else { b.vx *= (sp - less) / sp; b.vz *= (sp - less) / sp; }
  }
  if (cat && cat.mode === "rest") for (const s of [0.09, -0.09]) {      // her chest and her hips: it drops off her
    const dx = b.x - cat.x - s * Math.cos(cat.a), dy = b.y - cat.y - 0.13, dz = b.z - cat.z - s * Math.sin(cat.a), d = Math.hypot(dx, dy, dz) || 1, near = 0.10 + R;
    if (d >= near) continue;
    const nx = dx / d, ny = dy / d, nz = dz / d, v = b.vx * nx + b.vy * ny + b.vz * nz;
    b.x += nx * (near - d); b.y = Math.max(R, b.y + ny * (near - d)); b.z += nz * (near - d);
    if (v < 0) { b.vx -= 1.25 * v * nx; b.vy -= 1.25 * v * ny; b.vz -= 1.25 * v * nz; }
  }
  const lx0 = ROOM.x0 + R, lx1 = ROOM.x1 - R, lz0 = ROOM.z0 + R, lz1 = ROOM.z1 - R;
  if (b.x < lx0) { b.x = lx0; b.vx = Math.abs(b.vx) * WALL; } else if (b.x > lx1) { b.x = lx1; b.vx = -Math.abs(b.vx) * WALL; }
  if (b.z < lz0) { b.z = lz0; b.vz = Math.abs(b.vz) * WALL; } else if (b.z > lz1) { b.z = lz1; b.vz = -Math.abs(b.vz) * WALL; }
  // Behind things nobody can get at it. Along the floor it does not get in there; what comes down there from above rolls out again.
  const low = b.y < 0.20, ROLL = 0.9;
  if (low) for (const s of GAPS) {
    const a = b.x - (s[0] - R), c = (s[1] + R) - b.x, d = b.z - (s[2] - R), e = (s[3] + R) - b.z;
    if (a <= 0 || c <= 0 || d <= 0 || e <= 0) continue;
    // (between two things, with the wall behind: there is one way out, to the front)
    if (s[1] >= ROOM.x1) { if (a < R && b.vx > 0) { b.x = s[0] - R; b.vx = 0; } else b.vx = Math.min(b.vx, -ROLL); }
    else if (e < R && b.vz < 0) { b.z = s[3] + R; b.vz = 0; } else b.vz = Math.max(b.vz, ROLL);
  }
  // the furniture, as high as it stands: `on` is what it lies on now, `met` the side of something that stands on that
  const p = [b.x, b.y, b.z], v = [b.vx, b.vy, b.vz], hit = [0, 0], long = (b.aloft || 0) > 0.7;
  let on = null, met = null;
  for (let i = 0; i < SOLIDS.length; i++) {
    const s = SOLIDS[i], t = TOPS[i];
    // (what stands against a wall has no side there: the way out of it is never through the wall)
    const x0 = s[0] - ROOM.x0 < SLOT ? -Infinity : s[0], x1 = ROOM.x1 - s[1] < SLOT ? Infinity : s[1], z0 = s[2] - ROOM.z0 < SLOT ? -Infinity : s[2], z1 = ROOM.z1 - s[3] < SLOT ? Infinity : s[3];
    if (ballBox(b, p, v, x0, t.from || 0, z0, x1, t.top, z1, R, WALL, hit) === 2 && v[1] === 0) on = t.off;
  }
  const chair = SOLIDS[DESK_CHAIR], cb = DESK_CHAIR_BACK;
  cb[0] = chair[0] + 0.03; cb[3] = chair[1] - 0.03; cb[2] = chair[3] - 0.10; cb[5] = chair[3];
  for (let i = 0; i <= ABOVE.length; i++) {
    const s = i < ABOVE.length ? ABOVE[i] : cb;
    if (long && p[1] < s[4] + R - 1e-6) continue;             // (it was caught up here, between two things or in a corner of them: it works itself out, and nothing that stands here holds it any more)
    const how = ballBox(b, p, v, s[0], s[1], s[2], s[3], s[4], s[5], R, WALL, hit);
    if (how === 2 && v[1] === 0) on = [s[6], s[7]]; else if (how === 1) met = [hit[0], hit[1]];
  }
  if (p[2] > DOORWAY[0][2] - R) for (const s of DOORWAY) ballBox(b, p, v, s[0], s[1], s[2], s[3], s[4], Infinity, R, WALL, hit);
  b.x = p[0]; b.y = p[1]; b.z = p[2]; b.vx = v[0]; b.vy = v[1]; b.vz = v[2];
  for (const [list, back] of [[GAPS_TURNED, 0], [TURNED, WALL], [ABOVE_TURNED, WALL]]) for (let i = 0; i < list.length; i++) {      // (what stands at an angle: the same, in its own frame)
    const t = list[i], dx = b.x - t.x, dz = b.z - t.z;
    let lx = t.c * dx - t.s * dz, lz = t.s * dx + t.c * dz, vx = t.c * b.vx - t.s * b.vz, vz = t.s * b.vx + t.c * b.vz;
    if (list === GAPS_TURNED) {
      if (!low) continue;
      if (b.x > SOLIDS[4][1] && b.x < SOLIDS[6][0] + R && b.z < SOLIDS[4][3] + R) { b.vz = Math.max(b.vz, ROLL); continue; }      // (between the reading bookcase and the lamp: forward first)
      const a = lx + t.hx + R, c = t.hx + R - lx, d = lz - t.z0 + R, e = t.z1 + R - lz;
      if (a <= 0 || c <= 0 || d <= 0 || e <= 0 || Math.abs(lx) < TURNED[0].hx + R && lz > TURNED[0].z0 - R) continue;      // (beside the chair or behind it: the chair itself is met below)
      const out = lx < 0 ? -1 : 1, edge = Math.min(a, c, e);
      if (edge < R && (edge === e ? vz < 0 : vx * out < 0)) { if (edge === e) { lz = t.z1 + R; vz = 0; } else { lx = out * (t.hx + R); vx = 0; } }
      else { vx = out * Math.max(ROLL, vx * out); vz = Math.max(vz, 0); }
    } else {
      const q = [lx, b.y, lz], w = [vx, b.vy, vz], box = t.box || [-t.hx, 0, t.z0, t.hx, TURNED_TOPS[i].top, t.z1];
      if (t.box && long && b.y < box[4] + R - 1e-6) continue;
      if (t.within !== undefined) { const o = SOLIDS[t.within]; if (b.x <= o[0] - R || b.x >= o[1] + R + SLOT || b.z <= o[2] - R || b.z >= o[3] + R) continue; }
      const how = ballBox(b, q, w, box[0], box[1], box[2], box[3], box[4], box[5], R, back, hit);
      if (!how) continue;
      if (how === 2 && w[1] === 0) on = t.off || TURNED_TOPS[i].off; else if (how === 1 && t.box) met = [t.c * hit[0] + t.s * hit[1], -t.s * hit[0] + t.c * hit[1]];
      lx = q[0]; lz = q[2]; vx = w[0]; vz = w[2]; b.y = q[1]; b.vy = w[1];
    }
    b.x = t.x + t.c * lx + t.s * lz; b.z = t.z - t.s * lx + t.c * lz;
    b.vx = t.c * vx + t.s * vz; b.vz = -t.s * vx + t.c * vz;
  }
  b.x = Math.max(lx0, Math.min(lx1, b.x)); b.z = Math.max(lz0, Math.min(lz1, b.z));      // (whatever pushed it, it stays in the room)
  if (on && b.y > R + 1e-4) {                                 // lying on something: it slows as on the floor, and is on its way off
    const sp = Math.hypot(b.vx, b.vz), less = (b.grip || 1.25) * dt, push = ((b.grip || 1.25) + 1.5) * dt, l = Math.hypot(on[0], on[1]);
    if (sp <= less) { b.vx = 0; b.vz = 0; } else { b.vx *= (sp - less) / sp; b.vz *= (sp - less) / sp; }
    b.vx += on[0] / l * push; b.vz += on[1] / l * push;
    if (met && (met[0] * on[0] + met[1] * on[1]) / l < -0.5) {      // something that stands here is in its way: along it, the nearer way round
      const tx = -met[1], tz = met[0], side = tx * on[0] + tz * on[1], to = Math.abs(side) > 0.05 * l ? Math.sign(side) : (tx * -b.x + tz * -b.z >= 0 ? 1 : -1);
      b.vx += tx * to * push; b.vz += tz * to * push;
    }
    if (Math.hypot(b.vx, b.vz) < 0.08) b.aloft = (b.aloft || 0) + dt;      // (caught: see above)
  } else if (down) b.aloft = 0;
  ballRolls(b, b.vx * dt, b.vz * dt);
  if (down && b.vx === 0 && b.vz === 0) b.still = true;
  return true;
}
// A treat tossed out of your hand at `from`, while you look along `f` from `eye`. It comes to rest where you
// look: on the floor, not nearer than half a metre and not farther than four; at the foot of the wall when
// you look level or up; just short of her when you look at her. It lands before that and skitters on, so its
// speed is what flight, bounces and the grip of the floor (ballStep) use up on the way.
export function tossTreat(b, from, eye, f, cat) {
  const w = [cat.x - eye[0], cat.y + 0.2 - eye[1], cat.z - eye[2]], along = w[0] * f[0] + w[1] * f[1] + w[2] * f[2];
  let x = cat.x, z = cat.z, short = 0.25;
  if (along <= 0 || Math.hypot(w[0] - along * f[0], w[1] - along * f[1], w[2] - along * f[2]) > 0.35) {
    const h = Math.max(1e-6, Math.hypot(f[0], f[2])), ux = f[0] / h, uz = f[2] / h;
    const wall = Math.min(((ux < 0 ? ROOM.x0 + 0.2 : ROOM.x1 - 0.2) - eye[0]) / (ux || 1e-6), ((uz < 0 ? ROOM.z0 + 0.2 : ROOM.z1 - 0.2) - eye[2]) / (uz || 1e-6));
    const d = Math.max(0, Math.min(Math.max(0.5, f[1] < 0 ? eye[1] * h / -f[1] : 4), 4, wall));
    x = eye[0] + ux * d; z = eye[2] + uz * d; short = 0;
  }
  const dx = x - from[0], dz = z - from[2], far = Math.max(1e-6, Math.hypot(dx, dz)), d = Math.max(0, far - short);
  const T = Math.min(0.9, Math.max(0.4, 0.35 + 0.18 * d));
  b.x = from[0]; b.y = from[1]; b.z = from[2]; b.still = false;
  b.vy = (4.9 * T * T - from[1] + b.r) / T;
  let air = T;
  for (let v = 9.8 * T - b.vy; v > 0.7;) { v *= b.bounce; air += 2 * v / 9.8; }
  const speed = b.grip * (Math.sqrt(air * air + 2 * d / b.grip) - air);
  b.vx = dx / far * speed; b.vz = dz / far * speed;
}
// She goes to the ball: a spot on the floor beside it, facing it, by way of the nearest of her places
// (or straight there, when she is on the floor and nothing is in between). False if she cannot get to it.
CAT_PLACES.toyA = { at: [0, 0, 0], visit: true }; CAT_PLACES.toyB = { at: [0, 0, 0], visit: true };
CAT_WAYS.splice(CAT_WAYS.length - 1, 0, ["toyA", "mid", "walk"], ["toyA", "mid", "walk"], ["toyB", "mid", "walk"], ["toyB", "mid", "walk"]);
const WOOL_DT = 1 / 120;                                    // even steps, whatever the pictures take: so where it will be can be known beforehand
// where the wool will come to rest, if nobody touches it: [x, z]
export function ballRest(ball) {
  const b = Object.assign({}, ball);
  for (let i = 0; i < 720 && !b.still; i++) ballStep(b, WOOL_DT);
  return [b.x, b.z];
}
export function catPlay(cat, bx, bz, off = 0.25) {              // off: how far from it she stops
  if (cat.mode !== "rest") return false;
  const name = cat.place === "toyA" ? "toyB" : "toyA", slot = CAT_WAYS.length - (name === "toyA" ? 5 : 3);
  let best = null, bestD = 1e9, spot = null;
  for (let i = 0; i < 8; i++) {
    const a = i * Math.PI / 4, x = bx + Math.cos(a) * off, z = bz + Math.sin(a) * off;
    if (!catClear(x, z, x, z)) continue;
    for (const n of Object.keys(CAT_PLACES)) {
      const p = CAT_PLACES[n];
      if (p.visit || p.tour || p.at[1] !== 0) continue;
      const d = Math.hypot(p.at[0] - x, p.at[2] - z) + 0.6 * Math.hypot(p.at[0] - cat.x, p.at[2] - cat.z);
      if (d < bestD && catClear(p.at[0], p.at[2], x, z)) { best = n; bestD = d; spot = [x, z]; }
    }
  }
  if (!best) return false;
  CAT_PLACES[name].at = [spot[0], 0, spot[1]];
  CAT_PLACES[name].face = Math.atan2(bz - spot[1], bx - spot[0]);
  CAT_WAYS[slot] = [name, best, "walk"];
  CAT_WAYS[slot + 1] = cat.y === 0 && cat.place !== name && catClear(cat.x, cat.z, spot[0], spot[1]) ? [name, cat.place, "walk"] : [name, best, "walk"];
  cat.hurry = true;
  return catSend(cat, name);
}
// The pounce: from where she crouches beside the ball, one jump onto it.
export function catPounce(cat, bx, bz) {
  if (cat.mode !== "rest" || (cat.place !== "toyA" && cat.place !== "toyB") || !catClear(bx, bz, bx, bz)) return false;
  const name = cat.place === "toyA" ? "toyB" : "toyA", slot = CAT_WAYS.length - (name === "toyA" ? 5 : 3);
  let best = "mid", bestD = 1e9;
  for (const n of Object.keys(CAT_PLACES)) {
    const p = CAT_PLACES[n];
    if (p.visit || p.tour || p.at[1] !== 0) continue;
    const d = Math.hypot(p.at[0] - bx, p.at[2] - bz);
    if (d < bestD && catClear(p.at[0], p.at[2], bx, bz)) { best = n; bestD = d; }
  }
  CAT_PLACES[name].at = [bx, 0, bz]; CAT_PLACES[name].face = cat.a;
  CAT_WAYS[slot] = [name, best, "walk"]; CAT_WAYS[slot + 1] = [name, cat.place, "jump"];
  cat.hurry = true; cat.crouch = 0;
  cat.path = [[name, "jump"]]; cat.mode = "rise"; cat.greet = false; cat.barred = false; cat.talk = 0; cat.purr = 0;      // (told outright: the quickest way over so short a stretch would be to walk it)
  return true;
}
const CAT_TARGET = ["cat", 17, [0, -9, 0, 0, -9, 0]];
TARGETS.push(CAT_TARGET);
NAMES.cat = "Bagira";
export function newCat(place = "rug") {
  const p = CAT_PLACES[place];
  return { x: p.at[0], y: p.at[1], z: p.at[2], a: p.face === undefined ? 2.2 : p.face, sit: 0, lie: 1, phase: HALF, head: 0, air: 0, gait: 0, pitch: 0, blink: 0, hang: p.hang ? 1 : 0,
           place: place, pose: "lie", mode: "rest", wait: 9, path: [], leg: null, t: 0, blinkIn: 3, purr: 0, speed: 0, talk: 0, mouth: 0, voice: "", voiceIn: 70, meow: 0, still: 0, youAt: null, greet: false, inWay: "", asked: 0, tries: 0, wayRest: 0, shy: 0, hurry: false, tour: false, heeds: false, crouch: 0, gallop: 0, bound: 0, wag: 0, paws: null, game: null, fast: false, moved: true,
           nod: 0, tilt: 0, stalk: 0, wiggle: 0, eat: 0, high: 0, nap: 0, curl: 0, asleep: false, slept: 0, bow: 0, bowT: 0, claw: 0, clawT: 0, clawed: false, bout: null, urge: 1, peek: 0, land: 0, lean: 0, hook: 0, round: 1, proud: 0.22, rub: null, rubbed: false, wash: 0, washIn: 45, hold: 0, caught: 0,
           breath: 0, happy: 0, wide: 0.42, slow: 0, slowIn: 6, earIn: 4, earSide: false, earR: 0, earL: 0, restT: 0, glance: 0, glanceTo: [0, 0], mark: null, feed: 0, petted: 0, petAmount: 0, act: "", actT: 0, sees: null, seesT: 0, headAt: null, called: false, lapIn: 6, lapDown: 0 };
}
const catTurn = (from, to, most) => { let d = to - from; while (d > Math.PI) d -= 2 * Math.PI; while (d < -Math.PI) d += 2 * Math.PI; return Math.abs(d) <= most ? to : from + Math.sign(d) * most; };
const catEase = (from, to, rate, dt) => { const v = from + (to - from) * Math.min(1, dt * rate); return Math.abs(to - v) < 0.002 ? to : v; };
const catOff = (to, from) => { let d = to - from; while (d > Math.PI) d -= 2 * Math.PI; while (d < -Math.PI) d += 2 * Math.PI; return d; };
const smooth01 = (v) => { v = Math.max(0, Math.min(1, v)); return v * v * (3 - 2 * v); };
export const WASH = 7.4;
// How she scratches: how long she stands there before the first pull; where a pull begins at the highest (above what
// she stands on); how far off the leather a paw goes up again, and how long that takes it.
export const CLAW = { start: 0.30, top: 0.392, off: 0.030, lift: 0.19, edge: 0.415 };          // edge: a paw over the top of the back
// One time at it, made up anew each time: two or three long pulls, some quick ones, a stop with her claws in the leather
// to look round at you, and one more. Then she stretches (or not). A pull: which paw, when, how long, how far down.
export function clawBout(random = Math.random) {
  const b = { pulls: [], stop: 0, stopped: 0, stretch: 0, end: 0 }, r = (a, z) => a + (z - a) * random();
  let t = CLAW.start, paw = random() < 0.5 ? 0 : 1;
  const pull = (secs, down, gap) => { b.pulls.push({ paw: paw, at: t, secs: secs, down: down, top: CLAW.top - r(0, 0.022) }); t += 0.62 * secs + gap; paw = 1 - paw; };
  for (let i = random() < 0.5 ? 2 : 3; i > 0; i--) pull(r(0.48, 0.64), r(0.095, 0.115), r(0.08, 0.20));
  for (let i = 3 + Math.floor(random() * 3); i > 0; i--) pull(r(0.25, 0.32), r(0.075, 0.095), r(0.05, 0.11));
  t += 0.32; b.stop = t; clawHold(b, t); t += r(1.2, 1.7); b.stopped = t;
  pull(r(0.70, 0.85), 0.125, 0.34); b.pulls[b.pulls.length - 1].top = CLAW.edge;
  if (random() < 0.6) { b.stretch = t + 0.1; t += 1.45; } else t += 0.1;
  b.end = t;
  return b;
}
// (for the stop she stands up as tall as she can, both paws over the top of the back, and looks across it)
function clawHold(b, at) { for (let i = 0; i < 2; i++) b.pulls.push({ paw: i, at: at, secs: 0.05, down: 0, top: CLAW.edge }); }
const clawDrag = (v) => v < 0.14 ? 0.05 * v / 0.14 : 0.05 + 0.95 * smooth01((v - 0.14) / 0.86);          // her claws catch, then the long way down
// You have caught her at it: she holds still, her eyes on you; and does one more, looking at you. False when she is not at it.
export function clawSeen(cat) {
  const b = cat.bout; if (!b || !(cat.claw > 0.5) || b.seen || cat.clawed) return false;
  const now = cat.clawT, last = b.pulls.filter((p) => p.at <= now), next = last.length ? 1 - last[last.length - 1].paw : 0;
  for (const p of last) if (p.at + p.secs > now) { p.down *= clawDrag((now - p.at) / p.secs); p.secs = now - p.at; }          // (wherever a paw is just now, there it stops)
  b.pulls = last; b.seen = now; b.stop = now + 0.24; b.stopped = now + 1.15; b.stretch = 0;
  if (!last.some((p) => p.down === 0)) clawHold(b, b.stop);
  b.pulls.push({ paw: next, at: b.stopped, secs: 0.95, down: 0.125, top: CLAW.edge });
  b.end = b.stopped + 1.35;
  return true;
}
// Where a paw is, so far into it: how high, how far off the leather, how hard it pulls (0 to 1).
function clawPaw(b, paw, t) {
  let last = null, next = null;
  for (const p of b.pulls) if (p.paw === paw) { if (p.at <= t) last = p; else if (!next) next = p; }
  const low = last ? last.top - last.down : next ? next.top : CLAW.top;
  if (last && t < last.at + last.secs) { const v = (t - last.at) / last.secs, w = clawDrag(v); return [last.top - last.down * w, 0, last.down ? Math.sin(Math.PI * Math.min(1, v * 1.15)) : 0]; }
  const goal = b.stretch && t > b.stretch - CLAW.lift ? { at: b.stretch, top: CLAW.top + 0.012 } : next; if (!goal || !last) return [goal && !last ? goal.top : low, 0, 0];
  const free = Math.max(0.02, Math.min(CLAW.lift, goal.at - last.at - last.secs)), v = Math.max(0, Math.min(1, (t - goal.at + free) / free));
  return [low + (goal.top - low) * smooth01(v), CLAW.off * Math.sin(Math.PI * v), 0];
}
// Her next place: somewhere to rest that is not where she is, not a seat you are in or going to, with a
// leaning toward the high places she is fond of.
export function catChoose(cat, taken, random = Math.random) {
  const names = Object.keys(CAT_PLACES).filter((n) => CAT_PLACES[n].rest && !CAT_PLACES[n].visit && !CAT_PLACES[n].lap && !CAT_PLACES[n].tour && n !== cat.place && !(taken && CAT_PLACES[n].seat === taken));
  const weights = names.map((n) => (CAT_PLACES[n].high ? 1.6 : 1.0));
  let r = random() * weights.reduce((a, b) => a + b, 0);
  for (let i = 0; i < names.length; i++) { r -= weights[i]; if (r <= 0) return names[i]; }
  return names[names.length - 1];
}
// What of her life she lives already (one word each, to switch a thing off while it is being looked at).
export const CAT_DOES = { nap: true, wash: true, stretch: true, rub: true };
// One moment of her life. you: where you are; taken: the seat you are in or on your way to.
// Says whether anything about her changed, so the room knows to draw itself again.
//   What the room tells her (Main.qml): mark, a thing she has her eye on (the wool, a treat, a spot of light);
//   feed, she is eating what is on the floor; petted, how far a stroke has come (0..1); act, a small thing she
//   does with her head ("away", "duck", "push", "pocket"), for a second.
export function catStep(cat, dt, you, taken, random = Math.random) {
  const was = [cat.x, cat.y, cat.z, cat.a, cat.sit, cat.lie, cat.phase, cat.head, cat.air, cat.gait, cat.pitch, cat.blink, cat.hang, cat.mouth, cat.nod, cat.tilt, cat.stalk, cat.eat, cat.nap, cat.bow, cat.land, cat.wash, cat.lean, cat.proud, cat.petAmount, cat.claw, cat.clawT];
  // Your lap is there while you sit at the desk's computers: not on your way down to the chair, and not once you are up.
  const seated = taken === "desk" && (you.sit || 0) > 0.25;
  // She was in it and you got up (or were gone some other way): she is left on the chair's seat, where your lap was.
  // (She comes down onto it the hand's breadth your legs were thick, softly: lapDown is what is left of that.)
  if (CAT_PLACES[cat.place].lap && cat.mode === "rest" && !seated) { const o = CAT_PLACES.office.at; cat.place = "office"; cat.lapDown = cat.y - o[1]; cat.x = o[0]; cat.z = o[2]; cat.purr = 0; cat.wait = Math.max(cat.wait, 8); }
  // (And the other way: you are in the chair, and she was still lying on it: she could not get off it past you. She is
  // in your lap, then. Not from the middle of scratching its back: that she finishes, or leaves, first.)
  else if (cat.place === "office" && cat.mode === "rest" && seated && !cat.bout && !(cat.claw > 0.01)) { const o = CAT_PLACES.lap.at; cat.place = "lap"; cat.x = o[0]; cat.y = o[1]; cat.z = o[2]; cat.restT = 3; }
  if (cat.lapDown > 0) { cat.lapDown = cat.place === "office" && cat.mode === "rest" ? Math.max(0, cat.lapDown - dt * 0.5) : 0; if (cat.place === "office" && cat.mode === "rest") cat.y = CAT_PLACES.office.at[1] + cat.lapDown * cat.lapDown / (LAP_TOP - CAT_PLACES.office.at[1]); }
  const here = CAT_PLACES[cat.place], mark = cat.mark, dish = here.dish && !cat.tour && !cat.called && cat.mode === "rest";
  let sitTo = 0, lieTo = 0, gaitTo = 0, stalkTo = 0, eatTo = 0, napTo = 0, bowTo = 0, clawTo = 0, peekTo = 0.35, landRate = 6, leanTo = 0, hookTo = 0, look = null;
  cat.t += dt;
  // how long you have been in one place (she only comes to someone who is staying)
  if (cat.wayRest > 0) cat.wayRest -= dt;
  if (cat.shy > 0) cat.shy -= dt;
  if (cat.youAt && Math.hypot(you.x - cat.youAt[0], you.z - cat.youAt[1]) < 0.02) cat.still += dt; else { cat.still = 0; cat.youAt = [you.x, you.z]; }
  if (cat.warm && cat.mode !== "rise") cat.warm = false;
  const talking = cat.talk > 0;                                               // she has something to say: she stops where she next can, sits up, and says it to your face
  const dx = you.x - cat.x, dz = you.z - cat.z, apart = Math.hypot(dx, dz), pace = Math.hypot(you.vx || 0, you.vz || 0), eyes = [you.x, EYE + (you.y || 0) - (you.sit || 0) - (you.low || 0), you.z];
  const busy = talking || cat.tour || cat.called || !!mark || cat.feed || cat.purr > 0 || cat.crouch > 0 || cat.act;
  const lapOpen = seated && !cat.tour && !talking && !cat.called && !mark && !cat.feed;        // (showing you round, called, or after something: not now)
  // You have sat down at the desk: before long she wants your lap. (Asleep, it takes her longer to notice. Not from
  // her bowl or in the middle of a wash, not out of a game, and not while your hand is on her.)
  const headed = cat.path.length ? cat.path[cat.path.length - 1][0] : cat.leg ? cat.leg.to : cat.place;
  if (!lapOpen) cat.lapIn = 6;
  else if (headed !== "lap" && cat.mode !== "play" && !(cat.mode === "rest" && (dish || cat.wash > 0 || cat.crouch > 0 || cat.purr > 0 || cat.act))) cat.lapIn -= dt * (cat.asleep ? 0.3 : 1);
  // (on her way somewhere else across the floor, she turns to it from where she is)
  if (lapOpen && cat.lapIn <= 0 && headed !== "lap" && (cat.mode === "go" || cat.mode === "rise")) { cat.lapAsk = (cat.lapAsk || 0) - dt; if (cat.lapAsk <= 0) { cat.lapAsk = 0.7; catRedirect(cat, "lap", you); } }
  if (talking) { cat.talk -= dt; if (cat.mode === "rise") cat.mode = "rest"; if (cat.mode === "go" && !cat.leg) cat.path = []; }
  if (cat.mode !== "rest") cat.restT = 0;
  if (cat.mode === "rest") {
    cat.restT += dt;
    if (talking) { cat.pose = "sit"; cat.purr = 0; cat.wait = Math.max(cat.wait, cat.talk + 2); taken = ""; }
    if (cat.tour) { cat.pose = mark && !talking ? "stand" : "sit"; cat.wait = Math.max(cat.wait, 6); if (!taken || here.seat !== taken) taken = ""; }      // she is showing you round, or waiting on you: she stays put until sent (or until you want the seat she is in)
    if (cat.pose === "stand" && !cat.tour && !here.dish && !cat.feed) cat.pose = here.rest ? here.rest[0] : "sit";
    // In your lap: she sits a moment and looks up at you, then lies down across it, and purrs for as long as you stay.
    // (To say something she sits up, as anywhere, and does not purr over her own words; then she lies down again.)
    if (here.lap && seated && !talking && !cat.tour) { cat.pose = cat.restT < 2.6 || cat.lapSaid > 0 ? "sit" : "lie"; cat.purr = Math.max(cat.purr, 1.2); cat.lapSaid = Math.max(0, (cat.lapSaid || 0) - dt); }
    else if (here.lap && talking) cat.lapSaid = 1.2;
    sitTo = cat.pose === "sit" ? 1 : 0; lieTo = cat.pose === "lie" ? 1 : 0;
    if (cat.feed) { eatTo = 1; sitTo = lieTo = 0; cat.high = 0; }                                    // she has found it, and eats
    else if (dish) {                                                          // at a bowl: her head goes down to it, three times, and then she has had enough
      const r = cat.restT % 8; sitTo = lieTo = 0; cat.high = 1;
      if (cat.restT < 24 && r > 0.6 && r < 6.6) eatTo = 1; else if (cat.restT >= 24) { cat.wait = Math.min(cat.wait, 0.4); cat.washIn = Math.min(cat.washIn, 1.5); }
    }
    if (cat.tour && !cat.warm && cat.bowT > 0) { cat.bowT -= dt; cat.a = catTurn(cat.a, Math.atan2(you.z - cat.z, you.x - cat.x), dt * 5); bowTo = cat.bowT < 1.65 && cat.bowT > 0.45 ? 1 : 0; sitTo = lieTo = 0; }      // she has made her entrance on the tour, and bows
    if (cat.crouch > 0) { cat.crouch -= dt; stalkTo = 1; sitTo = lieTo = 0; }                         // flat on the floor, hindquarters wiggling: she is about to pounce
    cat.wait -= dt;
    const near = talking ? 0.5 : apart, sees = cat.seesT > 0 ? cat.sees : null;
    // (something on the wall over her that she wants to be sure of: she turns to it and looks up, and then to you)
    if (sees) { cat.seesT -= dt; cat.a = catTurn(cat.a, Math.atan2(sees[2] - cat.z, sees[0] - cat.x), dt * 4); }
    else if (talking) { let to = Math.atan2(dz, dx) - cat.a; while (to > Math.PI) to -= 2 * Math.PI; while (to < -Math.PI) to += 2 * Math.PI; if (Math.abs(to) > 0.75) cat.a += Math.sign(to) * Math.min(Math.abs(to) - 0.75, dt * 1.6); }
    // Where she looks: at what she is after; at you, when you are close, right up at your face, and now and
    // then away for a moment, as cats do; otherwise where she likes to look from here.
    if (cat.act === "away") look = { yaw: catOff(Math.atan2(dz, dx), cat.a) > 0 ? -0.95 : 0.95, nod: -0.05 };
    else if (cat.act === "duck") look = { yaw: catOff(Math.atan2(dz, dx), cat.a) > 0 ? -0.35 : 0.35, nod: -0.55 };
    else if (cat.act === "push") look = { at: [eyes[0], eyes[1] - 0.25, eyes[2]] };
    else if (cat.act === "pocket" && cat.actT > 0.6) look = { at: [you.x + 0.15 * Math.cos(you.yaw || 0), 0.85, you.z - 0.15 * Math.sin(you.yaw || 0)] };
    else if (sees) look = { at: sees };
    else if (mark) look = { at: mark };
    else if (cat.heeds || near < 2.6 && (busy || cat.glance <= 0)) look = { at: eyes };
    else if (cat.glance > 0) look = { yaw: cat.glanceTo[0], nod: cat.glanceTo[1] };
    else look = { yaw: here.look || 0, nod: here.look ? -0.10 : 0 };
    cat.glance -= dt;
    if (cat.glance < -(near < 2.6 ? 5 : 3.5) && !busy) { if (random() < 0.7) { cat.glance = 0.9 + random() * 2.2; cat.glanceTo = [Math.max(-1.25, Math.min(1.25, (here.look || 0) * 0.5 + (random() - 0.5) * 2.2)), -0.25 + random() * 0.5]; } else cat.glance = 0; }
    if (cat.purr > 0) { cat.purr -= dt; cat.wait = Math.max(cat.wait, 4); }
    // Asleep: lying a while, and nobody walking about by her. Rolled up where there is room for it, else with her
    // chin on her paws. Your steps wake her, and your hand, and her name, and anything that rolls.
    const stirs = busy || (apart < 1.3 && pace > 0.9) || (taken && here.seat === taken);
    if (CAT_DOES.nap && cat.pose === "lie" && cat.lie > 0.97 && !stirs && cat.restT > 22 && (cat.asleep || apart > 1.3 || cat.still > 8)) {        // (come up to her softly and she sleeps on)
      if (cat.nap === 0 && !cat.asleep) { cat.asleep = true; cat.curl = here.hang || cat.place === "sill" || random() < 0.3 ? 0 : 1; cat.wait = Math.max(cat.wait, 45 + random() * 80); }
      napTo = 1; cat.slept += dt; cat.voiceIn = Math.max(cat.voiceIn, 12);
    } else if (cat.asleep) { cat.asleep = false; cat.restT = Math.min(cat.restT, 4); }
    // Washing: after she has eaten, and now and then when she sits with nothing to do. Come near and she stops
    // with her paw in the air, looks at you, and has never washed in her life.
    if (cat.wash > 0) {
      if (cat.pose !== "sit" || cat.crouch > 0 || cat.feed) cat.wash = Math.max(cat.wash, WASH - 0.35);
      const seen = busy || (apart < 1.4 && pace > 0.5);
      if (seen && !cat.hold && cat.wash < WASH - 0.6) cat.hold = talking || cat.called ? 0.5 : 1.5;
      if (cat.hold > 0) { cat.hold -= dt; if (cat.hold <= 0) { cat.hold = 0; cat.wash = cat.wash < 0.45 ? WASH - 0.5 * cat.wash / 0.45 : WASH - 0.5; } }
      else cat.wash += dt;
      if (cat.wash >= WASH) { cat.wash = 0; cat.hold = 0; cat.washIn = 60 + random() * 110; }
      else cat.wait = Math.max(cat.wait, WASH - cat.wash + 2);
    } else if (CAT_DOES.wash && cat.pose === "sit" && cat.sit > 0.97 && !busy && !(apart < 1.4 && pace > 0.5)) { cat.washIn -= dt; if (cat.washIn <= 0) cat.wash = 0.001; }
    // The slow blink: you are near, and still, and she has been looking at you. It means what you think it means.
    if (!busy && near < 1.7 && cat.still > 2.2 && cat.restT > 1.4 && cat.nap === 0 && cat.wash === 0 && cat.glance <= 0) { cat.slowIn -= dt; if (cat.slowIn <= 0) { cat.slow = 1.6; cat.slowIn = 8 + random() * 7; cat.glance = 0; } }
    // (she wants your lap: she does not wait for her usual time to be up)
    if (lapOpen && cat.lapIn <= 0 && !here.lap) cat.wait = Math.min(cat.wait, 0);
    if (cat.called) { cat.wait = Math.max(cat.wait, 3); taken = ""; }              // you are coming over with your hand out: she waits for it
    if (taken && here.seat === taken) { cat.wait = 0; cat.hurry = true; }     // you want that seat: she gives it up, and smartly
    else if (!here.high && near < (pace > 1 ? 0.7 : 0.3) && cat.purr <= 0 && !cat.called && cat.place !== "you" && !cat.tour) { cat.wait = Math.min(cat.wait, 0.15); cat.hurry = true; }    // you are about to tread on her
    if (cat.wait <= 0) {
      // Where next. Mostly somewhere of her own; now and then, to you: onto the back of the armchair when you
      // are in it, onto the desk beside you when you sit there, beside the painter's chair when you paint, and
      // to your feet when you have been standing in one place a while.
      let to = null;
      cat.tries = 0;
      if (cat.shy > 0) { /* not to you */ }
      else if (lapOpen && cat.lapIn <= 0 && !here.lap) {
        const way = catPath(cat.place, "lap", you);
        if (way.length && !way.through) to = "lap"; else cat.lapIn = 4;          // (no way to it from here just now: she goes about her day, and thinks of it again)
      }
      if (to || cat.shy > 0) { /* your lap, or anywhere but near you */ }
      else if (random() < 0.36) {
        if (taken === "chair") to = "back";
        else if (taken === "desk") to = "desk";
        else if (taken === "easel") to = "easel0";
        else if (!taken && cat.still > 5 && cat.place !== "you" && catVisit(cat, you)) to = "you";
        if (to === cat.place) to = null;
      }
      if (!to && !(cat.shy > 0) && taken !== "desk" && cat.place !== "office" && (cat.urge > 0 || cat.slept > 12) && random() < 0.55) to = "office";      // (she has slept, or you have just come in: her claws want something)
      cat.path = cat.shy > 0 ? catAway(cat, taken, you, random) : catFinds(cat, to || catChoose(cat, taken, random), you);
      // (over your lap is no way onto the back of the armchair: she sits down in front of you instead)
      if (cat.path.through && to === "back") { to = cat.place === "chair0" ? null : "chair0"; cat.path = to ? catPath(cat.place, to, you) : []; }
      if (cat.path.through) cat.path = [];
      cat.greet = !!to && to !== "office" && cat.path.length > 0;
      if (cat.path.length) { cat.mode = "rise"; cat.bowT = CAT_DOES.stretch && !cat.hurry && cat.slept > 12 ? 1.7 : 0; if (cat.slept > 12) cat.urge = 1; cat.slept = 0; }
      else cat.wait = cat.shy > 0 ? 5 : 3;
    }
    // (you hold her ball, and have gone round her: she gets up, and turns to you)
    if (cat.heeds && cat.mode === "rest" && Math.abs(catOff(Math.atan2(dz, dx), cat.a)) > 0.35) { cat.mode = "rise"; cat.path = []; cat.bowT = 0; }
  } else if (cat.mode === "rise") {                                           // getting to her feet; after a sleep she stretches first
    if ((cat.tour || cat.hurry || cat.fast) && !cat.warm) cat.bowT = 0;      // (warm: before a dunk she is told to stretch, whatever her hurry)
    if (cat.wash > 0) { cat.wash = Math.max(cat.wash, WASH - 0.35) + dt; cat.hold = 0; if (cat.wash >= WASH) cat.wash = 0; }
    if (cat.sit + cat.lie + cat.nap < (cat.warm ? 0.12 : cat.hurry ? 0.5 : cat.tour ? 0.3 : 0.04) && cat.wash === 0) {
      if (cat.bowT > 0) { cat.bowT -= dt; bowTo = cat.bowT > 0.45 ? 1 : 0; look = { yaw: 0, nod: 0.12 }; }
      if (cat.bowT <= 0 && cat.bow < 0.25) { cat.mode = "go"; cat.leg = null; cat.warm = false; }       // (showing you round, she is up and off in one movement)
    }
  } else if (cat.mode === "rub") {
    // Once round your legs, close, leaning on them, her tail over your boots; and back to where she can see your face.
    const r = cat.rub, d = catRound(r, r.s + 0.01), c = catRound(r, r.s), left = r.long - r.s;
    const wanted = cat.tour || cat.called || talking || mark;                    // (something else is up: she finishes the round, but at a trot)
    if (cat.still < 0.05) { cat.rub = null; cat.mode = "go"; cat.place = "here"; CAT_PLACES.here.at = [cat.x, 0, cat.z]; cat.leg = null; cat.path = []; }
    else {
      cat.speed += ((wanted ? 1.0 : 0.46) * Math.min(1, 0.25 + left * 3) - cat.speed) * Math.min(1, dt * 4);
      r.s = Math.min(r.long, r.s + cat.speed * dt); cat.x = c[0]; cat.z = c[1];
      cat.a = catTurn(cat.a, Math.atan2(d[1] - c[1], d[0] - c[0]), dt * 4.5);
      gaitTo = 0.9; catGoes(cat, cat.speed * dt); hookTo = 1;
      const close = Math.min(1, Math.min(r.s - 0.15, left - 0.15) * 5); leanTo = 0.26 * r.side * Math.max(0, close);
      look = { yaw: 0.5 * r.side * Math.max(0, close), nod: 0.25 };
      if (left < 0.004) { cat.rub = null; cat.mode = "go"; cat.leg = null; cat.path = []; }
    }
  } else if (cat.mode === "play") {                                           // after her wool: see catGame, at the end of this file
    const g = catGame(cat, dt, you, random);
    sitTo = g.sit || 0; lieTo = g.lie || 0; stalkTo = g.stalk || 0; gaitTo = g.gait || 0; look = g.look || null;
  } else if (cat.mode === "go") {
    // you have taken the seat she was making for: she thinks better of it, and stops at the next place on her way
    const end = cat.path.length ? cat.path[cat.path.length - 1][0] : (cat.leg ? cat.leg.to : cat.place);
    if (taken && CAT_PLACES[end].seat === taken) {
      cat.path = [];
      if (cat.leg && CAT_PLACES[cat.leg.to].seat === taken && cat.leg.t === 0) cat.leg = null;
    }
    if (CAT_PLACES[end].lap && !seated) {                                    // (your lap, and you have got up: the same)
      cat.path = [];
      if (cat.leg && CAT_PLACES[cat.leg.to].lap && cat.leg.t === 0) cat.leg = null;
    }
    const off = (to) => catOff(to, cat.a);
    // You have stepped into the next stretch of her way since she chose it: she goes round you. Where there is no room for
    // that she stands before you, and soon thinks of somewhere else to go. `inWay` tells the room which of the two it is
    // ("round", "barred"), so that she can say something; asked: for as many seconds as the room gives it, she waits for you to move.
    let held = false;
    if (!cat.leg && cat.path.length && cat.path[0][0] !== "you" && !CAT_PLACES[cat.path[0][0]].lap && !here.lap && catThrough([cat.x, cat.y, cat.z], CAT_PLACES[cat.path[0][0]].at, you, catNear(cat.place, cat.path[0][0]))) {
      // (looked for anew when you have moved, or after half a second: not in every picture)
      // (somebody who is walking by is soon gone: for a moment she only stops)
      const passing = cat.still < 0.25 && (cat.heldFor || 0) < 0.9, tired = cat.tries >= ROUNDS && (!cat.tour || cat.free);
      const again = !passing && !tired && (!cat.lookedAt || Math.hypot(you.x - cat.lookedAt[0], you.z - cat.lookedAt[1]) > 0.05 || cat.heldFor - cat.lookedAt[2] > 0.5);
      const round = again ? catRounds(cat, cat.place, cat.path, you) : null;
      if (again) cat.lookedAt = [you.x, you.z, cat.heldFor || 0];
      if (round) { cat.path = round; cat.tries += 1; catSays(cat, "round"); }
      else {
        if (!passing && !tired) catSays(cat, "barred");
        held = true; look = { at: eyes }; cat.barred = true; cat.speed = 0; cat.heldFor = (cat.heldFor || 0) + dt;
        if (cat.heldFor > (cat.asked || (tired && !passing ? 0.4 : 1.0)) && (!cat.tour || cat.free)) { catGivesUp(cat); held = false; }
      }
    }
    if (!held) { cat.heldFor = 0; cat.lookedAt = null; if ((cat.leg || cat.path.length) && !(cat.leg && cat.leg.stuck > 0)) { cat.barred = false; cat.asked = 0; } }
    if (!cat.leg && !held) {
      const next = cat.path.shift();
      if (!next) {
        // She is there. She turns the way she likes to face from here, stepping round, and only then settles.
        // (Showing you round, she turns to you instead. Come to greet you, she goes once round your legs first.)
        // (Before the leather she sits: on her feet her nose would be in it. Sitting she turns to it and from it.)
        const p = CAT_PLACES[cat.place], before = p.claws !== undefined && Math.cos(off(p.claws)) > 0.1;
        if (before && !cat.path.length) sitTo = 1;
        if (CAT_DOES.rub && cat.greet && cat.place === "you" && !cat.tour && !talking && cat.still > 1 && !(you.sit > 0.1) && !(you.y > 0) && !cat.rubbed) { cat.rubbed = true; cat.rub = catRoundYou(cat, you); if (cat.rub) { cat.mode = "rub"; cat.speed *= 0.5; } }
        // (On the desk's chair, when she has a mind to, she sees to its leather first: up on her hind legs, one paw after
        // the other. The wool in your hand, or a treat, and she lets go of it at once.)
        else if (p.claws !== undefined && !cat.clawed && (!talking || cat.bout) && !cat.tour && !cat.called && !mark && taken !== p.seat) {
          if (!cat.bout) { if (cat.urge > 0 || random() < 0.35) cat.bout = clawBout(random); else cat.clawed = true; cat.urge = 0; }
          else if (cat.claw === 0 && Math.abs(off(p.claws)) > 0.04) { if (!before || cat.sit > 0.85) cat.a = catTurn(cat.a, p.claws, dt * 3.0); gaitTo = 0.5; cat.phase += dt * 8; cat.speed = 0; }
          else {
            const b = cat.bout; cat.speed = 0; clawTo = 1; cat.clawT += dt;
            const at = cat.clawT, up = at > b.stop - 0.15 && at < b.stopped + 0.9, eyesOn = at > b.stop - 0.05 && (b.seen || at < b.stopped + 0.45);
            peekTo = up ? 1 : 0.35;
            look = eyesOn ? { at: eyes } : b.stretch && at > b.stretch ? { yaw: 0, nod: 0.62 } : { yaw: 0.16 * Math.sin(cat.t * 1.1), nod: 0.34 };
            if (!b.seen && at > 0.8 && apart < 1.35 && pace > 0.35) clawSeen(cat);                 // (you come up to her)
            if (at >= b.end) { cat.clawed = true; cat.leaves = !b.stretch; }
          }
        }
        else if (cat.claw > 0.05) cat.speed = 0;                                                // (down on all fours again before anything else)
        // (at your feet she turns to you; and wherever she is when you are about to throw her the ball)
        else if ((cat.heeds || cat.place === "you" && !cat.tour) && Math.abs(off(Math.atan2(dz, dx))) > 0.10) { cat.a = catTurn(cat.a, Math.atan2(dz, dx), dt * 3.4); gaitTo = 0.5; cat.phase += dt * 7; cat.speed = 0; }
        else if (p.face !== undefined && !talking && (!cat.tour || cat.place === "toyA" || cat.place === "toyB") && Math.abs(off(p.face)) > 0.04) { cat.a = catTurn(cat.a, p.face, dt * (mark ? 5.5 : 3.0)); gaitTo = 0.5; cat.phase += dt * 8; cat.speed = 0; if (mark) look = { at: mark }; }
        else {
          cat.mode = "rest"; cat.speed = 0; cat.hurry = false; cat.rubbed = false; cat.restT = 0; cat.slowIn = Math.min(cat.slowIn, 1.2);
          if (cat.greet) { cat.greet = false; if (random() < 0.6) { cat.voice = random() < 0.5 ? "trill" : "meow"; if (cat.voice === "meow") cat.meow = 0.8; } cat.voiceIn = Math.max(cat.voiceIn, 40); }   // she has come to you, and says so
          cat.pose = p.rest && !talking && !cat.tour ? p.rest[Math.floor(random() * p.rest.length)] : cat.tour && mark ? "stand" : "sit";
          cat.wait = (p.high ? 35 : 18) + random() * (p.high ? 70 : 30);          // she is a cat: mostly she rests
          if (cat.leaves) { cat.leaves = false; cat.pose = "sit"; cat.wait = 0.5; }                  // (down, and away: she was never here)
        }
      } else {
        const to = CAT_PLACES[next[0]].at;
        const fall = next[1] === "fall";
        cat.clawT = 0; cat.clawed = false; cat.bout = null; cat.leaves = false;
        cat.leg = { to: next[0], how: fall ? "jump" : next[1], from: [cat.x, cat.y, cat.z], at: to, t: 0, turned: fall, quick: fall, heavy: fall && !!CAT_PLACES[cat.place].top,
                    far: Math.hypot(to[0] - cat.x, to[2] - cat.z), rise: to[1] - cat.y, over: Math.max(CAT_PLACES[next[0]].over || 0, CAT_PLACES[cat.place].over || 0) };
      }
    }
    if (cat.leg) {
      const g = cat.leg, want = Math.atan2(g.at[2] - cat.z, g.at[0] - cat.x), err = off(want);
      if (g.how === "walk") {
        // A walk. She goes the way she is facing and turns as she goes, so a change of direction is a curve,
        // not a spin on the spot; she picks up speed from a stand, passes through the places on her way without
        // stopping, and slows into the last one.
        const left = Math.hypot(g.at[0] - cat.x, g.at[2] - cat.z);
        const runs = !!cat.dunks && !!DUNKS[cat.dunks].dives && cat.path.length > 0 && cat.path[0][1] === "jump";      // (her run-up to the chair: at a gallop)
        const last = cat.path.length === 0 || (cat.path[0][1] !== "walk" && !cat.fast);       // (running, she takes a jump out of her stride)
        cat.a = catTurn(cat.a, want, dt * (1.5 + 1.3 * Math.min(1, Math.abs(err))) * (mark ? 1.7 : runs ? 3 : 1));
        const facing = Math.max(0.10, 1 - Math.abs(err) / 1.1);
        let paceTo = (cat.y > 1 ? 0.38 : 0.58) * (cat.fast ? 2.4 : cat.tour ? 2.2 : 1) * facing * (last ? Math.min(1, 0.25 + left * 3.2) : 1);
        // You have stepped in front of her: she stops short of you, and then goes round from where she stands.
        const ux = you.x - cat.x, uz = you.z - cat.z, ud = Math.hypot(ux, uz);
        let turned = false;
        if (mark) look = { at: mark }; else if (cat.greet && ud < 2.2) look = { at: eyes };
        if (cat.y < 0.02 && g.to !== "you" && ud < 0.6 && ud > 1e-4 && (ux * Math.cos(cat.a) + uz * Math.sin(cat.a)) / ud > 0.3 && catThrough([cat.x, 0, cat.z], g.at, you, catNear(cat.place, g.to))) {
          paceTo = 0; cat.speed *= Math.max(0, 1 - dt * 14); look = { at: eyes };
          g.held = (g.held || 0) + dt; g.stuck = (g.stuck || 0) + dt;
          const passing = cat.still < 0.25 && g.stuck < 0.9, tired = cat.tries >= ROUNDS && (!cat.tour || cat.free);
          if (!passing && g.held > (g.looked ? 0.4 : 0.15)) {
            g.held = 0; g.looked = true;
            CAT_PLACES.here.at = [cat.x, 0, cat.z];
            const round = tired ? null : catRounds(cat, "here", [[g.to, "walk"]].concat(cat.path), you);
            if (round) { cat.place = "here"; cat.leg = null; cat.path = round; turned = true; cat.tries += 1; catSays(cat, "round"); }
            else if (g.stuck > (cat.asked || (tired ? 0.4 : 1.0)) && (!cat.tour || cat.free)) { cat.place = "here"; catGivesUp(cat); turned = true; }      // (no way round: she sits down in front of you, and thinks of somewhere else to go)
            else { if (!tired) catSays(cat, "barred"); cat.barred = true; }
          }
        } else g.stuck = 0;
        if (runs && paceTo > 0) paceTo = 2.6 * facing;
        cat.speed += (paceTo - cat.speed) * Math.min(1, dt * (mark ? 6 : runs ? 5 : 3.5));
        const go = Math.min(left, cat.speed * dt), near = Math.min(1, left / 0.18);
        let dx = Math.cos(cat.a) * near + (left > 1e-5 ? (g.at[0] - cat.x) / left : 0) * (1 - near);
        let dz = Math.sin(cat.a) * near + (left > 1e-5 ? (g.at[2] - cat.z) / left : 0) * (1 - near);
        const dl = Math.hypot(dx, dz) || 1;
        cat.x += dx / dl * go; cat.z += dz / dl * go;
        catGoes(cat, go); gaitTo = Math.min(1, 0.35 + cat.speed / 0.4);
        if (runs || cat.dunks && cat.gallop) { cat.gallop = runs ? smooth01((cat.speed - 0.7) / 0.7) : 0; cat.bound = ((cat.bound || 0) + go * 2 * Math.PI / 0.72) % (2 * Math.PI); cat.y = 0.030 * cat.gallop * Math.max(0, Math.sin(cat.bound)); }
        if (!turned && left - go < (last ? 0.005 : 0.08)) { if (last) { cat.x = g.at[0]; cat.z = g.at[2]; } cat.place = g.to; cat.leg = null; }
      } else if (!g.turned && cat.dunks && DUNKS[cat.dunks].dives && CAT_PLACES[g.to].top) { g.turned = true;      // (off the chair she turns in the air, over its back)
      } else if (!g.turned) {                                                 // a jump: first she squares up to it, stepping round, and looks where she will land
        cat.a = catTurn(cat.a, want, dt * (cat.gallop ? 14 : cat.fast ? 6.5 : cat.hurry ? 4.5 : 1.4 + 1.5 * Math.min(1, Math.abs(err)))); gaitTo = 0.5; cat.phase += dt * 8; cat.speed = 0; look = { at: g.at };
        if (Math.abs(off(want)) < 0.03) g.turned = true;
      } else if (cat.dunks && CAT_PLACES[g.to].top) {                         // the leap of a dunk: thrown, and at the ring something to hold
        if (DUNKS[cat.dunks].dives) { diveStep(cat, g, dt); look = null; }
        else {
        if (!g.slam) g.slam = slamPlan(cat, g);
        const s = g.slam;
        g.t += dt; look = { at: [RIM.x, RIM.y + 0.08, RIM.z] };
        if (s.hung >= 0) {                                           // she hangs from the rim by her forepaws, and what is left of her leap swings her under it
          s.hung += dt; look = null;
          const p = slamAt(s, s.hung);
          cat.x = p[0]; cat.y = p[1]; cat.z = p[2]; cat.pitch = p[3]; cat.a = s.a; cat.air = 1; cat.sit = 0; slamPaws(cat, s, 1);
          if (s.hung >= s.hold) { cat.leg = null; cat.dunks = null; }                // (at the far end of her swing, where for a moment nothing of her moves, she lets go)
        } else if (g.t < SLAM_CROUCH) { cat.sit = catEase(cat.sit, 0.5, 11, dt); cat.land = 0.9 * smooth01(g.t / 0.14) / (1 - Math.min(0.5, dt * 7)); cat.a = catTurn(cat.a, s.a, dt * 4); }      // she gathers herself, pressed down like a spring (land: as after a landing; what is taken off it below is put on here)
        else {
          const t = Math.min(s.T, g.t - SLAM_CROUCH), u = t / s.T, vy = s.v0 - LEAP_G * t;
          g.u = u;
          cat.x = g.from[0] + (s.at[0] - g.from[0]) * u; cat.z = g.from[2] + (s.at[2] - g.from[2]) * u; cat.y = g.from[1] + s.v0 * t - 0.5 * LEAP_G * t * t;
          // (a dunk with a turn: once round herself on the way up, and done before her paws come to the rim)
          if (cat.leapSpin) cat.a = s.a + 2 * Math.PI * smooth01((u - LEAP_TURN[0]) / (LEAP_TURN[1] - LEAP_TURN[0])); else cat.a = catTurn(cat.a, s.a, dt * 4);
          // she lies along the way she is thrown, and comes to the ring as she will hold it
          const near = smooth01((u - 0.60) / 0.30), along = Math.max(-1.0, Math.min(1.2, Math.atan2(vy, s.far / s.T) * 0.85));
          cat.pitch = catEase(cat.pitch, along + (s.at[3] - along) * near, 16 + 14 * near, dt);
          cat.air = smooth01(t / 0.09); cat.sit = catEase(cat.sit, 0, 16, dt);
          slamPaws(cat, s, smooth01((u - (cat.leapSpin ? 0.84 : 0.62)) / (cat.leapSpin ? 0.16 : 0.32)));
          if (u >= 1) { cat.x = s.at[0]; cat.y = s.at[1]; cat.z = s.at[2]; cat.pitch = s.at[3]; cat.a = s.a; cat.leapSpin = 0; cat.place = g.to; s.hung = 0; slamPaws(cat, s, 1); }      // her paws are on the rim: the ball goes in
        }
        }
      } else {                                                                // then she gathers herself, and goes
        if (cat.gallop) { cat.gallop = 0; g.from[1] = 0; g.dash = true; }
        const crouch = g.quick ? 0 : g.dash ? 0.04 : cat.fast ? 0.10 : cat.hurry ? 0.14 : 0.36, time = g.heavy ? Math.sqrt(2 * Math.abs(g.rise) / LEAP_G) : 0.34 + 0.13 * Math.abs(g.rise) + 0.16 * g.far, drops = g.rise < -0.3 && !g.quick;
        g.t += dt; look = { at: [g.at[0], g.at[1] + 0.12, g.at[2]] };
        if (g.t < crouch) { if (drops) stalkTo = 0.6; else { sitTo = 0.42; cat.sit = catEase(cat.sit, 0.42, 9, dt); } }
        else {
          const u = Math.min(1, (g.t - crouch) / time), arc = g.heavy ? 0 : (g.rise > 0 ? 0.10 + 0.10 * g.far : 0.06 + 0.14 * g.far) + g.over;      // (let go of the rim she only falls)
          g.u = u;
          const yOf = (v) => g.from[1] + g.rise * (g.rise > 0 ? 1 - (1 - v) * (1 - v) : v * v) + arc * 4 * v * (1 - v);
          cat.x = g.from[0] + (g.at[0] - g.from[0]) * u; cat.z = g.from[2] + (g.at[2] - g.from[2]) * u; cat.y = yOf(u);
          // she stretches out, and gathers again to land; coming down she stays stretched, front paws first
          // (in a hurry, and another jump to come: she turns to it in the air, lands facing it, and is off again)
          if (cat.fast && u > 0.25 && cat.path.length && cat.path[0][1] === "jump" && !(cat.dunks && DUNKS[cat.dunks].dives)) { const n = CAT_PLACES[cat.path[0][0]].at; cat.a = catTurn(cat.a, Math.atan2(n[2] - g.at[2], n[0] - g.at[0]), dt * 6.5); }
          cat.air = g.heavy && u < 0.5 ? 1 : drops && u > 0.5 ? 1 - 0.40 * (u - 0.5) * 2 : Math.sin(Math.PI * u); cat.sit = catEase(cat.sit, u > 0.72 && !drops ? 0.30 : 0, 12, dt);
          const slope = (yOf(Math.min(1, u + 0.02)) - yOf(Math.max(0, u - 0.02))) / (0.04 * Math.max(0.2, g.far));
          if (g.heavy && cat.paws) { const w = cat.paws[0][3] - dt * 7; if (w <= 0 || u >= 1) cat.paws = null; else cat.paws[0][3] = cat.paws[1][3] = w; }      // (her forelegs come down from the rim)
          if (g.heavy) cat.pitch = catEase(cat.pitch, 1.15 * Math.pow(1 - u, 1.6), 16, dt);                   // (from the rim she falls upright, the door before her nose, and comes level as she nears the floor)
          else cat.pitch = catEase(cat.pitch, Math.max(-0.9, Math.min(0.9, Math.atan(slope) * 0.75)) * (drops && u > 0.5 ? 1 - 0.95 * (u - 0.5) : Math.sin(Math.PI * u)) * (g.quick ? 0.45 : 1), 14, dt);    // (a fall: she comes down nearly level, feet first)
          if (u >= 1) { cat.x = g.at[0]; cat.y = g.at[1]; cat.z = g.at[2]; if (!drops) cat.air = 0; cat.land = drops || g.heavy ? 1 : 0.35; cat.place = g.to; cat.leg = null; if (g.rise > 0.3 && !talking && random() < 0.15) cat.voice = "trill"; }   // she lands low, and straightens (and may say so)
        }
      }
    }
  }
  const flies = cat.mode === "play" && !!cat.game && cat.game.flies, going = flies || (cat.mode === "go" && cat.leg && cat.leg.how === "jump" && cat.leg.turned);
  if (!going) { cat.sit = catEase(cat.sit, sitTo, cat.hurry ? 9 : 4.2, dt); cat.lie = catEase(cat.lie, lieTo, cat.hurry ? 8 : 3.4, dt); cat.air = catEase(cat.air, 0, 9, dt); }
  cat.gait = catEase(cat.gait, gaitTo, 5, dt);
  if (!flies && !(cat.mode === "go" && cat.leg && cat.leg.how === "jump")) cat.pitch = catEase(cat.pitch, 0, 10, dt);
  if (gaitTo === 0 && cat.gait === 0) cat.phase = HALF;                       // at a stand, all four paws down
  cat.stalk = catEase(cat.stalk, stalkTo, 8, dt); cat.wiggle = catEase(cat.wiggle, stalkTo && cat.crouch < 0.6 ? 1 : 0, 8, dt);
  cat.eat = catEase(cat.eat, eatTo, eatTo ? 5 : 6, dt);
  cat.nap += Math.max(-dt * 2.6, Math.min(dt * 0.36, napTo - cat.nap));
  cat.claw = catEase(cat.claw, clawTo, clawTo ? 4.5 : 6, dt); cat.peek = clawTo || cat.claw > 0.05 ? catEase(cat.peek, peekTo, 7, dt) : 0;
  cat.bow = catEase(cat.bow, bowTo, 6, dt); cat.land = catEase(cat.land, 0, 7, dt);
  cat.round = catEase(cat.round, sitTo || lieTo || (cat.mode === "rest" && cat.sit + cat.lie > 0.5) ? 1 : 0, 2.8, dt);
  cat.lean = catEase(cat.lean, leanTo, 5, dt); cat.hook = catEase(cat.hook, hookTo, 4, dt);
  cat.caught = catEase(cat.caught, cat.hold > 0 || (cat.wash > WASH - 0.5 && cat.caught > 0.5) ? 1 : 0, 12, dt);
  cat.proud = catEase(cat.proud, mark || cat.fast && !cat.tour ? 0 : cat.greet || cat.tour || cat.mode === "rub" || cat.petted > 0 ? 1 : 0.22, 3, dt);
  // her stroke: she answers your hand with her head and her ears
  const p = cat.petted || 0; cat.petAmount = p > 0 ? smooth01((p - 0.12) / 0.14) * (1 - smooth01((p - 0.80) / 0.17)) : 0;
  catLooks(cat, dt, look);
  cat.hang = catEase(cat.hang, cat.mode === "rest" && here.hang ? 1 : 0, 3, dt);
  if (cat.act) { cat.actT += dt; if (cat.actT > 1.3) { cat.act = ""; cat.actT = 0; } }
  // her breath, her ears
  cat.breath = (cat.breath + dt * (cat.nap > 0.5 ? 1.75 : cat.speed > 0.9 ? 5.5 : 2.7)) % (2 * Math.PI);
  cat.earIn -= dt; if (cat.earIn < -0.16) { cat.earIn = 2.5 + random() * 7; cat.earSide = random() < 0.5; }
  const flick = cat.earIn < 0 ? 0.55 : 0, ears = 0.42 * cat.petAmount + 0.16 * cat.stalk + 0.30 * cat.nap + (cat.act === "away" || cat.act === "duck" || clawTo && cat.bout.seen ? 0.35 : 0);
  cat.earR = catEase(cat.earR, ears + (cat.earSide ? flick : 0), 16, dt); cat.earL = catEase(cat.earL, ears + (cat.earSide ? 0 : flick), 16, dt);
  // Her eyes: a blink now and then; shut when she sleeps; half closed, from both sides, while she purrs; and slowly
  // shut and open again when she likes you.
  cat.blinkIn -= dt; if (cat.slow > 0) cat.slow -= dt;
  const slow = cat.slow > 0.62;
  const bliss = clawTo && cat.bout.stretch && cat.clawT > cat.bout.stretch + 0.15 && cat.clawT < cat.bout.stretch + 1.10;          // (the long stretch at the end)
  const shut = cat.nap > 0.55 || bliss ? 1 : slow ? 1 : cat.purr > 0 ? 0.62 : (cat.blinkIn < 0 && cat.blinkIn > -0.16 ? 1 : 0);
  if (cat.blinkIn < -0.16) cat.blinkIn = 2.5 + random() * 5;
  cat.happy = catEase(cat.happy, cat.purr > 0 || cat.slow > 0 || cat.nap > 0.3 ? 1 : 0, cat.blink > 0.05 && cat.happy > 0.5 ? 1 : 12, dt);
  cat.blink = catEase(cat.blink, shut, cat.nap > 0.3 || cat.slow > 0 ? 5 : 22, dt);
  cat.wide = catEase(cat.wide, cat.stalk > 0.3 || cat.crouch > 0 ? 0.98 : mark ? 0.82 : cat.place === "sill" ? 0.22 : cat.purr > 0 ? 0.55 : 0.42, 3, dt);      // (a cat after something is all pupil)
  // her mouth, while she speaks: open and shut in syllables, with a breath between phrases
  // Her own voice, when she is settled: a meow more often than not, or a trill, or three of them. About once a minute.
  // (cat.voice is for the room to take and play; her mouth opens for a meow. cat.says: her words are out just now,
  // walking or sitting; the room sets it. Without it her mouth goes while she sits and has something to say.)
  cat.voiceIn -= dt;
  if (cat.voiceIn <= 0 && cat.mode === "rest" && !talking && cat.purr <= 0) {
    const r = random();
    cat.voice = r < 0.24 ? "trill" : r < 0.40 ? "chirrup" : "meow";
    cat.voiceIn = 45 + random() * 70;
    if (cat.voice === "meow") cat.meow = 0.8;
  }
  if (cat.meow > 0) cat.meow -= dt;
  const says = cat.says === undefined ? talking && cat.mode === "rest" && cat.sit > 0.8 : cat.says;
  cat.sayT = says ? (cat.sayT || 0) + dt : 0;                                 // (counted from her first word, so that her mouth opens with it)
  const say = says ? Math.max(0, Math.sin(cat.sayT * 13)) * (Math.sin(cat.sayT * 2.3) > -0.55 ? 1 : 0)
            : cat.meow > 0 ? Math.sin(Math.PI * Math.min(1, cat.meow / 0.8)) : clawTo && cat.bout.stretch && cat.clawT > cat.bout.stretch + 0.25 ? 0.95 * Math.sin(Math.PI * Math.min(1, (cat.clawT - cat.bout.stretch - 0.25) / 0.85)) : cat.wash > 0.4 && !cat.hold ? 0.30 : cat.eat > 0.7 ? 0.35 + 0.35 * Math.sin(cat.t * 14) : 0;
  cat.mouth = catEase(cat.mouth, say, 30, dt);
  const now = [cat.x, cat.y, cat.z, cat.a, cat.sit, cat.lie, cat.phase, cat.head, cat.air, cat.gait, cat.pitch, cat.blink, cat.hang, cat.mouth, cat.nod, cat.tilt, cat.stalk, cat.eat, cat.nap, cat.bow, cat.land, cat.wash, cat.lean, cat.proud, cat.petAmount, cat.claw, cat.clawT];
  cat.moved = (cat.mode === "play" && cat.game.do !== "wait") || now.some((v, i) => Math.abs(v - was[i]) > 1e-5);          // (in the game her paws and her behind go while she stands)
  CAT_TARGET[2] = [cat.x - 0.20, cat.y, cat.z - 0.20, cat.x + 0.20, cat.y + 0.36, cat.z + 0.20];
  return cat.moved;
}
// so far along: her stride goes on by as much as her paws take her
function catGoes(cat, far) { const g = catStride(cat.speed); cat.phase += far * 2 * Math.PI * g.down / (2 * g.reach * Math.max(0.45, cat.gait)); }
// Her head, toward what she looks at: quick, as a cat's is, and then still. As far round as it goes, and up and
// down; what is behind her she does not look at.
function catLooks(cat, dt, look) {
  let yaw = 0, nod = 0, tilt = 0;
  if (look && look.at) {
    const h = cat.headAt && Math.hypot(cat.headAt[0] - cat.x, cat.headAt[2] - cat.z) < 0.4 ? cat.headAt : catFace(cat), dx = look.at[0] - h[0], dy = look.at[1] - h[1], dz = look.at[2] - h[2];
    const to = catOff(Math.atan2(dz, dx), cat.a);
    if (Math.abs(to) < (Math.abs(cat.head) > 0.6 ? 2.7 : 2.3)) yaw = Math.max(-1.30, Math.min(1.30, to));
    nod = Math.max(-0.75, Math.min(0.62, Math.atan2(dy, Math.max(0.12, Math.hypot(dx, dz))) - cat.pitch));
    if (cat.act === "push") { nod += 0.12; tilt = 0.22 * Math.sin(cat.t * 5); }
  } else if (look) { yaw = look.yaw; nod = look.nod; }
  const r = Math.abs(yaw - cat.head) + Math.abs(nod - cat.nod) > 0.5 ? 7.5 : 5.5;
  cat.head = catEase(cat.head, yaw, r, dt); cat.nod = catEase(cat.nod, nod, r, dt); cat.tilt = catEase(cat.tilt, tilt, 5, dt);
}
// Once round your legs: an oval round your boots (they stand a little ahead of you), begun and ended where she
// stands before you. Null where furniture leaves no room for it.
function catRoundYou(cat, you) {
  const fx = -Math.sin(you.yaw || 0), fz = -Math.cos(you.yaw || 0), c = [you.x + fx * 0.12, you.z + fz * 0.12];
  for (const side of [1, -1]) {
    const r = { c: c, f: [fx, fz], side: side, s: 0, long: 0, pts: [[cat.x, cat.z]], at: [0] }, a0 = Math.atan2(cat.z - c[1], cat.x - c[0]);
    for (let i = 3; i <= 45; i++) {
      const a = a0 + side * i / 48 * 2 * Math.PI, ca = Math.cos(a), sa = Math.sin(a), f = ca * fx + sa * fz, x = 1 / Math.sqrt(f * f / (0.31 * 0.31) + (1 - f * f) / (0.265 * 0.265));
      r.pts.push([c[0] + ca * x, c[1] + sa * x]);
    }
    r.pts.push([cat.x, cat.z]);
    let ok = true;
    for (let i = 1; i < r.pts.length && ok; i++) { const p = r.pts[i - 1], q = r.pts[i]; r.long += Math.hypot(q[0] - p[0], q[1] - p[1]); r.at.push(r.long); ok = catClear(p[0], p[1], q[0], q[1]); }
    if (ok) return r;
  }
  return null;
}
function catRound(r, s) {
  s = Math.max(0, Math.min(r.long, s));
  let i = 1; while (i < r.at.length - 1 && r.at[i] < s) i++;
  const k = (s - r.at[i - 1]) / Math.max(1e-6, r.at[i] - r.at[i - 1]), p = r.pts[i - 1], q = r.pts[i];
  return [p[0] + (q[0] - p[0]) * k, p[1] + (q[1] - p[1]) * k];
}
// --- her bones ------------------------------------------------------------------------------------------
// How she holds herself: the places of her joints, in her own frame (x to her nose, y up, z to her right).
// They are worked out here, once for each picture, and handed to the shader ready made (it used to do this
// again for every point of her). Everything she does is a mix of a few poses: standing, sitting, lying, and
// on top of those stalking, eating, asleep, stretching, in the air; then her stride, her breath, a paw
// raised to be washed.
// A pose: ribs, hips, head, belly; then one side's shoulder, elbow, forepaw, hip joint, knee, hock, hind paw.
const catPoseOf = (trunk, right, left) => trunk.concat(right, left || right.map((v, i) => (i % 3 === 2 ? -v : v)));
const CAT_STAND = catPoseOf([0.085, 0.212, 0, -0.112, 0.216, 0, 0.186, 0.296, 0, -0.0135, 0.204, 0],
  [0.098, 0.184, 0.034, 0.086, 0.128, 0.036, 0.098, 0.014, 0.036, -0.118, 0.204, 0.038, -0.078, 0.132, 0.044, -0.152, 0.088, 0.042, -0.136, 0.014, 0.042]);
const CAT_SIT = catPoseOf([0.036, 0.186, 0, -0.070, 0.084, 0, 0.082, 0.306, 0, -0.017, 0.147, 0],
  [0.070, 0.150, 0.031, 0.088, 0.096, 0.030, 0.096, 0.016, 0.029, -0.078, 0.086, 0.044, 0.008, 0.080, 0.060, -0.046, 0.026, 0.058, 0.030, 0.016, 0.054]);
const CAT_LIE = catPoseOf([0.080, 0.084, 0, -0.104, 0.080, 0, 0.168, 0.154, 0, -0.012, 0.068, 0],
  [0.092, 0.070, 0.040, 0.062, 0.034, 0.048, 0.160, 0.016, 0.036, -0.108, 0.070, 0.048, -0.040, 0.058, 0.068, -0.112, 0.026, 0.064, -0.048, 0.016, 0.062]);
const CAT_STALK = catPoseOf([0.085, 0.098, 0, -0.108, 0.160, 0, 0.206, 0.128, 0, -0.012, 0.124, 0],      // flat: chest on the floor, head low and forward, only the rear is up
  [0.098, 0.080, 0.042, 0.050, 0.078, 0.056, 0.112, 0.014, 0.038, -0.114, 0.150, 0.042, -0.056, 0.092, 0.056, -0.136, 0.062, 0.050, -0.100, 0.014, 0.048]);
const CAT_EAT = catPoseOf([0.080, 0.136, 0, -0.112, 0.200, 0, 0.202, 0.078, 0, -0.014, 0.166, 0],        // at a crumb on the floor: her chest goes down between her elbows, her paws are behind her chin
  [0.090, 0.112, 0.042, 0.048, 0.082, 0.056, 0.082, 0.014, 0.042, -0.118, 0.188, 0.040, -0.072, 0.120, 0.046, -0.150, 0.082, 0.043, -0.132, 0.014, 0.043]);
const CAT_BOWL = catPoseOf([0.080, 0.114, 0, -0.100, 0.104, 0, 0.224, 0.134, 0, -0.012, 0.102, 0],       // at a bowl: down on all fours, her head over the rim
  [0.090, 0.094, 0.040, 0.050, 0.062, 0.054, 0.090, 0.015, 0.038, -0.106, 0.096, 0.046, -0.044, 0.076, 0.066, -0.116, 0.036, 0.058, -0.066, 0.014, 0.056]);
const CAT_NAP = catPoseOf([0.078, 0.080, 0, -0.104, 0.078, 0, 0.152, 0.064, 0, -0.012, 0.066, 0],        // her chin on her paws
  [0.090, 0.064, 0.040, 0.060, 0.032, 0.050, 0.150, 0.015, 0.027, -0.108, 0.070, 0.048, -0.040, 0.058, 0.068, -0.112, 0.026, 0.064, -0.048, 0.016, 0.062]);
const CAT_BOW = catPoseOf([0.094, 0.112, 0, -0.106, 0.234, 0, 0.190, 0.160, 0, -0.008, 0.172, 0],        // the stretch: elbows down, rump up
  [0.108, 0.092, 0.038, 0.116, 0.032, 0.044, 0.204, 0.014, 0.038, -0.112, 0.222, 0.038, -0.082, 0.146, 0.044, -0.142, 0.090, 0.042, -0.128, 0.014, 0.042]);
// Up on her hind legs, her forepaws on the leather: the back of the desk's chair leans away from her, so far ahead of
// her at a height (as the shader draws it).
export const clawWall = (y) => 0.092 + 0.194 * y;
const CAT_CLAW = catPoseOf([0.040, 0.268, 0, -0.082, 0.160, 0, 0.068, 0.368, 0, -0.028, 0.209, 0],
  [0.064, 0.252, 0.034, 0.110, 0.210, 0.044, 0.150, 0.330, 0.034, -0.088, 0.150, 0.042, -0.020, 0.112, 0.052, -0.098, 0.086, 0.046, -0.072, 0.014, 0.048]);
const CAT_PEEK = catPoseOf([0.050, 0.306, 0, -0.052, 0.174, 0, 0.076, 0.420, 0, -0.006, 0.239, 0],       // and as tall as she can: her eyes over the top of it
  [0.080, 0.293, 0.034, 0.122, 0.262, 0.044, 0.190, 0.402, 0.036, -0.060, 0.166, 0.042, -0.004, 0.118, 0.052, -0.088, 0.088, 0.046, -0.072, 0.014, 0.048]);
const CAT_CURL = catPoseOf([0.060, 0.068, -0.022, -0.070, 0.066, 0.040, 0.046, 0.058, 0.076, -0.024, 0.070, -0.038],   // asleep, rolled up: her nose by her hind feet
  [0.066, 0.056, 0.012, 0.050, 0.028, 0.034, 0.030, 0.016, 0.056, -0.058, 0.056, 0.066, -0.014, 0.046, 0.080, -0.030, 0.024, 0.098, 0.012, 0.016, 0.100],
  [0.070, 0.050, -0.010, 0.040, 0.024, 0.020, 0.012, 0.016, 0.044, -0.066, 0.050, 0.030, -0.020, 0.040, 0.044, -0.044, 0.020, 0.070, -0.006, 0.014, 0.084]);
// Her tail: seven equal pieces, each with a way to point, so that it swings from one shape to another at its
// full length and never folds up.
const CAT_TAIL = 0.043;
// (each piece: how far round to her right it points, 0 straight back; and how far up. Mixed as angles, so that on
// its way from one shape to the next her tail sweeps round, and never stands beside her like a stick)
const tailUp = (a) => a.map((d) => [0, d * Math.PI / 180]);
const tailRound = (a, dip) => a.map((d, i) => [d * Math.PI / 180, i < dip.length ? dip[i] : 0]);
const TAIL_UP = tailUp([14, 36, 56, 71, 82, 88, 92]), TAIL_EASY = tailUp([-22, -20, -8, 10, 30, 44, 52]), TAIL_STALK = tailUp([-34, -30, -16, -4, 2, 4, 6]);
const TAIL_BOW = tailUp([34, 58, 76, 88, 98, 108, 116]), TAIL_HOOK = tailUp([40, 66, 82, 94, 112, 142, 172]);
const TAIL_ROUND = tailRound([58, 98, 138, 166, 180, 190, 200], [-0.32, -0.24, -0.06]);
const TAIL_HANG = tailRound([84, 90, 90, 90, 90, 90, 90], [-0.58, -0.62, -0.72, -0.98, -1.30, -1.52, -1.571]);      // (over the round edge of the leather, and down)
const TAIL_CURL = tailRound([109, 144, 167, 189, 213, 234, 256], [-0.20, -0.08]);
// Her stride. Walking, a cat puts down left hind, left fore, right hind, right fore, a quarter apart; from
// about a metre a second she trots, opposite corners together. A paw on the floor stays where it is: how far
// she goes in one stride follows from how far she reaches.
export function catStride(speed) {
  const v = Math.max(0, speed), q = Math.max(0, Math.min(1, (v - 0.80) / 0.35)), trot = q * q * (3 - 2 * q);
  return { reach: 0.088 + 0.022 * Math.min(1, v / 1.2), down: 0.64 - 0.17 * trot, trot: trot };
}
const pawAt = (u, down) => {                                            // a paw through its stride: how far ahead (1) or behind (-1), how far off the floor
  u -= Math.floor(u);
  if (u < down) return [1 - 2 * u / down, 0];
  const v = (u - down) / (1 - down);
  return [-1 + 2 * v * v * (3 - 2 * v), Math.sin(Math.PI * v)];
};
const bP = new Array(54).fill(0), bO = new Array(192).fill(0), bT = [[0, 0], [0, 0], [0, 0], [0, 0], [0, 0], [0, 0], [0, 0]];
const bMix = (pose, w) => { if (w > 0) for (let i = 0; i < 54; i++) bP[i] += (pose[i] - bP[i]) * w; };
const bTail = (shape, w) => { if (w > 0) for (let i = 0; i < 7; i++) for (let k = 0; k < 2; k++) bT[i][k] += (shape[i][k] - bT[i][k]) * w; };
// the joint between two bones of these lengths, from a to b, bending toward `side` (1: forward, -1: back)
const bJoint = (ax, ay, bx, by, la, lb, side) => {
  let dx = bx - ax, dy = by - ay, d = Math.hypot(dx, dy); const most = (la + lb) * 0.999;
  if (d < 1e-5) return [ax, ay];
  dx /= d; dy /= d; d = Math.max(Math.abs(la - lb) + 0.001, Math.min(most, d));
  const k = (la * la - lb * lb + d * d) / (2 * d), h = Math.sqrt(Math.max(0, la * la - k * k));
  return [ax + dx * k - dy * h * side, ay + dy * k + dx * h * side];
};
// Washing: what her paw and her head do, w seconds into it. She licks, wipes it over her ear three times,
// licks, wipes twice.
function washAt(w) {
  const up = smooth01(w / 0.45) * (1 - smooth01((w - (WASH - 0.5)) / 0.5)), wipes = w > 2.2 && w < 4.45 ? (w - 2.2) / 0.75 : w > 5.4 && w < 6.9 ? (w - 5.4) / 0.75 : -1;
  const wipe = wipes < 0 ? 0 : Math.min(1, Math.min(w > 5 ? w - 5.4 : w - 2.2, w > 5 ? 6.9 - w : 4.45 - w) * 6), u = wipes < 0 ? 0 : wipes - Math.floor(wipes);
  return { up: up, wipe: wipe, over: 0.5 - 0.5 * Math.cos(2 * Math.PI * u), lick: Math.sin(2 * Math.PI * 2.9 * w) };
}
// Everything the shader is told about her: forty-eight fours of numbers, in the order it reads them (see
// catSkin in room.body.glsl). t: the room's clock, for what never stops (her breath, the end of her tail).
// Her Christmas hat. She has it on until the thirteenth of January is over, by this machine's own clock: from the fourteenth it is off for good.
export const HAT_OFF = [2027, 0, 14];
export const hatDay = (now) => now < new Date(HAT_OFF[0], HAT_OFF[1], HAT_OFF[2]);
// The end of it hangs from the bend of the cone (HAT_BEND, in her head's own frame) with a ball of wool on it: it falls
// as a thing on a thread falls, the felt pulls it back a little to where it lay, and it lies against her head and not in it.
const HAT_BEND = [-0.0130, 0.0870, -0.0190], HAT_LONG = 0.032, HAT_LAY = [-0.0150, 0.0690, -0.0452], HAT_CLEAR = 0.0815;
export function hatSwing(cat, X, Y, Z, P, t) {
  const ca = Math.cos(cat.a), sa = Math.sin(cat.a), cp = Math.cos(cat.pitch), sp = Math.sin(cat.pitch);
  const world = (q) => {
    const x = P[6] + X[0] * q[0] + Y[0] * q[1] + Z[0] * q[2], y = P[7] + X[1] * q[0] + Y[1] * q[1] + Z[1] * q[2] - 0.17, z = P[8] + X[2] * q[0] + Y[2] * q[1] + Z[2] * q[2];
    const u = cp * x - sp * y; return [cat.x + ca * u - sa * z, cat.y + sp * x + cp * y + 0.17, cat.z + sa * u + ca * z];
  };
  const head = world([0, 0, 0]), ax = [world([1, 0, 0]), world([0, 1, 0]), world([0, 0, 1])].map((p) => p.map((v, i) => v - head[i]));
  const at = (q) => head.map((v, i) => v + ax[0][i] * q[0] + ax[1][i] * q[1] + ax[2][i] * q[2]), inHead = (p) => ax.map((a) => a[0] * (p[0] - head[0]) + a[1] * (p[1] - head[1]) + a[2] * (p[2] - head[2]));
  const from = at(HAT_BEND), lay = at(HAT_LAY);
  let h = cat.hatEnd; const dt = h ? t - h.t : -1;
  // (the first picture, or the first after a while, or she was put somewhere else: it hangs still)
  if (!h || dt < 0 || dt > 0.25 || Math.hypot(from[0] - h.from[0], from[1] - h.from[1], from[2] - h.from[2]) > 0.5) h = cat.hatEnd = { p: lay.slice(), v: [0, 0, 0], from: from.slice(), t: t };
  else if (dt > 0) {
    const n = Math.max(1, Math.ceil(dt * 240)), s = dt / n, was = h.from.slice(), p = h.p, v = h.v;
    for (let i = 1; i <= n; i++) {
      const o = p.slice(), f = from.map((x, j) => was[j] + (x - was[j]) * i / n), keep = Math.exp(-5.5 * s);
      for (let j = 0; j < 3; j++) { v[j] = (v[j] + ((j === 1 ? -9.8 : 0) + 150 * (lay[j] - p[j])) * s) * keep; p[j] += v[j] * s; }
      const d = p.map((x, j) => x - f[j]), l = Math.hypot(d[0], d[1], d[2]) || 1;
      for (let j = 0; j < 3; j++) p[j] = f[j] + d[j] / l * HAT_LONG;
      const e = p.map((x, j) => x - head[j]), r = Math.hypot(e[0], e[1], e[2]) || 1;
      if (r < HAT_CLEAR) for (let j = 0; j < 3; j++) p[j] = head[j] + e[j] / r * HAT_CLEAR;
      for (let j = 0; j < 3; j++) v[j] = Math.max(-6, Math.min(6, (p[j] - o[j]) / s));
    }
    h.from = from; h.t = t;
  }
  return inHead(h.p);
}
export function catBones(cat, t) {
  const s = cat.sit, l = cat.lie, k = cat.stalk || 0, e = cat.eat || 0, eh = cat.high || 0, n = cat.nap || 0, cu = cat.curl || 0, bw = cat.bow || 0, air = cat.air, gait = cat.gait, land = cat.land || 0;
  const P = bP, pet = cat.petted || 0, hang = cat.hang;
  for (let i = 0; i < 54; i++) P[i] = CAT_STAND[i] * (1 - s - l) + CAT_SIT[i] * s + CAT_LIE[i] * l;
  bMix(CAT_STALK, k); bMix(CAT_EAT, e * (1 - eh)); bMix(CAT_BOWL, e * eh); bMix(CAT_NAP, n * (1 - cu)); bMix(CAT_CURL, n * cu); bMix(CAT_BOW, bw);
  // Scratching: one paw drags down through the leather while the other goes up again, a little off it.
  const cl = cat.claw || 0, hooked = [0, 0];                              // (hooked: how far a paw is over the top)
  bMix(CAT_CLAW, cl); bMix(CAT_PEEK, cl * (cat.peek || 0));
  if (cl > 0) {
    const b = cat.bout, R = b ? clawPaw(b, 0, cat.clawT) : [CLAW.top, 0, 0], L = b ? clawPaw(b, 1, cat.clawT) : [CLAW.top, 0, 0], hard = R[2] + L[2], over = R[2] - L[2];
    const st = b && b.stretch ? smooth01((cat.clawT - b.stretch) / 0.45) * (1 - smooth01((cat.clawT - b.stretch - 1.0) / 0.35)) : 0;
    // (her weight goes into each pull: her chest sinks and comes nearer, and her shoulders roll to the paw that pulls)
    P[0] += (0.007 * hard - 0.012 * st) * cl; P[1] += (-0.010 * hard + 0.004 * st) * cl; P[2] += 0.009 * over * cl; P[5] -= 0.006 * over * cl; P[4] -= 0.012 * st * cl; P[3] -= 0.018 * st * cl;
    P[6] += (0.003 * hard - 0.006 * st) * cl; P[7] += (-0.007 * hard + 0.004 * st) * cl; P[8] += 0.006 * over * cl; P[10] -= 0.014 * st * cl;
    for (let i = 0; i < 2; i++) {
      const o = 12 + 21 * i, q = i === 0 ? R : L, y = q[0], edge = Math.max(0, Math.min(1, (y - 0.372) / 0.040)), x = clawWall(y) - 0.015 + 0.036 * edge * edge - q[1]; hooked[i] = edge;
      P[o] += (0.008 * (y - CLAW.top + 0.10) / 0.10 + 0.007 * hard) * cl; P[o + 1] += (0.012 * (y - CLAW.top + 0.07) / 0.07 - 0.008 * hard) * cl;
      P[o + 6] += (x - P[o + 6]) * cl; P[o + 7] += (y - P[o + 7]) * cl;
      const el = bJoint(P[o], P[o + 1], P[o + 6], P[o + 7], 0.0573, 0.1146, -1);
      // (the lower the paw the more her elbow bends: it goes out to the side with it, not down under her chest)
      const ux = P[o + 6] - P[o], uy = P[o + 7] - P[o + 1], d2 = Math.max(1e-6, ux * ux + uy * uy), al = ((el[0] - P[o]) * ux + (el[1] - P[o + 1]) * uy) / d2;
      const mx = P[o] + ux * al, my = P[o + 1] + uy * al, h = Math.hypot(el[0] - mx, el[1] - my), out = 1.05 * smooth01(h / 0.055), co = Math.cos(out);
      P[o + 3] += (mx + (el[0] - mx) * co - P[o + 3]) * cl; P[o + 4] += (my + (el[1] - my) * co - P[o + 4]) * cl; P[o + 5] += ((i === 0 ? 1 : -1) * (0.030 + h * Math.sin(out)) - P[o + 5]) * cl;
    }
  }
  const free = (1 - cl) * Math.max(0, 1 - s - l) * (1 - k) * (1 - e) * (1 - n) * (1 - bw) * (1 - air), T = 2 * Math.PI;
  // on her feet: her stride, and what the rest of her does with it
  const g = catStride(cat.speed || 0), c0 = cat.phase / T, A = g.reach * gait;
  const toe = [1, 0, 1, 0, 1, 0, 1, 0];                                   // which way each paw points (x, y): right fore, right hind, left fore, left hind
  P[1] -= 0.006 * gait * free; P[4] -= 0.004 * gait * free; P[10] -= 0.005 * gait * free;
  P[1] += 0.0030 * Math.sin(2 * cat.phase) * gait * free; P[4] -= 0.0030 * Math.sin(2 * cat.phase) * gait * free;
  P[5] += 0.0055 * Math.sin(cat.phase) * gait * free; P[11] -= 0.0045 * Math.sin(cat.phase) * gait * free;
  P[7] += (-0.012 - 0.010 * (1 - (cat.proud || 0))) * gait * free; P[6] += 0.004 * gait * free;
  if (land > 0) { P[1] -= 0.040 * land; P[4] -= 0.012 * land; P[7] -= 0.030 * land; P[10] -= 0.026 * land; }
  if (k > 0) P[5] += 0.011 * k * Math.sin(cat.t * 23) * (cat.wiggle || 0);
  // (your arm is back with the wool: all of her behind goes from side to side, and her hind paws tread)
  const wag = k * (cat.wag || 0);
  if (wag > 0) {
    const w = Math.sin(cat.t * 24);
    P[5] += 0.020 * wag * w; P[11] += 0.009 * wag * w; P[4] += 0.006 * wag * (1 - w * w);
    for (let i = 0; i < 2; i++) { const o = 12 + 21 * i, up = 0.013 * wag * Math.max(0, i === 0 ? -w : w); P[o + 11] += 0.019 * wag * w; P[o + 14] += 0.013 * wag * w; P[o + 17] += 0.006 * wag * w; P[o + 16] += up; P[o + 19] += up; }
  }
  for (let i = 0; i < 2; i++) {
    const o = 12 + 21 * i, right = i === 0;
    const f = pawAt(c0 - (right ? 0.75 + 0.25 * g.trot : 0.25 + 0.25 * g.trot), g.down), h = pawAt(c0 - (right ? 0.5 : 0), g.down);
    // her shoulder blade slides with the paw, and stands highest over a leg that carries her
    P[o] += 0.38 * A * f[0] * free; P[o + 1] += (0.006 * (1 - f[0] * f[0]) * (f[1] > 0 ? -0.6 : 1) - 0.034 * land) * gait * free - 0.034 * land * free * (1 - gait);
    P[o + 6] += A * f[0] * free; P[o + 7] += 0.030 * f[1] * gait * free;
    P[o + 9] += 0.10 * A * h[0] * free; P[o + 10] += (-0.004 * gait * (h[1] > 0 ? 1 : 0) * h[1] - 0.010 * land) * free;
    P[o + 18] += A * h[0] * free; P[o + 19] += 0.028 * h[1] * gait * free;
    if (free > 0.01) {
      const el = bJoint(P[o], P[o + 1], P[o + 6], P[o + 7], 0.0573, 0.1146, -1);
      P[o + 3] += (el[0] - P[o + 3]) * free; P[o + 4] += (el[1] - P[o + 4]) * free;
      const tilt = -0.21 - (0.32 * h[0] + 0.55 * h[1]) * gait, hx = P[o + 18] + 0.0757 * Math.sin(tilt), hy = P[o + 19] + 0.0757 * Math.cos(tilt);
      P[o + 15] += (hx - P[o + 15]) * free; P[o + 16] += (hy - P[o + 16]) * free;
      const kn = bJoint(P[o + 9], P[o + 10], P[o + 15], P[o + 16], 0.0824, 0.0862, 1);
      P[o + 12] += (kn[0] - P[o + 12]) * free; P[o + 13] += (kn[1] - P[o + 13]) * free;
    }
    const df = -0.95 * f[1] * gait * free, dh = -0.75 * h[1] * gait * free;
    toe[4 * i] = Math.cos(df); toe[4 * i + 1] = Math.sin(df); toe[4 * i + 2] = Math.cos(dh); toe[4 * i + 3] = Math.sin(dh);
  }
  if (cl > 0) for (let i = 0; i < 2; i++) { const u = 1.37 - 1.0 * hooked[i]; toe[4 * i] += (Math.cos(u) - toe[4 * i]) * cl; toe[4 * i + 1] += (Math.sin(u) - toe[4 * i + 1]) * cl; }      // (scratching, her forepaws point up the leather)
  // at a gallop (after her wool): both forelegs, then both hind legs, her back long and round by turns
  const ga = (cat.gallop || 0) * free;
  if (ga > 0) {
    const s1 = Math.sin(cat.bound || 0), c1 = Math.cos(cat.bound || 0);
    P[0] += 0.008 * s1 * ga; P[3] -= 0.016 * s1 * ga; P[1] += (0.011 * c1 - 0.012) * ga; P[4] += (-0.012 * c1 - 0.008) * ga; P[10] += (-0.010 * s1 - 0.004) * ga; P[6] += 0.022 * ga; P[7] += (-0.050 + 0.004 * c1) * ga;
    for (let i = 0; i < 2; i++) {
      const o = 12 + 21 * i, late = i === 0 ? 0 : 0.42, sf = Math.sin((cat.bound || 0) - late), sh = Math.sin((cat.bound || 0) + 0.25 - late), hh = Math.cos((cat.bound || 0) + 0.25 - late);
      const to = (j, x, y) => { P[o + j] += (x - P[o + j]) * ga; P[o + j + 1] += (y - P[o + j + 1]) * ga; };
      const lift = Math.max(0, Math.cos((cat.bound || 0) - late + 0.55)), near = Math.max(0, -s1), z = i === 0 ? 1 : -1;      // (gathered, her hind paws come forward outside the forepaws)
      to(0, 0.098 + 0.016 * sf, 0.176 + 0.011 * c1); to(6, 0.090 + 0.112 * sf, 0.015 + 0.054 * lift); to(9, -0.118 - 0.012 * s1, 0.192 - 0.010 * c1); to(18, -0.086 - 0.136 * sh, 0.015 + 0.046 * Math.max(0, -hh));
      P[o + 8] += (z * (0.034 - 0.014 * near) - P[o + 8]) * ga; P[o + 5] += (z * 0.036 - P[o + 5]) * ga; P[o + 20] += (z * (0.042 + 0.022 * near) - P[o + 20]) * ga; P[o + 17] += (z * (0.043 + 0.014 * near) - P[o + 17]) * ga;
      const el = bJoint(P[o], P[o + 1], P[o + 6], P[o + 7], 0.0573, 0.1146, -1); to(3, el[0], el[1]);
      const tilt = -0.21 - 0.42 * sh - 0.35 * Math.max(0, -hh); to(15, P[o + 18] + 0.0757 * Math.sin(tilt), P[o + 19] + 0.0757 * Math.cos(tilt));
      const kn = bJoint(P[o + 9], P[o + 10], P[o + 15], P[o + 16], 0.0824, 0.0862, 1); to(12, kn[0], kn[1]);
      const df = -0.9 * lift * ga, dh = -0.9 * Math.max(0, -hh) * ga;
      toe[4 * i] = Math.cos(df); toe[4 * i + 1] = Math.sin(df); toe[4 * i + 2] = Math.cos(dh); toe[4 * i + 3] = Math.sin(dh);
    }
  }
  // in the air: forelegs reach ahead, hind legs trail
  if (air > 0) for (let i = 0; i < 2; i++) {
    const o = 12 + 21 * i, z = i === 0 ? 1 : -1, C = [P[0], P[1]], H = [P[3], P[4]];
    const to = (j, x, y, zz) => { P[o + j] += (x - P[o + j]) * air; P[o + j + 1] += (y - P[o + j + 1]) * air; P[o + j + 2] += (zz * z - P[o + j + 2]) * air; };
    to(3, C[0] + 0.075, C[1] - 0.052, 0.036); to(6, C[0] + 0.150, C[1] - 0.088, 0.032);
    to(12, H[0] - 0.035, H[1] - 0.070, 0.050); to(15, H[0] - 0.120, H[1] - 0.062, 0.046); to(18, H[0] - 0.178, H[1] - 0.092, 0.044);
    toe[4 * i] += (0.80 - toe[4 * i]) * air; toe[4 * i + 1] += (-0.60 - toe[4 * i + 1]) * air; toe[4 * i + 2] += (-0.55 - toe[4 * i + 2]) * air; toe[4 * i + 3] += (-0.83 - toe[4 * i + 3]) * air;
  }
  P[6] += 0.030 * air; P[7] -= 0.020 * air;
  // through the ring: her neck stretched out and her head low, in one line with her back; her hind legs close together
  const dv = cat.dive || 0;
  if (dv > 0) {
    P[6] += (P[0] + 0.128 - P[6]) * dv; P[7] += (P[1] - 0.012 - P[7]) * dv;
    for (let i = 0; i < 2; i++) { const o = 12 + 21 * i, z = i === 0 ? 1 : -1; for (const [j, x, y, w] of [[12, -0.060, -0.034, 0.040], [15, -0.135, -0.020, 0.030], [18, -0.205, -0.030, 0.026]]) { P[o + j] += (P[3] + x - P[o + j]) * dv; P[o + j + 1] += (P[4] + y - P[o + j + 1]) * dv; P[o + j + 2] += (w * z - P[o + j + 2]) * dv; } }
  }
  // her breath: slower asleep
  const br = Math.sin(cat.breath || 0), rib = 0.0016 * br * (1 + 0.9 * n), bel = 0.0024 * Math.sin((cat.breath || 0) - 0.5) * (1 + 0.9 * n);
  // her head: where it is turned, and how. It turns on her neck, not on its own middle.
  let yaw = cat.head, nod = cat.nod || 0, roll = cat.tilt || 0;
  if (n * cu > 0) { yaw += (2.25 - yaw) * n * cu; nod += (-0.30 - nod) * n * cu; roll += (0.34 - roll) * n * cu; }
  if (n * (1 - cu) > 0) { const w = n * (1 - cu); yaw += (0.38 - yaw) * w; nod += (-0.10 - nod) * w; roll += (0.16 - roll) * w; }
  if (e > 0) { yaw *= 1 - e; nod += ((eh > 0.5 ? -0.78 : -0.58) + 0.055 * Math.sin(cat.t * (eh > 0.5 ? 9 : 14)) - nod) * e; P[7] += 0.004 * Math.sin(cat.t * (eh > 0.5 ? 9 : 14)) * e; }
  if (pet > 0) {                                                            // scratched behind the ear: she pushes her head up into your hand and works it against your fingers
    const w = Math.sin(pet * 28.25), m = cat.petAmount || 0;
    P[6] += (0.004 + 0.0015 * w) * m; P[7] += (0.009 + 0.0030 * w) * m; P[8] += 0.0035 * w * m; roll += (0.10 + 0.05 * w) * m; nod += 0.10 * m;
  }
  if (cat.mouth > 0) P[7] += 0.0022 * cat.mouth;
  let wa = null, wUp = 0;
  if (cat.wash > 0 && s > 0.5) {                                             // one forepaw up, licked and drawn over her ear
    wa = washAt(cat.wash); wUp = wa.up * smooth01((s - 0.5) * 2.5);
    const held = cat.caught || 0, lick = wa.lick * (1 - held);
    P[6] += 0.004 * wUp; P[7] -= 0.016 * wUp * (1 - 0.6 * held);
    const wp = wa.wipe * (1 - held);
    nod += (((-0.42 + 0.12 * lick) * (1 - wp) + (-0.50 + 0.30 * wa.over) * wp) * (1 - held) + nod * held - nod) * wUp;
    yaw += ((0.16 * (1 - wp) - 0.10 * wp) * (1 - held) + yaw * held - yaw) * wUp;
    roll += ((0.06 * (1 - wp) + 0.42 * wp) * (1 - held) - roll) * wUp;
  }
  const cn = Math.cos(nod), sn = Math.sin(nod), ch = Math.cos(yaw), sh = Math.sin(yaw), cr = Math.cos(roll), sr = Math.sin(roll);
  { const dx = 0.034 * cn - 0.024 * sn - 0.034, dy = 0.034 * sn + 0.024 * cn - 0.024, turn = 0.45 * (1 - n * cu); P[6] += dx * (1 - n * cu); P[7] += dy; P[8] += 0.034 * sh * turn; P[6] += 0.034 * (ch - 1) * turn; }
  const X = [cn * ch, sn, cn * sh], Y0 = [-sn * ch, cn, -sn * sh], Z0 = [-sh, 0, ch];
  const Y = [Y0[0] * cr + Z0[0] * sr, Y0[1] * cr + Z0[1] * sr, Y0[2] * cr + Z0[2] * sr], Z = [Z0[0] * cr - Y0[0] * sr, Z0[1] * cr - Y0[1] * sr, Z0[2] * cr - Y0[2] * sr];
  let lean = cat.lean || 0;
  if (lean !== 0) for (let i = 0; i < 54; i += 3) P[i + 2] += lean * Math.max(0, P[i + 1] - 0.03);       // she leans against your leg
  if (wUp > 0) {
    const D = [P[6], P[7], P[8]], at = (a, b, c) => [D[0] + X[0] * a + Y[0] * b + Z[0] * c, D[1] + X[1] * a + Y[1] * b + Z[1] * c, D[2] + X[2] * a + Y[2] * b + Z[2] * c];
    const wp = wa.wipe * (1 - (cat.caught || 0)), li = at(0.066, -0.026 - 0.006 * wa.lick, 0.006), ov = at(-0.016 + 0.060 * wa.over, 0.056 - 0.070 * wa.over, 0.044 - 0.010 * wa.over), held = cat.caught || 0;
    const rest = [0.128, 0.226, 0.034];
    for (let i = 0; i < 3; i++) {
      const v = (li[i] * (1 - wp) + ov[i] * wp) * (1 - held) + rest[i] * held;
      P[18 + i] += (v - P[18 + i]) * wUp;
    }
    P[12] += 0.010 * wUp; P[13] += 0.012 * wUp; P[14] += 0.004 * wUp;
    const el = [P[12] + 0.040 + 0.012 * wp, P[13] - 0.034 + 0.030 * wp, P[14] + 0.022 + 0.014 * wp];
    for (let i = 0; i < 3; i++) P[15 + i] += (el[i] - P[15 + i]) * wUp;
    toe[0] += (0.30 - toe[0]) * wUp; toe[1] += (0.90 * (1 - held) - 0.75 * held - toe[1]) * wUp;
  }
  if (cat.paws) for (let i = 0; i < 2; i++) if (cat.paws[i][3] > 0) catPaw(P, 12 + 21 * i, 4 * i, cat.paws[i], toe);
  // her tail
  for (let i = 0; i < 7; i++) { const u = cat.proud || 0; for (let j = 0; j < 2; j++) bT[i][j] = TAIL_EASY[i][j] + (TAIL_UP[i][j] - TAIL_EASY[i][j]) * u; }
  bTail(TAIL_HOOK, cat.hook || 0); const rd = cat.round === undefined ? Math.min(1, s + l) : cat.round;
  bTail(TAIL_ROUND, rd * (1 - hang)); bTail(TAIL_HANG, rd * hang); bTail(TAIL_STALK, k); bTail(TAIL_STALK, e * 0.6 * (1 - rd)); bTail(TAIL_CURL, n * cu); bTail(TAIL_BOW, bw); if (cat.dive) for (const v of bT) { v[0] *= 1 - cat.dive; v[1] *= 1 - cat.dive; } bTail(TAIL_EASY, cl);
  const down = Math.min(1, rd * (1 - cl) + k), wake = 1 - n;
  const flick = Math.pow(Math.max(Math.sin(t * 2.7), 0), 2) * smooth01((Math.sin(t * 0.31) + 0.5 * Math.sin(t * 0.13 + 2) + 0.1) / 0.6) * wake, curlT = Math.sin(t * 0.62) * wake, twitch = k * Math.sin(cat.t * 7.3) * (0.5 + 0.5 * Math.sin(cat.t * 1.9));
  const T1 = P[4] + (0.016 - 0.056 * s * (1 - cl) - 0.038 * l - 0.004 * k) * (1 - n * cu) - 0.036 * n * cu, tail = [[P[3] - 0.056 * (1 - n * cu) - 0.029 * n * cu, T1, P[5] + 0.048 * n * cu]];
  for (let i = 0; i < 7; i++) {
    const u = (i + 0.5) / 7, u3 = u * u * u, v = bT[i];
    let x = -Math.cos(v[0]) * Math.cos(v[1]), y = Math.sin(v[1]), z = Math.sin(v[0]) * Math.cos(v[1]);
    z += (1 - down) * (1 - bw) * (1 - 0.85 * (cat.dive || 0)) * (0.30 * u * u * Math.sin(t * 1.9 - u * 2.6) * (0.45 + 0.55 * gait) + 0.16 * u * Math.sin(cat.phase - u * 2.2) * gait);
    if (hang > 0) { x += hang * 0.30 * u * Math.sin(t * 1.3 - u); z += hang * 0.10 * u * (1 + Math.sin(t * 1.3 + 1.2 - u)); y += hang * flick * 0.5 * u3; }
    else if (down > 0) { y += down * (0.95 * flick * u3 + 0.10 * twitch * u3 * 6) + (cat.petAmount || 0) * u3 * (0.9 + 0.3 * Math.sin(t * 3.1)); z += down * (0.42 * curlT * u3 + 0.55 * twitch * u3) + (cat.petAmount || 0) * u3 * 0.35 * Math.sin(t * 2.3); }
    const d = Math.hypot(x, y, z) || 1, q = tail[i];
    let ny = q[1] + y / d * CAT_TAIL; if (hang < 0.02 && !(cat.y > 0.3 && down < 0.5)) ny = Math.max(0.0175, ny);
    tail.push([q[0] + x / d * CAT_TAIL, ny, q[2] + z / d * CAT_TAIL]);
  }
  // --- written down for the shader ---
  const O = bO, lo = [9, 9, 9], hi = [-9, -9, -9];
  const put = (i, x, y, z, w) => { const j = i * 4; O[j] = x; O[j + 1] = y; O[j + 2] = z; O[j + 3] = w; };
  const grow = (x, y, z, r) => { lo[0] = Math.min(lo[0], x - r); lo[1] = Math.min(lo[1], y - r); lo[2] = Math.min(lo[2], z - r); hi[0] = Math.max(hi[0], x + r); hi[1] = Math.max(hi[1], y + r); hi[2] = Math.max(hi[2], z + r); };
  const ln = 0.008 * (1 - Math.min(1, s + n)) * (1 - l), rC = 0.070 - ln + rib, rB = 0.072 - ln + bel, rH = 0.064 + 0.012 * s - 0.5 * ln, W = 1.14;      // (her trunk is deeper than it is wide: its z is counted wider)
  put(0, P[0], P[1], P[2] * W, rC); put(1, P[9], P[10], P[11] * W, rB); put(2, P[3], P[4], P[5] * W, rH); put(3, P[0] + 0.006 * s, P[1] - 0.022 * s, P[2] * W, 0.054 + 0.004 * s + 0.6 * rib);
  grow(P[0], P[1], P[2], rC); grow(P[9], P[10], P[11], rB); grow(P[3], P[4], P[5], rH);
  const nc = n * cu;
  put(4, P[0] + 0.030 * (1 - nc) + 0.026 * nc, P[1] + 0.026 * (1 - 0.6 * n) * (1 - 0.8 * (cat.dive || 0)), P[2] + 0.026 * nc, 0.058 - 0.006 * n);
  put(5, P[6] + (-0.030 * cn + 0.022 * sn) * (1 - nc) + (-0.030 * X[0]) * nc, P[7] + (-0.030 * sn - 0.022 * cn) * (1 - nc) - 0.010 * nc, P[8] - 0.030 * X[2] * nc, 0.036);
  put(6, P[6], P[7], P[8], 0); put(7, X[0], X[1], X[2], 0.30 + (cat.earR || 0)); put(8, Y[0], Y[1], Y[2], 0.30 + (cat.earL || 0)); put(9, Z[0], Z[1], Z[2], free + (1 - Math.min(1, s + l + n)) * (1 - free));
  grow(P[6], P[7], P[8], 0.108);
  for (let i = 0; i < 2; i++) {
    const o = 12 + 21 * i, b = 10 + 9 * i, tz = i === 0 ? -0.25 * wUp : 0, q = (j) => [P[o + j], P[o + j + 1], P[o + j + 2]];
    const S = q(0), E = q(3), F = q(6), HH = q(9), K = q(12), OK = q(15), PH = q(18);
    const f2 = [F[0] + 0.020 * toe[4 * i], F[1] - 0.001 + 0.020 * toe[4 * i + 1], F[2] + 0.020 * tz], h2 = [PH[0] + 0.024 * toe[4 * i + 2], PH[1] - 0.001 + 0.024 * toe[4 * i + 3], PH[2]];
    put(b, S[0], S[1], S[2], 0.028 - 0.014 * s); put(b + 1, E[0], E[1], E[2], 0); put(b + 2, F[0], F[1], F[2], 0); put(b + 3, f2[0], f2[1], f2[2], 0);
    put(b + 4, HH[0], HH[1], HH[2], 0.058 + 0.006 * s); put(b + 5, K[0], K[1], K[2], 0.036 + 0.006 * s); put(b + 6, OK[0], OK[1], OK[2], 0); put(b + 7, PH[0], PH[1], PH[2], 0); put(b + 8, h2[0], h2[1], h2[2], 0);
    grow(S[0], S[1], S[2], 0.032); grow(E[0], E[1], E[2], 0.022); grow(F[0], F[1], F[2], 0.017); grow(f2[0], f2[1], f2[2], 0.014); grow(HH[0], HH[1], HH[2], 0.046); grow(K[0], K[1], K[2], 0.034); grow(OK[0], OK[1], OK[2], 0.017); grow(PH[0], PH[1], PH[2], 0.017); grow(h2[0], h2[1], h2[2], 0.015);
    const ball = (j, pts, rs) => { let x = 0, y = 0, z = 0; for (const p of pts) { x += p[0]; y += p[1]; z += p[2]; } x /= pts.length; y /= pts.length; z /= pts.length; let r = 0; for (let m = 0; m < pts.length; m++) r = Math.max(r, Math.hypot(pts[m][0] - x, pts[m][1] - y, pts[m][2] - z) + rs[m]); put(j, x, y, z, r); };
    ball(37 + i, [S, E, F, f2], [0.032, 0.022, 0.018, 0.015]); ball(39 + i, [HH, K, OK, PH, h2], [0.054, 0.042, 0.018, 0.018, 0.015]);
  }
  if (cat.hat) {
    const e = hatSwing(cat, X, Y, Z, P, t); O[27] = 1; O[47] = e[0]; O[51] = e[1]; O[55] = e[2];
    grow(P[6] + X[0] * e[0] + Y[0] * e[1] + Z[0] * e[2], P[7] + X[1] * e[0] + Y[1] * e[1] + Z[1] * e[2], P[8] + X[2] * e[0] + Y[2] * e[1] + Z[2] * e[2], 0.014);      // (as she drops it flies up, out of the ball round her head)
  }
  let bx = 0, by = 0, bz = 0, br2 = 0;
  for (let i = 0; i < 8; i++) { const p = tail[i]; put(28 + i, p[0], p[1], p[2], 0.0190 - 0.0030 * i / 7 - 0.0070 * Math.pow(i / 7, 4)); grow(p[0], p[1], p[2], 0.022); bx += p[0] / 8; by += p[1] / 8; bz += p[2] / 8; }
  for (let i = 0; i < 8; i++) br2 = Math.max(br2, Math.hypot(tail[i][0] - bx, tail[i][1] - by, tail[i][2] - bz));
  put(36, bx, by, bz, br2 + 0.022);
  const G = 0.010;                                                             // (the ends of her fur)
  put(41, lo[0] - G, lo[1] - G, lo[2] - G, cat.happy || 0); put(42, hi[0] + G, hi[1] + G, hi[2] + G, cat.wide === undefined ? 0.4 : cat.wide);
  put(43, Math.cos(cat.a), Math.sin(cat.a), Math.cos(cat.pitch), Math.sin(cat.pitch));
  // the same in the room: a ball round all of her, and three points for the shadow she throws
  const ca = O[172], sa = O[173], cp = O[174], sp = O[175], world = (x, y, z) => { const u = cp * x - sp * (y - 0.17), v = sp * x + cp * (y - 0.17) + 0.17; return [cat.x + ca * u - sa * z, cat.y + v, cat.z + sa * u + ca * z]; };
  const mid = world((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2), rad = 0.5 * Math.hypot(hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]) + G;
  put(44, mid[0], mid[1], mid[2], rad * rad);
  const h3 = world(P[3], P[4], P[5]), c3 = world(P[0], P[1], P[2]), d3 = world(P[6], P[7], P[8]);
  put(45, h3[0], h3[1], h3[2], cat.blink); put(46, c3[0], c3[1], c3[2], cat.mouth); put(47, d3[0], d3[1], d3[2], cat.petAmount || 0);
  cat.headAt = [d3[0], d3[1], d3[2]]; cat.headTop = world(P[6] + Y[0] * 0.040 - X[0] * 0.012, P[7] + Y[1] * 0.040, P[8] + Y[2] * 0.040); cat.noseAt = world(P[6] + X[0] * 0.055, P[7] + X[1] * 0.055 - 0.02, P[8] + X[2] * 0.055);
  return O;
}
// set her down somewhere, settled (the room's tests, and the times she has something to say)
export function catPut(cat, place, pose, wait = 30) {
  const p = CAT_PLACES[place];
  if (cat.dunks) { cat.dunks = null; cat.paws = null; cat.leapSpin = 0; cat.dive = 0; }
  cat.x = p.at[0]; cat.y = p.at[1]; cat.z = p.at[2]; cat.place = place; cat.mode = "rest"; cat.path = []; cat.leg = null; cat.air = 0; cat.pitch = 0; cat.gait = 0; cat.speed = 0; cat.purr = 0; cat.hurry = false; cat.talk = 0;
  cat.stalk = cat.eat = cat.nap = cat.bow = cat.bowT = cat.claw = cat.clawT = cat.peek = cat.land = cat.lean = cat.hook = cat.wash = cat.hold = cat.caught = cat.slept = cat.restT = cat.crouch = cat.feed = cat.head = cat.nod = 0; cat.asleep = cat.rubbed = false; cat.rub = null; cat.headAt = null; cat.act = ""; cat.mark = null; cat.game = null; cat.paws = null; cat.gallop = 0; cat.wag = 0; cat.bout = null; cat.clawed = false; cat.leaves = false;
  cat.round = pose === "stand" || (!pose && p.dish) ? 0 : 1;
  cat.pose = pose || (p.rest ? p.rest[0] : "sit"); cat.sit = cat.pose === "sit" ? 1 : 0; cat.lie = cat.pose === "lie" ? 1 : 0; cat.wait = wait;
  if (p.face !== undefined) cat.a = p.face;
}
// she speaks, for this many seconds (it takes five rakijas to hear her); true once she has settled to it
// Send her somewhere (the tour she leads, and the times she comes to ask for something). She must be
// settled; false if she is not, or there is no way there. "you" is your feet, wherever you stand.
export function catSend(cat, place, you) {
  if (cat.heeds && cat.still < 0.12) return false;             // (for a dunk you walk to your mark first: her way there would cross yours)
  if (cat.mode !== "rest") return false;
  if (place === "you") { if (cat.place === "you" || !catVisit(cat, you)) return false; }
  if (cat.place === place) return true;
  const path = catFinds(cat, place, you);
  cat.barred = !!path.through;                                   // (you are standing in the only way: she waits for you to move)
  if (!path.length || path.through) return false;
  cat.path = path; cat.mode = "rise"; cat.greet = false; cat.talk = 0; cat.purr = 0; cat.tries = 0;
  return true;
}
// With the ball in her mouth: a run, a leap, and down again under the hoop.
// (dives: she does not stop at the ring, but goes through it: diveStep)
// The dunk, three ways, by where the ball is thrown to her from (SPOTS.dunk, dunkC, dunkS). wait: where she takes the ball
// in her mouth; warm: where she stretches first (catWarm), when there is no room for it where she waits; way: from there
// to the ring and down; turn: once round herself in the air; slam: how the ball leaves her mouth; pitch: how she lies
// (nose up) as her paws come down on the rim, and sh: where her shoulders are then from her paws (along her way, up).
export const DUNKS = {
  spin:  { spot: "dunk",  wait: "dunk0", way: [["dunkA", "walk"], ["dunk", "jump"], ["door", "fall"]], turn: true, slam: true, pitch: 0.50, sh: [-0.052, -0.016] },
  chair: { spot: "dunkC", wait: "dunkR", way: [["stoolA", "walk"], ["stool", "jump"], ["dunkC", "jump"], ["dunkB", "walk"], ["door", "walk"]], dives: true },
  shelf: { spot: "dunkS", wait: "top3",  way: [["dunkS", "jump"], ["door", "fall"]], slam: true, pitch: -0.25, sh: [-0.082, 0.066] },
};
// The leap of a dunk. She is thrown as anything is thrown: fast from the floor, slower, over, and down again by the same
// weight (LEAP_G), and nothing in it waits. At the ring she has something to hold: her forepaws come down on the rim, the
// ball goes in from her mouth, and what is left of her leap swings her through under the ring, hanging from it by her
// forelegs. At the far end of that swing she lets go, and falls to the floor.
// Where she is t seconds after her paws took hold: x, y, z, and her pitch. Her body hangs in a line from the rim, at
// first far behind it (as she came), then swinging through under it; her forelegs let her down as they straighten.
function slamAt(s, t) {
  const phi = s.phi0 * Math.exp(-t / s.fade) * Math.cos(SWING * t), pitch = HALF + phi, arm = s.arm0 + (REACH - s.arm0) * smooth01(t / 0.18), pa = phi * s.armK;
  const cp = Math.cos(pitch), sp = Math.sin(pitch), u = cp * SHX - sp * (SHY - 0.17), v = sp * SHX + cp * (SHY - 0.17) + 0.17;
  const p = arm * Math.sin(pa) - u, h = -arm * Math.cos(pa) - v;
  return [s.grip[0] + s.f[0] * p, s.grip[1] + h, s.grip[2] + s.f[1] * p, pitch];
}
// How near the door her hind paws come while she hangs (more than nothing: in it). They are the end of her: 0.30 behind
// her middle and a little under it, in her own frame, and one of them on the door's side of her.
function slamNear(s) {
  let near = -9;
  for (let i = 0; i <= 30; i++) {
    const p = slamAt(s, Math.PI / SWING * i / 30);
    near = Math.max(near, p[2] + s.f[1] * (-0.303 * Math.cos(p[3]) + 0.066 * Math.sin(p[3])) + Math.abs(s.f[0]) * 0.044 + 0.02 - RIM.wall);
  }
  return near;
}
// Worked out once, as she leaves the floor: which way she comes at the ring, where on the rim she takes hold, how far
// she may swing under it before the door is in her way, and with what speed she has to leave to get there.
function slamPlan(cat, g) {
  const d = DUNKS[cat.dunks] || DUNKS.spin;
  const fl = Math.hypot(RIM.x - g.from[0], RIM.z - g.from[2]) || 1, fx = (RIM.x - g.from[0]) / fl, fz = (RIM.z - g.from[2]) / fl;
  const grip = [RIM.x - RIM.r * Math.cos(GRIP) * fx, RIM.y + 0.016, RIM.z - RIM.r * Math.cos(GRIP) * fz];
  const phi0 = d.pitch - HALF, s = { f: [fx, fz], a: Math.atan2(fz, fx), grip: grip, phi0: phi0, arm0: Math.hypot(d.sh[0], d.sh[1]), armK: Math.atan2(d.sh[0], -d.sh[1]) / phi0, fade: 0.15, hung: -1 };      // (hung: for how long she has been hanging; -1: not yet)
  // (how long her swing lasts: as long as the door lets her hind paws through under the ring, and no longer)
  let lo = 0.15, hi = 0.60;
  for (let i = 0; i < 7; i++) { s.fade = (lo + hi) / 2; if (slamNear(s) > -0.004) hi = s.fade; else lo = s.fade; }
  s.fade = lo; s.hold = (Math.PI - Math.atan(1 / (SWING * s.fade))) / SWING + 0.05;
  s.at = slamAt(s, 0); s.far = Math.hypot(s.at[0] - g.from[0], s.at[2] - g.from[2]);
  const rise = s.at[1] - g.from[1], top = rise > 0 ? rise + 0.04 : 0.06 + 0.035 * s.far;      // (how far over where she leaves from the top of her leap is)
  s.v0 = Math.sqrt(2 * LEAP_G * top); s.T = s.v0 / LEAP_G + Math.sqrt(2 * (top - rise) / LEAP_G);
  return s;
}
// Or she goes through it herself, the ball in her teeth. Off the chair she is thrown high over the ring, and comes down on
// it head first, all of her along the way she flies, her forelegs under her chin; the net takes what is left of her way
// across, as it does the ball's. Under it she turns her belly to the floor, along the door, and lands on her feet.
const DIVE = { crouch: 0.17, over: 0.62, net: 0.30, drag: 22 }, MID = 0.17;          // how long she gathers; how high over the ring her middle flies; how far under it the net has hold of her, and how hard; how high her middle is
function diveStep(cat, g, dt) {
  if (!g.dive) {
    const c0 = g.from[1] + MID, v0 = Math.sqrt(2 * LEAP_G * (RIM.y + DIVE.over - c0)), T = v0 / LEAP_G + Math.sqrt(2 * DIVE.over / LEAP_G);
    const a = Math.atan2(RIM.z - g.from[2], RIM.x - g.from[0]), x = RIM.x - 0.020 * Math.cos(a), z = RIM.z - 0.020 * Math.sin(a);      // (her back is what goes through the middle: it is a little over her own)
    g.dive = { v0: v0, T: T, to: [x, z], vx: (x - g.from[0]) / T, vz: (z - g.from[2]) / T, a: a, t: 0, x: g.from[0], y: c0, z: g.from[2], vy: v0, face: cat.a };
  }
  const s = g.dive;
  g.t += dt;
  if (g.t < DIVE.crouch) { cat.sit = catEase(cat.sit, 0.5, 14, dt); cat.land = 0.9 * smooth01(g.t / 0.10) / (1 - Math.min(0.5, dt * 7)); cat.pitch = catEase(cat.pitch, 0.35, 12, dt); return; }
  for (let left = Math.min(dt, g.t - DIVE.crouch); left > 1e-9;) {
    const h = Math.min(left, 1 / 480); left -= h; s.t += h;
    if (s.vy < 0 && s.y < RIM.y + 0.10 && s.y > RIM.y - DIVE.net) { const k = Math.exp(-h * DIVE.drag); s.vx = s.vx * k + (s.to[0] - s.x) * (1 - k) * 4; s.vz = s.vz * k + (s.to[1] - s.z) * (1 - k) * 4; }
    s.x += s.vx * h; s.z += s.vz * h; s.y += s.vy * h - 0.5 * LEAP_G * h * h; s.vy -= LEAP_G * h;
  }
  const down = s.vy >= 0 ? 0 : Math.max(0, RIM.y - DIVE.net - 0.06 - s.y), flat = smooth01(down / 0.95);           // how far she is out of the net
  // her nose goes where she flies; out of the net she comes level again
  const along = Math.atan2(s.vy, Math.hypot(s.vx, s.vz)), dives = Math.max(-1.52, Math.min(1.15, along));
  cat.pitch = catEase(cat.pitch, dives + (-0.22 - dives) * flat, s.t < 0.2 ? 14 : 34, dt);
  cat.a = s.a - catWrap(s.a - s.face) * (1 - smooth01((s.t - 0.08) / 0.26)) + catWrap(Math.PI - s.a) * smooth01(down / 0.45);      // (off the chair she rises along its back, and turns to the ring when she is over it)
  cat.air = smooth01(s.t / 0.09); cat.sit = catEase(cat.sit, 0, 16, dt); cat.nod = catEase(cat.nod || 0, 0, 12, dt); cat.head = catEase(cat.head, 0, 12, dt);
  const tuck = smooth01((s.t - 0.25) / 0.3) * (1 - smooth01(down / 0.5));
  cat.dive = tuck;
  cat.paws = tuck > 0 ? [[SHX + 0.150, 0.150, 0.026, tuck], [SHX + 0.150, 0.150, -0.026, tuck]] : null;
  cat.x = s.x; cat.z = s.z; cat.y = s.y - MID;
  g.u = Math.min(1, s.t / (s.T - 0.073));                                              // (1: the ball is in the ring, her nose behind it)
  if (g.u >= 1 && cat.place !== g.to) cat.place = g.to;
  if (cat.y <= 0) { cat.y = 0; cat.land = 1; cat.dive = 0; cat.paws = null; CAT_PLACES.here.at = [cat.x, 0, cat.z]; cat.place = "here"; cat.leg = null; cat.dunks = null; cat.speed = 0; }
}
const catWrap = (a) => Math.atan2(Math.sin(a), Math.cos(a));
// Her forepaws to the rim, by so much (w): where the rim is in her own frame, and no farther than her forelegs are long.
function slamPaws(cat, s, w) {
  const cp = Math.cos(cat.pitch), sp = Math.sin(cat.pitch), ca = Math.cos(cat.a), sa = Math.sin(cat.a), wide = RIM.r * Math.sin(GRIP), most = 0.166;
  if (!cat.paws) cat.paws = [[0, 0, 0, 0], [0, 0, 0, 0]];
  for (let i = 0; i < 2; i++) {
    const side = i === 0 ? 1 : -1, dx = s.grip[0] - side * wide * s.f[1] - cat.x, dy = s.grip[1] - cat.y, dz = s.grip[2] + side * wide * s.f[0] - cat.z;
    const al = ca * dx + sa * dz, lat = -sa * dx + ca * dz, x = cp * al + sp * (dy - 0.17), y = -sp * al + cp * (dy - 0.17) + 0.17, ex = x - SHX, ey = y - SHY, e = Math.hypot(ex, ey), k = e > most ? most / e : 1, p = cat.paws[i];
    p[0] = SHX + ex * k; p[1] = SHY + ey * k; p[2] = side * 0.034 + (lat - side * 0.034) * k; p[3] = w;
  }
}
// She warms up before a dunk: a long stretch where she stands, her front paws out and her back end up, and then she
// settles again. (The stretch she has after a sleep: here she is told to.)
export const WARM = 1.5;
export function catWarm(cat) {
  if (cat.mode !== "rest") return false;
  cat.mode = "rise"; cat.path = []; cat.bowT = WARM; cat.warm = true; cat.talk = cat.purr = 0; cat.greet = cat.barred = false;
  return true;
}
export function catDunk(cat, how) {
  const d = DUNKS[how] || DUNKS.spin;
  cat.heeds = false; cat.path = d.way.map((w) => w.slice()); cat.mode = "rise"; cat.fast = cat.tour = true; cat.greet = cat.barred = false; cat.talk = cat.purr = 0; cat.leapSpin = d.turn ? 1 : 0; cat.dunks = DUNKS[how] ? how : "spin";
}
// Where she is in the leap of a dunk, or null when she is not about one: u, how much of it is behind her (0 while she
// squares up and gathers; 1 once her paws are on the rim and her mouth is over the ring), and hangs: she holds on to it.
export function catLeap(cat) {
  if (cat.mode !== "go") return null;
  const g = cat.leg;
  if (CAT_PLACES[cat.place].top) return { u: 1, hangs: !!g && !!g.slam && g.slam.hung >= 0 };
  return g && g.how === "jump" && CAT_PLACES[g.to].top ? { u: g.u || 0, hangs: false } : null;
}
// How far she holds the net open as she goes through it: 0, or up to 1 while any of her is in it.
export function catNet(cat) {
  const s = cat.mode === "go" && cat.leg ? cat.leg.dive : null;
  return s && s.vy < 0 ? smooth01((RIM.y + 0.34 - s.y) / 0.14) * (1 - smooth01((1.34 - s.y) / 0.28)) : 0;
}
export function catJaws(cat) {                             // where a ball is that she has in her mouth
  const n = cat.noseAt && Math.hypot(cat.noseAt[0] - cat.x, cat.noseAt[2] - cat.z) < 0.45 && Math.abs(cat.noseAt[1] - cat.y) < 0.6 ? cat.noseAt : catFace(cat), a = cat.a + (cat.head || 0);
  return [n[0] + Math.cos(a) * 0.024, n[1] - 0.012, n[2] + Math.sin(a) * 0.024];
}
// Sent somewhere at once, wherever she is. At rest it is catSend. In the middle of a walk across the floor
// she turns from where she is and takes the quickest way from there. In the air, or up on something, she
// finishes that leg and stops (false: ask again when she has landed).
export function catRedirect(cat, place, you) {
  if (cat.mode === "rest") return catSend(cat, place, you);
  if (cat.mode === "go" && cat.y < 0.02 && cat.leg && cat.leg.how === "walk") {
    CAT_PLACES.here.at = [cat.x, 0, cat.z];
    const path = catPath("here", place, you);
    if (path.length && !path.through) { cat.place = "here"; cat.leg = null; cat.path = path; cat.greet = false; cat.barred = false; return true; }
  } else if ((cat.mode === "rise" || (cat.mode === "go" && !cat.leg)) && cat.place !== place) {
    const path = catPath(cat.place, place, you);
    if (path.length && !path.through) { cat.path = path; cat.greet = false; cat.barred = false; return true; }
  }
  cat.path = [];
  return false;
}
export function catSpeak(cat, secs) { cat.talk = secs; }
export function catSettled(cat) { return cat.mode === "rest" && cat.sit > 0.8; }
// where her face is: where to look when she is talking to you
export function catFace(cat) {
  if (cat.headAt && Math.hypot(cat.headAt[0] - cat.x, cat.headAt[2] - cat.z) < 0.45 && Math.abs(cat.headAt[1] - cat.y) < 0.5) return cat.headAt.slice();      // (as her bones were last worked out)
  const up = 0.296 + (0.306 - 0.296) * cat.sit + (0.154 - 0.296) * cat.lie, out = 0.186 + (0.082 - 0.186) * cat.sit + (0.168 - 0.186) * cat.lie; return [cat.x + Math.cos(cat.a) * out, cat.y + up, cat.z + Math.sin(cat.a) * out];
}
// you stroke her: she stays where she is a while longer, and her eyes half close
export function catPet(cat) { if (cat.mode !== "rest") return false; cat.purr = 4; return true; }

// --- the game with the wool -------------------------------------------------------------------------------
// You throw it, she runs after it, jumps on it and bats it back to you, until she has had enough. From the
// moment she has seen it go until she lies down with it she is in a mode of her own ("play"): not from place to
// place, but free over the floor, wherever nothing stands between her and the wool. (From up high, or round
// furniture, her ways bring her near first: catPlay.) What the room must know of (a catch, a sound) is in cat.game.news.
export function woolRun(b, dt, cat) {
  if (b.still) { b.due = 0; return false; }
  b.due = Math.min(0.1, (b.due || 0) + dt);
  while (b.due >= WOOL_DT && !b.still) { ballStep(b, WOOL_DT, cat); b.due -= WOOL_DT; }
  return true;
}
// where it is just now, between two of its steps
export function woolNow(b) { const d = b.still ? 0 : b.due || 0; return [b.x + b.vx * d, Math.max(b.r || 0.05, b.y + b.vy * d), b.z + b.vz * d]; }
// its way from here on, sixty places to the second, to where it lies still
function woolWay(b) {
  const c = Object.assign({}, b), way = [[c.x, c.y, c.z]];
  for (let i = 0; i < 360 && !c.still; i++) { ballStep(c, WOOL_DT); ballStep(c, WOOL_DT); way.push([c.x, c.y, c.z]); }
  return way;
}
const wayAt = (way, t) => way[Math.max(0, Math.min(way.length - 1, Math.round(t * 60)))];
// Thrown out of your hand at `from`, while you look along `f` from `eye`. A short press lays it where you look, on
// the floor and not far (or over her head, when it is she you look at); held, the arm goes back and it flies the
// way you look, the longer the harder.
export function woolThrow(b, from, eye, f, power, cat, high) {      // high: a lob, that comes down over her
  const h = Math.max(1e-6, Math.hypot(f[0], f[2])), ux = f[0] / h, uz = f[2] / h;
  b.x = from[0]; b.y = from[1]; b.z = from[2]; b.still = false; b.due = 0;
  if (power < 0.12) {
    let x, z, end = 0.05;
    if (cat && cat.y < 0.02) { x = cat.x; z = cat.z; end = high ? 1.02 : 0.52; }
    else {
      const d = cat ? Math.max(0.6, 0.48 * Math.hypot(cat.x - eye[0], cat.z - eye[2])) : 0.48 * Math.min(2.3, Math.max(1.1, f[1] < 0 ? eye[1] * h / -f[1] : 9));
      const a = cat ? Math.atan2(cat.z - eye[2], cat.x - eye[0]) : Math.atan2(uz, ux); x = eye[0] + Math.cos(a) * d; z = eye[2] + Math.sin(a) * d;
      if (!cat) {                                            // (near your feet straight to that place would be sideways out of your right hand: as far, but toward a place well ahead)
        const ax = eye[0] + ux * 2.3 - from[0], az = eye[2] + uz * 2.3 - from[2], k = Math.max(0.3, (x - from[0]) * ux + (z - from[2]) * uz) / Math.max(0.1, Math.hypot(ax, az));
        x = from[0] + ax * k; z = from[2] + az * k;
      }
    }
    const far = Math.hypot(x - from[0], z - from[2]), T = high ? 0.80 : Math.min(0.75, Math.max(0.42, 0.34 + 0.17 * far));
    b.vx = (x - from[0]) / T; b.vz = (z - from[2]) / T; b.vy = (4.9 * T * T - from[1] + end) / T;
  } else {
    const speed = 2.3 + 3.4 * power, d = 3, to = [eye[0] + f[0] * d - from[0], eye[1] + f[1] * d - from[1], eye[2] + f[2] * d - from[2]], l = Math.hypot(to[0], to[1], to[2]);
    b.vx = to[0] / l * speed; b.vz = to[2] / l * speed; b.vy = to[1] / l * speed + 1.25;
  }
}
// a place of her body (ahead, up, to her right) in the room, as she is turned and tilted
function catPoint(cat, x, y, z) {
  const cp = Math.cos(cat.pitch), sp = Math.sin(cat.pitch), u = cp * x - sp * (y - 0.17), v = sp * x + cp * (y - 0.17) + 0.17, ca = Math.cos(cat.a), sa = Math.sin(cat.a);
  return [cat.x + ca * u - sa * z, cat.y + v, cat.z + sa * u + ca * z];
}
// one forepaw to a place of her own frame, by so much (t: x, y, z, how much), and its elbow with it
function catPaw(P, o, k, t, toe) {
  const w = t[3];
  for (let i = 0; i < 3; i++) P[o + 6 + i] += (t[i] - P[o + 6 + i]) * w;
  const el = bJoint(P[o], P[o + 1], P[o + 6], P[o + 7], 0.0573, 0.1146, -1);
  P[o + 3] += (el[0] - P[o + 3]) * w; P[o + 4] += (el[1] - P[o + 4]) * w; P[o + 5] += ((P[o + 2] + P[o + 8]) * 0.55 - P[o + 5]) * w;
  toe[k] += (0.94 - toe[k]) * w; toe[k + 1] += (-0.34 - toe[k + 1]) * w;
}
const HELD = [0.158, 0.05, 0];                             // where the wool lies when she has it: before her chest, on the floor
const BRUSH = 0.045;                                       // so much nearer to things she runs than she walks
const catSees = (cat, x, z) => catClear(cat.x, cat.z, x, z, BRUSH);
const catHome = (x, z) => { for (const n in CAT_PLACES) { const p = CAT_PLACES[n]; if (!p.visit && p.at[1] === 0 && n !== "party0" && catClear(x, z, p.at[0], p.at[2])) return true; } return false; };      // one of her places is in reach from here
function gameNew(ball) { return { ball: ball, do: "ready", t: 0, news: [], slips: 0, flies: false, has: false, way: null, wayT: 0, paw: 0, crumbs: [] }; }
function gameDo(g, what) { g.do = what; g.t = 0; }
const onFloor = (cat) => cat.y < 0.02 && (cat.mode === "rest" || cat.mode === "play" || (cat.mode === "go" && !(cat.leg && cat.leg.how === "jump")));
function gameOn(cat, ball) {
  if (cat.game) return cat.game;
  cat.game = gameNew(ball); cat.mode = "play"; cat.path = []; cat.leg = null; cat.greet = false; cat.barred = false; cat.purr = 0; cat.talk = 0; cat.asleep = false; cat.wash = 0; cat.hold = 0; cat.crouch = 0; cat.y = 0; cat.paws = [[0, 0, 0, 0], [0, 0, 0, 0]];
  return cat.game;
}
// The wool is in your hand: down on the floor in front of you she gets ready for it. False when she is not there.
export function woolReady(cat, ball) {
  if (cat.game) { if (cat.game.do !== "ready") { cat.game.has = false; gameDo(cat.game, "ready"); } return true; }
  if (!onFloor(cat) || !catHome(cat.x, cat.z)) return false;
  gameDo(gameOn(cat, ball), "ready"); return true;
}
// It has left your hand. mind: "watch" (she lets it roll), "catch" or "flip" (she takes it out of the air, where it
// comes past her), "" (she runs). False when she cannot get at it from where she is.
export function woolSeen(cat, ball, mind = "") {
  if (!cat.game) {
    if (!onFloor(cat)) return false;
    const way = woolWay(ball), end = way[way.length - 1];
    if (!catHome(cat.x, cat.z) || !(catClear(end[0], end[2], end[0], end[2]) || woolSpot(cat, end[0], end[2]))) return false;
  }
  const g = gameOn(cat, ball);
  g.ball = ball; g.way = woolWay(ball); g.wayT = 0; g.has = false; g.slips = 0; g.hop = null; g.aim = null; g.lost = 0; g.dug = false;
  gameDo(g, mind === "watch" ? "judge" : "see");
  if (mind === "catch" || mind === "flip") g.hop = woolHop(cat, g.way, mind === "flip") || (mind === "flip" ? woolHop(cat, g.way, false) : null);
  return true;
}
// Where she stands to get at wool that lies too close to the furniture to jump on: beside it, on the open side.
function woolSpot(cat, x, z) {
  let best = null, least = 1e9;
  for (const far of [0.21, 0.27, 0.33]) {
    for (let i = 0; i < 16; i++) {
      const a = i * Math.PI / 8, p = [x + Math.cos(a) * far, z + Math.sin(a) * far];
      if (!catClear(p[0], p[1], p[0], p[1])) continue;
      const d = Math.hypot(p[0] - cat.x, p[1] - cat.z) + (catSees(cat, p[0], p[1]) ? 0 : 1); if (d < least) { least = d; best = p; }
    }
    if (best) return best;
  }
  return null;
}
// Her way there, where something stands between: by one of her places on the floor, or by two. The first point of
// it, or null. (`to` itself must be a place she can stand on.)
function gameWay(cat, to) {
  if (catSees(cat, to[0], to[1])) return to;
  const here = [], there = [];
  for (const n in CAT_PLACES) {
    const p = CAT_PLACES[n]; if (p.visit || p.at[1] !== 0) continue;
    if (catSees(cat, p.at[0], p.at[2])) here.push(p.at); if (catClear(p.at[0], p.at[2], to[0], to[1])) there.push(p.at);
  }
  let best = null, least = 1e9;
  for (const a of here) for (const b of there) {
    const d = Math.hypot(a[0] - cat.x, a[2] - cat.z) + Math.hypot(b[0] - a[0], b[2] - a[2]) + Math.hypot(to[0] - b[0], to[1] - b[2]);
    if (d < least && (a === b || catClear(a[0], a[2], b[0], b[2]))) { least = d; best = Math.hypot(a[0] - cat.x, a[2] - cat.z) > 0.08 ? a : b; }
  }
  return best && [best[0], best[2]];
}
// Out of the air: where on its way it comes past her at a height she can jump to, and in time. Somersault: she
// goes over backwards with it, which takes a longer jump.
const HOP = { tilt: 0.80, at: [0.252, 0.176, 0] }, FLIP = { tilt: 2.05, at: [0.205, 0.085, 0] };
function woolHop(cat, way, flip) {
  const k = flip ? FLIP : HOP, off = [Math.cos(k.tilt) * k.at[0] - Math.sin(k.tilt) * (k.at[1] - 0.17), Math.sin(k.tilt) * k.at[0] + Math.cos(k.tilt) * (k.at[1] - 0.17) + 0.17];
  let best = null, least = 1e9;
  for (let i = 12; i < Math.min(way.length, 90); i++) {
    const p = way[i], up = p[1] - off[1], t = i / 60, dx = p[0] - cat.x, dz = p[2] - cat.z, d = Math.hypot(dx, dz);
    if (up < (flip ? 0.42 : 0.10) || up > 0.75) continue;
    const rise = Math.sqrt(2 * up / 9.8), a = Math.atan2(way[0][2] - cat.z, way[0][0] - cat.x), x = p[0] - Math.cos(a) * off[0], z = p[2] - Math.sin(a) * off[0], go = Math.hypot(x - cat.x, z - cat.z);
    if (t < rise + 0.13 || go > 0.62 || !catClear(cat.x, cat.z, x, z)) continue;
    const land = [x + (x - cat.x) * 0.5, z + (z - cat.z) * 0.5], end = catClear(x, z, land[0], land[1]) ? land : [x, z];
    const cost = go + Math.abs(up - (flip ? 0.62 : 0.34)) * 0.6;
    if (cost < least) { least = cost; best = { t: t, rise: rise, up: up, at: [x, z], end: end, face: a, flip: flip, from: null, k: k }; }
  }
  return best;
}
// Slower, for a breath, while she goes over: what the room does to her time and the wool's.
export function woolPace(cat) {
  const g = cat.game; if (!g || g.do !== "hop" || !g.hop || !g.hop.flip) return 1;
  const u = g.t / g.hop.rise; return 1 - 0.62 * smooth01((u - 0.45) / 0.3) * (1 - smooth01((u - 1.45) / 0.3));
}
// she runs: at a gallop, a string of low jumps, turning as she goes
function gameRun(cat, g, dt, x, z, stopAt, you, most = 2.7) {
  const left = Math.hypot(x - cat.x, z - cat.z), want = Math.atan2(z - cat.z, x - cat.x), err = Math.abs(catOff(want, cat.a));
  cat.a = catTurn(cat.a, want, dt * (left < 0.4 ? 13 : 9));
  const pace = most * Math.max(0.12, 1 - err / 1.2) * (stopAt ? Math.min(1, 0.22 + left * 1.9) : 1);
  cat.speed += (pace - cat.speed) * Math.min(1, dt * 7);
  const step = Math.min(left, cat.speed * dt), nx = cat.x + Math.cos(cat.a) * step, nz = cat.z + Math.sin(cat.a) * step;
  if (catClear(nx, nz, nx, nz, BRUSH)) { cat.x = nx; cat.z = nz; }
  else for (let i = 0; i < 9; i++) {                          // along what she has brushed against, then: the nearest way that is free
    const a = want + (i & 1 ? 1 : -1) * Math.ceil(i / 2) * 0.4, px = cat.x + Math.cos(a) * step, pz = cat.z + Math.sin(a) * step;
    if (catClear(px, pz, px, pz, BRUSH)) { cat.x = px; cat.z = pz; break; }
    if (i === 8) cat.speed = 0;
  }
  if (you && !(you.sit > 0.1)) {                              // round your legs, not through them
    const ux = cat.x - you.x, uz = cat.z - you.z, d = Math.hypot(ux, uz) || 1e-3; if (d < 0.30) { const out = Math.min(0.30, d + 2.2 * dt), px = you.x + ux / d * out, pz = you.z + uz / d * out; if (catClear(px, pz, px, pz, BRUSH)) { cat.x = px; cat.z = pz; } }
  }
  const fast = smooth01((cat.speed - 1.0) / 0.8);
  g.stride = (g.stride || 0) + dt * 2 * Math.PI * (1.9 + 0.55 * cat.speed);
  const s = Math.sin(g.stride);
  cat.gallop = fast; cat.bound = g.stride; cat.y = 0.030 * fast * Math.max(0, s);
  catGoes(cat, step * (1 - 0.6 * fast));
  return left;
}
// how she bats it: which way and how fast, so that it comes to rest before your feet. One try for each picture
// (the wool's whole way is gone through for each), the straight one first.
const AT_FEET = 0.80;                                      // so far from you: in your view, and within reach of your hand
const TRIES = [0, 0.22, -0.22, 0.45, -0.45, 0.75, -0.75, 1.1, -1.1, 1.5, -1.5].map((a) => [a, 1]).concat([[0, 1.3], [0.35, 1.3], [-0.35, 1.3], [0.8, 1.3], [-0.8, 1.3], [1.3, 1.3], [-1.3, 1.3], [0.6, 0.7], [-0.6, 0.7], [1.2, 0.7], [-1.2, 0.7], [0.3, 1.2], [-0.3, 1.2], [0.1, 1.35], [-0.1, 1.35], [0.3, 1.05], [-0.3, 1.05], [0.55, 1.45], [-0.55, 1.45], [0.35, 1.5], [-0.35, 1.5]]);      // [how far to the side, how much harder]
function gameAim(cat, g, you) {
  const m = g.aim || (g.aim = { n: 0, best: null, least: 1e9 }); if (m.n >= TRIES.length || m.least < 0.30) return true;
  const b = g.ball, a0 = Math.atan2(you.z - b.z, you.x - b.x), far = Math.hypot(you.x - b.x, you.z - b.z), [side, hard] = TRIES[m.n++], a = a0 + side;
  if (g.do === "reach" && Math.cos(a - Math.atan2(cat.z - b.z, cat.x - b.x)) > 0.55) return false;            // (not through herself)
  const v = Math.min(3.9, hard * Math.sqrt(2 * (b.grip || 1.25) * Math.max(0.25, far - AT_FEET))), c = Object.assign({}, b, { vx: Math.cos(a) * v, vz: Math.sin(a) * v, vy: 0, y: 0.05, still: false });
  for (let i = 0; i < 200 && !c.still; i++) ballStep(c, 1 / 60);
  const off = Math.abs(Math.hypot(c.x - you.x, c.z - you.z) - AT_FEET);
  if (off < m.least) { m.least = off; m.best = [a, v]; }
  return m.n >= TRIES.length || m.least < 0.30;
}
// the leap itself (g.leap: from where, to where, how long). True when she is down.
function gameLeaps(cat, g, dt) {
  const l = g.leap, u = Math.min(1, g.t / l.T), arc = 0.07 + 0.13 * l.far;
  g.flies = true; cat.gallop = 0; cat.a = catTurn(cat.a, l.a, dt * 12); cat.speed = 0;
  cat.x = l.from[0] + (l.to[0] - l.from[0]) * u; cat.z = l.from[2] + (l.to[1] - l.from[2]) * u; cat.y = l.from[1] * (1 - u) + arc * 4 * u * (1 - u);
  cat.air = Math.sin(Math.PI * Math.min(1, u * 1.05)); cat.sit = catEase(cat.sit, 0, 12, dt); cat.pitch = 0.42 * Math.cos(Math.PI * u);
  if (u < 1) return false;
  cat.y = 0; cat.land = 0.5; cat.air = 0.25; return true;
}
const pawSet = (cat, i, x, y, z, w) => { const p = cat.paws[i]; p[0] = x; p[1] = y; p[2] = z; p[3] = w; };
function catGame(cat, dt, you, random) {
  const g = cat.game, b = g.ball, out = { look: { at: [b.x, b.y, b.z] } }, face = (to, rate) => { const was = cat.a; cat.a = catTurn(cat.a, to, dt * rate); const n = Math.abs(catOff(cat.a, was)); if (n > 1e-4) { cat.phase += dt * 9; out.gait = 0.6; } return Math.abs(catOff(to, cat.a)); };
  b.pull = null;
  g.t += dt; g.wayT += dt; g.flies = false; if (g.do !== "ready") cat.wag = catEase(cat.wag || 0, 0, 14, dt);
  const toWool = Math.atan2(b.z - cat.z, b.x - cat.x), apart = Math.hypot(b.x - cat.x, b.z - cat.z), rests = () => { cat.speed = 0; cat.gallop = catEase(cat.gallop || 0, 0, 14, dt); cat.y = catEase(cat.y, 0, 16, dt); };
  for (const p of cat.paws) p[3] = catEase(p[3], 0, 14, dt);
  if (catHome(cat.x, cat.z)) { const l = g.crumbs[g.crumbs.length - 1]; if (!l || Math.hypot(l[0] - cat.x, l[1] - cat.z) > 0.15) g.crumbs = [[cat.x, cat.z]]; }
  else if (!g.crumbs.length || Math.hypot(g.crumbs[g.crumbs.length - 1][0] - cat.x, g.crumbs[g.crumbs.length - 1][1] - cat.z) > 0.10) g.crumbs.push([cat.x, cat.z]);      // (into a corner no place of hers can be seen from: how she got there is how she gets out)
  if (g.prey) return catMouse(cat, g, dt, you, out, face, rests, toWool, apart);
  if (g.do === "ready") {                                     // the wool is in your hand: flat on the floor, all eyes, and her behind begins to go
    rests(); face(toWool, 6); out.stalk = 1; cat.wag = g.t < 0.3 ? 0 : catEase(cat.wag || 0, g.eager ? 1 : 0.45, 5, dt);
    cat.crouch = g.t > 0.25 ? 0.3 : 0.7;                        // (under 0.6 she wiggles: catStep)
  } else if (g.do === "see") {                                // it flies: one breath, and she is off (or up)
    rests(); out.stalk = 0.6; cat.crouch = 0;
    if (g.hop) { face(g.hop.face, 11); if (g.wayT >= g.hop.t - g.hop.rise) { g.hop.from = [cat.x, cat.z]; gameDo(g, "hop"); } }
    else { face(toWool, 9); if (g.t > 0.13) gameDo(g, "run"); }
  } else if (g.do === "judge") {                              // she lets it roll, follows it with her head, and then looks at you
    rests(); out.sit = 1;
    if (b.still && g.t > 1.2) { g.said = (g.said || 0) + dt; out.look = { at: [you.x, EYE + (you.y || 0) - (you.sit || 0), you.z] }; if (g.said > 0.7) { g.said = 0; g.news.push("watch"); gameDo(g, "wait"); } }
  } else if (g.do === "run") {
    const w = g.way, end = w[w.length - 1], now = wayAt(w, g.wayT);
    if (Math.hypot(now[0] - b.x, now[2] - b.z) > 0.05) { g.way = woolWay(b); g.wayT = 0; }                   // (something turned it aside)
    let to = null;
    for (let i = Math.round(g.wayT * 60); i < g.way.length; i += 2) { const p = g.way[i], d = Math.hypot(p[0] - cat.x, p[2] - cat.z); if (p[1] < 0.16 && Math.max(0, d - 0.5) / 2.3 <= i / 60 - g.wayT) { if (catSees(cat, p[0], p[2])) to = [p[0], p[2]]; break; } }
    if (!to) {                                                // not to be had straight: to where it will lie, or beside that, and round what stands between
      g.askIn = (g.askIn || 0) - dt;
      if (!g.via || g.askIn <= 0 || Math.hypot(g.via[0] - cat.x, g.via[1] - cat.z) < 0.10) {
        const goal = catClear(end[0], end[2], end[0], end[2]) ? [end[0], end[2]] : woolSpot(cat, end[0], end[2]); g.goal = goal; g.via = goal && gameWay(cat, goal); g.askIn = 0.3;
      }
      to = g.via;
    } else g.via = null;
    // near enough, and straight ahead: she leaves the floor for where it will be when she comes down
    let leap = null;
    for (let T = 0.24; T < 0.46 && !leap; T += 0.02) {
      const p = wayAt(g.way, g.wayT + T), d = Math.hypot(p[0] - cat.x, p[2] - cat.z), a = Math.atan2(p[2] - cat.z, p[0] - cat.x), far = d - HELD[0];
      if (p[1] > 0.12 || far < 0.12 || far > 0.80 || Math.abs((far - 0.12) / 0.68 * 0.20 + 0.24 - T) > 0.025 || Math.abs(catOff(a, cat.a)) > 0.45) continue;
      const x = cat.x + Math.cos(a) * far, z = cat.z + Math.sin(a) * far;
      if (catSees(cat, x, z) && !catThrough([cat.x, 0, cat.z], [x, 0, z], you)) leap = { T: T, far: far, a: a, from: [cat.x, cat.y, cat.z], to: [x, z] };
    }
    if (leap) { g.leap = leap; gameDo(g, "leap"); }
    else if (b.still && apart < 0.60 && !catSees(cat, b.x - Math.cos(toWool) * HELD[0], b.z - Math.sin(toWool) * HELD[0])) { const p = woolSpot(cat, b.x, b.z); if (p && catSees(cat, p[0], p[1])) { g.spot = p; g.aim = null; gameDo(g, "reach"); } else if (to) gameRun(cat, g, dt, to[0], to[1], false, you); else g.lost += dt; }
    else if (b.still && apart < 0.30) { rests(); if (face(toWool, 9) < 0.2) { g.has = true; g.grab = 0; g.news.push("pin"); gameDo(g, "pin"); } }
    else if (to) gameRun(cat, g, dt, to[0], to[1], b.still && to !== g.via, you); else g.lost += dt;
    out.gait = 1; if (g.t > 7 || g.lost > 0.5) gameDo(g, "lost");
  } else if (g.do === "leap") {
    const l = g.leap;
    if (gameLeaps(cat, g, dt)) {
      if (g.slips < 2 && random() < (g.slips ? 0.12 : 0.30)) {                                         // it squirts out from under her paws, and she is after it again
        const a = l.a + (random() < 0.5 ? -1 : 1) * (0.35 + random() * 0.5), v = 1.5 + random() * 0.7;
        b.vx = Math.cos(a) * v; b.vz = Math.sin(a) * v; b.vy = 0.7 + random() * 0.5; b.still = false; b.due = 0; g.slips++; g.way = woolWay(b); g.wayT = 0; g.news.push("slip"); gameDo(g, "skid");
      } else { g.has = true; g.grab = 0; g.news.push("pin"); gameDo(g, "pin"); }
    }
  } else if (g.do === "skid") { rests(); out.stalk = 0.7; if (g.t > 0.20) { face(toWool, 9); if (g.t > 0.30) gameDo(g, "run"); } }
  else if (g.do === "hop") {                                 // up on her hind legs and off, both paws for it, and down again with it
    const j = g.hop, k = j.k, up = g.t < j.rise, down = Math.sqrt(2 * j.up / 9.8), v = up ? g.t / j.rise : Math.min(1, (g.t - j.rise) / down);
    g.flies = true; cat.a = catTurn(cat.a, j.face, dt * 12);
    const A = up ? j.from : j.at, B = up ? j.at : j.end; cat.x = A[0] + (B[0] - A[0]) * v; cat.z = A[1] + (B[1] - A[1]) * v;
    cat.y = up ? j.up * (1 - (1 - v) * (1 - v)) : j.up * (1 - v * v);
    cat.pitch = up ? k.tilt * smooth01(v) * (j.flip ? 0.5 + 0.5 * v : 1) : j.flip ? k.tilt + (2 * Math.PI - k.tilt) * Math.sin(v * Math.PI / 2) : k.tilt * (1 - smooth01(v * 1.15));
    const open = Math.sin(Math.PI * Math.min(1, (up ? v * 0.5 : 0.5 + v * 0.5))); cat.air = 0.75 * open; cat.sit = catEase(cat.sit, 0, 12, dt);
    const reach = up ? smooth01(v * 1.6) : 1 - 0.0 * v, wide = g.has ? 0.049 : 0.049 + 0.040 * (1 - smooth01((v - 0.75) / 0.25));
    for (let i = 0; i < 2; i++) pawSet(cat, i, k.at[0], k.at[1], (i ? -1 : 1) * wide, reach);
    out.look = j.flip ? { yaw: 0, nod: 0.25 } : { at: [b.x, b.y, b.z] };
    const hp = catPoint(cat, k.at[0], k.at[1], 0);
    if (!g.has && (!up || v > 0.6 && Math.hypot(b.x - hp[0], b.y - hp[1], b.z - hp[2]) < 0.075)) { g.has = true; g.grab = 0; g.news.push("catch"); }
    if (!up && v >= 1) { cat.y = 0; cat.pitch = 0; cat.air = 0.2; cat.land = 0.8; g.proud = 1; if (j.flip) g.news.push("flip"); gameDo(g, "pin"); }
  } else if (g.do === "pin") {                                // both paws on it; then she thinks about what it is for
    rests(); out.stalk = g.t < 0.22 || !g.proud ? 0.75 : 0; if (g.proud && g.t > 0.22) { out.sit = 1; out.look = { at: [you.x, EYE + (you.y || 0) - (you.sit || 0), you.z] }; }
    if (!g.proud || g.t < 0.22) for (let i = 0; i < 2; i++) pawSet(cat, i, HELD[0] - 0.012, 0.104, (i ? -1 : 1) * 0.022, Math.min(1, g.t * 14));
    const ready = gameAim(cat, g, you);
    if (g.t > (g.proud ? 1.35 : 0.34) && ready) { g.proud = 0; if (!g.keep && !g.dug && random() < 0.6) { g.dug = true; g.hook = random() < 0.5 ? 0 : 1; g.news.push("dig"); gameDo(g, "dig"); } else if (g.keep) { gameDo(g, "keep"); g.news.push("keep"); } else gameDo(g, "turn"); }
  } else if (g.do === "dig") {                                // it is wool, after all: she works it with both paws, by turns, then hooks the loose end and pulls
    rests(); out.stalk = 0.85; const s = Math.sin(g.t * 15) * (1 - smooth01((g.t - 0.85) / 0.2)), u = Math.max(0, Math.min(1, (g.t - 1.0) / 0.75)), up = Math.sin(Math.PI * smooth01(u)); g.side = 0.010 * s;
    for (let i = 0; i < 2; i++) {
      if (i === g.hook && g.t > 0.95) { const at = [HELD[0] + 0.050 + 0.020 * up, 0.045 + 0.095 * up, (i ? -1 : 1) * (0.030 + 0.030 * up)]; pawSet(cat, i, at[0], at[1], at[2], 0.95); if (u < 0.80) { b.pull = catPoint(cat, at[0] + 0.012, at[1] - 0.008, at[2]); if (u > 0.05) out.look = { at: b.pull }; } }
      else pawSet(cat, i, HELD[0] - 0.012 + 0.030 * s * (i ? 1 : -1), 0.092 + 0.034 * Math.max(0, (i ? 1 : -1) * s), (i ? -1 : 1) * 0.026, 0.95);
    }
    if (g.t > 1.9) gameDo(g, "turn");
  } else if (g.do === "turn") {                               // round she goes with it, between her paws, till it lies between the two of you
    rests(); out.stalk = 0.45; const far = Math.hypot(you.x - b.x, you.z - b.z);
    pawSet(cat, 0, HELD[0], 0.06, 0.055, 0.8); pawSet(cat, 1, HELD[0], 0.06, -0.055, 0.8);
    if (face(g.aim.best ? g.aim.best[0] : Math.atan2(you.z - cat.z, you.x - cat.x), 6.5) < 0.06) { if (far < 0.95 || !g.aim.best) { g.has = false; b.y = 0.05; g.news.push("back"); gameDo(g, "wait"); } else { g.paw = random() < 0.5 ? 0 : 1; gameDo(g, "bat"); } }
    if (g.t > 1.6) gameDo(g, "bat");
  } else if (g.do === "reach") {                              // it lies against something: she comes up beside it and hooks it out
    const p = g.spot, near = Math.hypot(p[0] - cat.x, p[1] - cat.z);
    if (near > 0.02 && g.t < 4) { gameRun(cat, g, dt, p[0], p[1], true, you); out.gait = 1; }
    else { rests(); out.stalk = 0.5; if (face(toWool, 7) < 0.06 && gameAim(cat, g, you)) { if (!g.aim.best) gameDo(g, "lost"); else { g.paw = catOff(g.aim.best[0], cat.a) > 0 ? 1 : 0; gameDo(g, "bat"); } } }
  } else if (g.do === "bat") {                                // a paw goes back, and through
    rests(); out.stalk = 0.35; const u = g.t / 0.34, side = g.paw ? -1 : 1, reach = Math.min(0.215, Math.max(HELD[0], apart)), back = smooth01(u / 0.45), hit = smooth01((u - 0.45) / 0.22), off = 1 - smooth01((u - 0.80) / 0.20);
    pawSet(cat, g.paw, (reach - 0.075) * (1 - hit) + (reach + 0.030) * hit, 0.045 + 0.075 * back * (1 - hit), side * (0.050 - 0.030 * hit), Math.min(1, u * 6) * off);
    if (u > 0.58 && !g.gone) { g.gone = true; g.has = false; const a = g.aim && g.aim.best || [cat.a, 1.6]; b.vx = Math.cos(a[0]) * a[1]; b.vz = Math.sin(a[0]) * a[1]; b.vy = 0; b.y = 0.05; b.still = false; b.due = 0; g.news.push("back"); }
    if (u >= 1) { g.gone = false; gameDo(g, "wait"); }
  } else if (g.do === "wait") {                               // yours: she watches it go, then you
    rests(); face(Math.atan2(you.z - cat.z, you.x - cat.x), 3); if (g.t > 0.5) out.sit = 1; else out.stalk = 0.3;
    if (b.still && g.t > 1.4 && g.t % 3 > 1.1) out.look = { at: [you.x, EYE + (you.y || 0) - (you.sit || 0) - (you.low || 0), you.z] };
    if (!g.asked && b.still && g.t > 6) { g.asked = true; g.news.push("ask"); }
    if (g.t > 15) { g.news.push("bored"); gameDo(g, "over"); }
  } else if (g.do === "keep") {                               // hers: she lies down with it under her chin, and pats it from paw to paw
    rests(); out.lie = 1; const s = Math.sin(g.t * 7.5) * (1 - smooth01((g.t - 1.6) / 0.8)); g.side = 0.026 * s;
    for (let i = 0; i < 2; i++) pawSet(cat, i, 0.186, 0.030 + 0.030 * Math.max(0, (i ? 1 : -1) * s), (i ? -1 : 1) * 0.052 + g.side, smooth01(g.t * 3) * 0.95 * (1 - smooth01((g.t - 1.9) / 0.6)));
    if (g.t > 1.2) out.look = { at: [you.x, EYE + (you.y || 0) - (you.sit || 0), you.z] };
    if (g.t > 2.6) gameDo(g, "over");
  } else if (g.do === "lost") { rests(); out.sit = 1; if (g.t > 0.6) { g.news.push("lost"); gameDo(g, "over"); } }
  else rests();                                              // ("over": the room says so to her, and she is her own cat again: woolOver)
  if (!g.flies && g.do !== "run" && g.do !== "reach") cat.air = Math.min(cat.air, 0.3);
  // the wool goes where her paws have it
  if (g.has) {
    const k = g.do === "hop" ? g.hop.k.at : g.do === "keep" ? [HELD[0] + 0.056 * smooth01(g.t * 2.5), 0.05, 0] : HELD, p = g.do === "over" ? [b.x, b.y, b.z] : catPoint(cat, k[0], k[1], g.do === "keep" || g.do === "dig" ? g.side || 0 : 0); g.grab = Math.min(1, (g.grab || 0) + dt / 0.09);
    const x = b.x + (p[0] - b.x) * g.grab, z = b.z + (p[2] - b.z) * g.grab; ballRolls(b, x - b.x, z - b.z);
    b.x = x; b.z = z; b.y = Math.max(0.05, b.y + (p[1] - b.y) * g.grab); b.vx = b.vy = b.vz = 0; b.still = true;
  }
  return out;
}
// --- and with the mouse --------------------------------------------------------------------------------------
// The mouse (mouse.mjs) is out on the floor. She sees him: low, slow and long towards him, a wiggle, and she is on him.
// miss: this once he is quicker. She holds him under her paws, looks at you, and lets him go. False when she cannot get at
// him from where she is.
export function mouseSeen(cat, m, miss = false) {
  if (cat.game || !onFloor(cat) || !catHome(cat.x, cat.z) || !gameWay(cat, [m.x, m.z])) return false;
  const g = gameOn(cat, m); g.prey = true; g.miss = miss; g.crumbs = []; g.via = null; gameDo(g, "spot"); return true;
}
const WATCH = [-2.20, 1.01];                               // where she sits down before his hole
function catMouse(cat, g, dt, you, out, face, rests, to, apart) {
  const m = g.ball, eyes = [you.x, EYE + (you.y || 0) - (you.sit || 0), you.z], loose = m.do === "eat" || m.do === "dash", goes = (x, z, most, stop) => {
    g.askIn = (g.askIn || 0) - dt; if (!g.via || g.askIn <= 0 || Math.hypot(g.via[0] - cat.x, g.via[1] - cat.z) < 0.10) { g.via = gameWay(cat, [x, z]); g.askIn = 0.3; }
    out.gait = 1; if (g.via) { g.lost = 0; return gameRun(cat, g, dt, g.via[0], g.via[1], stop && Math.hypot(g.via[0] - x, g.via[1] - z) < 0.02, you, most); } g.lost = (g.lost || 0) + dt; return 9; };
  if (!loose && (g.do === "spot" || g.do === "creep" || g.do === "wiggle")) { g.via = null; gameDo(g, "chase"); }      // (something else has scared him off)
  if (g.do === "spot") { rests(); out.stalk = 0.55; cat.crouch = 0; face(to, 5); if (g.t > 0.7) gameDo(g, "creep"); }
  else if (g.do === "creep") {
    cat.crouch = 0; out.stalk = apart < 1.5 ? 1 : 0.6;
    if (m.do === "eat" && apart < 0.66 && catSees(cat, m.x, m.z)) { rests(); if (face(to, 7) < 0.12) gameDo(g, "wiggle"); }
    else if (m.do === "dash" && apart < 0.75) { rests(); face(to, 7); }
    else goes(m.x, m.z, apart > 1.5 ? 1.0 : 0.62, false);
    if (g.t > 14 || g.lost > 0.5) gameDo(g, "lost");
  } else if (g.do === "wiggle") {
    rests(); face(to, 7); out.stalk = 1; cat.crouch = 0.3; cat.wag = catEase(cat.wag || 0, 1, 5, dt);
    if (g.t > 0.95) {
      const far = Math.max(0.10, apart - HELD[0]), x = cat.x + Math.cos(to) * far, z = cat.z + Math.sin(to) * far; cat.crouch = 0;
      if (catThrough([cat.x, 0, cat.z], [x, 0, z], you)) { m.scared = true; g.via = null; gameDo(g, "lost"); }      // (your legs are in her way)
      else { g.leap = { T: 0.24 + Math.max(0, far - 0.12) / 0.68 * 0.20, far: far, a: to, from: [cat.x, cat.y, cat.z], to: [x, z] }; if (g.miss) g.news.push("bolt"); gameDo(g, "leap"); }
    }
  } else if (g.do === "leap") {
    if (gameLeaps(cat, g, dt)) { if (g.miss) { g.news.push("missed"); g.via = null; gameDo(g, "chase"); } else { g.has = true; g.grab = 0; m.do = "held"; m.t = 0; g.news.push("caught"); gameDo(g, "hold"); } }
  } else if (g.do === "hold") {                               // got him. Did you see that?
    rests(); out.stalk = 0.7; cat.wag = catEase(cat.wag || 0, 0.35, 5, dt);
    for (let i = 0; i < 2; i++) pawSet(cat, i, HELD[0] - 0.012, 0.050, (i ? -1 : 1) * 0.020, Math.min(1, g.t * 14));
    if (g.t > 0.9 && g.t < 2.7) out.look = { at: eyes };
    if (g.t > 3.4) { g.has = false; m.do = "free"; m.t = 0; g.news.push("let"); gameDo(g, "let"); }
  } else if (g.do === "let") {                                // off you go
    rests(); out.sit = 1; if (m.do === "home") { out.look = { at: eyes }; g.said = (g.said || 0) + dt; } if (g.said > 1.2 || g.t > 11) gameDo(g, "over");
  } else if (g.do === "chase") {                              // to his very door
    const left = goes(WATCH[0], WATCH[1], 1.5, true); if (left < 0.05) gameDo(g, "stare"); else if (g.t > 6 || g.lost > 0.5) gameDo(g, "over");
  } else if (g.do === "stare") {
    rests(); const hole = [-2.64, 0.03, -0.20]; face(Math.atan2(hole[2] - cat.z, hole[0] - cat.x), 6); out.look = { at: hole }; if (g.t < 2.2) out.stalk = 0.8; else out.sit = 1;
    if (g.t > 4.2) out.look = { at: eyes }; if (g.t > 5.6) gameDo(g, "over");
  } else if (g.do === "lost") { rests(); out.sit = 1; if (g.t > 0.8) gameDo(g, "over"); }
  else rests();
  if (!g.flies) cat.air = Math.min(cat.air, 0.3);
  if (g.has) {                                                // he goes where her paws have him, his nose out before them
    const p = catPoint(cat, HELD[0], 0, 0); g.grab = Math.min(1, (g.grab || 0) + dt / 0.08);
    m.x += (p[0] - m.x) * g.grab; m.z += (p[2] - m.z) * g.grab; m.a = catTurn(m.a, cat.a, dt * 9);
  }
  return out;
}
// The game is over, or something else calls: she is on the floor where she is, and her own cat.
export function woolOver(cat) {
  const g = cat.game; if (!g) return;
  if (g.ball) g.ball.pull = null;
  const lies = g.do === "over" && cat.lie > 0.5, out = g.crumbs, b = g.ball;
  const hers = !g.prey && !!g.has && !!b && Math.hypot(b.x - cat.x, b.z - cat.z) < 0.3;      // the wool lies between her paws
  cat.game = null; cat.paws = null; cat.gallop = 0; cat.wag = 0; cat.bout = null; cat.clawed = false; cat.leaves = false; cat.crouch = 0; cat.speed = 0; cat.y = 0; cat.pitch = 0; cat.air = 0; cat.path = []; cat.leg = null; cat.greet = false; cat.hurry = false; cat.fast = false;
  if (!catHome(cat.x, cat.z) && out.length) {              // in a corner: back to where she came from, and what lay between her paws goes with her
    const dx = out[0][0] - cat.x, dz = out[0][1] - cat.z; cat.x += dx; cat.z += dz;
    if (hers) { b.x += dx; b.z += dz; }
  }
  CAT_PLACES.here.at = [cat.x, 0, cat.z]; cat.place = "here"; cat.mode = "rest"; cat.restT = 0; cat.pose = lies ? "lie" : "sit"; cat.wait = 10;
}
