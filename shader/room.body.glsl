// The Parallel Shelf room, drawn by one fragment shader: every pixel sends a ray from the
// camera into the room and finds what it hits (walls, boxes, cylinders), then lights it.
// Basecamp 0.4.2 has no Qt Quick 3D, but it runs ShaderEffect, so this is real 3D there.
// Metres; x right, y up, z toward the door. The header (qt-header.glsl) declares the inputs:
//   cam, yaw, pitch, aspect, tanFov, time, shadows, fade, aimId, capture, lit, stride, striding, parcels, privacy, flip,
//   party (0..1: how far the party has come up), partyOn (its switch), spin (how far round the mirror ball has turned)
//   leap (0..1: your arms thrown up for a jump), dizzy (0..1: the third rakija), sips (glasses drunk), glass (how full the glass you drink from is)
//   floorTex noiseTex labelTex leatherTex paintingTex screensTex lightTex woodTex spinesTex armsTex
//   boardTex (the lettering of the contributors' board, set by the app from its list: red where the gold letters go, green where the gold lines go)
//   artTex (the pictures in the two frames, one over the other, drawn by the app from their strokes: clear while nothing hangs; between them the words on the plate by the door)
//   notesTex (the sticky notes on the requests board, drawn by the app from what readers asked for: clear where the cork shows)
//   readingTex (the Reading Shelf: where each of the reader's books stands in the small bookcase and the lettering of its spine, drawn by the app from the list; see readingBooks)
// The light on the walls, floor and ceiling is worked out beforehand with every lamp's
// shadow and the light the room throws back on itself, and kept in lightTex; lit says it is there.
// Things standing in the room are lit as the picture is drawn. Built with BAKE defined, this file
// works that light out.

const float X0 = -3.0, X1 = 2.3, Z0 = -2.3, Z1 = 2.3, RH = 3.1;      // a small room: a few steps each way

const int M_SKY = 0, M_FLOOR = 1, M_CEIL = 2, M_WALL = 3, M_BRICK = 4, M_WINDOW = 5, M_PAINT = 6, M_DARKWOOD = 7,
          M_WOOD = 8, M_BEIGE = 9, M_SCREEN = 10, M_KEYS = 11, M_BOOK = 12, M_LEATHER = 13, M_BRASS = 14, M_BULB = 15,
          M_SHADE = 16, M_GLASS = 17, M_SMALLFRAME = 18, M_EASEL = 19, M_CANVAS = 20, M_DOOR = 21, M_BLUEBOOK = 22,
          M_PAPER = 23, M_BLACK = 24, M_REVEAL = 25, M_CASE = 26, M_FRAME = 27, M_SIGNAL = 28, M_GILT = 29, M_PLATE = 30, M_PILOT = 31,
          M_BOOM = 32, M_BRIGHT = 33, M_PHONES = 34, M_TAPE = 35, M_BALL = 36, M_PIN = 37, M_BOARD = 38, M_SIGN = 39, M_NOTES = 40, M_NOTE = 41, M_PALETTE = 42, M_STACK = 43, M_JAR = 44, M_KBCASE = 45, M_MOUSE = 46, M_LAMBDA = 47, M_CAT = 48, M_WOOL = 49, M_SAND = 50, M_BOWL = 51, M_TREAT = 52, M_VASE = 53, M_BLOOM = 54, M_OFFICE = 55, M_HATCH = 56, M_SISAL = 57, M_SLATE = 58, M_DART = 59, M_CHALK = 60, M_MUS = 61, M_HOOP = 62, M_LINK = 63;
// (also 14 the paint station and 15 the canvases stood by it)
// things you can use (aimId): 1 shelves, 2 desk, 3 painting, 4 chair, 5 walkman, 6 (the frame on the table: not used), 7 artwork, 8 the notes board (requests) and the pad of notes on the desk, 9 delivery hatch, 10 privacy switch, 11 party switch, 12 contributors' board, 13 the rakija, 17 the dartboard

// The party: a mirror ball under the middle beam, and three small lamps under the beams turned to face it.
// With the party on the room's own lamps go down (DIM) and the ball turns, throwing the lamps' light about.
const vec3 BALL = vec3(0.0, 2.50, 0.0);
const float BALL_R = 0.14, BALL_DL = 0.0873;          // its size; how much of the way round one of its mirrors takes (5 degrees)
const vec3 PIN0 = vec3(-0.84, 2.84, 0.0), PIN1 = vec3(0.84, 2.84, 0.0), PIN2 = vec3(0.0, 2.84, -1.42);
const vec3 PINC0 = vec3(1.00, 0.78, 0.14), PINC1 = vec3(0.95, 0.20, 0.60), PINC2 = vec3(0.20, 0.80, 1.00);     // signal yellow, plum turned up, sky turned up
#define DIM (1.0 - 0.62 * party)
const float PARTY_SHIFT = 0.0715;                     // how far to move the lettering so PARTY: ON sits in the middle of its plate

bool noLamps = false;                    // set while a ray carries a lamp's own light: bulbs and cloth shades don't stop it
bool noGlass = false;                     // set while looking through the bottle and glasses, to see what is behind them
// 0, in a way that only shows at each point of the picture. What is reached through it is read there and then, and only
// where it is needed. Without it the graphics chip works out beforehand, for the whole picture, all that her bones, the
// darts and the mouse alone decide, and keeps that at hand: there is little room for it, and the room's own lost its place.
int late = 0;
struct Hit { float t; vec3 n; vec3 ln; int m; int o; vec3 lp; vec3 lo; vec3 hi; float k; };

// the armchair and the small frame are turned; these move rays into their own frame
const vec3 CHAIR = vec3(1.55, 0.0, -1.13);            // pushed back: the reading bookcase is within reach of its arm
const float TBZ = -0.18, TBY = 0.08;                   // the small table goes back with it, and stands 8 cm taller than it was drawn (its things are placed as before, then moved by these)
const float CHAIR_C = 0.764842, CHAIR_S = -0.644218;      // cos, sin of -0.7
const vec3 READ = vec3(1.20, 0.08, -2.14);              // the reading bookcase: against the back wall, from beside the desk to just behind the chair's arm
const float READ_C = 0.0, READ_S = -1.0;
const vec3 READ_LO = vec3(0.735, 0.0, -2.29), READ_HI = vec3(1.665, 0.72, -1.99);     // the room it takes up
// On the small table, in its own frame (its top is a circle of 0.34 m round 1.88, 0.12, at 0.64 up):
const vec3 SIGN_T = vec3(1.6071, 0.64, 0.0282);         // a small UNDER CONSTRUCTION card on the table, in front of the player and facing as it does
const vec3 SFRAME = vec3(2.0868, 0.64, 0.0095);          // the frame, at the back by the wall on the chair's side,
const float SFRAME_C = -0.830054, SFRAME_S = -0.557684;       // cos, sin of -2.55: square to whoever sits in the chair
const vec3 BOOM = vec3(1.7421, 0.64, 0.0600);          // the cassette player, at the front of the table,
const float BOOM_C = -0.628174, BOOM_S = -0.778073;       // cos, sin of -2.25: its face to the chair and the room alike
const vec3 PHONES = vec3(1.9607, 0.64, -0.1233);        // the headphones, laid flat beside the player at the chair's edge, in front of the frame
const float PHONES_C = -0.712033, PHONES_S = 0.702146;   // cos, sin of -3.92
const vec2 CORD0 = vec2(1.7981, -0.1209), CORD1 = vec2(1.7577, -0.1663), CORD2 = vec2(1.8159, -0.2145), CORD3 = vec2(1.8465, -0.1744);   // their lead on the table top, from the player's socket to a cup
const vec2 RAKIJA = vec2(1.775, 0.360), GLASS1 = vec2(1.690, 0.330), GLASS2 = vec2(1.725, 0.255);   // the bottle at the table's near edge, on the easel's side of the player, the two glasses in front of it: poured, ready, within reach
// A book has just come down the hatch (hatchPing: seconds since): its lamp flares and flickers, then settles
// to the slow pulse it keeps while a book waits.
// (first the lamps of its cable box light in turn, HATCH_RUN seconds; then the book falls, and its bulb flares)
const float HATCH_RUN = 0.85;
bool hatchLit() { return parcels > 1.5 || (parcels > 0.5 && hatchPing > HATCH_RUN); }
float hatchFlare() { float t = hatchPing - HATCH_RUN; return t < 0.0 ? 1.0 : 1.0 + 0.9 * exp(-t * 1.4) * (0.75 + 0.25 * sin(t * 9.0)); }
vec3 toLocal(vec3 v, float c, float s) { return vec3(c * v.x - s * v.z, v.y, s * v.x + c * v.z); }
vec3 toWorld(vec3 v, float c, float s) { return vec3(c * v.x + s * v.z, v.y, -s * v.x + c * v.z); }
// The paint station, along the right wall and well clear of the door: an easel turned a little toward whoever
// walks in and leaning back, a chair before it, a stool with the palette at the painter's left hand (the side
// away from the door, so the way round the easel stays clear), and the canvases you kept stood against the
// wall in the corner behind it, reached by that way round.
const vec3 EASEL = vec3(1.68, 0.0, 0.92);
const float EASEL_C = 0.258819, EASEL_S = -0.965926;      // cos, sin of the turn: its face looks into the room, 15 degrees toward the door
const float LEAN_C = 0.992546, LEAN_S = 0.121869;         // it leans back 7 degrees
const float STACK_C = 0.970296, STACK_S = 0.241922;       // the canvases lean 14 degrees on the wall
const vec3 STOOL = vec3(1.24, 0.0, 0.72);
vec3 leanIn(vec3 v, float c, float s) { return vec3(v.x, c * v.y - s * v.z, s * v.y + c * v.z); }
vec3 leanOut(vec3 v, float c, float s) { return vec3(v.x, c * v.y + s * v.z, -s * v.y + c * v.z); }
vec3 toEasel(vec3 p) { return leanIn(toLocal(p - EASEL, EASEL_C, EASEL_S) - vec3(0.0, 0.0, 0.12), LEAN_C, LEAN_S); }
vec3 toEaselDir(vec3 d) { return leanIn(toLocal(d, EASEL_C, EASEL_S), LEAN_C, LEAN_S); }
// a canvas on the wall stack: across it (toward the door), up it, out of its face
vec3 toStack(vec3 v) { return vec3(v.z, STACK_S * v.x + STACK_C * v.y, -STACK_C * v.x + STACK_S * v.y); }
vec3 fromStack(vec3 v) { return vec3(STACK_S * v.y - STACK_C * v.z, STACK_C * v.y + STACK_S * v.z, v.x); }
float hash1(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

// --- intersections -----------------------------------------------------------------------
// Where a hit lies (lp) and its normal in its thing's own frame (ln) are worked out once, for the hit that
// stands, not for every thing a look is tried on. tl: how far off the hit was that they were last settled for.
float tl = -1.0;
void settle(vec3 ro, vec3 rd, inout Hit h) { h.lp = ro + rd * h.t; h.ln = h.n; tl = h.t; }
float iBox(vec3 ro, vec3 inv, vec3 lo, vec3 hi, out vec3 n) {
    vec3 t0 = (lo - ro) * inv, t1 = (hi - ro) * inv;
    vec3 a = min(t0, t1), b = max(t0, t1);
    float tn = max(max(a.x, a.y), a.z), tf = min(min(b.x, b.y), b.z);
    n = vec3(0.0);
    if (tn > tf || tn <= 1e-4) return 1e9;
    if (tn == a.x) n = vec3(-sign(inv.x), 0.0, 0.0);
    else if (tn == a.y) n = vec3(0.0, -sign(inv.y), 0.0);
    else n = vec3(0.0, 0.0, -sign(inv.z));
    return tn;
}
// for bounds and shadows: distance to the box, 0 inside, 1e9 for a miss
float sBox(vec3 ro, vec3 inv, vec3 lo, vec3 hi) {
    vec3 t0 = (lo - ro) * inv, t1 = (hi - ro) * inv;
    vec3 a = min(t0, t1), b = max(t0, t1);
    float tn = max(max(a.x, a.y), a.z), tf = min(min(b.x, b.y), b.z);
    return (tn > tf || tf < 0.0) ? 1e9 : max(tn, 0.0);
}
void addBox(vec3 ro, vec3 rd, vec3 inv, vec3 lo, vec3 hi, int m, int o, float k, inout Hit h) {
    vec3 n; float t = iBox(ro, inv, lo, hi, n);
    if (t < h.t) { h.t = t; h.n = n; h.m = m; h.o = o; h.lo = lo; h.hi = hi; h.k = k; }
}
// upright cylinder standing on c
void addCyl(vec3 ro, vec3 rd, vec3 c, float r, float hh, int m, int o, inout Hit h) {
    vec2 oc = ro.xz - c.xz;
    float a = dot(rd.xz, rd.xz), b = dot(oc, rd.xz), cc = dot(oc, oc) - r * r;
    float t = 1e9; vec3 n = vec3(0.0);
    float d = b * b - a * cc;
    if (a > 1e-9 && d >= 0.0) {
        float ts = (-b - sqrt(d)) / a, y = ro.y + rd.y * ts;
        if (ts > 1e-4 && y > c.y && y < c.y + hh) { t = ts; vec2 q = (oc + rd.xz * ts) / r; n = vec3(q.x, 0.0, q.y); }
    }
    if (abs(rd.y) > 1e-6) {
        float yc = rd.y < 0.0 ? c.y + hh : c.y, tc = (yc - ro.y) / rd.y;
        vec2 qc = oc + rd.xz * tc;
        if (tc > 1e-4 && tc < t && dot(qc, qc) < r * r) { t = tc; n = vec3(0.0, rd.y < 0.0 ? 1.0 : -1.0, 0.0); }
    }
    if (t < h.t) { h.t = t; h.n = n; h.m = m; h.o = o; h.lo = c; h.hi = c + vec3(r, hh, r); h.k = -1.0; }
}
void addSph(vec3 ro, vec3 rd, vec3 c, float r, int m, inout Hit h) {
    vec3 oc = ro - c; float b = dot(oc, rd), d = b * b - dot(oc, oc) + r * r;
    if (d < 0.0) return;
    float t = -b - sqrt(d);
    if (t > 1e-4 && t < h.t) { h.t = t; h.n = (ro + rd * t - c) / r; h.m = m; h.o = 0; h.lo = c; h.hi = c; h.k = 0.0; }
}

// a rod from a to b (after Inigo Quilez's capped-cylinder intersection, MIT licence)
void addRod(vec3 ro, vec3 rd, vec3 a, vec3 b, float r, int m, int o, float k, inout Hit h) {
    vec3 ba = b - a, oc = ro - a;
    float baba = dot(ba, ba), bard = dot(ba, rd), baoc = dot(ba, oc);
    float k2 = baba - bard * bard, k1 = baba * dot(oc, rd) - baoc * bard, k0 = baba * dot(oc, oc) - baoc * baoc - r * r * baba;
    float q = k1 * k1 - k2 * k0;
    if (q < 0.0 || k2 < 1e-9) return;
    q = sqrt(q);
    float t = (-k1 - q) / k2, y = baoc + t * bard;
    vec3 n;
    if (y > 0.0 && y < baba) n = (oc + t * rd - ba * y / baba) / r;                 // its side
    else {
        t = ((y < 0.0 ? 0.0 : baba) - baoc) / bard;                                 // an end
        if (abs(k1 + k2 * t) >= q) return;
        n = ba * sign(y) / sqrt(baba);
    }
    if (t > 1e-4 && t < h.t) { h.t = t; h.n = n; h.m = m; h.o = o; h.lo = a; h.hi = b; h.k = k; }
}
// a strip bent round an upright axis through c: from radius r0 to r1, hh tall, and only the part beyond zmin from the axis (in z)
void addArc(vec3 ro, vec3 rd, vec3 c, float r0, float r1, float hh, float zmin, int m, int o, float k, inout Hit h) {
    vec3 oc = ro - c;
    float a = dot(rd.xz, rd.xz), b = dot(oc.xz, rd.xz), cc = dot(oc.xz, oc.xz);
    float t = 1e9; vec3 n = vec3(0.0);
    if (a > 1e-9) {
        float d1 = b * b - a * (cc - r1 * r1);
        if (d1 < 0.0) return;
        float ts = (-b - sqrt(d1)) / a; vec3 q = oc + rd * ts;                      // its outer face
        if (ts > 1e-4 && q.y > 0.0 && q.y < hh && q.z > zmin) { t = ts; n = vec3(q.x, 0.0, q.z) / r1; }
        float d0 = b * b - a * (cc - r0 * r0);
        if (d0 > 0.0) {
            ts = (-b + sqrt(d0)) / a; q = oc + rd * ts;                             // its inner face, seen across the hollow
            if (ts > 1e-4 && ts < t && q.y > 0.0 && q.y < hh && q.z > zmin) { t = ts; n = -vec3(q.x, 0.0, q.z) / r0; }
        }
    }
    if (abs(rd.y) > 1e-6) {
        float tc = ((rd.y < 0.0 ? hh : 0.0) - oc.y) / rd.y; vec3 q = oc + rd * tc; float rr = dot(q.xz, q.xz);
        if (tc > 1e-4 && tc < t && rr > r0 * r0 && rr < r1 * r1 && q.z > zmin) { t = tc; n = vec3(0.0, rd.y < 0.0 ? 1.0 : -1.0, 0.0); }   // an edge
    }
    if (t < h.t) { h.t = t; h.n = n; h.m = m; h.o = o; h.lo = c; h.hi = c + vec3(r1, hh, r1); h.k = k; }
}

// rounded box around c: s is the half size inside the rounding, r the rounding
// (after Inigo Quilez's rounded-box intersection, MIT licence)
float iRBox(vec3 ro, vec3 rd, vec3 s, float r) {
    vec3 m = 1.0 / mix(rd, vec3(1e-6), lessThan(abs(rd), vec3(1e-6)));
    vec3 n = m * ro, k = abs(m) * (s + r);
    vec3 t1 = -n - k, t2 = -n + k;
    float tN = max(max(t1.x, t1.y), t1.z), tF = min(min(t2.x, t2.y), t2.z);
    if (tN > tF || tF < 0.0) return 1e9;
    float t = tN;
    vec3 pos = ro + t * rd, sg = sign(pos);
    vec3 o = ro * sg, d = rd * sg;
    pos = pos * sg - s;
    pos = max(pos.xyz, pos.yzx);
    if (min(min(pos.x, pos.y), pos.z) < 0.0) return t > 1e-4 ? t : 1e9;
    vec3 oc = o - s, dd = d * d, oo = oc * oc, od = oc * d;
    float ra2 = r * r;
    t = 1e20;
    float a, b = od.x + od.y + od.z, c = oo.x + oo.y + oo.z - ra2, q = b * b - c;
    if (q > 0.0) t = -b - sqrt(q);
    a = dd.y + dd.z; b = od.y + od.z; c = oo.y + oo.z - ra2; q = b * b - a * c;
    if (q > 0.0) { q = (-b - sqrt(q)) / a; if (q > 0.0 && q < t && abs(o.x + d.x * q) < s.x) t = q; }
    a = dd.z + dd.x; b = od.z + od.x; c = oo.z + oo.x - ra2; q = b * b - a * c;
    if (q > 0.0) { q = (-b - sqrt(q)) / a; if (q > 0.0 && q < t && abs(o.y + d.y * q) < s.y) t = q; }
    a = dd.x + dd.y; b = od.x + od.y; c = oo.x + oo.y - ra2; q = b * b - a * c;
    if (q > 0.0) { q = (-b - sqrt(q)) / a; if (q > 0.0 && q < t && abs(o.z + d.z * q) < s.z) t = q; }
    return (t > 1e19 || t <= 1e-4) ? 1e9 : t;
}
void addRBox(vec3 ro, vec3 rd, vec3 c, vec3 s, float r, int m, int o, float k, inout Hit h) {
    float t = iRBox(ro - c, rd, s, r);
    if (t < h.t) {
        vec3 q = ro + rd * t - c;
        h.t = t; h.n = sign(q) * normalize(max(abs(q) - s, 0.0) + 1e-6); h.m = m; h.o = o;
        h.lo = c - s - r; h.hi = c + s + r; h.k = k;
    }
}

// The keyboard at the λ, and its mouse. The case is one moulded piece. Every row of keys is a bar of its own
// standing in a well of the case, the back rows a little higher, so the rows part and cover one another as
// you move; the keys along a row are cut into its top (keySpan says where each begins and ends).
const vec3 KB = vec3(-0.0785, 0.817, -1.688);       // the key field's back left corner, on the case's top
const float KU = 0.019;                              // a key: 19 mm
// the key of the main block that u (in keys from the left) falls on, in row 0 (function keys) to 5 (space bar):
// where it begins and ends. Between two groups of function keys there is no key: the end comes before the beginning.
vec2 keySpan(float row, float u) {
    if (row < 0.5) {
        if (u < 1.0) return vec2(0.0, 1.0);
        float g = u < 2.0 ? -1.0 : (u < 6.0 ? 2.0 : (u < 6.5 ? -1.0 : (u < 10.5 ? 6.5 : (u < 11.0 ? -1.0 : 11.0))));
        if (g < 0.0) return vec2(1.0, 0.0);
        float k = floor(u - g); return vec2(g + k, g + k + 1.0);
    }
    if (row > 4.5) {
        if (u < 3.75) { float k = floor(u / 1.25); return vec2(k, k + 1.0) * 1.25; }
        if (u < 10.0) return vec2(3.75, 10.0);
        float k = min(floor((u - 10.0) / 1.25), 3.0); return 10.0 + vec2(k, k + 1.0) * 1.25;
    }
    float a = row < 1.5 ? 0.0 : (row < 2.5 ? 1.5 : (row < 3.5 ? 1.75 : 2.25)), b = row < 1.5 ? 13.0 : (row < 2.5 ? 13.5 : (row < 3.5 ? 12.75 : 12.25));
    if (u < a) return vec2(0.0, a);
    if (u >= b) return vec2(b, 15.0);
    float k = floor(u - a); return vec2(a + k, a + k + 1.0);
}
float keyRowZ(float row) { return KB.z + (row < 0.5 ? 0.0 : 0.026 + (row - 1.0) * KU); }
void keyBar(vec3 ro, vec3 rd, float row, float cluster, float u0, float u1, inout Hit h) {
    float z0 = keyRowZ(row), top = KB.y + 0.0072 + (5.0 - row) * 0.0011;
    vec3 lo = vec3(KB.x + u0 * KU + 0.0009, KB.y - 0.002, z0 + 0.0009), hi = vec3(KB.x + u1 * KU - 0.0009, top, z0 + KU - 0.0009);
    addRBox(ro, rd, (lo + hi) * 0.5, (hi - lo) * 0.5 - 0.0016, 0.0016, M_KEYS, 2, row + 10.0 * cluster, h);
}
void keyboard(vec3 at, vec3 rd, vec3 inv, float along, inout Hit room) {      // along: how far to the right of the place it is drawn at
    vec3 ro = at - vec3(along, 0.0, 0.0);
    Hit h = room;
    if (sBox(ro, inv, vec3(-0.095, 0.795, -2.12), vec3(0.55, 0.836, -1.50)) >= h.t) return;
    addBox(ro, rd, inv, vec3(0.385, 0.80, -1.705), vec3(0.545, 0.8022, -1.505), M_MOUSE, 2, 1.0, h);            // a mat,
    addRBox(ro, rd, vec3(0.462, 0.8168, -1.612), vec3(0.018, 0.0035, 0.037), 0.011, M_MOUSE, 2, 0.0, h);        // the mouse on it,
    addRod(ro, rd, vec3(0.462, 0.8070, -1.656), vec3(0.468, 0.8040, -1.745), 0.0021, M_MOUSE, 2, 2.0, h);       // and its lead, round the side of the computer
    addRod(ro, rd, vec3(0.468, 0.8040, -1.745), vec3(0.446, 0.8040, -1.850), 0.0021, M_MOUSE, 2, 2.0, h);
    addRod(ro, rd, vec3(0.446, 0.8040, -1.850), vec3(0.402, 0.8040, -1.950), 0.0021, M_MOUSE, 2, 2.0, h);
    addRod(ro, rd, vec3(0.402, 0.8040, -1.950), vec3(0.388, 0.8040, -2.110), 0.0021, M_MOUSE, 2, 2.0, h);
    addRod(ro, rd, vec3(0.030, 0.8075, -1.697), vec3(0.028, 0.8040, -1.728), 0.0024, M_MOUSE, 2, 2.0, h);       // the keyboard's lead, in under the computer
    addRod(ro, rd, vec3(0.028, 0.8040, -1.728), vec3(0.052, 0.8040, -1.775), 0.0024, M_MOUSE, 2, 2.0, h);
    if (sBox(ro, inv, vec3(-0.093, 0.795, -1.705), vec3(0.373, 0.836, -1.535)) < h.t) {
    addRBox(ro, rd, vec3(0.14, 0.8085, -1.62), vec3(0.226, 0.0045, 0.076), 0.004, M_KBCASE, 2, 0.0, h);         // the case
    keyBar(ro, rd, 0.0, 0.0, 0.0, 1.0, h); keyBar(ro, rd, 0.0, 0.0, 2.0, 6.0, h);                               // Esc, and the function keys in fours
    keyBar(ro, rd, 0.0, 0.0, 6.5, 10.5, h); keyBar(ro, rd, 0.0, 0.0, 11.0, 15.0, h);
    for (int r = 1; r <= 5; r++) {
        keyBar(ro, rd, float(r), 0.0, 0.0, 15.0, h);                                                            // the five rows of the main block,
        keyBar(ro, rd, float(r), 2.0, 19.0, 23.0, h);                                                           // of the number pad,
        if (r <= 2 || r == 5) keyBar(ro, rd, float(r), 1.0, 15.5, 18.5, h);                                     // and the keys between: six, and the arrows
    }
    keyBar(ro, rd, 0.0, 1.0, 15.5, 18.5, h);
    keyBar(ro, rd, 4.0, 1.0, 16.5, 17.5, h);
    }
    if (h.t < room.t) { h.lo.x += along; h.hi.x += along; room = h; }
}

// --- the room ---------------------------------------------------------------------------------
const vec3 WIN_LO = vec3(-1.825, 1.30, Z0), WIN_HI = vec3(0.475, 2.80, Z0);   // the window: over the desk, as wide as the three computers and their elbow room
const vec2 WIN_S = vec2(2.30, 1.50), WIN_N = vec2(6.0, 3.0);          // its size; its panes, across and up
const float GZ = Z0 - 0.16;                           // the glass, set back in the wall
const vec2 PIC_C = vec2(1.22, 1.85), PIC_H = vec2(0.46, 0.331);     // the painting's canvas: centre and half size on the back wall
const float PIC_W = 0.10;                             // how wide its frame is
const float ART_Z = -0.85;                            // the frame that is yours, on the right wall: where its middle is along the wall
const float LIKED_X = 1.62;                            // the picture most readers like, on the wall by the door: the same
const vec2 BOARD_C = vec2(-1.85, 1.85), BOARD_H = vec2(0.44, 0.62);   // the contributors' board, on the wall by the door, on the hatch's side of it: centre and half size of its panel
const float BOARD_W = 0.05;                           // how wide its frame is
const vec2 BOARD_PX = vec2(1760.0, 3280.0);           // the picture its lettering is in: two dots to the millimetre
// The same picture has, under the board's own part, what is drawn on the dartboard: the ring of its numbers, and the two slates.
const float BOARD_V = 1240.0 / 1640.0;                 // how much of its height the contributors' board has
const vec4 DART_NUM = vec4(0.0, BOARD_V, 400.0 / 880.0, 400.0 / 1640.0), DART_YOURS = vec4(420.0 / 880.0, BOARD_V, 160.0 / 880.0, 400.0 / 1640.0),
           DART_THEIRS = vec4(620.0 / 880.0, BOARD_V, 160.0 / 880.0, 400.0 / 1640.0);         // each: where it begins, and its size (yours on the left as you face it)
const vec3 BOARD_LAMP = vec3(-1.85, 2.56, Z1 - 0.20);  // the brass light over it
// The notes board: cork in an oak frame on the back wall, between the shelves and the window, with a light of
// its own. Readers' requests hang on it as sticky notes (notesTex), so they can be read from the room.
const vec2 NOTES_LO = vec2(-2.56, 1.08), NOTES_HI = vec2(-1.97, 1.96);
const vec3 NOTES_LAMP = vec3(-2.265, 2.09, Z0 + 0.21);
// The three computers: where books are got, the wiki (the black one), and the system. crtX: the middle of each, from
// the left; crtOf: which one a point at the desk belongs to. The first two have a keyboard and a mouse.
const float CRT_X0 = -1.18, CRT_STEP = 0.66;
float crtX(float i) { return CRT_X0 + CRT_STEP * i; }
float crtOf(float x) { return clamp(floor((x - CRT_X0 + 0.255) / CRT_STEP), 0.0, 2.0); }
const float CRT_SHOWS[3] = float[3](1.0, 2.0, 0.0);          // which third of the screens' picture each one shows

// The maker's mark on each computer: the Logos lambda, its outline taken from the mark as Logos publishes it, one unit tall.
const int MARK_N = 97;
const vec2 MARK[97] = vec2[97](vec2(0.1954, -0.5000), vec2(0.1756, -0.4991), vec2(0.1465, -0.4938), vec2(0.1188, -0.4832), vec2(0.0940, -0.4671), vec2(0.0735, -0.4457), vec2(0.0578, -0.4206), vec2(0.0463, -0.3933), vec2(0.0336, -0.3354), vec2(0.0252, -0.2270), vec2(0.0220, -0.0887), vec2(0.0212, -0.0788), vec2(0.0150, -0.0720), vec2(0.0065, -0.0763), vec2(0.0010, -0.0845), vec2(-0.2022, -0.4579), vec2(-0.2130, -0.4744), vec2(-0.2285, -0.4865), vec2(-0.2470, -0.4932), vec2(-0.2665, -0.4963), vec2(-0.3060, -0.4949), vec2(-0.3253, -0.4907), vec2(-0.3430, -0.4821), vec2(-0.3573, -0.4686), vec2(-0.3662, -0.4510), vec2(-0.3677, -0.4413), vec2(-0.3636, -0.4221), vec2(-0.3531, -0.4054), vec2(-0.2193, -0.2215), vec2(-0.1012, -0.0508), vec2(-0.0273, 0.0662), vec2(-0.0129, 0.0922), vec2(0.0102, 0.1468), vec2(0.0158, 0.1657), vec2(0.0181, 0.1853), vec2(0.0159, 0.2446), vec2(0.0121, 0.2740), vec2(0.0053, 0.3028), vec2(-0.0055, 0.3304), vec2(-0.0157, 0.3473), vec2(-0.0293, 0.3616), vec2(-0.0463, 0.3718), vec2(-0.0647, 0.3787), vec2(-0.0842, 0.3819), vec2(-0.1040, 0.3815), vec2(-0.1234, 0.3781), vec2(-0.1515, 0.3687), vec2(-0.1854, 0.3491), vec2(-0.1949, 0.3512), vec2(-0.2021, 0.3578), vec2(-0.2053, 0.3670), vec2(-0.2050, 0.3768), vec2(-0.1991, 0.3957), vec2(-0.1863, 0.4224), vec2(-0.1695, 0.4468), vec2(-0.1493, 0.4685), vec2(-0.1250, 0.4853), vec2(-0.0972, 0.4955), vec2(-0.0678, 0.4997), vec2(-0.0382, 0.4993), vec2(-0.0090, 0.4944), vec2(0.0187, 0.4840), vec2(0.0434, 0.4676), vec2(0.0636, 0.4460), vec2(0.0792, 0.4208), vec2(0.0910, 0.3936), vec2(0.1000, 0.3653), vec2(0.1131, 0.2974), vec2(0.1176, 0.2582), vec2(0.1226, 0.1693), vec2(0.1251, -0.0580), vec2(0.1293, -0.1667), vec2(0.1374, -0.2553), vec2(0.1492, -0.3134), vec2(0.1605, -0.3407), vec2(0.1723, -0.3565), vec2(0.1889, -0.3672), vec2(0.2077, -0.3731), vec2(0.2274, -0.3746), vec2(0.2471, -0.3730), vec2(0.2662, -0.3682), vec2(0.2844, -0.3605), vec2(0.3098, -0.3452), vec2(0.3320, -0.3256), vec2(0.3411, -0.3221), vec2(0.3507, -0.3237), vec2(0.3589, -0.3292), vec2(0.3647, -0.3372), vec2(0.3676, -0.3465), vec2(0.3662, -0.3563), vec2(0.3537, -0.3831), vec2(0.3386, -0.4086), vec2(0.3210, -0.4325), vec2(0.3013, -0.4546), vec2(0.2789, -0.4741), vec2(0.2532, -0.4886), vec2(0.2248, -0.4972));
float markAt(vec2 p) {                                  // how far p is outside the outline (inside: below 0)
    float d = 1e9; bool in_ = false; vec2 a = MARK[MARK_N - 1];
    for (int i = 0; i < MARK_N; i++) {
        vec2 b = MARK[i], e = b - a, w = p - a, g = w - e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
        d = min(d, dot(g, g));
        if ((a.y > p.y) != (b.y > p.y) && p.x < e.x * w.y / e.y + a.x) in_ = !in_;
        a = b;
    }
    return in_ ? -sqrt(d) : sqrt(d);
}

// the window: a steel frame set back in the wall, and thin steel bars that stand in front of the glass
void windowFrame(vec3 ro, vec3 rd, vec3 inv, inout Hit h) {
    if (sBox(ro, inv, vec3(WIN_LO.xy, GZ), vec3(WIN_HI.xy, GZ + 0.09)) >= h.t) return;
    float x0 = WIN_LO.x, x1 = WIN_HI.x, y0 = WIN_LO.y, y1 = WIN_HI.y;
    addBox(ro, rd, inv, vec3(x0, y0, GZ), vec3(x0 + 0.05, y1, GZ + 0.07), M_FRAME, 0, 0.0, h);
    addBox(ro, rd, inv, vec3(x1 - 0.05, y0, GZ), vec3(x1, y1, GZ + 0.07), M_FRAME, 0, 0.0, h);
    addBox(ro, rd, inv, vec3(x0, y1 - 0.05, GZ), vec3(x1, y1, GZ + 0.07), M_FRAME, 0, 0.0, h);
    addBox(ro, rd, inv, vec3(x0, y0, GZ), vec3(x1, y0 + 0.06, GZ + 0.085), M_FRAME, 0, 0.0, h);          // bottom rail
    for (int i = 1; i < 6; i++) {
        float x = x0 + WIN_S.x * float(i) / WIN_N.x;
        addBox(ro, rd, inv, vec3(x - 0.011, y0, GZ), vec3(x + 0.011, y1, GZ + 0.045), M_FRAME, 0, 0.0, h);
    }
    for (int j = 1; j < 3; j++) {
        float y = y0 + WIN_S.y * float(j) / WIN_N.y;
        addBox(ro, rd, inv, vec3(x0, y - 0.011, GZ), vec3(x1, y + 0.011, GZ + 0.045), M_FRAME, 0, 0.0, h);
    }
}
// how much light gets through the window at a point of it (0 behind a bar, 1 through glass); f as faceUV gives
float paneMask(vec2 f) {
    if (f.x <= 0.0 || f.x >= 1.0 || f.y <= 0.0 || f.y >= 1.0) return 0.0;
    vec2 m = vec2(f.x, 1.0 - f.y) * WIN_S, cell = WIN_S / WIN_N;              // metres from the left, from the bottom
    vec2 b = abs(fract(m / cell + 0.5) - 0.5) * cell;                          // metres to the nearest bar
    return smoothstep(0.011, 0.03, b.x) * smoothstep(0.011, 0.03, b.y)
         * smoothstep(0.05, 0.07, min(m.x, WIN_S.x - m.x)) * smoothstep(0.06, 0.08, m.y) * smoothstep(0.05, 0.07, WIN_S.y - m.y);
}
// A lambda, the Logos mark, printed in cyan plastic: a phone stand. It stands on the desk behind the pad of
// notes, turned a little to the room. Its outline and its measures are the stand's own, point for point, half
// as big again: 12 cm tall, 2.7 cm deep, its edges eased as a print's are. From the left foot a plate little
// more than a millimetre thick runs out along the desk and turns up at its end: a phone stands on the plate,
// held by the turned-up end, and leans back on the hook.
const vec3 LAM = vec3(-1.745, 0.80, -1.885);
const float LAM_C = 0.970296, LAM_S = -0.241922, LAM_T = 0.0135;      // its turn; half its depth
const int LAM_N = 63;
const vec2 LAM_OUT[63] = vec2[63](vec2(-0.00299, 0.11891), vec2(-0.01052, 0.11892), vec2(-0.01655, 0.11669), vec2(-0.01893, 0.11473), vec2(-0.02257, 0.11012), vec2(-0.02505, 0.10380), vec2(-0.02460, 0.10209), vec2(-0.02323, 0.10113), vec2(-0.02167, 0.10143), vec2(-0.01699, 0.10401), vec2(-0.01118, 0.10506), vec2(-0.00616, 0.10405), vec2(-0.00315, 0.10224), vec2(-0.00070, 0.09889), vec2(0.00028, 0.09657), vec2(0.00173, 0.09043), vec2(0.00221, 0.08183), vec2(0.00117, 0.07662), vec2(-0.00218, 0.06914), vec2(-0.01163, 0.05414), vec2(-0.02964, 0.02853), vec2(-0.04319, 0.01037), vec2(-0.04479, 0.00687), vec2(-0.04394, 0.00352), vec2(-0.04129, 0.00102), vec2(-0.03944, 0.00025), vec2(-0.03288, -0.00039), vec2(-0.02782, 0.00084), vec2(-0.02544, 0.00292), vec2(-0.01386, 0.02406), vec2(0.00028, 0.04937), vec2(0.00177, 0.05057), vec2(0.00244, 0.05012), vec2(0.00266, 0.04878), vec2(0.00322, 0.02853), vec2(0.00452, 0.01636), vec2(0.00712, 0.00857), vec2(0.00873, 0.00601), vec2(0.01278, 0.00218), vec2(0.01520, 0.00088), vec2(0.02071, -0.00061), vec2(0.02724, -0.00050), vec2(0.03043, 0.00039), vec2(0.03335, 0.00188), vec2(0.03848, 0.00654), vec2(0.04265, 0.01242), vec2(0.04479, 0.01748), vec2(0.04345, 0.01993), vec2(0.04100, 0.02042), vec2(0.03422, 0.01573), vec2(0.03099, 0.01461), vec2(0.02752, 0.01424), vec2(0.02261, 0.01533), vec2(0.02015, 0.01738), vec2(0.01915, 0.01908), vec2(0.01755, 0.02391), vec2(0.01640, 0.03132), vec2(0.01517, 0.05537), vec2(0.01489, 0.08097), vec2(0.01293, 0.09985), vec2(0.01018, 0.10859), vec2(0.00830, 0.11193), vec2(0.00349, 0.11660));
float lamSeg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
// The stand is its outline pushed through 2.7 cm, so where a look meets it is worked out exactly: its two flat
// faces, and the wall that runs round between them. One pass over the outline, where a march through a field
// of distances took dozens (the stand alone cost a seventh of the room's speed that way). The edges of a print
// are eased: near an edge the face turns a little toward the wall beside it, enough to catch the light.
vec3 lamNear(vec2 p) {                                  // from p to the nearest point of the outline, and how far that is
    vec2 best = vec2(1.0); float d = 1e9;
    int j = LAM_N - 1;
    for (int i = 0; i < LAM_N; i++) {
        vec2 a = LAM_OUT[j], e = LAM_OUT[i] - a, w = p - a;
        vec2 b = a + e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0) - p;
        float q = dot(b, b);
        if (q < d) { d = q; best = b; }
        j = i;
    }
    return vec3(best, sqrt(d));
}
vec2 lamEdgeOut(int i) {                                // which way the wall between point i-1 and point i faces (the outline runs anticlockwise)
    vec2 e = LAM_OUT[i] - LAM_OUT[(i + LAM_N - 1) % LAM_N];
    return normalize(vec2(e.y, -e.x));
}
void lambdaMark(vec3 ro, vec3 rd, vec3 inv, inout Hit h) {
    if (sBox(ro, inv, LAM + vec3(-0.075, 0.0, -0.05), LAM + vec3(0.065, 0.128, 0.05)) >= h.t) return;
    vec3 lro = toLocal(ro - LAM, LAM_C, LAM_S), lrd = toLocal(rd, LAM_C, LAM_S);
    vec3 linv = 1.0 / mix(lrd, vec3(1e-6), lessThan(abs(lrd), vec3(1e-6)));
    Hit c = h;
    addBox(lro, lrd, linv, vec3(-0.0608, 0.0, -LAM_T), vec3(-0.0308, 0.0016, LAM_T), M_LAMBDA, 0, 0.0, c);        // the plate a phone stands on,
    addBox(lro, lrd, linv, vec3(-0.0609, 0.0, -LAM_T), vec3(-0.0597, 0.0080, LAM_T), M_LAMBDA, 0, 0.0, c);        // and its turned-up end
    const vec3 lo = vec3(-0.0452, -0.0012, -LAM_T), hi = vec3(0.0452, 0.1196, LAM_T);                             // the body's own box
    const float EASE = 0.0013;
    vec3 ta = (lo - lro) * linv, tb = (hi - lro) * linv, t0 = min(ta, tb), t1 = max(ta, tb);
    float tn = max(max(t0.x, t0.y), max(t0.z, 0.0)), tf = min(min(t1.x, t1.y), min(t1.z, c.t));
    if (tn < tf) {
        vec2 o = lro.xy + lrd.xy * tn, d = lrd.xy;                // where the look enters the box, and which way it goes across the outline
        bool inside = false; float best = tf - tn, bu = 0.0; int bi = -1;
        int j = LAM_N - 1;
        for (int i = 0; i < LAM_N; i++) {
            vec2 a = LAM_OUT[j], e = LAM_OUT[i] - a, w = a - o;
            if ((a.y > o.y) != (LAM_OUT[i].y > o.y) && o.x < a.x - e.x * w.y / e.y) inside = !inside;              // is o inside the outline?
            float den = d.x * e.y - d.y * e.x;
            if (abs(den) > 1e-12) {
                float t = (w.x * e.y - w.y * e.x) / den, u = (w.x * d.y - w.y * d.x) / den;                        // where the look crosses this piece of wall
                if (u >= 0.0 && u <= 1.0 && t > 1e-6 && t < best) { best = t; bu = u; bi = i; }
            }
            j = i;
        }
        float t = -1.0; vec3 nl = vec3(0.0);
        if (inside && t0.z >= max(t0.x, t0.y)) {                  // straight onto a flat face
            t = tn;
            float face = lrd.z > 0.0 ? -1.0 : 1.0;
            vec3 near = lamNear(o);
            float turn = 0.80 * smoothstep(EASE, 0.0, near.z);
            nl = normalize(vec3(normalize(near.xy + 1e-9) * turn, face * (1.0 - turn)));
        } else if (!inside && bi >= 0) {                          // onto the wall round it
            t = tn + best;
            vec2 n1 = lamEdgeOut(bi), na = lamEdgeOut((bi + LAM_N - 1) % LAM_N), nb = lamEdgeOut((bi + 1) % LAM_N);
            na = dot(na, n1) > 0.80 ? normalize(na + n1) : n1;    // a gentle bend is one curved wall; a corner stays a corner
            nb = dot(nb, n1) > 0.80 ? normalize(nb + n1) : n1;
            vec2 n2 = normalize(mix(na, nb, bu));
            float z = lro.z + lrd.z * t, turn = 0.80 * smoothstep(EASE, 0.0, LAM_T - abs(z));
            nl = normalize(vec3(n2 * (1.0 - turn), sign(z) * turn));
        }
        if (t >= 0.0 && t < c.t) { c.t = t; c.n = nl; c.m = M_LAMBDA; c.o = 0; c.lo = vec3(0.0); c.hi = vec3(0.0); c.k = 0.0; }
    }
    if (c.t < h.t) { h = c; settle(lro, lrd, h); h.n = toWorld(h.ln, LAM_C, LAM_S); }
}
void deskGroup(vec3 ro, vec3 rd, vec3 inv, inout Hit h) {
    if (sBox(ro, inv, vec3(-1.91, 0.0, Z0), vec3(0.56, 1.22, -1.41)) >= h.t) return;
    addBox(ro, rd, inv, vec3(-1.90, 0.74, -2.22), vec3(0.55, 0.80, -1.42), M_WOOD, 2, 0.0, h);          // top
    addBox(ro, rd, inv, vec3(-1.855, 0.0, -2.195), vec3(-1.785, 0.74, -2.125), M_WOOD, 2, 0.0, h);      // legs
    addBox(ro, rd, inv, vec3(0.435, 0.0, -2.195), vec3(0.505, 0.74, -2.125), M_WOOD, 2, 0.0, h);
    addBox(ro, rd, inv, vec3(-1.855, 0.0, -1.515), vec3(-1.785, 0.74, -1.445), M_WOOD, 2, 0.0, h);
    addBox(ro, rd, inv, vec3(0.435, 0.0, -1.515), vec3(0.505, 0.74, -1.445), M_WOOD, 2, 0.0, h);
    addBox(ro, rd, inv, vec3(-1.85, 0.17, -2.165), vec3(0.50, 0.23, -2.115), M_WOOD, 2, 0.0, h);       // rail
    for (int i = 0; i < 3; i++) {                                                                          // the three computers
        float x = crtX(float(i));
        addRBox(ro, rd, vec3(x, 1.005, -1.95), vec3(0.19, 0.170, 0.17), 0.03, M_BEIGE, 2, 0.0, h);      // the tube
        addRBox(ro, rd, vec3(x, 1.005, -2.20), vec3(0.11, 0.11, 0.06), 0.03, M_BEIGE, 2, 0.0, h);       // its back
        addBox(ro, rd, inv, vec3(x - 0.188, 0.880, -1.75), vec3(x + 0.188, 1.176, -1.744), M_SCREEN, 2, CRT_SHOWS[i], h);   // bezel and glass
    }
    for (int i = 0; i < 2; i++) keyboard(ro, rd, inv, crtX(float(i)) - 0.14, h);                        // a keyboard and a mouse at two of them
    addBox(ro, rd, inv, vec3(-1.83, 0.80, -1.722), vec3(-1.67, 0.822, -1.61), M_NOTE, 8, 0.0, h);      // a pad of sticky notes, for a request: 16 cm by 11.2, the size of the notes on the board
    addRod(ro, rd, vec3(-1.635, 0.8046, -1.72), vec3(-1.575, 0.8046, -1.585), 0.0046, M_BLACK, 8, 0.0, h);  // and a pen
    addBox(ro, rd, inv, vec3(0.12, 0.80, -1.72), vec3(0.32, 0.815, -1.48), M_PAPER, 2, 0.0, h);      // notebook
    lambdaMark(ro, rd, inv, h);
}
// The delivery hatch, under the desk, right below the computer that finds new books: a case of the bookcases' dark wood
// with a round mouth in it, rimmed with brass and bolted like a ship's window. A book here comes in pieces from everyone
// who holds it. Beside the computer stands a cable box, like a board in the old telephone exchanges: whoever sat at one passed
// a call on by cord, from board to board, as the Logos mixnet does with what you ask for. When a book comes, its five
// lamps light one after the other; then the book falls onto the board behind the window, and a small bulb over it burns
// while any book (`parcels` of them) lies there.
// In its own frame: x out of the wall toward the room, z along the desk toward its left end (0, 0: the middle of its front).
const vec3 HATCH = vec3(CRT_X0, 0.0, -1.418);
const float HATCH_C = 0.0, HATCH_S = -1.0, HATCH_D = 0.50, HATCH_TOP = 0.735;        // cos, sin of its turn; its depth; its top, just under the desk's
const vec2 BAY = vec2(0.0, 0.482); const float BAY_R = 0.180, BAY_DEEP = 0.40, BAY_FLOOR = 0.366, BAY_TOP = 0.690, BAY_W = 0.215;      // the window: its middle (z, y) and radius; and the space behind it: how deep, from what height to what, half its width
const vec3 BAY_BULB = vec3(-0.075, 0.640, 0.0);
// The cable boxes: beige like the computer, with sockets, lamps, and cords in cloth from one socket to another. The first
// stands beside the computer; seven cables run out of its back, down through a slot in the desk and into the top of the second, which
// is on the hatch's side, a quarter of the way in under the desk, half in its shade. The third hangs
// between the Parallel Shelf and Your Shelf, on cables that come up from the floor. All face +x in their own frame.
const vec3 LINK_A = vec3(-0.388, 0.928, 0.298), LINK_AH = vec3(0.088, 0.128, 0.086);          // each one's middle, and half its size
const vec3 LINK_B = vec3(-0.365, 0.448, 0.327), LINK_BH = vec3(0.165, 0.212, 0.076);
const vec3 LINK_C = vec3(-2.584, 1.250, -0.200), LINK_CH = vec3(0.036, 0.172, 0.073);
vec4 linkRows(float id) { return id < 0.5 ? vec4(0.098, 0.058, -0.036, 0.0300) : id < 1.5 ? vec4(0.186, 0.150, 0.064, 0.0270) : vec4(0.144, 0.104, 0.010, 0.0255); }     // above its middle: the lamps, the upper and the lower sockets; and how far apart they stand
void linkBox(vec3 ro, vec3 rd, vec3 inv, vec3 at, vec3 hs, float id, int o, inout Hit h) {
    if (sBox(ro, inv, at - hs, at + hs + vec3(0.056, 0.0, 0.0)) >= h.t) return;
    addRBox(ro, rd, at, hs - 0.010, 0.010, M_LINK, o, id, h);
    vec4 r = linkRows(id); vec3 f = at + vec3(hs.x, 0.0, 0.0);
    if (sBox(ro, inv, f + vec3(0.0, r.z - 0.040, -2.4 * r.w), f + vec3(0.056, r.y + 0.007, 2.4 * r.w)) >= h.t) return;
    for (int i = 0; i < 5; i++) {
        float k = float(i); vec3 a = f + vec3(0.0, r.y, (k - 2.0) * r.w), b = f + vec3(0.0, r.z, (mod(k * 2.0 + 1.0 + id, 5.0) - 2.0) * r.w), p = a + vec3(0.021, 0.0, 0.0);
        addRod(ro, rd, a, p, 0.0052, M_BRASS, o, 0.0, h); addRod(ro, rd, b, b + vec3(0.021, 0.0, 0.0), 0.0052, M_BRASS, o, 0.0, h);      // (the plugs)
        for (int n = 1; n < 6; n++) {
            float w = float(n) / 5.0, sag = 4.0 * w * (1.0 - w);
            vec3 q = mix(a, b, w) + vec3(0.021 + (0.012 + 0.0035 * k) * sag, -0.026 * sag, 0.0);
            addRod(ro, rd, p, q, 0.0034, M_BRASS, o, 6.0 + k, h); p = q;
        }
    }
}
// Seven cables side by side along one path, all looked for at once: a line to c.x, round a bend, and straight down (c: the bend's
// middle, and how wide it is). Each lies a little out of line in its own way.
float cableD(vec3 p, vec3 c, float z0, out float which) {
    vec2 q = p.xy - c.xy; float s = p.y - p.x, line = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - c.z, k = floor((p.z - z0) / 0.0168 + 3.0), best = 1e9; which = 0.0;
    for (int i = 0; i < 2; i++) {
        float n = clamp(k + float(i), 0.0, 6.0), a = n * 2.4, d = length(vec2(line - 0.0030 * sin(s * 11.0 + a), p.z - z0 - (n - 3.0) * 0.0168 - 0.0036 * sin(s * 15.0 + a * 1.7)));
        if (d < best) { best = d; which = n; }
    }
    return best - 0.0064;
}
void cables(vec3 ro, vec3 rd, vec3 inv, vec3 lo, vec3 hi, vec3 c, int o, inout Hit h) {
    vec3 a = (lo - ro) * inv, b = (hi - ro) * inv, mn = min(a, b), mx = max(a, b); float t = max(max(mn.x, max(mn.y, mn.z)), 0.0), end = min(min(mx.x, min(mx.y, mx.z)), h.t), which, z0 = 0.5 * (lo.z + hi.z);
    if (t >= end) return;
    for (int i = 0; i < 36; i++) {
        vec3 p = ro + rd * t; float d = cableD(p, c, z0, which);
        if (d < 0.0004) {
            float w; vec2 e = vec2(0.0006, 0.0);
            h.t = t; h.n = normalize(vec3(cableD(p + e.xyy, c, z0, w), cableD(p + e.yxy, c, z0, w), cableD(p + e.yyx, c, z0, w)) - d);
            h.m = M_BRASS; h.o = o; h.k = 6.0 + mod(which * 2.0 + 1.0, 5.0); h.lo = vec3(0.0); h.hi = vec3(0.0); return;
        }
        t += min(d, 0.030) * 0.92; if (t > end) return;
    }
}
float bayD(vec2 zy) { return length(zy - BAY) - BAY_R; }                            // how far outside the window (inside: below 0)
bool inHatch(vec3 q) { return q.x < -0.0005 && q.x > -BAY_DEEP - 0.001 && abs(q.z) < BAY_W + 0.001 && q.y > BAY_FLOOR - 0.001 && q.y < BAY_TOP + 0.001; }
void hatch(vec3 ro, vec3 rd, inout Hit h) {
    vec3 lro = toLocal(ro - HATCH, HATCH_C, HATCH_S), lrd = toLocal(rd, HATCH_C, HATCH_S);
    vec3 linv = 1.0 / mix(lrd, vec3(1e-6), lessThan(abs(lrd), vec3(1e-6)));
    if (sBox(lro, linv, vec3(-0.532, 0.0, -0.252), vec3(0.001, 1.060, 0.412)) >= h.t) return;
    Hit c = h, o = h;
    addRBox(lro, lrd, vec3(-HATCH_D * 0.5, (HATCH_TOP + 0.016) * 0.5, 0.0), vec3(HATCH_D * 0.5, (HATCH_TOP - 0.016) * 0.5, 0.25) - 0.006, 0.006, M_HATCH, 9, 0.0, o);
    if (o.t < c.t) {
        vec3 q = lro + lrd * o.t;
        if (q.x > -0.004 && lrd.x < 0.0 && bayD(q.zy) < 0.0) {                                     // through the window: on to the inside of it, and what lies there
            vec3 lo = vec3(-BAY_DEEP, BAY_FLOOR, -BAY_W), hi = vec3(0.0, BAY_TOP, BAY_W);
            vec3 t1 = max((lo - lro) * linv, (hi - lro) * linv); float t = min(min(t1.x, t1.y), t1.z);
            if (t < c.t) {
                c.t = t; c.m = M_HATCH; c.o = 9; c.k = 1.0; c.lo = lo; c.hi = hi;
                c.n = t == t1.x ? vec3(1.0, 0.0, 0.0) : t == t1.y ? vec3(0.0, -sign(lrd.y), 0.0) : vec3(0.0, 0.0, -sign(lrd.z));
            }
            float tb = c.t; addSph(lro, lrd, BAY_BULB, 0.017, M_HATCH, c); if (c.t < tb) { c.o = 9; c.k = 2.0; }      // the bulb, in the top of it
            for (int i = 0; i < 3; i++) {                                                          // what has arrived
                if (float(i) + 0.5 > parcels) break;
                float y = lo.y + float(i) * 0.036, a = hash1(vec2(float(i), 17.0)), t = hatchPing - HATCH_RUN;
                if (float(i) + 1.5 > parcels) { if (t < 0.0) break; y += max(0.0, 0.24 - 4.9 * t * t); }      // (the last one: when its pieces have come, it falls)
                addBox(lro, lrd, linv, vec3(-0.285 + 0.02 * a, y, -0.128 + 0.03 * a), vec3(-0.055 - 0.03 * a, y + 0.033, 0.128 - 0.02 * a), M_BOOK, 9, 2.0 + fract(0.17 + 0.37 * float(i)), c);
            }
        } else c = o;
    }
    addBox(lro, lrd, linv, vec3(-HATCH_D + 0.03, 0.0, -0.225), vec3(-0.03, 0.03, 0.225), M_BLACK, 9, 0.0, c);                 // its foot
    if (sBox(lro, linv, vec3(-0.532, 0.230, 0.205), vec3(-0.140, 1.060, 0.412)) < c.t) {             // the two boxes and what joins them
        linkBox(lro, lrd, linv, LINK_A, LINK_AH, 0.0, 21, c);
        linkBox(lro, lrd, linv, LINK_B, LINK_BH, 1.0, 21, c);
        addBox(lro, lrd, linv, vec3(-0.528, 0.799, 0.246), vec3(-0.482, 0.8025, 0.382), M_BLACK, 21, 0.0, c);      // rubber round the slot in the desk,
        addBox(lro, lrd, linv, vec3(-0.522, 0.658, 0.256), vec3(-0.488, 0.668, 0.380), M_BLACK, 21, 0.0, c);       // and where they go in, below
        const vec3 BACK = vec3(-1.0, 1.0, 1.0); float tb = c.t;                                                    // (they run away from the room: cables() draws them the other way round)
        cables(lro * BACK, lrd * BACK, linv * BACK, vec3(0.470, 0.655, 0.258), vec3(0.514, 0.830, 0.370), vec3(0.484, 0.788, 0.021), 21, c);
        if (c.t < tb) c.n *= BACK;
        addBox(lro, lrd, linv, vec3(LINK_B.x + LINK_BH.x, 0.250, 0.262), vec3(LINK_B.x + LINK_BH.x + 0.003, 0.356, 0.392), M_SIGN, 21, 0.0, c);      // UNDER CONSTRUCTION
    }
    if (c.t < h.t) { h = c; settle(lro, lrd, h); h.n = toWorld(h.ln, HATCH_C, HATCH_S); }
}
// Bagira's corner, on the floor by the left wall near the door, made of what the rest of the room is made of: two enamel
// bowls (dark green outside, cream inside; the food one with a yellow rim, as full as `bowl` says) on a low
// stand of the bookcases' wood with a brass plate, and a wooden tray with brass corners, its sand raked.
// The bowls are hollow and flare upward: you see the rim, down the inside, and what is in them.
const float STAND_H = 0.034;
const vec3 BOWL_W = vec3(X0 + 0.155, STAND_H, 1.285), BOWL_F = vec3(X0 + 0.155, STAND_H, 1.495);
const float BOWL_R0 = 0.050, BOWL_R1 = 0.073, BOWL_H = 0.048, BOWL_T = 0.008;
void addBowl(vec3 ro, vec3 rd, vec3 c, float k, float level, inout Hit h) {
    vec2 oc = ro.xz - c.xz;
    float kk = (BOWL_R1 - BOWL_R0) / BOWL_H, y0 = ro.y - c.y, r0 = BOWL_R0 + kk * y0;
    float A = dot(rd.xz, rd.xz) - kk * kk * rd.y * rd.y, Bq = dot(oc, rd.xz) - kk * rd.y * r0;
    float t = 1e9, kind = 0.0; vec3 n = vec3(0.0);
    float d = Bq * Bq - A * (dot(oc, oc) - r0 * r0);
    if (abs(A) > 1e-9 && d >= 0.0) {                                                      // its outside: it leans outward as it rises
        float ts = (-Bq - sqrt(d)) / A, y = y0 + rd.y * ts;
        if (ts > 1e-4 && y > 0.0 && y < BOWL_H) { t = ts; vec2 q = normalize(oc + rd.xz * ts); n = normalize(vec3(q.x, -kk, q.y)); }
    }
    if (rd.y < -1e-6) {
        float tc = (BOWL_H - y0) / rd.y; vec2 qc = oc + rd.xz * tc; float r2 = dot(qc, qc), ri = BOWL_R1 - BOWL_T;
        if (tc > 1e-4 && tc < t && r2 < BOWL_R1 * BOWL_R1) {
            if (r2 >= ri * ri) { t = tc; float e = (sqrt(r2) - ri) / BOWL_T * 2.0 - 1.0; vec2 q = normalize(qc); n = normalize(vec3(q.x * e * 0.8, 1.0, q.y * e * 0.8)); kind = 3.0; }   // the rim, rolled
            else {
                float rl = BOWL_R0 + kk * level - BOWL_T, tf = (level - y0) / rd.y; vec2 qf = oc + rd.xz * tf;
                if (dot(qf, qf) < rl * rl) { t = tf; n = vec3(0.0, 1.0, 0.0); kind = 1.0; }                       // what is in it
                else {                                                                                            // the inside of its wall
                    float ri0 = r0 - BOWL_T, Bi = dot(oc, rd.xz) - kk * rd.y * ri0, di = Bi * Bi - A * (dot(oc, oc) - ri0 * ri0);
                    float ti = abs(A) > 1e-9 ? (-Bi + sqrt(max(di, 0.0))) / A : tf;
                    vec2 q = normalize(oc + rd.xz * ti); t = ti; n = normalize(vec3(-q.x, kk, -q.y)); kind = 2.0;
                }
            }
        }
    }
    if (t < h.t) { h.t = t; h.n = n; h.m = M_BOWL; h.o = 0; h.lo = c; h.hi = c + vec3(BOWL_R1, BOWL_H, BOWL_R1); h.k = k + kind; }
}
const vec3 TRAY_LO = vec3(X0 + 0.03, 0.0, 1.66), TRAY_HI = vec3(X0 + 0.34, 0.095, 2.12);
const vec3 STAND_LO = vec3(X0 + 0.04, 0.0, 1.17), STAND_HI = vec3(X0 + 0.27, STAND_H, 1.61);
void catCorner(vec3 ro, vec3 rd, vec3 inv, inout Hit h) {
    if (sBox(ro, inv, vec3(X0, 0.0, 1.15), vec3(X0 + 0.36, 0.11, 2.14)) >= h.t) return;
    addBox(ro, rd, inv, STAND_LO + vec3(0.012, 0.0, 0.012), STAND_HI - vec3(0.012, 0.008, 0.012), M_CASE, 0, 0.0, h);          // the stand: a foot, set in,
    addBox(ro, rd, inv, vec3(STAND_LO.x, STAND_H - 0.014, STAND_LO.z), STAND_HI, M_CASE, 0, 0.0, h);                            // and its board
    addBox(ro, rd, inv, vec3(STAND_HI.x, STAND_H - 0.012, 1.33), vec3(STAND_HI.x + 0.0015, STAND_H - 0.002, 1.45), M_BRASS, 0, 0.0, h);   // a brass plate on its edge
    addBowl(ro, rd, BOWL_W, 0.0, 0.037, h);
    addBowl(ro, rd, BOWL_F, 10.0, 0.009 + 0.027 * bowl, h);
    const float W = 0.013;
    addBox(ro, rd, inv, TRAY_LO, vec3(TRAY_LO.x + W, TRAY_HI.y, TRAY_HI.z), M_CASE, 0, 0.0, h);
    addBox(ro, rd, inv, vec3(TRAY_HI.x - W, 0.0, TRAY_LO.z), TRAY_HI, M_CASE, 0, 0.0, h);
    addBox(ro, rd, inv, TRAY_LO, vec3(TRAY_HI.x, TRAY_HI.y, TRAY_LO.z + W), M_CASE, 0, 0.0, h);
    addBox(ro, rd, inv, vec3(TRAY_LO.x, 0.0, TRAY_HI.z - W), TRAY_HI, M_CASE, 0, 0.0, h);
    for (int i = 0; i < 2; i++) {                                                          // brass straps round the two corners you see
        float z = i == 0 ? TRAY_LO.z : TRAY_HI.z, s = i == 0 ? 1.0 : -1.0;
        addBox(ro, rd, inv, vec3(TRAY_HI.x - 0.045, 0.012, min(z, z + s * 0.045) - 0.0012), vec3(TRAY_HI.x + 0.0012, TRAY_HI.y - 0.012, max(z, z + s * 0.045) + 0.0012), M_BRASS, 0, 0.0, h);
    }
    addBox(ro, rd, inv, TRAY_LO + vec3(W, 0.0, W), vec3(TRAY_HI.x - W, 0.056, TRAY_HI.z - W), M_SAND, 0, 0.0, h);
}
// The dartboard, on the left wall by the door: a sisal board in a cabinet of the bookcases' wood whose two doors
// stand open, a slate in each to chalk the score on, a brass light over it and a brass line in the floor to throw
// from. Measures of the board as the game has them. dart0..2: the darts, the place of the point (x, y, z), and
// in w how far the tail stands off to the sides (whole tens: whose dart it is); y 0 when it is not there.
const vec3 DART = vec3(X0 + 0.055, 1.73, 1.575);        // the middle of the bull
const float DART_R = 0.2255, DART_H = 0.31, DART_W = 0.28, DART_D = 0.080, DOOR_W = 0.275;     // the board's radius; the cabinet's half height and half width, its depth; how wide a door is
const vec3 DART_LAMP = vec3(X0 + 0.24, 2.115, DART.z);
const float DART_LINE = -0.575;                         // the line in the floor: 2.37 m from the board's face
void rod(vec3 o, vec3 d, float x0, float x1, float r0, float r1, float k, inout float t, inout vec3 n, inout float kind) {     // a round bar along x, thicker at one end if you like
    float s = (r1 - r0) / (x1 - x0), rr = r0 + s * (o.x - x0);
    float a = dot(d.yz, d.yz) - s * s * d.x * d.x, b = dot(o.yz, d.yz) - s * d.x * rr, c = dot(o.yz, o.yz) - rr * rr, q = b * b - a * c;
    if (abs(a) > 1e-9 && q >= 0.0) {
        float ts = (-b - sqrt(q)) / a, x = o.x + d.x * ts;
        if (ts > 1e-4 && ts < t && x > x0 && x < x1) { t = ts; kind = k; vec2 e = normalize(o.yz + d.yz * ts); n = normalize(vec3(-s, e)); }
    }
    float xe = d.x < 0.0 ? x1 : x0, te = abs(d.x) > 1e-7 ? (xe - o.x) / d.x : -1.0; vec2 e = o.yz + d.yz * te; float re = d.x < 0.0 ? r1 : r0;
    if (te > 1e-4 && te < t && dot(e, e) < re * re) { t = te; kind = k; n = vec3(-sign(d.x), 0.0, 0.0); }
}
void dartFrame(vec4 a, out vec3 ax, out vec3 up, out vec3 si) {    // along the dart from its point to its tail, and the two ways its flights stand
    float w = a.w - 10.0 * floor(a.w * 0.1 + 0.5);                  // -1 .. 1
    float off = smoothstep(DART.x + 0.25, DART.x + 1.6, a.x);        // (in the hand it points where you look; in the board its tail hangs)
    float climb = a.w > 5.0 ? smoothstep(DART.x + 0.02, DART.x + 0.40, a.x) : 0.0;      // (one thrown from the floor comes up nose first)
    ax = normalize(vec3(1.0, mix(mix(0.16 + 0.10 * w, -0.05, off), -0.50, climb), mix(0.16 * w, -0.05, off))); vec3 s0 = normalize(cross(ax, vec3(0.0, 1.0, 0.0))), u0 = cross(s0, ax);
    float c = cos(0.785 + w), s = sin(0.785 + w); up = u0 * c + s0 * s; si = s0 * c - u0 * s;
}
void oneDart(vec3 ro, vec3 rd, vec3 inv, vec4 a, inout Hit h) {
    if (a.y <= 0.0 || sBox(ro, inv, a.xyz - vec3(0.005, a.w > 5.0 ? 0.105 : 0.045, 0.060), a.xyz + vec3(0.165, 0.075, 0.060)) >= h.t) return;
    vec3 ax, up, si; dartFrame(a, ax, up, si);
    vec3 q = ro - a.xyz, o = vec3(dot(q, ax), dot(q, up), dot(q, si)), d = vec3(dot(rd, ax), dot(rd, up), dot(rd, si)), n = vec3(0.0);
    float t = h.t, k = -1.0;
    rod(o, d, 0.000, 0.032, 0.0006, 0.0013, 0.0, t, n, k);           // the point,
    rod(o, d, 0.032, 0.040, 0.0020, 0.0036, 1.0, t, n, k);           // the barrel,
    rod(o, d, 0.040, 0.084, 0.0036, 0.0034, 1.0, t, n, k);
    rod(o, d, 0.084, 0.126, 0.0022, 0.0022, 2.0, t, n, k);           // the shaft,
    for (int i = 0; i < 2; i++) {                                    // and the flights, crossed
        float dn = i == 0 ? d.y : d.z, tf = abs(dn) > 1e-7 ? -(i == 0 ? o.y : o.z) / dn : -1.0;
        if (tf <= 1e-4 || tf >= t) continue;
        vec3 e = o + d * tf; float v = abs(i == 0 ? e.z : e.y), u = (e.x - 0.112) / 0.045;
        if (u < 0.0 || u > 1.0 || v > 0.019 * smoothstep(0.0, 0.45, u) * (1.0 - 0.30 * smoothstep(0.82, 1.0, u))) continue;
        t = tf; k = 3.0; n = i == 0 ? vec3(0.0, -sign(dn), 0.0) : vec3(0.0, 0.0, -sign(dn));
    }
    if (k >= 0.0) { h.t = t; h.n = normalize(ax * n.x + up * n.y + si * n.z); h.m = M_DART; h.o = 17; h.k = k + (a.w > 5.0 ? 10.0 : 0.0); h.lo = o + d * t; h.hi = h.lo; }
}
// The small hoop on the door: a plate hung over the top of it on two straps, an orange ring, a net, and the ball that
// belongs to it. Looked for once, along the line from your eye, as the darts are. h.k: 0 the ring and what holds it, 1 the plate, 2 the ball.
const vec3 RING = vec3(0.0, 1.72, 2.125);               // the middle of the ring (hoop.mjs has the same)
const float RING_R = 0.105, NET_H = 0.17, PLATE_Z = 2.262;
const vec3 PLATE_C = vec3(0.0, 1.845, 2.269), PLATE_H = vec3(0.20, 0.14, 0.007);
void hoopHit(vec3 ro, vec3 rd, inout Hit h) {
    vec3 inv = 1.0 / rd, w = ro - hoopBall.xyz; float b = dot(w, rd), c = dot(w, w) - 0.045 * 0.045, q = b * b - c;
    if (q > 0.0) { float t = -b - sqrt(q); if (t > 1e-3 && t < h.t) { h.t = t; h.n = (w + rd * t) / 0.045; h.m = M_HOOP; h.o = 19; h.k = 2.0; h.lo = vec3(0.0); h.hi = vec3(0.0); } }
    if (sBox(ro, inv, vec3(-0.202, 1.70, 2.010), vec3(0.202, 2.202, Z1)) >= h.t) return;
    addBox(ro, rd, inv, PLATE_C - PLATE_H, PLATE_C + PLATE_H, M_HOOP, 19, 1.0, h);
    for (int i = 0; i < 2; i++) { float x = i == 0 ? -0.12 : 0.12; addBox(ro, rd, inv, vec3(x - 0.011, 1.95, 2.276), vec3(x + 0.011, 2.2, 2.279), M_HOOP, 19, 0.2, h); }
    addBox(ro, rd, inv, vec3(-0.036, 1.712, 2.222), vec3(0.036, 1.728, PLATE_Z), M_HOOP, 19, 0.0, h);
    float t = sBox(ro, inv, RING - vec3(RING_R + 0.006, 0.0056, RING_R + 0.006), RING + vec3(RING_R + 0.006, 0.0056, RING_R + 0.006));
    if (t >= h.t) return;
    t = max(t, 0.0);
    for (int i = 0; i < 40; i++) {                                                                        // the ring, a bent bar: felt for
        vec3 p = ro + rd * t - RING; vec2 e = vec2(length(p.xz) - RING_R, p.y); float d = length(e) - 0.005;
        if (d < 0.00025) { if (t < h.t) { h.t = t; h.n = normalize(vec3(p.xz / length(p.xz) * e.x, e.y).xzy); h.m = M_HOOP; h.o = 19; h.k = 0.0; h.lo = vec3(0.0); h.hi = vec3(0.0); } break; }
        t += d; if (t > h.t || abs(p.y + rd.y * d) > 0.012 && p.y * rd.y > 0.0) break;
    }
}
// The darts themselves are looked for once, along the line from your eye (as the cat is): what mirrors and shadows do
// has no use for something so small.
void dartsHit(vec3 ro, vec3 rd, inout Hit h) {
    if (max(dart0.y, max(dart1.y, dart2.y)) <= 0.0) return;
    vec3 inv = 1.0 / rd;
    for (int i = 0; i < 3; i++) oneDart(ro, rd, inv, (i == 0 ? dart0 : i == 1 ? dart1 : dart2) + float(late), h);
}
void darts(vec3 ro, vec3 rd, vec3 inv, inout Hit h) {
    if (sBox(ro, inv, vec3(X0, DART.y - DART_H - 0.02, DART.z - DART_W - DOOR_W - 0.01), vec3(X0 + 0.255, DART.y + DART_H + 0.10, DART.z + DART_W + DOOR_W + 0.01)) >= h.t) return;
    const float T = 0.022; float y0 = DART.y - DART_H, y1 = DART.y + DART_H, z0 = DART.z - DART_W, z1 = DART.z + DART_W, xf = X0 + DART_D;
    addBox(ro, rd, inv, vec3(X0, y0, z0), vec3(X0 + 0.020, y1, z1), M_CASE, 17, 1.0, h);                    // the cabinet: its back,
    addBox(ro, rd, inv, vec3(X0, y0, z0), vec3(xf, y1, z0 + T), M_CASE, 17, 0.0, h);                          // sides,
    addBox(ro, rd, inv, vec3(X0, y0, z1 - T), vec3(xf, y1, z1), M_CASE, 17, 0.0, h);
    addBox(ro, rd, inv, vec3(X0, y1 - T, z0 - 0.006), vec3(xf + 0.006, y1, z1 + 0.006), M_CASE, 17, 0.0, h);   // top and foot, with a lip
    addBox(ro, rd, inv, vec3(X0, y0, z0 - 0.006), vec3(xf + 0.006, y0 + T, z1 + 0.006), M_CASE, 17, 0.0, h);
    if (rd.x < 0.0) {                                                                                        // the board's face
        float t = (DART.x - ro.x) / rd.x; vec2 q = (ro + rd * t).yz - DART.yz;
        if (t > 1e-4 && t < h.t && dot(q, q) < DART_R * DART_R) { h.t = t; h.n = vec3(1.0, 0.0, 0.0); h.m = M_SISAL; h.o = 17; h.k = 0.0; h.lo = DART; h.hi = DART; }
    }
    {   // and its edge, down to the cabinet's back
        float a = dot(rd.yz, rd.yz); vec2 oc = ro.yz - DART.yz; float b = dot(oc, rd.yz), q = b * b - a * (dot(oc, oc) - DART_R * DART_R);
        if (a > 1e-9 && q >= 0.0) {
            float t = (-b - sqrt(q)) / a, x = ro.x + rd.x * t;
            if (t > 1e-4 && t < h.t && x > X0 && x < DART.x) { h.t = t; h.n = vec3(0.0, normalize(oc + rd.yz * t)); h.m = M_SISAL; h.o = 17; h.k = 1.0; h.lo = DART; h.hi = DART; }
        }
    }
    for (int i = 0; i < 2; i++) {                                                                             // the two doors, laid back against the wall
        float a = i == 0 ? z1 + 0.004 : z0 - 0.004 - DOOR_W, b = a + DOOR_W, hz = i == 0 ? z1 : z0;
        addBox(ro, rd, inv, vec3(X0, y0, a), vec3(X0 + 0.016, y1, b), M_SLATE, 17, float(i), h);
        addBox(ro, rd, inv, vec3(X0, y0, a), vec3(X0 + 0.024, y1, a + T), M_CASE, 17, 0.0, h);
        addBox(ro, rd, inv, vec3(X0, y0, b - T), vec3(X0 + 0.024, y1, b), M_CASE, 17, 0.0, h);
        addBox(ro, rd, inv, vec3(X0, y1 - T, a + T), vec3(X0 + 0.024, y1, b - T), M_CASE, 17, 0.0, h);
        addBox(ro, rd, inv, vec3(X0, y0, a + T), vec3(X0 + 0.024, y0 + T, b - T), M_CASE, 17, 0.0, h);
        addBox(ro, rd, inv, vec3(X0 + 0.02, y1 - 0.120, hz - 0.010), vec3(X0 + 0.0265, y1 - 0.070, hz + 0.018 * (i == 0 ? 1.0 : -1.0)), M_BRASS, 17, 0.0, h);     // its hinges
        addBox(ro, rd, inv, vec3(X0 + 0.02, y0 + 0.070, hz - 0.010), vec3(X0 + 0.0265, y0 + 0.120, hz + 0.018 * (i == 0 ? 1.0 : -1.0)), M_BRASS, 17, 0.0, h);
    }
    addBox(ro, rd, inv, vec3(X0, y0 + T, z0 - 0.150), vec3(X0 + 0.040, y0 + T + 0.008, z0 - 0.050), M_CASE, 17, 0.0, h);          // a small ledge at the foot of the right-hand slate, and its chalk
    addBox(ro, rd, inv, vec3(X0 + 0.027, y0 + T + 0.008, z0 - 0.125), vec3(X0 + 0.036, y0 + T + 0.017, z0 - 0.072), M_CHALK, 17, 0.0, h);
    addBox(ro, rd, inv, vec3(X0, y1, DART.z - 0.012), vec3(X0 + 0.22, y1 + 0.070, DART.z + 0.012), M_BRASS, 0, 0.0, h);             // the light's arm
    addRBox(ro, rd, vec3(X0 + 0.232, y1 + 0.082, DART.z), vec3(0.010, 0.006, 0.20), 0.013, M_BRASS, 0, 0.0, h);                      // and its shade
}
const vec3 LP1 = vec3(-2.50, 1.90, -0.20),   LC1 = vec3(1.00, 0.55, 0.20);
#ifndef BAKE
// the picture of the reader's books (readingTex): 2048 dots wide, and as high as it has to be
const float RB_TEX = 2048.0;
vec3 readingData(float x, float y) { return floor(textureLod(readingTex, vec2(x / RB_TEX, y / booksTall), 0.0).rgb * 255.0 + 0.5); }
#endif
// bookcases against the left wall: frame, back, four shelves, and the books that are there, one by one: the two
// right-hand cases hold the Parallel Shelf, the left-hand one Your Shelf, and a board without books is bare.
// (The light is worked out with full cases, and is kept so.)
const float BC_Z0 = -2.25, BC_Z1 = -1.25, BC_Z2 = -0.25, BC_Z3 = -0.15, BC_Z4 = 0.85;       // where one ends and the next begins; the lamp hangs in the gap
const float BC_X0 = -2.98, BC_XF = -2.62, BC_PL = 0.08, BC_BT = 0.025, BC_P = 0.413, BC_TOP = 2.15;
void bookcase(vec3 ro, vec3 rd, vec3 inv, float za, float zb, float cid, inout Hit h) {
    if (sBox(ro, inv, vec3(X0, 0.0, za), vec3(BC_XF + 0.015, BC_TOP, zb)) >= h.t) return;
    addBox(ro, rd, inv, vec3(X0, 0.0, za), vec3(BC_XF, BC_TOP, za + 0.025), M_CASE, 1, 0.0, h);                 // sides
    addBox(ro, rd, inv, vec3(X0, 0.0, zb - 0.025), vec3(BC_XF, BC_TOP, zb), M_CASE, 1, 0.0, h);
    addBox(ro, rd, inv, vec3(X0, BC_TOP - 0.03, za - 0.01), vec3(BC_XF + 0.015, BC_TOP, zb + 0.01), M_CASE, 1, 0.0, h);   // top, with a lip
    addBox(ro, rd, inv, vec3(X0, 0.0, za + 0.025), vec3(BC_XF - 0.012, BC_PL, zb - 0.025), M_CASE, 1, 0.0, h);  // plinth
    addBox(ro, rd, inv, vec3(X0, 0.0, za), vec3(BC_X0, BC_TOP, zb), M_CASE, 1, 0.0, h);                         // back
    for (int j = 1; j < 5; j++) {
        float y = BC_PL + float(j) * BC_P;
        addBox(ro, rd, inv, vec3(BC_X0, y - BC_BT, za + 0.025), vec3(BC_XF, y, zb - 0.025), M_CASE, 1, 0.0, h);
    }
    // books: find the shelf the ray comes into, then walk along it one book slot at a time
    vec3 lo = vec3(BC_X0, BC_PL, za + 0.025), hi = vec3(BC_XF, BC_TOP - 0.03, zb - 0.025);
    vec3 t0 = (lo - ro) * inv, t1 = (hi - ro) * inv, a = min(t0, t1), b = max(t0, t1);
    float tin = max(max(max(a.x, a.y), a.z), 0.0), tout = min(min(b.x, b.y), b.z);
    if (tin >= tout || tin >= h.t) return;
    vec3 pin = ro + rd * (tin + 1e-4);
    float j = clamp(floor((pin.y - BC_PL) / BC_P), 0.0, 4.0);
    float yfloor = BC_PL + j * BC_P, yceil = yfloor + BC_P - BC_BT;
    float tyout = rd.y > 1e-6 ? (yceil - ro.y) / rd.y : (rd.y < -1e-6 ? (yfloor - ro.y) / rd.y : 1e9);
    tout = min(min(tout, tyout), h.t);
    const float N = 24.0;
    float cw = (hi.z - lo.z) / N;
    float cell = clamp(floor((pin.z - lo.z) / cw), 0.0, N - 1.0);
    float stepz = rd.z > 0.0 ? 1.0 : -1.0;
#ifdef BAKE
    float seed = cid * 7.0 + j;
    // some shelves end in a pile of books lying flat
    float pile = hash1(vec2(seed, 3.1)) < 0.45 ? (hash1(vec2(seed, 5.3)) < 0.5 ? 0.0 : N - 5.0) : -99.0;
    for (int i = 0; i < 26; i++) {
        bool inPile = cell >= pile && cell < pile + 5.0;
        if (inPile) {
            float z0 = lo.z + pile * cw + 0.008, z1 = lo.z + (pile + 5.0) * cw - 0.006, y = yfloor;
            for (int k = 0; k < 5; k++) {
                float q1 = hash1(vec2(seed, 50.0 + float(k))), q2 = hash1(vec2(seed, 60.0 + float(k)));
                float th = 0.022 + 0.026 * q1;
                if (y + th > yceil - 0.04) break;
                addBox(ro, rd, inv, vec3(BC_X0 + 0.03 + 0.04 * q1, y, z0 + 0.03 * q2), vec3(BC_XF - 0.012 - 0.03 * q2, y + th, z1 - 0.025 * q1),
                       M_BOOK, 1, 2.0 + hash1(vec2(seed, 70.0 + float(k))) * 0.999, h);
                y += th;
            }
        } else {
            vec2 id = vec2(seed, cell);
            float r1 = hash1(id), r2 = hash1(id + 1.3), r3 = hash1(id + 2.7), r4 = hash1(id + 4.1), r5 = hash1(id + 6.6);
            if (r1 > 0.05) {                                                                 // now and then a gap
                float z0 = lo.z + cell * cw, z1 = z0 + cw;
                float bh = min(0.20 + 0.15 * r4 * r4 + 0.05 * r2, yceil - yfloor - 0.012);
                float front = BC_XF - 0.006 - 0.03 * r5;
                float back = max(front - (0.15 + 0.09 * r2), BC_X0 + 0.002);
                addBox(ro, rd, inv, vec3(back, yfloor, z0 + 0.0012 + 0.004 * r2), vec3(front, yfloor + bh, z1 - 0.0012 - 0.003 * r3), M_BOOK, 1, r1 * 0.999, h);
            }
        }
        if (h.t < tout) return;                                                              // slots come in order, so the first book hit is the nearest
        float edge = inPile ? (stepz > 0.0 ? pile + 5.0 : pile) : (stepz > 0.0 ? cell + 1.0 : cell);
        float tn = abs(rd.z) > 1e-6 ? (lo.z + edge * cw - ro.z) / rd.z : 1e9;
        if (tn > tout) return;
        cell = inPile ? (stepz > 0.0 ? pile + 5.0 : pile - 1.0) : cell + stepz;
        if (cell < 0.0 || cell > N - 1.0) return;
    }
#else
    // Which books: a line of numbers for each case (cid) in the picture, from y 2048 down (the left one of the two right-hand
    // cases first, Your Shelf last). 120 places, 24 to a board from its left end; the board at the height of the eyes
    // fills first, then the one under it, the top one, and the two at the foot. Two squares for each place: the number of
    // its label and how thick it is (nothing there means no book); how tall it is, how far back, what its look is chosen by.
    if (booksTall < 2080.0) return;
    float row = j > 3.5 ? 2.0 : 3.0 - j + step(j, 1.5);
    float line = 2056.0 + 16.0 * cid;
    if (readingData(row * 24.0 * 16.0 + 4.0, line).b < 0.5) return;                          // nothing on this board
    for (int i = 0; i < 24; i++) {
        float place = (row * 24.0 + N - 1.0 - cell) * 16.0;
        vec3 A = readingData(place + 4.0, line);
        if (A.b > 0.5) {
            vec3 B = readingData(place + 12.0, line);
            float z0 = lo.z + (cell + 0.5) * cw - A.b * 0.0001, front = BC_XF - 0.006 - B.g * 0.00025;
            addBox(ro, rd, inv, vec3(max(front - 0.17 - B.r * 0.0003, BC_X0 + 0.002), yfloor, z0), vec3(front, yfloor + 0.185 + B.r * 0.0007, z0 + A.b * 0.0002),
                   M_BOOK, 1, (B.b + 0.5) / 256.0 - 1.0 - (A.r * 256.0 + A.g), h);
        }
        if (h.t < tout) return;                                                              // places come in order, so the first book hit is the nearest
        float tn = abs(rd.z) > 1e-6 ? (lo.z + (stepz > 0.0 ? cell + 1.0 : cell) * cw - ro.z) / rd.z : 1e9;
        if (tn > tout) return;
        cell += stepz;
        if (cell < 0.0 || cell > N - 1.0) return;
    }
#endif
}
bool inShelf(vec3 p) {
    return p.x < BC_XF - 0.001 && p.y > BC_PL && p.y < BC_TOP - 0.03 &&
           ((p.z > BC_Z0 + 0.025 && p.z < BC_Z1 - 0.025) || (p.z > BC_Z1 + 0.025 && p.z < BC_Z2 - 0.025) || (p.z > BC_Z3 + 0.025 && p.z < BC_Z4 - 0.025));
}
// inside a shelf: darker toward the back and under the board above
float shelfAO(vec3 p) {
    float j = floor((p.y - BC_PL) / BC_P), yl = p.y - (BC_PL + j * BC_P), ceilD = BC_P - BC_BT - yl;
    return mix(0.22, 1.0, smoothstep(0.0, 0.34, p.x - BC_X0)) * mix(0.5, 1.0, smoothstep(0.0, 0.14, ceilD)) * mix(0.78, 1.0, smoothstep(0.0, 0.04, yl));
}
// light reaches into a shelf only if it comes in under the board above
float shelfShadow(vec3 p, vec3 L) {
    if (L.x <= 0.0) return 0.0;
    float j = floor((p.y - BC_PL) / BC_P), yf = BC_PL + j * BC_P, yc = yf + BC_P - BC_BT;
    float y = p.y + L.y * (BC_XF - p.x) / L.x;
    return smoothstep(yc + 0.04, yc - 0.02, y) * smoothstep(yf - 0.04, yf + 0.02, y);
}

#ifndef BAKE
// The books on the Reading Shelf are the reader's own list. The app draws one picture for them (readingTex,
// 2048 dots wide; Main.qml, readingArt) and this file only reads it:
//   along the top, the books as numbers. Each of the two boards has 28 places, the upper board's first, and
//   every place has two squares of colour 8 dots wide: where the book stands along the board, in fiftieths
//   of a millimetre from the left side as you face the case (red the high part, green the low) with how
//   thick it is in fifths of a millimetre (blue: nothing there means no book); then how tall it is, how far
//   its spine stands back from the board's edge, and the number its leather and colour are chosen by. Under
//   them a line for each board says, for every 0.43 mm along it, which book stands there.
//   below, the lettering: one label for each place, four across, three dots to the millimetre, lying on its
//   side as a title runs down a spine.
// So a look into the case costs one question (which book is here?) and then only the books the look
// really passes, never the whole list.
const float RB_N = 28.0, RB_DOTS = 3000.0, RB_SPAN = 0.886;
void readingBooks(vec3 ro, vec3 rd, vec3 inv, inout Hit c) {
    for (int j = 0; j < 2; j++) {
        float y0 = j == 0 ? 0.36 : 0.06;                                                                   // the upper board fills first
        vec3 t0 = (vec3(-0.135, y0, -0.443) - ro) * inv, t1 = (vec3(0.148, j == 0 ? 0.612 : 0.34, 0.443) - ro) * inv, a = min(t0, t1), b = max(t0, t1);
        float tin = max(max(max(a.x, a.y), a.z), 0.0), tout = min(min(min(b.x, b.y), b.z), c.t);
        if (tin >= tout) continue;                                                                         // the look does not pass between these two boards
        float along = clamp((0.443 - ro.z - rd.z * tin) / RB_SPAN, 0.0, 0.9999);
        float i = readingData(floor(along * RB_TEX) + 0.5, 24.0 + 16.0 * float(j)).r - 1.0;                // the book standing where it comes in
        if (i < 0.0) continue;                                                                             // none on this board
        float onward = rd.z > 0.0 ? -1.0 : 1.0;                                                            // they are numbered from the left: toward -z
        for (int k = 0; k < 28; k++) {
            float slot = float(j) * RB_N + i;
            vec3 A = readingData(slot * 16.0 + 4.0, 8.0), B = readingData(slot * 16.0 + 12.0, 8.0);
            if (A.b < 0.5) break;
            float z1 = 0.443 - (A.r * 256.0 + A.g) * 0.00002, z0 = z1 - A.b * 0.0002;
            addBox(ro, rd, inv, vec3(-0.115, y0, z0), vec3(0.132 - B.g * 0.00025, y0 + 0.150 + B.r * 0.0004, z1), M_BOOK, 4, (B.b + 0.5) / 256.0 - 1.0 - slot, c);
            if (c.t < tout) break;                                                                         // they come in order, so the first one hit is the nearest
            if (abs(rd.z) < 1e-7 || ((rd.z > 0.0 ? z1 : z0) - ro.z) / rd.z >= tout) break;                 // the look ends before it has passed this one
            i += onward;
            if (i < 0.0 || i > RB_N - 1.0) break;
        }
    }
}
// How much light a place on one of the two boards keeps (lp, in the case's frame): a book standing there
// darkens the board at its foot and beside it, so it stands on the wood and not over it.
float readingFoot(vec3 lp) {
    float j = lp.y > 0.2 ? 0.0 : 1.0;
    float i = readingData(floor(clamp((0.443 - lp.z) / RB_SPAN, 0.0, 0.9999) * RB_TEX) + 0.5, 24.0 + 16.0 * j).r - 1.0;
    if (i < 0.0) return 1.0;
    vec3 A = readingData((j * RB_N + i) * 16.0 + 4.0, 8.0), B = readingData((j * RB_N + i) * 16.0 + 12.0, 8.0);
    float z1 = 0.443 - (A.r * 256.0 + A.g) * 0.00002, z0 = z1 - A.b * 0.0002;
    vec2 off = max(vec2(lp.x - 0.132 + B.g * 0.00025, max(z0 - lp.z, lp.z - z1)), 0.0);                    // how far the place is from under the book
    return 1.0 - 0.62 * exp(-length(off) / 0.013);
}
#endif
// the small bookcase beside the chair: the Reading Shelf. Two boards. What stands on them is the reader's
// own list, one book for each title (readingBooks, above).
// In its own frame: x back to front.
void readingCase(vec3 ro, vec3 rd, inout Hit h) {
    // In its own frame: x from the wall out to the room, z along the wall. As high as the small table, two
    // tiers. What is on your Reading Shelf stands upright on them. (When the light is worked out the tiers hold the few books and small piles
    // they were drawn with before the list was shown: nothing of what a lamp's light can reach has changed.)
    vec3 lro = toLocal(ro - READ, READ_C, READ_S), lrd = toLocal(rd, READ_C, READ_S);
    vec3 linv = 1.0 / mix(lrd, vec3(1e-6), lessThan(abs(lrd), vec3(1e-6)));
    if (sBox(lro, linv, vec3(-0.155, -0.08, -0.475), vec3(0.16, 0.83, 0.475)) >= h.t) return;
    Hit c = h;
    for (int i = 0; i < 4; i++)                                                                            // four bun feet lift it off the floor
        addCyl(lro, lrd, vec3(i < 2 ? -0.105 : 0.105, -0.08, (i == 0 || i == 2) ? -0.42 : 0.42), 0.030, 0.08, M_DARKWOOD, 4, c);
    addBox(lro, lrd, linv, vec3(-0.15, 0.0, -0.465), vec3(0.15, 0.64, -0.443), M_CASE, 4, 0.0, c);        // sides
    addBox(lro, lrd, linv, vec3(-0.15, 0.0, 0.443), vec3(0.15, 0.64, 0.465), M_CASE, 4, 0.0, c);
    addBox(lro, lrd, linv, vec3(-0.15, 0.612, -0.472), vec3(0.158, 0.64, 0.472), M_CASE, 4, 0.0, c);      // top, with a lip
    addBox(lro, lrd, linv, vec3(-0.15, 0.0, -0.443), vec3(0.138, 0.06, 0.443), M_CASE, 4, 0.0, c);        // plinth, set back
    addBox(lro, lrd, linv, vec3(-0.15, 0.0, -0.465), vec3(-0.135, 0.64, 0.465), M_CASE, 4, 0.0, c);       // back
    addBox(lro, lrd, linv, vec3(-0.135, 0.34, -0.443), vec3(0.148, 0.36, 0.443), M_CASE, 4, 0.0, c);      // the board between
#ifdef BAKE
    // (the light was worked out with these few standing in it, and it is kept as it was: so are they, for that)
    for (int j = 0; j < 2; j++) {                                                                          // the books standing on each tier
        float y0 = j == 0 ? 0.06 : 0.36, clear = j == 0 ? 0.28 : 0.252;
        float z = j == 1 ? -0.205 : -0.438;
        int n = j == 0 ? 6 : 9;
        for (int i = 0; i < 9; i++) {
            if (i >= n) break;
            vec2 id = vec2(float(i), 41.0 + float(j) * 7.0);
            float r1 = hash1(id), r2 = hash1(id + 1.3), r3 = hash1(id + 2.7);
            float w = (j == 0 ? 0.040 : 0.029) + 0.016 * r1, bh = min(clear - 0.014, (j == 0 ? 0.225 : 0.185) + 0.05 * r2);
            addBox(lro, lrd, linv, vec3(-0.115, y0, z + 0.001), vec3(0.132 - 0.03 * r3, y0 + bh, z + w), M_BOOK, 4, 0.999 * hash1(id + 5.1), c);
            if (r3 > 0.58)                                                                                 // a slip of paper marks the place
                addBox(lro, lrd, linv, vec3(0.015, y0 + bh, z + w * 0.5 - 0.0015), vec3(0.048, y0 + bh + 0.026, z + w * 0.5 + 0.0015), M_PAPER, 4, 0.0, c);
            z += w + 0.002;
        }
    }
    addBox(lro, lrd, linv, vec3(-0.10, 0.06, 0.12), vec3(0.125, 0.105, 0.42), M_BOOK, 4, 2.31, c);        // piles lying flat: lower tier
    addBox(lro, lrd, linv, vec3(-0.09, 0.105, 0.14), vec3(0.115, 0.14, 0.41), M_BOOK, 4, 2.74, c);
    addBox(lro, lrd, linv, vec3(-0.10, 0.14, 0.13), vec3(0.12, 0.18, 0.40), M_BOOK, 4, 2.52, c);
    addBox(lro, lrd, linv, vec3(-0.10, 0.36, -0.43), vec3(0.125, 0.40, -0.225), M_BOOK, 4, 2.18, c);      // upper tier, one end
    addBox(lro, lrd, linv, vec3(-0.09, 0.40, -0.42), vec3(0.11, 0.435, -0.235), M_BOOK, 4, 2.63, c);
    addBox(lro, lrd, linv, vec3(-0.10, 0.36, 0.20), vec3(0.12, 0.392, 0.42), M_BOOK, 4, 2.87, c);         // and one on its own at the other
#else
    readingBooks(lro, lrd, linv, c);                                                                       // the reader's own books, standing
#endif
    if (c.t < h.t) { h = c; settle(lro, lrd, h); h.n = toWorld(h.ln, READ_C, READ_S); }
}
void chairGroup(vec3 ro, vec3 rd, inout Hit h) {
    // An old club chair, in its own frame (x across, z to the front): a low base on bun feet, a deep seat
    // cushion, a buttoned back, and arms that are a padded panel with a thick roll along the top.
    vec3 lro = toLocal(ro - CHAIR, CHAIR_C, CHAIR_S), lrd = toLocal(rd, CHAIR_C, CHAIR_S);
    vec3 linv = 1.0 / mix(lrd, vec3(1e-6), lessThan(abs(lrd), vec3(1e-6)));
    if (sBox(lro, linv, vec3(-0.52, 0.0, -0.44), vec3(0.52, 1.06, 0.42)) >= h.t) return;
    Hit c = h;
    addRBox(lro, lrd, vec3(0.0, 0.19, 0.0), vec3(0.36, 0.07, 0.31), 0.05, M_LEATHER, 4, 0.0, c);        // base
    addRBox(lro, lrd, vec3(0.0, 0.385, 0.045), vec3(0.235, 0.025, 0.25), 0.075, M_LEATHER, 4, 1.0, c);  // seat cushion
    addRBox(lro, lrd, vec3(0.0, 0.68, -0.30), vec3(0.27, 0.25, 0.02), 0.10, M_LEATHER, 4, 2.0, c);      // back
    addRBox(lro, lrd, vec3(-0.40, 0.33, 0.0), vec3(0.035, 0.16, 0.29), 0.045, M_LEATHER, 4, 3.0, c);    // arm panels
    addRBox(lro, lrd, vec3(0.40, 0.33, 0.0), vec3(0.035, 0.16, 0.29), 0.045, M_LEATHER, 4, 3.0, c);
    addRBox(lro, lrd, vec3(-0.415, 0.565, 0.0), vec3(0.004, 0.004, 0.27), 0.091, M_LEATHER, 4, 4.0, c); // and their rolls
    addRBox(lro, lrd, vec3(0.415, 0.565, 0.0), vec3(0.004, 0.004, 0.27), 0.091, M_LEATHER, 4, 4.0, c);
    addCyl(lro, lrd, vec3(-0.34, 0.0, -0.29), 0.036, 0.075, M_DARKWOOD, 4, c);                          // bun feet
    addCyl(lro, lrd, vec3(0.34, 0.0, -0.29), 0.036, 0.075, M_DARKWOOD, 4, c);
    addCyl(lro, lrd, vec3(-0.34, 0.0, 0.29), 0.036, 0.075, M_DARKWOOD, 4, c);
    addCyl(lro, lrd, vec3(0.34, 0.0, 0.29), 0.036, 0.075, M_DARKWOOD, 4, c);
    if (c.t < h.t) { h = c; settle(lro, lrd, h); h.n = toWorld(h.ln, CHAIR_C, CHAIR_S); }
}
// The painter's chair: plain wood, in its own frame (x across, z to its front).
const vec3 SEAT_E = vec3(1.05, 0.0, 1.18);
const vec2 SEAT_E_CS = vec2(-0.258819, 0.965926);   // cos, sin of its turn: it faces its work
void woodChair(vec3 ro, vec3 rd, vec3 at, vec2 cs, int o, inout Hit h) {
    vec3 lro = toLocal(ro - at, cs.x, cs.y), lrd = toLocal(rd, cs.x, cs.y);
    vec3 linv = 1.0 / mix(lrd, vec3(1e-6), lessThan(abs(lrd), vec3(1e-6)));
    if (sBox(lro, linv, vec3(-0.205, 0.0, -0.25), vec3(0.205, 0.90, 0.205)) >= h.t) return;
    Hit c = h;
    addRBox(lro, lrd, vec3(0.0, 0.448, 0.0), vec3(0.185, 0.006, 0.185), 0.014, M_WOOD, o, 0.0, c);           // the seat,
    addRod(lro, lrd, vec3(-0.165, 0.0, 0.165), vec3(-0.165, 0.44, 0.165), 0.017, M_WOOD, o, 0.0, c);          // two legs in front,
    addRod(lro, lrd, vec3(0.165, 0.0, 0.165), vec3(0.165, 0.44, 0.165), 0.017, M_WOOD, o, 0.0, c);
    addRod(lro, lrd, vec3(-0.165, 0.0, -0.17), vec3(-0.165, 0.88, -0.224), 0.017, M_WOOD, o, 0.0, c);         // two behind that run on up as the back's posts,
    addRod(lro, lrd, vec3(0.165, 0.0, -0.17), vec3(0.165, 0.88, -0.224), 0.017, M_WOOD, o, 0.0, c);
    addRBox(lro, lrd, vec3(0.0, 0.835, -0.221), vec3(0.165, 0.036, 0.004), 0.008, M_WOOD, o, 0.0, c);         // the rail you lean on,
    addRBox(lro, lrd, vec3(0.0, 0.670, -0.211), vec3(0.165, 0.020, 0.004), 0.006, M_WOOD, o, 0.0, c);         // a slat under it,
    addRod(lro, lrd, vec3(-0.165, 0.19, 0.165), vec3(0.165, 0.19, 0.165), 0.010, M_WOOD, o, 0.0, c);          // and the stretchers that keep the legs square
    addRod(lro, lrd, vec3(-0.165, 0.25, -0.185), vec3(-0.165, 0.25, 0.165), 0.010, M_WOOD, o, 0.0, c);
    addRod(lro, lrd, vec3(0.165, 0.25, -0.185), vec3(0.165, 0.25, 0.165), 0.010, M_WOOD, o, 0.0, c);
    if (c.t < h.t) { h = c; settle(lro, lrd, h); h.n = toWorld(h.ln, cs.x, cs.y); }
}
// The desk's own: an office chair, black leather on black steel, in its own frame (x across, z to its front). A foot of
// five arms on castors, a column, a soft seat and a soft back in one smooth shell, and two arm rests in a sweep from the
// one to the other. It fits the desk as that stands: the rests go under its top and between its legs. It stands a
// little way out from the desk, facing it; chairOut (0 to 1) rolls it out for whoever sits down. The back leans (backIn, backOut).
#define OFFICE vec3(-0.52, 0.0, mix(-1.25, -0.95, chairOut))
vec3 officeIn(vec3 v) { return vec3(-v.x, v.y, -v.z); }       // from the room into the chair's frame, and back: half a turn
const vec3 OFFICE_BACK = vec3(0.0, 0.665, -0.222);
const vec2 OFFICE_LEAN = vec2(0.981627, 0.190809);     // cos, sin of 11 degrees
vec3 backIn(vec3 v) { return vec3(v.x, OFFICE_LEAN.x * v.y - OFFICE_LEAN.y * v.z, OFFICE_LEAN.y * v.y + OFFICE_LEAN.x * v.z); }
vec3 backOut(vec3 v) { return vec3(v.x, OFFICE_LEAN.x * v.y + OFFICE_LEAN.y * v.z, OFFICE_LEAN.x * v.z - OFFICE_LEAN.y * v.y); }
void officeChair(vec3 ro, vec3 rd, inout Hit h) {
    vec3 lro = officeIn(ro - OFFICE), lrd = officeIn(rd);
    vec3 linv = 1.0 / mix(lrd, vec3(1e-6), lessThan(abs(lrd), vec3(1e-6)));
    if (sBox(lro, linv, vec3(-0.29, 0.0, -0.33), vec3(0.29, 0.89, 0.29)) >= h.t) return;
    Hit c = h;
    if (sBox(lro, linv, vec3(-0.29, 0.0, -0.29), vec3(0.29, 0.125, 0.29)) < c.t)
        for (int i = 0; i < 5; i++) {
            float a = 1.2566371 * float(i);
            vec3 d = vec3(sin(a), 0.0, cos(a)), e = vec3(d.z, 0.0, -d.x) * 0.018;
            addRod(lro, lrd, vec3(0.0, 0.104, 0.0), d * 0.262 + vec3(0.0, 0.066, 0.0), 0.0135, M_OFFICE, 2, 4.0, c);       // an arm of the foot,
            addRod(lro, lrd, d * 0.258 - e + vec3(0.0, 0.026, 0.0), d * 0.258 + e + vec3(0.0, 0.026, 0.0), 0.026, M_OFFICE, 2, 5.0, c);   // and its castor
        }
    if (sBox(lro, linv, vec3(-0.19, 0.07, -0.10), vec3(0.04, 0.37, 0.10)) < c.t) {
        addCyl(lro, lrd, vec3(0.0, 0.085, 0.0), 0.027, 0.130, M_OFFICE, 2, c);                                        // the column: its sleeve,
        addCyl(lro, lrd, vec3(0.0, 0.215, 0.0), 0.014, 0.090, M_OFFICE, 2, c);                                        // the piston,
        addCyl(lro, lrd, vec3(0.0, 0.288, 0.0), 0.024, 0.060, M_OFFICE, 2, c);                                        // what holds it,
        addRod(lro, lrd, vec3(0.0, 0.340, 0.020), vec3(-0.165, 0.340, 0.050), 0.0045, M_OFFICE, 2, 4.0, c);           // and the lever to let the seat down
        addRod(lro, lrd, vec3(-0.163, 0.344, 0.050), vec3(-0.176, 0.312, 0.052), 0.0095, M_OFFICE, 2, 5.0, c);
    }
    addRBox(lro, lrd, vec3(0.0, 0.367, 0.015), vec3(0.190, 0.004, 0.185), 0.022, M_OFFICE, 2, 6.0, c);                // the shell under the seat,
    addRBox(lro, lrd, vec3(0.0, 0.420, 0.022), vec3(0.176, 0.006, 0.168), 0.036, M_OFFICE, 2, 1.0, c);                // the seat
    if (sBox(lro, linv, vec3(-0.275, 0.35, -0.25), vec3(0.275, 0.675, 0.125)) < c.t)
        for (float x = -0.252; x < 0.3; x += 0.504) {                                                                 // the rests: up from the seat, round, and back to the back; a leather sleeve on each
            addRod(lro, lrd, vec3(x * 0.85, 0.366, 0.034), vec3(x, 0.627, 0.096), 0.0095, M_OFFICE, 2, 4.0, c);
            addSph(lro, lrd, vec3(x, 0.627, 0.096), 0.0095, M_OFFICE, c);
            addRod(lro, lrd, vec3(x, 0.627, 0.096), vec3(x, 0.652, 0.062), 0.0095, M_OFFICE, 2, 4.0, c);
            addRBox(lro, lrd, vec3(x, 0.650, -0.030), vec3(0.008, 0.001, 0.094), 0.013, M_OFFICE, 2, 3.0, c);
            addRod(lro, lrd, vec3(x, 0.650, -0.115), vec3(x * 0.76, 0.610, -0.215), 0.0095, M_OFFICE, 2, 4.0, c);
        }
    vec3 bro = backIn(lro - OFFICE_BACK), brd = backIn(lrd);
    Hit b = c;
    addRBox(bro, brd, vec3(0.0, -0.045, -0.030), vec3(0.166, 0.224, 0.004), 0.026, M_OFFICE, 2, 6.0, b);              // the shell behind the back,
    addRBox(bro, brd, vec3(0.0, 0.0, 0.006), vec3(0.146, 0.170, 0.004), 0.034, M_OFFICE, 2, 2.0, b);                  // and the back
    if (b.t < c.t) { c = b; c.n = backOut(c.n); }
    if (c.t < h.t) { h = c; settle(lro, lrd, h); h.n = officeIn(h.ln); }
}
// a pile of cassettes in their cases, spines to the front (its own +z); k tells them apart
void tapePile(vec3 ro, vec3 rd, vec3 c, float cs, float sn, int count, float id, inout Hit h) {
    vec3 lro = toLocal(ro - c, cs, sn), lrd = toLocal(rd, cs, sn);
    vec3 linv = 1.0 / mix(lrd, vec3(1e-6), lessThan(abs(lrd), vec3(1e-6)));
    if (sBox(lro, linv, vec3(-0.062, 0.0, -0.041), vec3(0.062, 0.0172 * float(count), 0.041)) >= h.t) return;
    Hit q = h;
    for (int i = 0; i < 6; i++) {
        if (i >= count) break;
        float fi = float(i), jx = (hash1(vec2(fi + 0.37, id)) - 0.5) * 0.012, jz = (hash1(vec2(id, fi + 7.1)) - 0.5) * 0.008;   // not quite squared up
        addBox(lro, lrd, linv, vec3(-0.0545 + jx, fi * 0.0172, -0.035 + jz), vec3(0.0545 + jx, fi * 0.0172 + 0.0168, 0.035 + jz), M_TAPE, 5, id * 8.0 + fi, q);
    }
    if (q.t < h.t) { h = q; settle(lro, lrd, h); h.n = toWorld(h.ln, cs, sn); }
}
// The cassette player: a radio recorder of the kind you carry by its handle. In its own frame: x along it, y up
// from the table, z out of its face. What is on the face is drawn in shade().
void boombox(vec3 ro, vec3 rd, inout Hit h) {
    vec3 lro = toLocal(ro - BOOM, BOOM_C, BOOM_S), lrd = toLocal(rd, BOOM_C, BOOM_S);
    vec3 linv = 1.0 / mix(lrd, vec3(1e-6), lessThan(abs(lrd), vec3(1e-6)));
    if (sBox(lro, linv, vec3(-0.205, 0.0, -0.06), vec3(0.25, 0.48, 0.078)) >= h.t) return;
    Hit q = h;
    addRBox(lro, lrd, vec3(0.0, 0.1125, 0.0), vec3(0.192, 0.0995, 0.042), 0.008, M_BOOM, 5, 0.0, q);                // the case
    addBox(lro, lrd, linv, vec3(-0.170, 0.0, -0.040), vec3(-0.130, 0.006, 0.040), M_BLACK, 5, 0.0, q);              // its feet
    addBox(lro, lrd, linv, vec3(0.130, 0.0, -0.040), vec3(0.170, 0.006, 0.040), M_BLACK, 5, 0.0, q);
    if (sBox(lro, linv, vec3(-0.085, 0.218, 0.010), vec3(0.085, 0.230, 0.046)) < q.t)
        for (int i = 0; i < 6; i++) {                                                                                // six keys along the top; one is down
            float x = (float(i) - 2.5) * 0.027;
            addBox(lro, lrd, linv, vec3(x - 0.012, 0.218, 0.012), vec3(x + 0.012, i == 4 ? 0.2245 : 0.229, 0.044), M_BRIGHT, 5, float(i), q);
        }
    addRod(lro, lrd, vec3(0.100, 0.187, 0.048), vec3(0.100, 0.187, 0.063), 0.0135, M_BRIGHT, 5, 10.0, q);             // tuning
    addRod(lro, lrd, vec3(0.152, 0.187, 0.048), vec3(0.152, 0.187, 0.063), 0.0135, M_BRIGHT, 5, 11.0, q);             // and volume
    if (sBox(lro, linv, vec3(-0.19, 0.21, -0.06), vec3(0.25, 0.48, 0.01)) < q.t) {
        addBox(lro, lrd, linv, vec3(-0.176, 0.215, -0.013), vec3(-0.164, 0.262, -0.001), M_BRIGHT, 5, 20.0, q);       // the handle: two arms
        addBox(lro, lrd, linv, vec3(0.164, 0.215, -0.013), vec3(0.176, 0.262, -0.001), M_BRIGHT, 5, 20.0, q);
        addRBox(lro, lrd, vec3(0.0, 0.263, -0.007), vec3(0.170, 0.003, 0.003), 0.0065, M_BLACK, 5, 0.0, q);         // and the grip
        addRod(lro, lrd, vec3(0.150, 0.224, -0.036), vec3(0.232, 0.462, -0.047), 0.0021, M_BRIGHT, 5, 30.0, q);     // the aerial, pulled out
        addRod(lro, lrd, vec3(0.2312, 0.4597, -0.0469), vec3(0.2342, 0.4683, -0.0473), 0.0042, M_BRIGHT, 5, 30.0, q);
        addRod(lro, lrd, vec3(0.150, 0.2195, -0.036), vec3(0.150, 0.2270, -0.036), 0.0050, M_BRIGHT, 5, 30.0, q);   // its foot
    }
    addRod(lro, lrd, vec3(-0.176, 0.028, 0.048), vec3(-0.176, 0.028, 0.073), 0.0036, M_BLACK, 5, 0.0, q);           // the headphones' plug,
    addCyl(lro, lrd, vec3(-0.176, 0.0, 0.070), 0.0020, 0.030, M_BLACK, 5, q);                                       // and the lead dropping to the table
    if (q.t < h.t) { h = q; settle(lro, lrd, h); h.n = toWorld(h.ln, BOOM_C, BOOM_S); }
}
// Headphones laid flat, one cup pad down and one turned over. In their own frame: the cups either side in x,
// the band bending away in +z.
void headphones(vec3 ro, vec3 rd, inout Hit h) {
    vec3 lro = toLocal(ro - PHONES, PHONES_C, PHONES_S), lrd = toLocal(rd, PHONES_C, PHONES_S);
    vec3 linv = 1.0 / mix(lrd, vec3(1e-6), lessThan(abs(lrd), vec3(1e-6)));
    if (sBox(lro, linv, vec3(-0.123, 0.0, -0.073), vec3(0.123, 0.040, 0.081)) >= h.t) return;
    Hit q = h;
    addCyl(lro, lrd, vec3(-0.078, 0.0, -0.028), 0.044, 0.016, M_PHONES, 5, q);                                      // one cup lies pad down: its pad,
    addCyl(lro, lrd, vec3(-0.078, 0.016, -0.028), 0.040, 0.022, M_PHONES, 5, q);                                    // and its shell, cap up
    addCyl(lro, lrd, vec3(0.078, 0.0, -0.028), 0.040, 0.022, M_PHONES, 5, q);                                       // the other is turned over: shell down,
    addCyl(lro, lrd, vec3(0.078, 0.022, -0.028), 0.044, 0.016, M_PHONES, 5, q);                                     // pad up
    addArc(lro, lrd, vec3(0.0, 0.006, 0.0), 0.0765, 0.0795, 0.028, 0.0, M_PHONES, 5, 1.0, q);                       // the band: sprung steel
    addArc(lro, lrd, vec3(0.0, 0.007, 0.0), 0.0690, 0.0765, 0.026, 0.044, M_PHONES, 5, 2.0, q);                     // and the cushion inside it
    if (q.t < h.t) { h = q; settle(lro, lrd, h); h.n = toWorld(h.ln, PHONES_C, PHONES_S); }
}
vec3 rdx = vec3(0.0), rdy = vec3(0.0);          // how far the look turns from one pixel to the next, across and down
// The vase, behind the player and in line with its middle: stoneware turned on a wheel, and in it cornflowers.
// It is no cut-out: every flower is a shallow bowl of petals (the picture's own),
// its florets a steeper one inside, on a calyx, a stem and a bend in it; so you can walk round them.
const vec3 VASE = vec3(2.0150, 0.64, 0.2800);
const float VASE_H = 0.156;
const vec4 BLOOMS[22] = vec4[22](vec4(0.0451, 0.1794, -0.0266, 1.000), vec4(-0.0140, 0.1849, 0.0612, 0.940), vec4(0.0616, 0.1557, -0.0689, 1.050), vec4(-0.0015, 0.1557, -0.0157, 0.970), vec4(0.0660, 0.1394, 0.0061, 0.920), vec4(-0.0575, 0.1427, 0.0419, 1.000), vec4(0.0224, 0.1066, -0.0936, 0.940), vec4(0.0926, 0.1023, -0.0883, 1.050), vec4(-0.0459, 0.1222, -0.0090, 0.970), vec4(-0.0528, 0.1049, -0.0590, 0.920), vec4(0.0974, 0.1092, 0.0141, 1.000), vec4(-0.0167, 0.1157, 0.1013, 0.940), vec4(-0.0735, 0.1059, 0.1027, 1.050), vec4(-0.0955, 0.0876, -0.0062, 0.970), vec4(-0.0450, 0.0713, -0.0878, 0.920), vec4(-0.0873, 0.0551, -0.0530, 1.000), vec4(0.0567, 0.1438, 0.0689, 0.940), vec4(0.0047, 0.1615, 0.0308, 1.050), vec4(-0.0297, 0.1600, 0.0880, 0.970), vec4(0.0729, 0.1394, -0.0390, 0.920), vec4(0.0472, 0.0556, -0.0950, 1.000), vec4(-0.0779, 0.1211, -0.0060, 0.940));      // from the middle of the mouth to each flower's heart (the last five are buds), and its size
const vec4 LEAVES[12] = vec4[12](vec4(0.400, 0.075, 0.0032, 1.15), vec4(2.800, 0.095, 0.0040, 0.55), vec4(5.200, 0.060, 0.0085, 1.35), vec4(1.317, 0.085, 0.0036, 0.75), vec4(3.717, 0.075, 0.0032, 1.15), vec4(6.117, 0.095, 0.0040, 0.55), vec4(2.233, 0.060, 0.0085, 1.35), vec4(4.633, 0.085, 0.0036, 0.75), vec4(0.750, 0.075, 0.0032, 1.15), vec4(3.150, 0.095, 0.0040, 0.55), vec4(5.550, 0.060, 0.0085, 1.35), vec4(1.667, 0.085, 0.0036, 0.75));      // which way each leaf goes, how long and wide it is, how steeply it leaves
const vec2 TILE_AT = vec2(2124.0, 132.0), SHEET = vec2(8192.0, 1598.0);              // the middle of the first flower on the sheet, 264 from one to the next
vec4 petal(float tile, vec2 q, float lod) {                                         // q: -1 to 1 across the tile. The colour of the point, and whether there is anything
    vec3 t = textureLod(armsTex, (TILE_AT + vec2(tile * 264.0 + q.x * 127.0, -q.y * 127.0)) / SHEET, lod).rgb;
    float al = 1.0 - clamp(t.b - max(t.r, t.g), 0.0, 1.0);
    return vec4(clamp(vec3(t.rg, t.b - (1.0 - al)) / max(al, 0.05), 0.0, 1.0), al);
}
float vaseD(vec2 q) {                                                               // q: how far from its axis, how high
    vec2 a = abs(q - vec2(0.0, 0.0650)) - vec2(0.0520 - 0.022, 0.0650 - 0.022);                       // the body, round at foot and shoulder
    float body = length(max(a, 0.0)) + min(max(a.x, a.y), 0.0) - 0.022;
    a = abs(q - vec2(0.0, 0.112)) - vec2(0.0345 - 0.0022, VASE_H - 0.112 - 0.0022);                   // the neck, and its lip
    float neck = length(max(a, 0.0)) + min(max(a.x, a.y), 0.0) - 0.0022, k = max(0.026 - abs(body - neck), 0.0) / 0.026;
    return min(body, neck) - k * k * 0.026 * 0.25;
}
void vase(vec3 ro, vec3 rd, vec3 inv, inout Hit h) {
    ro -= VASE;
    if (sBox(ro, inv, vec3(-0.165, 0.0, -0.165), vec3(0.165, 0.375, 0.165)) >= h.t) return;
    float t = sBox(ro, inv, vec3(-0.0540, 0.0, -0.0540), vec3(0.0540, VASE_H, 0.0540));
    if (t < h.t) {
        for (int i = 0; i < 28; i++) {
            vec3 p = ro + rd * t; vec2 q = vec2(length(p.xz), p.y);
            float d = vaseD(q);
            if (d < 0.00012) {
                if (t < 1e-4 || t >= h.t) break;
                vec2 g = normalize(vec2(vaseD(q + vec2(0.0004, 0.0)) - d, vaseD(q + vec2(0.0, 0.0004)) - d));
                h.t = t; h.n = vec3(p.xz / max(q.x, 1e-4) * g.x, g.y).xzy; h.m = M_VASE; h.o = 0; h.lo = p; h.hi = p; h.k = 0.0; break;
            }
            t += d * 0.96;
            if (p.y < -0.002 || p.y > VASE_H + 0.002 && rd.y > 0.0 || t > h.t) break;
        }
    }
    vec3 m = ro - vec3(0.0, VASE_H, 0.0);                                             // from the middle of its mouth
    if (sBox(m, inv, vec3(-0.165, -0.035, -0.165), vec3(0.165, 0.219, 0.165)) >= h.t) return;
    float texel = (length(rdx) + length(rdy)) * 0.5 / 0.000222;                       // how much of the sheet one pixel covers, a metre off
    for (int i = 0; i < 22; i++) {
        vec4 b = BLOOMS[i]; bool bud = i > 16;
        vec3 c = b.xyz, foot = vec3(c.xz * 0.16, 0.0).xzy, oc = m - c, cr = cross(rd, c - foot);
        float past = dot(oc, cr), reach = max(0.032 * b.w, 0.026);                    // how far the ray goes by the line from foot to flower: stem and flower keep close to it
        if (past * past > reach * reach * dot(cr, cr)) continue;
        vec3 up = normalize(c - foot), a = normalize(up * 0.75 + vec3(0.0, bud ? 0.9 : 0.45, 0.0));      // which way the flower looks: along its stem, and up
        vec3 knee = foot + (c - foot) * vec3(0.40, 0.60, 0.40), end = c - a * 0.011;
        addRod(m, rd, foot - vec3(0.0, 0.006, 0.0), knee, 0.00125, M_BLOOM, 0, 3.0, h);
        addRod(m, rd, knee, end, 0.00115, M_BLOOM, 0, 3.0, h);
        float along = dot(oc, rd), near2 = dot(oc, oc) - along * along;
        if (near2 > 0.0010 * b.w * b.w) continue;
        // the calyx (or the bud): the picture's turned to you, on a little egg
        {
            vec3 cc = oc + a * (bud ? 0.0 : 0.0065), e = vec3(bud ? 0.0055 : 0.0052, bud ? 0.0095 : 0.0070, 0.0);
            vec3 so = (cc - a * dot(cc, a)) / e.x + a * dot(cc, a) / e.y, sd = (rd - a * dot(rd, a)) / e.x + a * dot(rd, a) / e.y;
            float A = dot(sd, sd), B = dot(so, sd), D = B * B - A * (dot(so, so) - 1.0);
            if (D > 0.0) {
                float tc = (-B - sqrt(D)) / A;
                if (tc > 1e-4 && tc < h.t) {
                    vec3 q = so + sd * tc, side = normalize(cross(a, rd)); float q_up = dot(q, a);
                    vec2 uv = vec2(dot(q, side) * (bud ? 0.33 : 0.36), dot(q, a) * (bud ? 0.58 : 0.40)) * 0.94 + (bud ? vec2(dot(q, a) * 0.10, -0.03) : vec2(0.01, -0.13));
                    vec4 x = petal(bud ? 4.0 : 3.0, uv, log2(max(texel * tc, 1.0)));
                    h.t = tc; h.n = normalize((q - a * dot(q, a)) / e.x + a * dot(q, a) / e.y); h.m = M_BLOOM; h.o = 0; h.k = bud ? 1.0 : 2.0; h.hi = c;
                    h.lo = mix(bud && q_up > 0.35 ? vec3(0.30, 0.34, 0.78) : bud ? vec3(0.40, 0.44, 0.33) : vec3(0.42, 0.43, 0.28), bud ? x.bgr : x.rgb, x.a);
                }
            }
        }
        if (bud) continue;
        // the petals, a shallow bowl; and the florets, a steep one in the middle of it
        float w = float(i) * 1.7, tile = float(i - i / 3 * 3), R = 0.0277 * b.w;
        vec3 e1 = normalize(cross(a, vec3(cos(w), 0.3, sin(w)))), e2 = cross(a, e1);
        vec3 lo = vec3(dot(oc, e1), dot(oc, e2), dot(oc, a)) / R, ld = vec3(dot(rd, e1), dot(rd, e2), dot(rd, a)) / R;
        for (int j = 0; j < 2; j++) {
            float K = j == 0 ? 0.30 : 1.25, z0 = j == 0 ? 0.0 : 0.02;
            float A = K * dot(ld.xy, ld.xy), B = K * dot(lo.xy, ld.xy) - 0.5 * ld.z, C = K * dot(lo.xy, lo.xy) - lo.z + z0, D = B * B - A * C;
            if (D < 0.0) continue;
            D = sqrt(D);
            for (int g = 0; g < 2; g++) {
                float tc = abs(A) < 1e-7 ? -0.5 * C / B : (-B + (g == 0 ? -D : D)) / A;
                if (tc < 1e-4 || tc >= h.t) continue;
                vec2 q = lo.xy + ld.xy * tc; float r2 = dot(q, q);
                if (r2 > (j == 0 ? 1.0 : 0.125)) continue;
                vec4 x = petal(tile, q * 0.985, log2(max(texel * tc * 0.9, 1.0)));
                if (j == 1) x.a *= smoothstep(0.42, 0.30, x.g);                       // only the violet and the dark of them stand up
                if (x.a < 0.5) continue;
                vec3 n = normalize(vec3(-2.0 * K * q, 1.0)); if (dot(n, ld) > 0.0) n = -n;
                h.t = tc; h.n = e1 * n.x + e2 * n.y + a * n.z; h.m = M_BLOOM; h.o = 0; h.k = dot(n, vec3(0.0, 0.0, 1.0)) > 0.0 ? 0.0 : -1.0; h.lo = x.bgr; h.hi = c; break;
            }
        }
    }
    // the leaves: blades that rise out of the mouth, bend over and hang
    for (int i = 0; i < 12; i++) {
        vec4 l = LEAVES[i]; vec2 dir = vec2(cos(l.x), sin(l.x));
        vec3 lo = vec3(dot(m.xz, dir), m.y, dot(m.xz, vec2(-dir.y, dir.x))), ld = vec3(dot(rd.xz, dir), rd.y, dot(rd.xz, vec2(-dir.y, dir.x)));
        float x0 = 0.016, k2 = (l.w + 0.35) / l.y;                                    // y = w x - k2 x x, from x0 out
        lo.x -= x0;
        float A = k2 * ld.x * ld.x, B = 0.5 * (ld.y - l.w * ld.x) + k2 * lo.x * ld.x, C = lo.y - l.w * lo.x + k2 * lo.x * lo.x, D = B * B - A * C;
        if (D < 0.0) continue;
        D = sqrt(D);
        for (int g = 0; g < 2; g++) {
            float tc = abs(A) < 1e-7 ? -0.5 * C / B : (-B + (g == 0 ? -D : D)) / A;
            if (tc < 1e-4 || tc >= h.t) continue;
            vec3 q = lo + ld * tc; float u = q.x / l.y;
            if (u < 0.0 || u > 1.0) continue;
            float wide = l.z * (l.z > 0.006 ? pow(sin(3.14159 * pow(u, 0.75)), 0.8) : sqrt(max(1.0 - u, 0.0)) * (0.55 + 0.9 * u)), v = q.z / max(wide, 1e-5);
            if (abs(v) > 1.0) continue;
            vec3 n = normalize(vec3(2.0 * k2 * q.x - l.w, 1.0, 0.35 * v)); if (dot(n, ld) > 0.0) n = -n;
            h.t = tc; h.n = vec3(n.x * dir.x - n.z * dir.y, n.y, n.x * dir.y + n.z * dir.x); h.m = M_BLOOM; h.o = 0; h.k = 4.0; h.lo = vec3(u, v, float(i)); h.hi = vec3(0.0); break;
        }
    }
}
// The glass you drink from, while your hand carries it between the table and you: how far it is from its place.
vec3 gOff = vec3(0.0);
bool gCarried = false;
void tableGroup(vec3 ro, vec3 rd, vec3 inv, inout Hit h) {
    ro -= vec3(0.0, TBY, TBZ);
    if (sBox(ro, inv, vec3(1.52, -TBY, -0.24), vec3(2.24, 1.12, 0.48)) >= h.t) return;
    vec3 tro = ro; float before = h.t;
    addCyl(ro, rd, vec3(1.88, 0.60, 0.12), 0.34, 0.04, M_WOOD, 5, h);             // top
    addCyl(ro, rd, vec3(1.88, -TBY, 0.12), 0.05, 0.60 + TBY, M_DARKWOOD, 5, h);   // leg
    addCyl(ro, rd, vec3(1.88, -TBY, 0.12), 0.23, 0.03, M_DARKWOOD, 5, h);         // foot
    // a shelf low on the leg, and on it the cassettes: three piles, each turned its own way
    if (sBox(ro, inv, vec3(1.61, 0.19, -0.15), vec3(2.15, 0.33, 0.39)) < h.t) {
        addCyl(ro, rd, vec3(1.88, 0.20, 0.12), 0.27, 0.022, M_WOOD, 5, h);
        tapePile(ro, rd, vec3(1.715, 0.222, 0.150), 0.173648, -0.984808, 6, 1.0, h);      // facing the room
        tapePile(ro, rd, vec3(1.805, 0.222, -0.055), -0.866025, -0.5, 4, 2.0, h);         // facing the chair
        tapePile(ro, rd, vec3(1.810, 0.222, 0.290), 0.8, -0.6, 5, 3.0, h);                // facing the door
    }
    // On the top: the cassette player at the front, its face to the chair and the room; beside it at the chair's
    // edge the headphones, their lead looping round to its socket; at the back, by the wall, the frame (facing the
    // chair) and the rakija, with two poured glasses in front of the bottle.
    if (!noGlass) {
        addCyl(ro, rd, vec3(RAKIJA.x, 0.64, RAKIJA.y), 0.045, 0.172, M_GLASS, 13, h);     // the rakija: the bottle's body,
        addSph(ro, rd, vec3(RAKIJA.x, 0.812, RAKIJA.y), 0.045, M_GLASS, h);               // its round shoulder,
        addCyl(ro, rd, vec3(RAKIJA.x, 0.845, RAKIJA.y), 0.0155, 0.072, M_GLASS, 0, h);    // its neck,
        addCyl(ro, rd, vec3(RAKIJA.x, 0.915, RAKIJA.y), 0.0185, 0.012, M_GLASS, 0, h);    // and the lip at the top of it
        if (sip < 0.07) addCyl(ro, rd, vec3(GLASS1.x, 0.64, GLASS1.y), 0.022, 0.06, M_GLASS, 13, h);       // two small glasses (the nearer one is in your hand while you drink it)
        addCyl(ro, rd, vec3(GLASS2.x, 0.64, GLASS2.y), 0.022, 0.06, M_GLASS, 13, h);
    }
    addCyl(ro, rd, vec3(RAKIJA.x, 0.927, RAKIJA.y), 0.0145, 0.021, M_DARKWOOD, 0, h);     // cork
    boombox(ro, rd, h);
    headphones(ro, rd, h);
    vase(ro, rd, inv, h);
    // the small frame on the side table
    vec3 lro = toLocal(ro - SFRAME, SFRAME_C, SFRAME_S), lrd = toLocal(rd, SFRAME_C, SFRAME_S);
    vec3 linv = 1.0 / mix(lrd, vec3(1e-6), lessThan(abs(lrd), vec3(1e-6)));
    Hit c = h;
    addBox(lro, lrd, linv, vec3(-0.10, 0.0, -0.012), vec3(0.10, 0.254, 0.004), M_SMALLFRAME, 6, 0.0, c);
    addRod(lro, lrd, vec3(0.0, 0.200, -0.012), vec3(0.0, 0.005, -0.075), 0.005, M_SMALLFRAME, 6, 0.0, c);       // the strut it leans on, behind
    if (c.t < h.t) { h = c; settle(lro, lrd, h); h.n = toWorld(h.ln, SFRAME_C, SFRAME_S); }
    // a card on a wooden foot in front of the player: UNDER CONSTRUCTION (the audiobooks are not wired up yet)
    lro = toLocal(ro - SIGN_T, BOOM_C, BOOM_S); lrd = toLocal(rd, BOOM_C, BOOM_S);
    linv = 1.0 / mix(lrd, vec3(1e-6), lessThan(abs(lrd), vec3(1e-6)));
    c = h;
    addBox(lro, lrd, linv, vec3(-0.055, 0.006, -0.0015), vec3(0.055, 0.068, 0.0015), M_SIGN, 5, 0.0, c);
    addBox(lro, lrd, linv, vec3(-0.032, 0.0, -0.011), vec3(0.032, 0.009, 0.011), M_DARKWOOD, 5, 0.0, c);
    if (c.t < h.t) { h = c; settle(lro, lrd, h); h.n = toWorld(h.ln, BOOM_C, BOOM_S); }
    if (h.t < before && h.t != tl) settle(tro, rd, h);
}

void paintStation(vec3 ro, vec3 rd, vec3 inv, inout Hit h) {
    if (sBox(ro, inv, vec3(1.00, 0.0, 0.48), vec3(X1, 1.92, Z1)) >= h.t) return;      // (everything below must lie inside this, the stool too: or it is cut off where a look misses the box)
    // the canvases against the wall: a tall bare one at the back, then three of yours, the newest in front
    if (sBox(ro, inv, vec3(1.99, 0.0, 1.32), vec3(X1, 0.80, Z1)) < h.t) {
        vec3 sd = toStack(rd), sinv = 1.0 / mix(sd, vec3(1e-6), lessThan(abs(sd), vec3(1e-6)));
        Hit c = h; float nx;
        vec3 so = toStack(ro - vec3(2.111, 0.0, 1.61));
        nx = c.t;
        addBox(so, sd, sinv, vec3(-0.25, 0.0, 0.0), vec3(0.25, 0.78, 0.022), M_STACK, 15, 0.0, c); if (c.t < nx) c.lp = so + sd * c.t;
        so = toStack(ro - vec3(2.085, 0.0, 1.69));
        nx = c.t;
        addBox(so, sd, sinv, vec3(-0.33, 0.0, 0.0), vec3(0.33, 0.445, 0.022), M_STACK, 15, 3.0, c); if (c.t < nx) c.lp = so + sd * c.t;
        so = toStack(ro - vec3(2.059, 0.0, 1.92));
        nx = c.t;
        addBox(so, sd, sinv, vec3(-0.30, 0.0, 0.0), vec3(0.30, 0.405, 0.022), M_STACK, 15, 2.0, c); if (c.t < nx) c.lp = so + sd * c.t;
        so = toStack(ro - vec3(2.033, 0.0, 2.03));
        nx = c.t;
        addBox(so, sd, sinv, vec3(-0.25, 0.0, 0.0), vec3(0.25, 0.337, 0.022), M_STACK, 15, 1.0, c); if (c.t < nx) c.lp = so + sd * c.t;
        if (c.t < h.t) { h = c; tl = h.t; h.ln = h.n; h.n = fromStack(h.ln); }
    }
    // the stool: a round seat on three legs, a palette on it and a jar of brushes
    if (sBox(ro, inv, STOOL + vec3(-0.21, 0.0, -0.21), STOOL + vec3(0.21, 0.86, 0.21)) < h.t) {
        addCyl(ro, rd, STOOL + vec3(0.0, 0.52, 0.0), 0.17, 0.03, M_WOOD, 14, h);
        addRod(ro, rd, STOOL + vec3(0.10, 0.52, 0.0), STOOL + vec3(0.17, 0.0, 0.0), 0.014, M_WOOD, 14, 0.0, h);
        addRod(ro, rd, STOOL + vec3(-0.05, 0.52, 0.087), STOOL + vec3(-0.085, 0.0, 0.147), 0.014, M_WOOD, 14, 0.0, h);
        addRod(ro, rd, STOOL + vec3(-0.05, 0.52, -0.087), STOOL + vec3(-0.085, 0.0, -0.147), 0.014, M_WOOD, 14, 0.0, h);
        addCyl(ro, rd, STOOL + vec3(-0.045, 0.55, 0.03), 0.105, 0.006, M_PALETTE, 14, h);
        vec3 jar = STOOL + vec3(0.095, 0.55, -0.075);
        addCyl(ro, rd, jar, 0.033, 0.10, M_JAR, 14, h);
        addRod(ro, rd, jar + vec3(0.0, 0.03, 0.0), jar + vec3(0.030, 0.245, 0.012), 0.0042, M_DARKWOOD, 14, 0.0, h);
        addRod(ro, rd, jar + vec3(0.030, 0.245, 0.012), jar + vec3(0.0345, 0.280, 0.0138), 0.0055, M_BRASS, 14, 0.0, h);
        addRod(ro, rd, jar + vec3(0.0345, 0.280, 0.0138), jar + vec3(0.038, 0.305, 0.0152), 0.0050, M_SIGNAL, 14, 0.0, h);
        addRod(ro, rd, jar + vec3(0.0, 0.03, 0.0), jar + vec3(-0.026, 0.225, -0.018), 0.0036, M_DARKWOOD, 14, 0.0, h);
        addRod(ro, rd, jar + vec3(-0.026, 0.225, -0.018), jar + vec3(-0.031, 0.262, -0.0215), 0.0048, M_BRASS, 14, 0.0, h);
        addRod(ro, rd, jar + vec3(-0.031, 0.262, -0.0215), jar + vec3(-0.0345, 0.288, -0.024), 0.0044, M_BLACK, 14, 0.0, h);
        addRod(ro, rd, jar + vec3(0.0, 0.03, 0.0), jar + vec3(-0.010, 0.205, 0.027), 0.0032, M_DARKWOOD, 14, 0.0, h);
        addRod(ro, rd, jar + vec3(-0.010, 0.205, 0.027), jar + vec3(-0.0125, 0.250, 0.0335), 0.0042, M_BRASS, 14, 0.0, h);
    }
    // the easel, in its own frame: across the canvas, up the lean, out of its face
    if (sBox(ro, inv, vec3(1.42, 0.0, 0.52), vec3(2.22, 1.92, 1.34)) < h.t) {
        vec3 lro = toEasel(ro), lrd = toEaselDir(rd);
        vec3 linv = 1.0 / mix(lrd, vec3(1e-6), lessThan(abs(lrd), vec3(1e-6)));
        Hit c = h;
        addRod(lro, lrd, vec3(-0.40, 0.0, 0.0), vec3(-0.035, 1.82, 0.0), 0.017, M_WOOD, 14, 0.0, c);                    // two legs in front,
        addRod(lro, lrd, vec3(0.40, 0.0, 0.0), vec3(0.035, 1.82, 0.0), 0.017, M_WOOD, 14, 0.0, c);
        addRod(lro, lrd, vec3(0.0, 0.0756, -0.6154), vec3(0.0, 1.80, -0.02), 0.017, M_WOOD, 14, 0.0, c);                 // one behind,
        addRod(lro, lrd, vec3(-0.33, 0.36, 0.0), vec3(0.33, 0.36, 0.0), 0.012, M_WOOD, 14, 0.0, c);                      // a rail between the front two,
        addBox(lro, lrd, linv, vec3(-0.022, 0.36, -0.013), vec3(0.022, 1.86, 0.013), M_WOOD, 14, 0.0, c);                // the mast,
        addBox(lro, lrd, linv, vec3(-0.055, 1.77, -0.035), vec3(0.055, 1.84, 0.022), M_DARKWOOD, 14, 0.0, c);            // the block the three meet in,
        addBox(lro, lrd, linv, vec3(-0.49, 0.890, -0.020), vec3(0.49, 0.918, 0.090), M_WOOD, 14, 0.0, c);                // the ledge the canvas stands on,
        addBox(lro, lrd, linv, vec3(-0.49, 0.918, 0.078), vec3(0.49, 0.930, 0.090), M_WOOD, 14, 0.0, c);                 // and its lip
        addBox(lro, lrd, linv, vec3(-0.445, 0.918, 0.018), vec3(0.445, 1.518, 0.040), M_EASEL, 14, 0.0, c);              // the canvas
        addBox(lro, lrd, linv, vec3(-0.05, 1.518, -0.013), vec3(0.05, 1.550, 0.058), M_DARKWOOD, 14, 0.0, c);            // the clamp that holds its top
        addRod(lro, lrd, vec3(0.06, 0.9225, 0.058), vec3(0.25, 0.9225, 0.062), 0.0045, M_DARKWOOD, 14, 0.0, c);          // two brushes left on the ledge
        addRod(lro, lrd, vec3(0.25, 0.9235, 0.062), vec3(0.285, 0.9235, 0.0627), 0.0058, M_BRASS, 14, 0.0, c);
        addRod(lro, lrd, vec3(0.285, 0.9235, 0.0627), vec3(0.312, 0.9235, 0.0632), 0.0052, M_SIGNAL, 14, 0.0, c);
        addRod(lro, lrd, vec3(-0.30, 0.9218, 0.066), vec3(-0.14, 0.9218, 0.056), 0.0038, M_DARKWOOD, 14, 0.0, c);
        addRod(lro, lrd, vec3(-0.14, 0.9226, 0.056), vec3(-0.112, 0.9226, 0.0543), 0.0048, M_BRASS, 14, 0.0, c);
        addRod(lro, lrd, vec3(-0.112, 0.9226, 0.0543), vec3(-0.09, 0.9226, 0.0529), 0.0044, M_BLACK, 14, 0.0, c);
        if (c.t < h.t) { h = c; settle(lro, lrd, h); h.n = toWorld(leanOut(h.ln, LEAN_C, LEAN_S), EASEL_C, EASEL_S); }
    }
}
// --- the cat ------------------------------------------------------------------------------------------
// A black cat with yellow eyes lives in the room. She is the one thing here not built of boxes: her shape
// is a field (how far any point is from her coat), soft where her parts meet, and a ray finds her by
// stepping through the small box she takes up, so the rest of the room pays nothing for her. A ray that
// only just misses her still passes through the ends of her fur, which is what makes her outline soft.
//   cat        where she is, and which way she faces (her nose points along cos, sin of cat.w in x, z)
//   cb0 .. cb11  her bones, twelve times four: worked out once for each picture (catBones in logic.mjs), in
//              her own frame: x to her nose, y up, z to her right. What each fourth number is stands beside it.
#ifndef BAKE
#define kC cb0[0 + late]
#define kB cb0[1 + late]
#define kH cb0[2 + late]
#define kCh cb0[3 + late]
#define kNa cb1[0 + late]
#define kNb cb1[1 + late]
#define kHd cb1[2 + late]
#define kHX cb1[3 + late]
#define kHY cb2[0 + late]
#define kHZ cb2[1 + late]
#define kHang 0.0
#define kTb cb9[0 + late]
#define kBoxLo cb10[1]
#define kBoxHi cb10[2]
#define kTrig cb10[3 + late]
#define kBall cb11[0]
#define kShH cb11[1 + late]
#define kShC cb11[2 + late]
#define kShD cb11[3 + late]
#define kHappy cb10[1].w
#define kWide cb10[2].w
#define kShut cb11[1].w
#define kMouth cb11[2].w
#define kPet cb11[3].w
vec4 kT(int i) { return i < 4 ? cb7[i + late] : cb8[i - 4 + late]; }                                // her tail, eight points from root to tip
vec3 catNearF = vec3(0.0);                                                            // what part of her that was: tail, leg, how long her hair is there
float catNear = 1.0, catNearT = 0.0; vec3 catNearP = vec3(0.0); bool catSeen = false; // how near a ray that missed her came, where; whether it crossed her box at all
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float sdTaper(vec3 p, vec3 a, vec3 b, float ra, float rb) {             // a limb: round, thicker at one end; and it thins out evenly (a taper that ends all at once leaves a line across her where the light jumps)
    vec3 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - mix(ra, rb, h * h * (3.0 - 2.0 * h));
}
float sdTri(vec2 p, vec2 p0, vec2 p1, vec2 p2) {                         // a flat triangle: inside below 0
    vec2 e0 = p1 - p0, e1 = p2 - p1, e2 = p0 - p2, v0 = p - p0, v1 = p - p1, v2 = p - p2;
    vec2 q0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0), q1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0), q2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
    float s = sign(e0.x * e2.y - e0.y * e2.x);
    vec2 d = min(min(vec2(dot(q0, q0), s * (v0.x * e0.y - v0.y * e0.x)), vec2(dot(q1, q1), s * (v1.x * e1.y - v1.y * e1.x))), vec2(dot(q2, q2), s * (v2.x * e2.y - v2.y * e2.x)));
    return -sqrt(d.x) * sign(d.y);
}
// Her coat, from its picture: one square of it, made so that it repeats without a
// join, laid again and again. It holds three things: x her hairs, from their picture (0.25 on the whole);
// y which way the lock of hair here leans (0.5: as the rest); z how deep into the coat you see (1 on top of a
// lock, 0 down between two).
vec3 catFur(vec2 uv, float lod) {
    vec2 f = fract(uv);
    return textureLod(catTex, vec2(0.5 + (0.03125 + 0.9375 * f.x) * 0.5, 0.03125 + 0.9375 * f.y), min(lod, 5.0)).rgb;
}
float sdEgg(vec3 q, vec3 r) { float k0 = length(q / r), k1 = length(q / (r * r)); return k0 * (k0 - 1.0) / max(k1, 1e-4); }
vec3 headDir(vec3 d) { return vec3(dot(d, kHX.xyz), dot(d, kHY.xyz), dot(d, kHZ.xyz)); }
vec3 toHead(vec3 p) { return headDir(p - kHd.xyz); }
float hash3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float noise3(vec3 x) {
    vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash3(i), hash3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(hash3(i + vec3(0.0, 1.0, 0.0)), hash3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
               mix(mix(hash3(i + vec3(0.0, 0.0, 1.0)), hash3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(hash3(i + vec3(0.0, 1.0, 1.0)), hash3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
float catTailF = 0.0;                    // this is her tail
float catFaceF = 0.0;                    // this is her head, and not something held up to it
float catLegF = 0.0;                     // on her legs the hair runs down, not back
float catFluff = 1.0;                    // how long her fur stands here: full on her body and tail, short on her face and legs, none on her ears
float catFore(vec3 p, vec3 a, vec3 b, vec3 c, vec3 e) {                  // a foreleg: shoulder, elbow, paw, toes
    float f = sdTaper(p, a, b, 0.030, 0.0195);
    f = smin(f, sdTaper(p, b, c + vec3(0.0, 0.008, 0.0), 0.0185, 0.0135), 0.014);
    return smin(f, sdTaper(p, c + vec3(0.0, 0.002, 0.0), e, 0.0150, 0.0128), 0.010);
}
float catHind(vec3 p, vec4 a, vec4 b, vec3 c, vec3 e, vec3 g) {          // a hind leg: hip, knee, hock, paw, toes. The thigh is a broad flat muscle that runs into her flank
    vec3 pt = vec3(p.xy, a.z + (p.z - a.z) * 1.45);
    float f = sdTaper(pt, a.xyz + vec3(0.012, 0.0, 0.0), b.xyz, a.w, b.w) / 1.45;
    f = smin(f, sdTaper(p, b.xyz, c, 0.0250, 0.0145), 0.022);
    f = smin(f, sdTaper(p, c, e + vec3(0.0, 0.008, 0.0), 0.0140, 0.0125), 0.010);
    return smin(f, sdTaper(p, e + vec3(0.0, 0.002, 0.0), g, 0.0150, 0.0128), 0.010);
}
// Her hat, for the days round Christmas (kHd.w: she has it on; which days, hatDay in logic.mjs says). It sits
// between her ears, a little to her left: a roll of white wool, and a red cone that falls over at the top, with
// a ball of wool at its end. The end hangs and swings (hatSwing in logic.mjs): kPom, in her head's own frame.
// q: a point in that frame. Writes which part it is: -1 the red felt, -2 the white wool.
#define kPom vec3(cb2[3 + late].w, cb3[0 + late].w, cb3[1 + late].w)
float catHat(vec3 q, out float part) {
    const vec3 UP = vec3(-0.1483, 0.9640, -0.2207), AT = vec3(-0.0030, 0.0395, -0.0020), BEND = vec3(-0.0130, 0.0870, -0.0190);
    vec3 v = q - AT; float up = dot(v, UP), out_ = length(v - UP * up);
    float roll = length(vec2(out_ - 0.0215, up - 0.0015)) - 0.0072;
    float ball = length(q - kPom) - 0.0098;
    float wool = min(roll, ball);
    if (wool < 0.006) wool += 0.0022 * (noise3(q * 420.0) - 0.5) + 0.0011 * (noise3(q * 900.0) - 0.5);       // (tufts)
    vec3 mid = AT + UP * 0.026 + vec3(0.0015, 0.0, 0.0010), end = kPom;
    float felt = sdTaper(q, AT + UP * 0.003, mid, 0.0205, 0.0150);
    felt = smin(felt, sdTaper(q, mid, BEND, 0.0150, 0.0082), 0.010);
    felt = smin(felt, sdTaper(q, BEND, end, 0.0080, 0.0050), 0.008);
    float fold = up - 0.024 + 0.30 * dot(v, vec3(0.8, 0.0, 0.6));                                             // the cone is soft: it has sunk into two folds where it leans
    felt += 0.0011 * exp(-fold * fold * 90000.0) + 0.0009 * exp(-(fold - 0.0125) * (fold - 0.0125) * 120000.0);
    part = wool < felt ? -2.0 : -1.0;
    return min(wool, felt) * 0.85;
}
float catSkin(vec3 p) {
    // her trunk: deeper than it is wide
    vec3 pb = vec3(p.xy, p.z * 1.14);
    float d = sdTaper(pb, kC.xyz, kB.xyz, kC.w, kB.w);
    d = smin(d, sdTaper(pb, kB.xyz, kH.xyz, kB.w, kH.w), 0.034);
    d = smin(d, length(pb - kCh.xyz) - kCh.w, 0.034);                                           // her chest, fuller when she sits up
    d = smin(d, sdTaper(p, kNa.xyz, kNb.xyz, kNa.w, kNb.w), 0.036);                              // a short, thick neck
    d *= 0.9;
    if (length(p - cb9[1 + late].xyz) - cb9[1 + late].w < d + 0.030) d = smin(d, catFore(p, cb2[2 + late].xyz, cb2[3 + late].xyz, cb3[0 + late].xyz, cb3[1 + late].xyz), cb2[2 + late].w);
    if (length(p - cb9[2 + late].xyz) - cb9[2 + late].w < d + 0.030) d = smin(d, catFore(p, cb4[3 + late].xyz, cb5[0 + late].xyz, cb5[1 + late].xyz, cb5[2 + late].xyz), cb4[3 + late].w);
    // (catHind squeezes the thigh by 1.45 across and gives its distance up to that much short: the ball round the leg, which
    // is in true distance, has to be asked as generously, or the blend of 0.040 is cut where it is still 0.029 away: a line in her coat)
    if (length(p - cb9[3 + late].xyz) - cb9[3 + late].w < 1.45 * d + 0.064) d = smin(d, catHind(p, cb3[2 + late], cb3[3 + late], cb4[0 + late].xyz, cb4[1 + late].xyz, cb4[2 + late].xyz), 0.040);
    if (length(p - cb10[0 + late].xyz) - cb10[0 + late].w < 1.45 * d + 0.064) d = smin(d, catHind(p, cb5[3 + late], cb6[0 + late], cb6[1 + late].xyz, cb6[2 + late].xyz, cb6[3 + late].xyz), 0.040);
    catTailF = 0.0;
    if (length(p - kTb.xyz) - kTb.w < d + 0.022) {
        float tail = 1.0; vec4 a = cb7[0 + late];
        for (int i = 1; i < 8; i++) { vec4 b = kT(i); tail = min(tail, sdTaper(p, a.xyz, b.xyz, a.w, b.w)); a = b; }
        catTailF = step(tail, d + 0.003);
        d = smin(d, tail, 0.020);
    }
    // her head, in its own frame
    vec3 q = p - kHd.xyz;
    float away = length(q);
    catLegF = smoothstep(kB.y - 0.050, kB.y - 0.100, p.y) * kHZ.w;
    catFluff = mix(1.0, 0.55, catLegF);
    catFaceF = 0.0;
    if (away - 0.125 - 0.025 * kHd.w > d) return d;                                      // nowhere near it
    q = headDir(q);
    catFluff = mix(catFluff, 0.34, smoothstep(0.105, 0.070, away)) * smoothstep(0.070, 0.048, q.y - 0.4 * abs(q.z) + 0.012);
    vec3 qa = vec3(q.xy, abs(q.z));
    float hd = sdEgg(q, vec3(0.050, 0.0405, 0.0440));
    hd = smin(hd, length(qa - vec3(0.010, -0.014, 0.0255)) - 0.0205, 0.016);                                 // cheeks
    hd = smin(hd, sdEgg(q - vec3(0.036, -0.0185, 0.0), vec3(0.0190, 0.0145, 0.0200)), 0.014);                // muzzle: short
    hd = smin(hd, length(qa - vec3(0.0440, -0.0215, 0.0105)) - 0.0112, 0.007);                                // the pads her whiskers grow from
    hd = smin(hd, length(q - vec3(0.034 - 0.002 * kMouth, -0.0310 - 0.0055 * kMouth, 0.0)) - 0.0100, 0.008);  // chin: it drops when she opens her mouth
    // ears: low wide triangles at the corners of her head, leaning back a little, cupped to the front
    float plane = q.x + 0.004 + (q.z > 0.0 ? kHX.w : kHY.w) * (q.y - 0.030) - 9.0 * (qa.z - 0.030) * (qa.z - 0.030);
    vec2 er = vec2(sdTri(qa.zy, vec2(0.017, 0.032), vec2(0.0455, 0.010), vec2(0.0420, 0.0605)), abs(plane) - 0.0028);
    float ear = length(max(er, 0.0)) + min(max(er.x, er.y), 0.0) - 0.0026;
    hd = smin(hd, ear * 0.8, 0.009);
    catFaceF = smoothstep(-0.007, -0.001, d - hd);                       // (her paw at her mouth while she washes is not her face, near as it is)
    d = smin(d, hd, 0.014);
    if (kHd.w > 0.5) {
        float part, hat = catHat(q, part) + 0.0025;                      // (catSD takes that much off for her coat)
        if (hat < d) { d = hat; catTailF = part; catLegF = 0.0; catFaceF = 0.0; catFluff = part < -1.5 ? 0.62 : 0.14; }
    }
    return d;
}
// Her coat is short hair lying flat, so her shape is smooth: the hairs themselves are drawn on it from their
// picture, and the ones that stand out past her outline are drawn round her afterwards.
float catSD(vec3 p) { return catSkin(p) - 0.0025; }
vec3 toCat(vec3 v, bool place) {                                                       // (kTrig: the cosines and sines of her turn and her tilt)
    float c = kTrig.x, s = kTrig.y, cp = kTrig.z, sp = kTrig.w;
    if (place) v -= cat.xyz;
    vec3 l = vec3(c * v.x + s * v.z, v.y, -s * v.x + c * v.z);
    if (place) l.y -= 0.17;
    l = vec3(cp * l.x + sp * l.y, -sp * l.x + cp * l.y, l.z);
    if (place) l.y += 0.17;
    return l;
}
vec3 fromCatDir(vec3 l) {
    float c = kTrig.x, s = kTrig.y, cp = kTrig.z, sp = kTrig.w;
    l = vec3(cp * l.x - sp * l.y, sp * l.x + cp * l.y, l.z);
    return vec3(c * l.x - s * l.z, l.y, s * l.x + c * l.z);
}
void catHit(vec3 ro, vec3 rd, inout Hit h) {
    if (cat.y < -5.0) return;                                             // she is not in
    vec3 oc = ro - kBall.xyz;                                             // first a ball round all of her: most rays miss it, and are done
    float ob = dot(oc, rd), o2 = dot(oc, oc) - kBall.w;
    if (o2 > 0.0 && (ob > 0.0 || ob * ob < o2)) return;
    vec3 o = toCat(ro, true), d = toCat(rd, false);
    vec3 inv = 1.0 / mix(d, vec3(1e-6), lessThan(abs(d), vec3(1e-6)));
    vec3 t0 = (kBoxLo.xyz - o) * inv, t1 = (kBoxHi.xyz - o) * inv, ta = min(t0, t1), tb = max(t0, t1);      // then the box she just fills, as she is now
    float t = max(max(ta.x, ta.y), max(ta.z, 0.0)), tf = min(min(tb.x, tb.y), min(tb.z, h.t));
    if (t >= tf) return;
    catSeen = true;
    float near = 1.0, nearT = t;
    vec3 nearF = vec3(0.0);
    for (int i = 0; i < 64; i++) {
        vec3 p = o + d * t;
        float e = catSD(p);
        if (e < 0.0004 + 0.0005 * t) {
            vec3 part = vec3(catTailF, catLegF, catFluff); float face = catFaceF;
            vec2 k = vec2(1.0, -1.0) * 0.0016;
            vec3 ns = normalize(k.xyy * catSD(p + k.xyy) + k.yyx * catSD(p + k.yyx) + k.yxy * catSD(p + k.yxy) + k.xxx * catSD(p + k.xxx));
            h.t = t; h.n = fromCatDir(ns); h.ln = ns; h.m = M_CAT; h.o = 17; h.lp = p; h.lo = part; h.hi = vec3(face, 0.0, 0.0); h.k = 1.0;
            catNear = 0.0; catNearT = t;
            return;
        }
        if (e < near) { near = e; nearT = t; nearF = vec3(catTailF, catLegF, catFluff); }
        t += e * 0.92;
        if (t > tf) break;
    }
    if (near < catNear) { catNearF = nearF; catNear = near; catNearT = nearT; catNearP = o + d * nearT; }
}
// the dark under her, on whatever she is standing on
// and the shadow she throws, away from the ceiling lamp: of her body, of her neck and head. It is sharp where
// she touches the floor and soft where it falls far, so it says how high she is when she jumps.
//   her: this is a point of herself (which keeps only the dark at her feet)
float catShade(vec3 p, bool her) {
    vec3 q = p - cat.xyz; float r2 = dot(q.xz, q.xz);
    if (r2 > 0.36 || q.y > 0.25 || q.y < -1.0 || cat.y < -5.0) return 1.0;
    float open = 1.0;
    if (abs(q.y) < 0.05 && r2 < 0.16) {
        vec3 l = vec3(kTrig.x * q.x + kTrig.y * q.z, q.y, -kTrig.y * q.x + kTrig.x * q.z);
        float dd = length(l.xz - vec2(clamp(l.x, -0.13, 0.11), 0.0));                    // under her belly: darker, the lower it hangs
        open = 1.0 - 0.62 * clamp(1.42 - 4.6 * kB.y, 0.0, 1.0) * smoothstep(0.140, 0.015, dd) * smoothstep(0.05, 0.0, abs(q.y));
        vec3 d0 = l - cb3[0].xyz, d1 = l - cb5[1].xyz, d2 = l - cb4[1].xyz, d3 = l - cb6[2].xyz;
        if (!her) open *= 1.0 - 0.55 * smoothstep(0.0016, 0.0002, min(min(dot(d0, d0), dot(d1, d1)), min(dot(d2, d2), dot(d3, d3))));      // and close round each paw
    }
    if (her) return open;
    float all = 0.16, kept = 0.0;                                                        // what light there is here, and how much of it she keeps off
    for (int k = 0; k < 3; k++) {                                                        // (LP0, LP1, LP2, with their strengths)
        vec4 lamp = k == 0 ? vec4(0.0, 2.78, 0.45, 7.0) : k == 1 ? vec4(-2.50, 1.90, 0.0, 4.5) : vec4(1.95, 1.45, -1.95, 3.0);
        vec3 L = lamp.xyz - p; float d2 = dot(L, L), best = 0.0; L *= inversesqrt(d2);
        float light = lamp.w / (1.0 + d2) * max(L.y, 0.0); all += light;
        for (int i = 0; i < 2; i++) {
            vec3 a = kShC.xyz, b = i == 0 ? kShH.xyz : kShD.xyz, ab = b - a, w0 = p - a;
            float bq = dot(L, ab), cq = dot(ab, ab), dq = dot(L, w0), eq = dot(ab, w0), sgm = clamp((eq - bq * dq) / max(cq - bq * bq, 1e-6), 0.0, 1.0), t = sgm * bq - dq;
            float r = i == 0 ? 0.072 : 0.046, soft = 0.010 + 0.10 * max(t, 0.0), off = length(w0 + L * t - ab * sgm);
            best = max(best, smoothstep(r + soft, r - soft, off) * step(0.0, t) * min(1.0, r / soft));
        }
        kept += light * best;
    }
    return open * (1.0 - 0.95 * DIM * kept / all);
}
// A whisker: how much of this pixel one hair covers. The ray and the hair in her head's frame; px: how wide
// a pixel is at a metre. Returns the cover, and writes how far along the ray the hair is.
float whisker(vec3 qo, vec3 qd, vec3 a, vec3 b, float px, out float tw) {
    vec3 ab = b - a, w0 = qo - a;
    float bq = dot(qd, ab), cq = dot(ab, ab), dq = dot(qd, w0), eq = dot(ab, w0);
    float den = cq - bq * bq, sgm = den > 1e-9 ? clamp((eq - bq * dq) / den, 0.0, 1.0) : 0.0;
    tw = max(sgm * bq - dq, 0.0);
    float dist = length(w0 + qd * tw - ab * sgm), wide = 0.00042 * (1.0 - 0.75 * sgm), foot = max(px * tw, 1e-5);
    return clamp((wide * 0.5 + foot * 0.5 - dist) / foot, 0.0, 1.0) * min(1.0, wide / foot + 0.25);
}
#endif
// Snowflake, a white mouse, lives in the left wall, between the last bookcase and the cat's bowls. His hole is an arch gnawed
// into the brick where a length of the skirting is missing, with a short dark run behind it. He himself is a few rounded shapes in a frame of his own: x ahead, y up, z to his right.
//   mus    where he is on the floor, and which way he faces (as the cat: his nose points along cos, sin of mus.w in x, z)
//   musDo  x: how far through his stride; y: 1 up on his hind legs; z: 1 flat on the floor, under a paw; w: 1 he is there at all
float vnoise(vec2 p);
const float MUS_X = X0;                                     // the wall's face
const vec3 MUS_HOLE = vec3(1.010, 0.044, 0.036);            // the hole: where along the wall, how high its sides stand, half its width (the arch goes on top)
const float MUS_DEEP = 0.13;                                // how far behind the wall's face it can be seen into
float musArch(vec2 q) {                                      // how far outside the hole a point of the wall is (q: from the middle of the hole, along the floor and up)
    float g = 0.0022 * (vnoise(q * 330.0 + 7.0) - 0.5) + 0.0030 * (vnoise(q * 120.0) - 0.5);       // teeth, not a saw
    return length(vec2(q.x, max(q.y - MUS_HOLE.y, 0.0))) - MUS_HOLE.z + g;
}
void musHole(vec3 ro, vec3 rd, vec3 inv, inout Hit h) {      // h: the wall's face, just met
    vec3 p = ro + rd * h.t; vec2 q = vec2(p.z - MUS_HOLE.x, p.y);
    float d = musArch(q);
    if (d > 0.0045) return;
    h.m = M_MUS; h.o = 0; h.k = 11.0;                         // the bitten edge
    if (d > 0.0) return;
    vec3 e = vec3(q, p.x - MUS_X + MUS_DEEP); vec2 dd = rd.zy; // inside: to the run's floor, its back, its sides or its round top
    float t = rd.y < 0.0 ? -e.y * inv.y : 1e9, tz = -e.z * inv.x; vec3 n = vec3(0.0, 1.0, 0.0);
    if (tz < t) { t = tz; n = vec3(1.0, 0.0, 0.0); }
    float tx = ((dd.x > 0.0 ? MUS_HOLE.z : -MUS_HOLE.z) - e.x) * inv.z;
    if (e.y + dd.y * tx > MUS_HOLE.y) {
        vec2 c = vec2(e.x, e.y - MUS_HOLE.y); float a = dot(dd, dd), b = dot(c, dd), f = dot(c, c) - MUS_HOLE.z * MUS_HOLE.z;
        tx = (-b + sqrt(max(b * b - a * f, 0.0))) / max(a, 1e-6);
    }
    if (tx < t) { t = max(tx, 0.0); vec2 c = e.xy + dd * t; vec2 m = -normalize(vec2(c.x, max(c.y - MUS_HOLE.y, 0.0)) + 1e-5); n = vec3(0.0, m.y, m.x); }
    h.t += t; h.n = n; h.k = 10.0;
}
void musEll(vec3 ro, vec3 rd, vec3 c, vec3 r, float k, inout Hit h) {
    vec3 o = (ro - c) / r, d = rd / r; float a = dot(d, d), b = dot(o, d), f = b * b - a * (dot(o, o) - 1.0);
    if (f < 0.0) return;
    float t = (-b - sqrt(f)) / a;
    if (t > 1e-4 && t < h.t) { h.t = t; h.lo = ro + rd * t; h.n = normalize((o + d * t) / r); h.m = M_MUS; h.o = 0; h.k = k; }
}
void musTrace(vec3 wo, vec3 wd, inout Hit h) {
    vec4 him = mus + float(late), does = musDo + float(late);
    vec3 oc = wo - him.xyz - vec3(0.0, 0.03, 0.0); float ob = dot(oc, wd);
    if (ob * ob - dot(oc, oc) + 0.0225 < 0.0) return;           // nowhere near him
    float ca = cos(him.w), sa = sin(him.w), was = h.t, flat1 = 1.0 - 0.36 * does.z;
    vec3 o = wo - him.xyz, ro = vec3(ca * o.x + sa * o.z, o.y / flat1, ca * o.z - sa * o.x), rd = vec3(ca * wd.x + sa * wd.z, wd.y / flat1, ca * wd.z - sa * wd.x);
    float len = length(rd); rd /= len;                          // (pressed flat, his frame is squeezed: a way through it is measured there, and turned back at the end)
    Hit g = h; g.k = -1.0; g.t = h.t * len;
    float s1 = sin(does.x), s2 = cos(does.x), up = does.y;
    // the tail, on the floor behind him, and his hind feet
    vec3 a = vec3(-0.040, 0.014, 0.0);
    for (int i = 0; i < 4; i++) {
        float f = float(i + 1) * 0.25; vec3 b = vec3(-0.040 - 0.094 * f, 0.014 - 0.0105 * min(1.0, f * 1.6), 0.016 * f * sin(f * 5.0 + does.x * 0.5 + 0.6 * sin((time + float(late)) * 1.7)));
        float t0 = g.t; addRod(ro, rd, a, b, 0.0034 - 0.0021 * f, M_MUS, 0, 3.0, g); if (g.t < t0) g.lo = ro + rd * g.t; a = b;
    }
    musEll(ro, rd, vec3(-0.018 + 0.013 * s1, 0.0045 + 0.005 * max(0.0, s2) * (1.0 - up), 0.015), vec3(0.012, 0.0045, 0.0052), 3.0, g);
    musEll(ro, rd, vec3(-0.018 - 0.013 * s1, 0.0045 + 0.005 * max(0.0, -s2) * (1.0 - up), -0.015), vec3(0.012, 0.0045, 0.0052), 3.0, g);
    // the rest of him turns up round his hips when he sits up to look about
    float cu = cos(0.98 * up), su = sin(0.98 * up); vec3 hip = vec3(-0.020, 0.018, 0.0), qo = ro - hip, qd = rd;
    qo = vec3(cu * qo.x + su * qo.y, cu * qo.y - su * qo.x, qo.z) + hip; qd = vec3(cu * qd.x + su * qd.y, cu * qd.y - su * qd.x, qd.z);
    float t1 = g.t, bob = 0.0016 * sin(does.x * 2.0);
    musEll(qo, qd, vec3(-0.012, 0.0265 + bob, 0.0), vec3(0.036, 0.0235, 0.0215), 0.0, g);           // his behind, round,
    musEll(qo, qd, vec3(0.012, 0.0245 + bob, 0.0), vec3(0.030, 0.0190, 0.0170), 0.0, g);            // his shoulders,
    // and his head, which stays level
    float ch = cos(-0.75 * up), sh = sin(-0.75 * up); vec3 nk = vec3(0.030, 0.030 + bob, 0.0), ho = qo - nk, hd = qd;
    ho = vec3(ch * ho.x + sh * ho.y, ch * ho.y - sh * ho.x, ho.z); hd = vec3(ch * hd.x + sh * hd.y, ch * hd.y - sh * hd.x, hd.z);
    float sniff = 0.0009 * sin((time + float(late)) * 31.0);
    musEll(qo, qd, vec3(0.022 + 0.016 * mix(-s1, 0.55, up), 0.0045 + 0.007 * up, 0.0105), vec3(0.0085, 0.0040, 0.0042), 3.0, g);
    musEll(qo, qd, vec3(0.022 + 0.016 * mix(s1, 0.55, up), 0.0045 + 0.007 * up, -0.0105), vec3(0.0085, 0.0040, 0.0042), 3.0, g);
    float t2 = g.t;
    musEll(ho, hd, vec3(0.011, 0.002, 0.0), vec3(0.0215, 0.0150, 0.0145), 1.0, g);
    musEll(ho, hd, vec3(0.0265, -0.0025 + sniff, 0.0), vec3(0.0125, 0.0072, 0.0070), 1.0, g);
    musEll(ho, hd, vec3(0.0385, -0.0015 + sniff, 0.0), vec3(0.0024), 3.0, g);                        // his nose
    for (float z = -1.0; z < 2.0; z += 2.0) {
        musEll(ho, hd, vec3(0.002, 0.0175, 0.0125 * z), vec3(0.0038, 0.0108, 0.0100), 2.0, g);
        musEll(ho, hd, vec3(0.0195, 0.0060, 0.0118 * z), vec3(0.0034, 0.0036, 0.0030), 4.0, g);
    }
    if (g.k < 0.0 || g.t >= was * len) return;
    if (g.t < t2) g.n = vec3(ch * g.n.x - sh * g.n.y, ch * g.n.y + sh * g.n.x, g.n.z);
    if (g.t < t1) g.n = vec3(cu * g.n.x - su * g.n.y, cu * g.n.y + su * g.n.x, g.n.z);
    g.n = normalize(vec3(g.n.x, g.n.y / flat1, g.n.z));
    g.n = vec3(ca * g.n.x - sa * g.n.z, g.n.y, ca * g.n.z + sa * g.n.x);
    h = g; h.t = g.t / len; h.ln = h.n;
}

Hit trace(vec3 ro, vec3 rd) {
    tl = -1.0;
    Hit h; h.t = 1e9; h.n = vec3(0.0); h.ln = vec3(0.0); h.m = M_SKY; h.o = 0; h.lp = vec3(0.0); h.lo = vec3(0.0); h.hi = vec3(0.0); h.k = 0.0;
    vec3 inv = 1.0 / mix(rd, vec3(1e-6), lessThan(abs(rd), vec3(1e-6)));
    // walls, floor, ceiling: where the ray leaves the room
    vec3 tp = (mix(vec3(X0, 0.0, Z0), vec3(X1, RH, Z1), step(0.0, rd)) - ro) * inv;
    float t = min(min(tp.x, tp.y), tp.z);
    vec3 p = ro + rd * t;
    h.t = t; h.lp = p;
    if (t == tp.x) { h.n = vec3(-sign(rd.x), 0.0, 0.0); h.m = rd.x > 0.0 ? M_BRICK : M_WALL; }
    else if (t == tp.y) { h.n = vec3(0.0, -sign(rd.y), 0.0); h.m = rd.y > 0.0 ? M_CEIL : M_FLOOR; }
    else {
        h.n = vec3(0.0, 0.0, -sign(rd.z)); h.m = M_WALL;
        if (rd.z < 0.0 && p.x > WIN_LO.x && p.x < WIN_HI.x && p.y > WIN_LO.y && p.y < WIN_HI.y) {
            // the window sits back in the wall: the ray meets the glass or the sides of the opening
            vec3 te = (mix(vec3(WIN_LO.xy, Z0 - 0.16), vec3(WIN_HI.xy, Z0), step(0.0, rd)) - ro) * inv;
            float tw = min(min(te.x, te.y), te.z);
            h.t = tw; h.lp = ro + rd * tw;
            if (tw == te.z) h.m = M_WINDOW;
            else { h.m = M_REVEAL; h.n = tw == te.x ? vec3(-sign(rd.x), 0.0, 0.0) : vec3(0.0, -sign(rd.y), 0.0); }
        }
        if (rd.z > 0.0 && abs(p.x) < 0.49 && p.y < 2.2) h.m = M_DOOR;
    }
    if (h.m == M_WALL && h.n.x > 0.5 && p.y < 0.1 && abs(p.z - MUS_HOLE.x) < 0.05) musHole(ro, rd, inv, h);       // the mouse's hole in the left wall
    h.ln = h.n;
    windowFrame(ro, rd, inv, h);
    // fixed things on the walls
    addBox(ro, rd, inv, vec3(WIN_LO.x - 0.06, WIN_LO.y - 0.06, Z0 - 0.16), vec3(WIN_HI.x + 0.06, WIN_LO.y + 0.02, Z0 + 0.11), M_DARKWOOD, 0, 0.0, h);    // window sill, clear of the computers under it
    // Farewell to Westphalia: the canvas set back inside four gilt mouldings, and a brass picture light above it
    if (sBox(ro, inv, vec3(PIC_C.x - PIC_H.x - PIC_W, PIC_C.y - PIC_H.y - PIC_W, Z0), vec3(PIC_C.x + PIC_H.x + PIC_W, PIC_C.y + PIC_H.y + PIC_W + 0.14, Z0 + 0.17)) < h.t) {
        vec2 lo = PIC_C - PIC_H, hi = PIC_C + PIC_H;
        addBox(ro, rd, inv, vec3(lo, Z0), vec3(hi, Z0 + 0.018), M_PAINT, 3, 0.0, h);
        addBox(ro, rd, inv, vec3(lo.x - PIC_W, hi.y, Z0), vec3(hi.x + PIC_W, hi.y + PIC_W, Z0 + 0.065), M_GILT, 3, 0.0, h);
        addBox(ro, rd, inv, vec3(lo.x - PIC_W, lo.y - PIC_W, Z0), vec3(hi.x + PIC_W, lo.y, Z0 + 0.065), M_GILT, 3, 0.0, h);
        addBox(ro, rd, inv, vec3(lo.x - PIC_W, lo.y, Z0), vec3(lo.x, hi.y, Z0 + 0.065), M_GILT, 3, 0.0, h);
        addBox(ro, rd, inv, vec3(hi.x, lo.y, Z0), vec3(hi.x + PIC_W, hi.y, Z0 + 0.065), M_GILT, 3, 0.0, h);
        addBox(ro, rd, inv, vec3(PIC_C.x - 0.012, hi.y + PIC_W, Z0), vec3(PIC_C.x + 0.012, hi.y + PIC_W + 0.075, Z0 + 0.13), M_BRASS, 0, 0.0, h);   // the light's arm
        addRBox(ro, rd, vec3(PIC_C.x, hi.y + PIC_W + 0.085, Z0 + 0.14), vec3(0.20, 0.006, 0.010), 0.013, M_BRASS, 0, 0.0, h);                       // and its shade
    }
    if (ro.y > 2.88 || (rd.y > 0.0 && (2.88 - ro.y) * inv.y < h.t)) {                                   // beams: only a ray that climbs to them
        addBox(ro, rd, inv, vec3(X0, 2.88, -1.63), vec3(X1, RH, -1.37), M_DARKWOOD, 0, 0.0, h);
        addBox(ro, rd, inv, vec3(X0, 2.88, -0.13), vec3(X1, RH, 0.13), M_DARKWOOD, 0, 0.0, h);
        addBox(ro, rd, inv, vec3(X0, 2.88, 1.37), vec3(X1, RH, 1.63), M_DARKWOOD, 0, 0.0, h);
    }
    if (ro.y < 0.1 || (rd.y < 0.0 && (0.1 - ro.y) * inv.y < h.t)) {                                     // skirting: only a ray that gets down to it
        addBox(ro, rd, inv, vec3(X0, 0.0, Z0), vec3(X1, 0.1, Z0 + 0.035), M_DARKWOOD, 0, 0.0, h);
        addBox(ro, rd, inv, vec3(X0, 0.0, Z0), vec3(X0 + 0.035, 0.1, 0.905), M_DARKWOOD, 0, 0.0, h);       // (a length of it is gone, before the mouse's hole)
        addBox(ro, rd, inv, vec3(X0, 0.0, 1.115), vec3(X0 + 0.035, 0.1, Z1), M_DARKWOOD, 0, 0.0, h);
        addBox(ro, rd, inv, vec3(X1 - 0.035, 0.0, Z0), vec3(X1, 0.1, Z1), M_DARKWOOD, 0, 0.0, h);
    }
    if (sBox(ro, inv, vec3(-0.61, 0.0, Z1 - 0.2), vec3(0.61, 2.32, Z1)) < h.t) {
        addBox(ro, rd, inv, vec3(-0.61, 0.0, Z1 - 0.2), vec3(-0.49, 2.2, Z1), M_DARKWOOD, 0, 0.0, h);      // door frame
        addBox(ro, rd, inv, vec3(0.49, 0.0, Z1 - 0.2), vec3(0.61, 2.2, Z1), M_DARKWOOD, 0, 0.0, h);
        addBox(ro, rd, inv, vec3(-0.61, 2.2, Z1 - 0.2), vec3(0.61, 2.32, Z1), M_DARKWOOD, 0, 0.0, h);
        addBox(ro, rd, inv, vec3(0.355, 0.93, Z1 - 0.010), vec3(0.415, 1.11, Z1), M_BRASS, 0, 0.0, h);       // the door's plate and knob
        addSph(ro, rd, vec3(0.385, 1.02, Z1 - 0.05), 0.030, M_BRASS, h);
    }
    // The privacy switch, on the wall by the door, on the hatch's side: an old toggle on a brass plate with an amber pilot
    // light, and above it an enamel plate that says what it is set to. The lever is up when privacy is on.
    if (sBox(ro, inv, vec3(-0.90, 1.22, Z1 - 0.055), vec3(-0.70, 1.44, Z1)) < h.t) {
        addBox(ro, rd, inv, vec3(-0.895, 1.39, Z1 - 0.006), vec3(-0.705, 1.43, Z1), M_PLATE, 10, 0.0, h);
        addRBox(ro, rd, vec3(-0.80, 1.285, Z1 - 0.003), vec3(0.028, 0.048, 0.001), 0.004, M_BRASS, 10, 0.0, h);
        float up = privacy > 0.5 ? 1.0 : -1.0;
        addRBox(ro, rd, vec3(-0.80, 1.280 + up * 0.011, Z1 - 0.024), vec3(0.0015, 0.0015, 0.014), 0.0035, M_BLACK, 10, 0.0, h);     // the lever
        addSph(ro, rd, vec3(-0.80, 1.280 + up * 0.019, Z1 - 0.043), 0.0078, M_BLACK, h);                                      // and its knob
        addSph(ro, rd, vec3(-0.80, 1.320, Z1 - 0.0075), 0.0062, M_PILOT, h);                                                  // the pilot light
    }
    // The contributors' board: an oak panel in a moulded frame, the names on it in gold leaf, a brass light over it.
    if (sBox(ro, inv, vec3(BOARD_C - BOARD_H - BOARD_W, Z1 - 0.17), vec3(BOARD_C.x + BOARD_H.x + BOARD_W, BOARD_C.y + BOARD_H.y + BOARD_W + 0.14, Z1)) < h.t) {
        vec2 lo = BOARD_C - BOARD_H, hi = BOARD_C + BOARD_H;
        addBox(ro, rd, inv, vec3(lo, Z1 - 0.020), vec3(hi, Z1), M_BOARD, 12, 0.0, h);
        addBox(ro, rd, inv, vec3(lo.x - BOARD_W, hi.y, Z1 - 0.045), vec3(hi.x + BOARD_W, hi.y + BOARD_W, Z1), M_DARKWOOD, 12, 0.0, h);
        addBox(ro, rd, inv, vec3(lo.x - BOARD_W, lo.y - BOARD_W, Z1 - 0.045), vec3(hi.x + BOARD_W, lo.y, Z1), M_DARKWOOD, 12, 0.0, h);
        addBox(ro, rd, inv, vec3(lo.x - BOARD_W, lo.y, Z1 - 0.045), vec3(lo.x, hi.y, Z1), M_DARKWOOD, 12, 0.0, h);
        addBox(ro, rd, inv, vec3(hi.x, lo.y, Z1 - 0.045), vec3(hi.x + BOARD_W, hi.y, Z1), M_DARKWOOD, 12, 0.0, h);
        addBox(ro, rd, inv, vec3(BOARD_C.x - 0.012, hi.y + BOARD_W, Z1 - 0.13), vec3(BOARD_C.x + 0.012, hi.y + BOARD_W + 0.075, Z1), M_BRASS, 0, 0.0, h);    // the light's arm
        addRBox(ro, rd, vec3(BOARD_C.x, hi.y + BOARD_W + 0.085, Z1 - 0.14), vec3(0.22, 0.006, 0.010), 0.013, M_BRASS, 0, 0.0, h);                        // and its shade
    }
    // The notes board: cork in an oak frame, a brass light over it.
    if (sBox(ro, inv, vec3(NOTES_LO - 0.03, Z0), vec3(NOTES_HI.x + 0.03, NOTES_HI.y + 0.19, Z0 + 0.25)) < h.t) {
        float fw = 0.026, fd = 0.030;
        addBox(ro, rd, inv, vec3(NOTES_LO, Z0), vec3(NOTES_HI, Z0 + 0.012), M_NOTES, 8, 0.0, h);
        addBox(ro, rd, inv, vec3(NOTES_LO.x - fw, NOTES_HI.y, Z0), vec3(NOTES_HI.x + fw, NOTES_HI.y + fw, Z0 + fd), M_DARKWOOD, 8, 0.0, h);
        addBox(ro, rd, inv, vec3(NOTES_LO.x - fw, NOTES_LO.y - fw, Z0), vec3(NOTES_HI.x + fw, NOTES_LO.y, Z0 + fd), M_DARKWOOD, 8, 0.0, h);
        addBox(ro, rd, inv, vec3(NOTES_LO.x - fw, NOTES_LO.y, Z0), vec3(NOTES_LO.x, NOTES_HI.y, Z0 + fd), M_DARKWOOD, 8, 0.0, h);
        addBox(ro, rd, inv, vec3(NOTES_HI.x, NOTES_LO.y, Z0), vec3(NOTES_HI.x + fw, NOTES_HI.y, Z0 + fd), M_DARKWOOD, 8, 0.0, h);
        float cx = 0.5 * (NOTES_LO.x + NOTES_HI.x);
        addBox(ro, rd, inv, vec3(cx - 0.011, NOTES_HI.y + fw, Z0), vec3(cx + 0.011, NOTES_HI.y + fw + 0.07, Z0 + 0.13), M_BRASS, 0, 0.0, h);     // the light's arm
        addRBox(ro, rd, vec3(cx, NOTES_HI.y + fw + 0.08, Z0 + 0.14), vec3(0.17, 0.006, 0.010), 0.013, M_BRASS, 0, 0.0, h);                 // and its shade
    }
    // The party switch: the same again on the door's other side.
    if (sBox(ro, inv, vec3(0.70, 1.22, Z1 - 0.055), vec3(0.90, 1.44, Z1)) < h.t) {
        addBox(ro, rd, inv, vec3(0.705, 1.39, Z1 - 0.006), vec3(0.895, 1.43, Z1), M_PLATE, 11, 2.0, h);
        addRBox(ro, rd, vec3(0.80, 1.285, Z1 - 0.003), vec3(0.028, 0.048, 0.001), 0.004, M_BRASS, 11, 0.0, h);
        float up = partyOn > 0.5 ? 1.0 : -1.0;
        addRBox(ro, rd, vec3(0.80, 1.280 + up * 0.011, Z1 - 0.024), vec3(0.0015, 0.0015, 0.014), 0.0035, M_BLACK, 11, 0.0, h);
        addSph(ro, rd, vec3(0.80, 1.280 + up * 0.019, Z1 - 0.043), 0.0078, M_BLACK, h);
        addSph(ro, rd, vec3(0.80, 1.320, Z1 - 0.0075), 0.0062, M_PILOT, h);
    }
    // the mirror ball on its rod, and the three lamps that face it
    if (sBox(ro, inv, vec3(-0.89, BALL.y - BALL_R, -1.47), vec3(0.89, 2.885, 0.15)) < h.t) {
        addSph(ro, rd, BALL, BALL_R, M_BALL, h);
        addCyl(ro, rd, vec3(BALL.x, BALL.y + BALL_R - 0.004, BALL.z), 0.004, 2.884 - BALL.y - BALL_R, M_BLACK, 0, h);
        addSph(ro, rd, PIN0, 0.040, M_PIN, h);
        addSph(ro, rd, PIN1, 0.040, M_PIN, h);
        addSph(ro, rd, PIN2, 0.040, M_PIN, h);
    }
    // three bookcases on the left wall, the lamp between the second and the third, and the dartboard by the door
    bookcase(ro, rd, inv, BC_Z1, BC_Z2, 0.0, h);
    bookcase(ro, rd, inv, BC_Z0, BC_Z1, 1.0, h);
    bookcase(ro, rd, inv, BC_Z3, BC_Z4, 2.0, h);
    if (sBox(ro, inv, vec3(-2.70, 0.0, BC_Z2), vec3(-2.49, 1.90, BC_Z3)) < h.t || sBox(ro, inv, LINK_C - LINK_CH, LINK_C + LINK_CH + vec3(0.056, 0.0, 0.0)) < h.t) {     // in the gap between them, the third cable box
        linkBox(ro, rd, inv, LINK_C, LINK_CH, 2.0, 20, h);
        cables(ro, rd, inv, vec3(-2.675, 0.0, BC_Z2), vec3(-2.640, 1.88, BC_Z3), vec3(-2.668, 9.0, 0.010), 20, h);
    }
    if (sBox(ro, inv, vec3(X0, 1.90, LP1.z - 0.09), vec3(-2.45, 2.09, LP1.z + 0.09)) < h.t) {
        addBox(ro, rd, inv, vec3(X0, 2.03, LP1.z - 0.025), vec3(-2.54, 2.07, LP1.z + 0.025), M_BRASS, 0, 0.0, h);
        addCyl(ro, rd, vec3(-2.54, 1.97, LP1.z), 0.09, 0.12, M_BRASS, 0, h);
        if (!noLamps) addSph(ro, rd, vec3(-2.54, 1.95, LP1.z), 0.045, M_BULB, h);
    }
    darts(ro, rd, inv, h);
    hatch(ro, rd, h);
    catCorner(ro, rd, inv, h);
    if (wool.y > 0.01) addSph(ro, rd, wool.xyz, 0.05, M_WOOL, h);
    if (musDo.w > 0.5) musTrace(ro, rd, h);
    if (treat.y > 0.001) addSph(ro, rd, treat.xyz, 0.013, M_TREAT, h);     // a cat treat, thrown         // her ball of wool, wherever it has rolled to
    // the ceiling light
    if (sBox(ro, inv, vec3(-0.06, 2.78, 0.39), vec3(0.06, RH, 0.51)) < h.t) {
        if (!noLamps) addSph(ro, rd, vec3(0.0, 2.84, 0.45), 0.06, M_BULB, h);
        addCyl(ro, rd, vec3(0.0, 2.88, 0.45), 0.006, 0.22, M_BLACK, 0, h);
    }
    paintStation(ro, rd, inv, h);
    woodChair(ro, rd, SEAT_E, SEAT_E_CS, 14, h);
    officeChair(ro, rd, h);
    // the artwork frame on the right wall, behind the chair
    if (sBox(ro, inv, vec3(X1 - 0.065, 1.39, ART_Z - 0.60), vec3(X1, 2.31, ART_Z + 0.60)) < h.t) {
        addBox(ro, rd, inv, vec3(X1 - 0.05, 1.39, ART_Z - 0.60), vec3(X1, 2.31, ART_Z + 0.60), M_DARKWOOD, 7, 0.0, h);
        addBox(ro, rd, inv, vec3(X1 - 0.06, 1.46, ART_Z - 0.53), vec3(X1 - 0.05, 2.24, ART_Z + 0.53), M_CANVAS, 7, 0.0, h);
    }
    if (sBox(ro, inv, vec3(X1 - 0.005, 1.285, ART_Z - 0.125), vec3(X1, 1.335, ART_Z + 0.125)) < h.t)      // and under it a brass plate: SHARE YOUR ART
        addBox(ro, rd, inv, vec3(X1 - 0.004, 1.285, ART_Z - 0.125), vec3(X1, 1.335, ART_Z + 0.125), M_PLATE, 7, 1.0, h);
    // the picture most readers like, by the door: the same frame with a gilt edge inside it, and a brass plate
    if (sBox(ro, inv, vec3(LIKED_X - 0.60, 1.28, Z1 - 0.065), vec3(LIKED_X + 0.60, 2.31, Z1)) < h.t) {
        addBox(ro, rd, inv, vec3(LIKED_X - 0.60, 1.39, Z1 - 0.05), vec3(LIKED_X + 0.60, 2.31, Z1), M_DARKWOOD, 18, 0.0, h);
        addBox(ro, rd, inv, vec3(LIKED_X - 0.545, 1.445, Z1 - 0.058), vec3(LIKED_X + 0.545, 2.255, Z1 - 0.05), M_BRASS, 18, 0.0, h);
        addBox(ro, rd, inv, vec3(LIKED_X - 0.53, 1.46, Z1 - 0.06), vec3(LIKED_X + 0.53, 2.24, Z1 - 0.058), M_CANVAS, 18, 0.0, h);
        addBox(ro, rd, inv, vec3(LIKED_X - 0.204, 1.28, Z1 - 0.004), vec3(LIKED_X + 0.204, 1.34, Z1), M_PLATE, 18, 3.0, h);
    }
    // reading lamp by the chair
    if (sBox(ro, inv, vec3(1.77, 0.0, -2.13), vec3(2.13, 1.67, -1.77)) < h.t) {
        addCyl(ro, rd, vec3(1.95, 0.0, -1.95), 0.14, 0.02, M_BRASS, 0, h);
        addCyl(ro, rd, vec3(1.95, 0.0, -1.95), 0.015, 1.45, M_BRASS, 0, h);
        if (!noLamps) addCyl(ro, rd, vec3(1.95, 1.44, -1.95), 0.17, 0.22, M_SHADE, 0, h);
    }
    deskGroup(ro, rd, inv, h);
    chairGroup(ro, rd, h);
    readingCase(ro, rd, h);
    tableGroup(ro, rd, inv, h);
#ifndef BAKE
    if (gCarried && !noGlass) addCyl(ro - vec3(0.0, TBY, TBZ) - gOff, rd, vec3(GLASS1.x, 0.64, GLASS1.y), 0.022, 0.06, M_GLASS, 13, h);
#endif
    if (h.t != tl) settle(ro, rd, h);
    return h;
}

// --- shadows and soft corners ---------------------------------------------------------------------
float sdBox(vec3 p, vec3 lo, vec3 hi) {
    vec3 c = (lo + hi) * 0.5, e = (hi - lo) * 0.5, q = abs(p - c) - e;
    return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0);
}
// how much of a light gets past one box: soft at the edges, wider the further the shadow falls
float softBox(vec3 ro, vec3 rd, vec3 inv, float maxt, vec3 lo, vec3 hi) {
    if (sBox(ro, inv, lo - 0.22, hi + 0.22) > maxt) return 1.0;
    float res = 1.0, t = 0.02;
    for (int i = 0; i < 16; i++) {
        float d = sdBox(ro + rd * t, lo, hi);
        res = min(res, d * max(7.0 / t, 4.6));                                      // (however far off, its edge is no softer than the margin above: past that it would end in a line)
        t += clamp(d, 0.015, 0.3);
        if (res < 0.003 || t > maxt) break;
    }
    res = clamp(res, 0.0, 1.0);
    return res * res * (3.0 - 2.0 * res);
}
// what a chair keeps the light from: its seat and the rail of its back (each box just inside the part)
float chairShade(vec3 p, vec3 dir, float dist, vec3 at, vec2 cs) {
    vec3 lp = toLocal(p - at, cs.x, cs.y), ld = toLocal(dir, cs.x, cs.y);
    vec3 linv = 1.0 / mix(ld, vec3(1e-6), lessThan(abs(ld), vec3(1e-6)));
    return softBox(lp, ld, linv, dist, vec3(-0.19, 0.438, -0.19), vec3(0.19, 0.456, 0.19))
         * softBox(lp, ld, linv, dist, vec3(-0.165, 0.805, -0.224), vec3(0.165, 0.866, -0.219));
}
float officeShade(vec3 p, vec3 dir, float dist) {
    vec3 lp = officeIn(p - OFFICE), ld = officeIn(dir);
    vec3 linv = 1.0 / mix(ld, vec3(1e-6), lessThan(abs(ld), vec3(1e-6)));
    return softBox(lp, ld, linv, dist, vec3(-0.205, 0.355, -0.180), vec3(0.205, 0.452, 0.215))
         * softBox(lp, ld, linv, dist, vec3(-0.180, 0.460, -0.262), vec3(0.180, 0.850, -0.232));
}
float shadow(vec3 p, vec3 dir, float dist) {
    if (inShelf(p)) return shelfShadow(p, dir);
    vec3 inv = 1.0 / mix(dir, vec3(1e-6), lessThan(abs(dir), vec3(1e-6)));
    float s = softBox(p, dir, inv, dist, vec3(-1.90, 0.74, -2.22), vec3(0.55, 0.80, -1.42));      // desk top
    s *= softBox(p, dir, inv, dist, vec3(PIC_C - PIC_H - PIC_W, Z0), vec3(PIC_C + PIC_H + PIC_W, Z0 + 0.065));   // the painting, on the wall behind it
    for (float i = 0.0; i < 3.0; i++) s *= softBox(p, dir, inv, dist, vec3(crtX(i) - 0.22, 0.80, -2.29), vec3(crtX(i) + 0.22, 1.205, -1.75));    // computers
    s *= softBox(p, dir, inv, dist, vec3(X0, 0.0, BC_Z0), vec3(BC_XF, 2.15, BC_Z2));             // bookcases
    s *= softBox(p, dir, inv, dist, vec3(X0, 0.0, BC_Z3), vec3(BC_XF, 2.15, BC_Z4));
    s *= softBox(p, dir, inv, dist, vec3(1.54, 0.60 + TBY, -0.22 + TBZ), vec3(2.22, 0.64 + TBY, 0.46 + TBZ));  // table top
    if (any(lessThan(p, READ_LO + 0.004)) || any(greaterThan(p, READ_HI - 0.004)))                // (what stands inside it is lit from the front)
        s *= softBox(p, dir, inv, dist, READ_LO, READ_HI);                                       // the small bookcase
    if (p.y < 0.96 && p.z < -1.6 && p.x < -1.6) s *= softBox(p, dir, inv, dist, LAM + vec3(-0.030, 0.0, -0.009), LAM + vec3(0.036, 0.105, 0.009));   // the lambda on the desk
    if (p.y < 0.90 && p.z < -1.45 && p.x > -1.50 && p.x < 0.0) {                                  // on the desk: the nearer keyboard's case and its mouse
        vec3 k = vec3(crtX(min(crtOf(p.x), 1.0)) - 0.14, 0.0, 0.0);
        s *= softBox(p - k, dir, inv, dist, vec3(-0.088, 0.80, -1.698), vec3(0.368, 0.8155, -1.542));
        s *= softBox(p - k, dir, inv, dist, vec3(0.440, 0.803, -1.652), vec3(0.484, 0.826, -1.572));
    }
    if (s < 0.01) return 0.0;
    if (sBox(p, inv, vec3(1.00, 0.0, 0.44), vec3(X1, 1.92, Z1)) < dist) {                       // the paint station: its canvas, the stool's seat, the stack
        vec3 ep = toEasel(p), ed = toEaselDir(dir);
        vec3 einv = 1.0 / mix(ed, vec3(1e-6), lessThan(abs(ed), vec3(1e-6)));
        s *= softBox(ep, ed, einv, dist, vec3(-0.445, 0.91, 0.016), vec3(0.445, 1.518, 0.032));
        s *= softBox(p, dir, inv, dist, STOOL + vec3(-0.12, 0.52, -0.12), STOOL + vec3(0.12, 0.55, 0.12));
        vec3 sp = toStack(p - vec3(2.111, 0.0, 1.61)), sdir = toStack(dir);
        vec3 sinv = 1.0 / mix(sdir, vec3(1e-6), lessThan(abs(sdir), vec3(1e-6)));
        s *= softBox(sp, sdir, sinv, dist, vec3(-0.25, 0.0, 0.0), vec3(0.25, 0.78, 0.014));          // (the bare one at the back: the others lean on it)
        if (s < 0.01) return 0.0;
    }
    if (sBox(p, inv, SEAT_E - vec3(0.52, 0.0, 0.52), SEAT_E + vec3(0.52, 1.16, 0.52)) < dist) s *= chairShade(p, dir, dist, SEAT_E, SEAT_E_CS);
    if (sBox(p, inv, OFFICE - vec3(0.52, 0.0, 0.52), OFFICE + vec3(0.52, 1.16, 0.52)) < dist) s *= officeShade(p, dir, dist);
    if (s < 0.01) return 0.0;
    vec3 lp = toLocal(p - CHAIR, CHAIR_C, CHAIR_S), ld = toLocal(dir, CHAIR_C, CHAIR_S);
    vec3 linv = 1.0 / mix(ld, vec3(1e-6), lessThan(abs(ld), vec3(1e-6)));
    if (sBox(lp, linv, vec3(-0.74, -0.22, -0.66), vec3(0.74, 1.28, 0.64)) > dist) return s;      // nowhere near the chair
    s *= softBox(lp, ld, linv, dist, vec3(-0.40, 0.0, -0.35), vec3(0.40, 0.30, 0.35));           // the chair, each box just inside the part it stands for: base,
    s *= softBox(lp, ld, linv, dist, vec3(-0.29, 0.30, -0.26), vec3(0.29, 0.46, 0.35));          // cushion,
    s *= softBox(lp, ld, linv, dist, vec3(-0.31, 0.39, -0.385), vec3(0.31, 0.97, -0.215));       // back,
    s *= softBox(lp, ld, linv, dist, vec3(-0.465, 0.14, -0.32), vec3(-0.35, 0.62, 0.32));        // and the two arms
    s *= softBox(lp, ld, linv, dist, vec3(0.35, 0.14, -0.32), vec3(0.465, 0.62, 0.32));
    return s;
}
float sceneSD(vec3 p) {
    float d = min(min(p.x - X0, X1 - p.x), min(min(p.y, RH - p.y), min(p.z - Z0, Z1 - p.z)));
    d = min(d, sdBox(p, vec3(-1.90, 0.74, -2.22), vec3(0.55, 0.80, -1.42)));
    d = min(d, sdBox(p, vec3(PIC_C - PIC_H - PIC_W, Z0), vec3(PIC_C + PIC_H + PIC_W, Z0 + 0.065)));
    { float x = crtX(clamp(floor((p.x - CRT_X0) / CRT_STEP + 0.5), 0.0, 2.0)); d = min(d, sdBox(p, vec3(x - 0.22, 0.80, -2.29), vec3(x + 0.22, 1.205, -1.74))); }     // the nearest of the computers
    d = min(d, sdBox(p, vec3(X0, 0.0, BC_Z0), vec3(BC_XF, 2.15, BC_Z4)));
    d = min(d, sdBox(p, vec3(X0, 2.88, -0.13), vec3(X1, RH, 0.13)));
    if (p.y < 0.4 && p.x < X0 + 0.7 && p.z > 0.9) {
        d = min(d, sdBox(p, TRAY_LO, TRAY_HI));
        d = min(d, sdBox(p, STAND_LO, STAND_HI));
        d = min(d, sdBox(p, BOWL_W - vec3(0.055, 0.0, 0.055), BOWL_W + vec3(0.055, BOWL_H, 0.055)));
        d = min(d, sdBox(p, BOWL_F - vec3(0.055, 0.0, 0.055), BOWL_F + vec3(0.055, BOWL_H, 0.055)));
    }
    d = min(d, sdBox(p, vec3(1.54, 0.58 + TBY, -0.22 + TBZ), vec3(2.22, 0.64 + TBY, 0.46 + TBZ)));
    if (any(lessThan(p, READ_LO + 0.004)) || any(greaterThan(p, READ_HI - 0.004))) d = min(d, sdBox(p, READ_LO, READ_HI));
    if (p.y < 0.95 && p.z < -1.6 && p.x < -1.6) d = min(d, sdBox(p, LAM + vec3(-0.062, 0.0, -0.012), LAM + vec3(0.045, 0.010, 0.012)));
    if (p.y < 0.95 && p.z < -1.40 && p.x > -1.6 && p.x < 0.05) {
        vec3 k = p - vec3(crtX(min(crtOf(p.x), 1.0)) - 0.14, 0.0, 0.0);
        d = min(d, sdBox(k, vec3(-0.088, 0.80, -1.698), vec3(0.368, 0.8155, -1.542)));
        d = min(d, sdBox(k, vec3(0.440, 0.803, -1.652), vec3(0.484, 0.826, -1.572)));
    }
    if (p.x > 0.80 && p.z > 0.1) {
        d = min(d, sdBox(toEasel(p), vec3(-0.445, 0.91, 0.016), vec3(0.445, 1.518, 0.032)));
        d = min(d, sdBox(toStack(p - vec3(2.111, 0.0, 1.61)), vec3(-0.25, 0.0, 0.0), vec3(0.25, 0.78, 0.014)));
        d = min(d, sdBox(p, STOOL + vec3(-0.12, 0.50, -0.12), STOOL + vec3(0.12, 0.55, 0.12)));
    }
    if (p.y < 1.0 && abs(p.x - SEAT_E.x) < 0.6 && abs(p.z - SEAT_E.z) < 0.6) d = min(d, sdBox(toLocal(p - SEAT_E, SEAT_E_CS.x, SEAT_E_CS.y), vec3(-0.19, 0.438, -0.19), vec3(0.19, 0.456, 0.19)));
    if (p.y < 1.0 && abs(p.x - OFFICE.x) < 0.6 && abs(p.z - OFFICE.z) < 0.6) d = min(d, sdBox(officeIn(p - OFFICE), vec3(-0.21, 0.350, -0.19), vec3(0.21, 0.460, 0.22)));
    vec3 lp = toLocal(p - CHAIR, CHAIR_C, CHAIR_S);
    d = min(d, sdBox(lp, vec3(-0.41, 0.0, -0.36), vec3(0.41, 0.46, 0.37)));
    d = min(d, sdBox(lp, vec3(-0.37, 0.33, -0.42), vec3(0.37, 1.03, -0.19)));
    d = min(d, sdBox(vec3(abs(lp.x), lp.yz), vec3(0.32, 0.13, -0.36), vec3(0.51, 0.64, 0.36)));
    return d;
}
float occlusion(vec3 p, vec3 n) {
    if (inShelf(p)) return shelfAO(p);
    float o = 0.0;
    o += (0.10 - sceneSD(p + n * 0.10)) * 2.2;
    o += (0.30 - sceneSD(p + n * 0.30)) * 0.9;
    return clamp(1.0 - o, 0.3, 1.0);
}

// --- surfaces -------------------------------------------------------------------------------------
float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p = p * 2.03 + 17.1; a *= 0.5; } return s; }
vec2 faceUV(vec3 p, vec3 lo, vec3 hi) { return vec2((p.x - lo.x) / (hi.x - lo.x), 1.0 - (p.y - lo.y) / (hi.y - lo.y)); }
// along and across the grain of a piece of wood, in metres: the grain runs the long way of the board, and
// every board is cut from a different place in the tree
vec2 grainUV(Hit h) {
    vec3 p = h.lp, e = h.hi - h.lo, a = abs(h.ln);
    vec2 g = a.y > 0.5 ? (e.x >= e.z ? p.xz : p.zx) : (a.x > 0.5 ? (e.z > e.y ? p.zy : p.yz) : (e.x > e.y ? p.xy : p.yx));
    return g + vec2(dot(h.lo, vec3(7.31, 3.17, 5.71)), dot(h.hi, vec3(2.93, 6.11, 4.37)));
}
// how far a place on a box's face is from the nearest edge of that face
float edgeDist(Hit h) {
    vec3 d = min(h.lp - h.lo, h.hi - h.lp), a = abs(h.ln);
    return a.x > 0.5 ? min(d.y, d.z) : (a.y > 0.5 ? min(d.x, d.z) : min(d.x, d.y));
}

// the texture coordinate of a hit, worked out for every pixel so its slope across pixels picks the right detail
vec2 surfaceUV(Hit h) {
    vec3 p = h.lp;
    if (h.m == M_FLOOR) return vec2(p.z, p.x) * 0.556;              // planks along the room, ~15 cm wide
    if (h.m == M_WALL || h.m == M_BRICK) {           // metres along the wall, each wall its own stretch
        if (abs(h.n.z) > 0.5) return h.n.z > 0.0 ? vec2(p.x, p.y) : vec2(30.0 - p.x, p.y);
        return h.n.x > 0.0 ? vec2(10.0 + p.z, p.y) : vec2(20.0 - p.z, p.y);
    }
    if (h.m == M_CEIL) return vec2(p.x, p.z) * 0.38;
    if (h.m == M_WINDOW) return faceUV(p, WIN_LO, WIN_HI);
    if (h.m == M_PAINT) return faceUV(p, h.lo, h.hi);
    if (h.m == M_SCREEN) {                               // the picture sits inside the bezel and bulges a little, as a tube does
        vec2 g = (faceUV(p, h.lo, h.hi) - vec2(0.048, 0.061)) / (1.0 - 2.0 * vec2(0.048, 0.061)) - 0.5;
        g *= 1.0 + 0.10 * dot(g, g);
        return vec2((h.k + clamp(g.x + 0.5, 0.004, 0.996)) / 3.0, clamp(g.y + 0.5, 0.0, 1.0));
    }
    if (h.m == M_BOOK) return vec2(p.z, p.y + p.x) * 3.0;
    if (h.m == M_LEATHER || h.m == M_OFFICE) return (abs(h.ln.x) > 0.5 ? p.zy : (abs(h.ln.y) > 0.5 ? p.xz : p.xy)) * 1.1;
    if (h.m == M_WOOD || h.m == M_DARKWOOD || h.m == M_CASE || h.m == M_DOOR || h.m == M_BOARD) return grainUV(h);
    return vec2(0.0);
}

vec3 srgb(vec3 c) { return pow(c, vec3(2.2)); }
// how far p is from the line a to b
float sframeSeg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
// The picture itself: flat colours inside one ink line, as sharp as you come close.
// a stroke from a to b, ra thick at one end and rb at the other
float sfStroke(vec2 p, vec2 a, vec2 b, float ra, float rb) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h) - mix(ra, rb, h); }
float sfOval(vec2 p, vec2 c, vec2 r) { return (length((p - c) / r) - 1.0) * min(r.x, r.y); }
float sfJoin(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
// lay a shape on the picture: its colour, lit along the side the light comes from, and the ink round it
void sfLay(inout vec3 col, float d, float toLight, vec3 c, float pw) {
    c *= 1.0 + 0.42 * smoothstep(-0.030, -0.006, d) * smoothstep(-0.1, 0.9, toLight);
    col = mix(col, c, smoothstep(pw, -pw, d));
    col = mix(col, vec3(0.105, 0.075, 0.060), 0.92 * smoothstep(0.0062 + pw, 0.0062 - pw, abs(d)));
}
vec3 sframePicture(vec2 q, float pw) {
    const vec2 SUN = vec2(-0.78, 1.15);
    vec2 away = q - SUN; float far = length(away), ang = atan(away.y, away.x);

    float cut = 0.030 * (vnoise(q * 7.0) - 0.5) + 0.012 * (vnoise(q * 26.0) - 0.5);
    float ray = sin((ang + cut / max(far, 0.3)) * 14.0), rw = 14.0 * pw / max(far, 0.3) + 0.02;
    vec3 col = mix(vec3(0.965, 0.885, 0.455), vec3(0.950, 0.715, 0.265), smoothstep(-rw, rw, ray));
    col = mix(col, vec3(0.985, 0.955, 0.720), 0.75 * smoothstep(1.35, 0.15, far));
    col = mix(col, vec3(0.900, 0.520, 0.225), 0.45 * smoothstep(1.15, 2.15, far));

    float g0 = q.y - (-0.440 + 0.055 * sin(q.x * 3.1 + 0.9) + 0.018 * sin(q.x * 8.3));
    sfLay(col, g0, 0.0, vec3(0.520, 0.600, 0.300), pw);
    float g1 = q.y - (-0.600 + 0.050 * cos(q.x * 1.9 - 0.5));
    vec2 g = vec2(q.x * 26.0, 0.0); float gi = floor(g.x), gx = fract(g.x) - 0.5;
    float g2 = 0.034 * hash1(vec2(gi, 4.1)) * (1.0 - smoothstep(0.0, 0.46, abs(gx + (hash1(vec2(gi, 9.3)) - 0.5) * 0.4)));
    float g5 = clamp((-0.60 - q.y) / 0.40, 0.0, 1.0);
    vec3 cJ = mix(vec3(0.330, 0.480, 0.205), vec3(0.150, 0.300, 0.140), g5);
    vec2 tq = q * vec2(17.0, 15.0); tq.x += 0.5 * mod(floor(tq.y), 2.0); vec2 ti = floor(tq), tf = fract(tq) - 0.5;
    float g3 = min(sframeSeg(tf, vec2(0.0, -0.18), vec2(-0.10, 0.14)), sframeSeg(tf, vec2(0.02, -0.18), vec2(0.13, 0.10)));
    cJ = mix(cJ, cJ * 0.62, smoothstep(0.030 + pw * 16.0, 0.030 - pw * 16.0, g3) * step(0.55, hash1(ti + 2.7)));
    float g4 = length(tf - vec2(0.0, 0.12)) - 0.12;
    cJ = mix(cJ, vec3(0.970, 0.900, 0.700), smoothstep(pw * 16.0, -pw * 16.0, g4) * step(0.86, hash1(ti + 11.3)));
    sfLay(col, g1 - g2, 0.0, cJ, pw);
    col = mix(col, col * 0.55, smoothstep(1.0, 0.55, length((q - vec2(0.200, -0.885)) / vec2(0.36, 0.055))) * step(g1, 0.0));

    float lx = -normalize(away).x;
    vec3 cA = vec3(0.800, 0.555, 0.415), cB = vec3(0.105, 0.110, 0.150), cC = vec3(0.135, 0.255, 0.560), cD = vec3(0.130, 0.420, 0.430), cE = vec3(0.250, 0.165, 0.110), cF = vec3(0.325, 0.232, 0.172);
    #define LIT(cx, w) clamp(((cx) - q.x) / (w), -1.0, 1.0)

    vec2 m = q;
    sfLay(col, min(sfStroke(m, vec2(0.215, -0.868), vec2(0.180, -0.880), 0.030, 0.026), sfStroke(m, vec2(0.355, -0.868), vec2(0.392, -0.880), 0.030, 0.026)), 0.0, vec3(0.200, 0.130, 0.085), pw);
    float s11 = sfStroke(m, vec2(0.338, -0.360), vec2(0.360, -0.835), 0.072, 0.043), s12 = sfStroke(m, vec2(0.240, -0.360), vec2(0.212, -0.835), 0.072, 0.043);
    vec3 cK = cC * (0.90 + 0.22 * vnoise(m * vec2(60.0, 22.0))) + vec3(0.045, 0.055, 0.060) * smoothstep(0.05, 0.0, min(abs(m.x - 0.350), abs(m.x - 0.226)));
    sfLay(col, s11, LIT(0.345, 0.06), cK * 0.90, pw);
    sfLay(col, s12, LIT(0.225, 0.06), cK, pw);
    col = mix(col, cC * 0.45, 0.7 * smoothstep(pw + 0.0035, 0.0015, abs(m.y + 0.800)) * step(min(s11, s12), -0.004));
    sfLay(col, sfStroke(m, vec2(0.290, 0.130), vec2(0.290, 0.215), 0.036, 0.034), LIT(0.290, 0.03), cA * 0.93, pw);
    float s0 = sfOval(m, vec2(0.287, 0.288), vec2(0.066, 0.082));
    sfLay(col, s0, LIT(0.287, 0.06), cA, pw);
    sfLay(col, max(s0 - 0.003, 0.226 + 9.0 * (m.x - 0.287) * (m.x - 0.287) - m.y), LIT(0.287, 0.06), cE, pw);
    sfLay(col, min(sfOval(m, vec2(0.217, 0.268), vec2(0.013, 0.022)), sfOval(m, vec2(0.357, 0.268), vec2(0.013, 0.022))), 0.5, cA, pw);
    float s1 = sfJoin(sfStroke(m, vec2(0.198, 0.085), vec2(0.382, 0.085), 0.056, 0.056), sfStroke(m, vec2(0.290, 0.050), vec2(0.290, -0.330), 0.118, 0.112), 0.050);
    s1 = max(s1, -0.415 - m.y);
    sfLay(col, s1, LIT(0.250, 0.12), cB, pw);
    float s2 = max(abs(m.x - 0.290 - 0.004 * sin(m.y * 20.0)) - 0.0028, max(m.y + 0.180, -0.405 - m.y));
    col = mix(col, vec3(0.030), 0.8 * smoothstep(pw, -pw, s2));
    sfLay(col, sfStroke(m, vec2(0.415, -0.292), vec2(0.408, -0.318), 0.026, 0.024), 0.0, cA * 0.85, pw);
    sfLay(col, min(sfStroke(m, vec2(0.396, 0.070), vec2(0.437, -0.115), 0.052, 0.042), sfStroke(m, vec2(0.437, -0.115), vec2(0.417, -0.268), 0.042, 0.034)), LIT(0.420, 0.05), cB * 0.95, pw);

    sfLay(col, min(sfStroke(m, vec2(-0.010, -0.780), vec2(-0.016, -0.862), 0.021, 0.017), sfStroke(m, vec2(0.075, -0.780), vec2(0.080, -0.862), 0.021, 0.017)), LIT(0.03, 0.05), cA, pw);
    sfLay(col, min(sfStroke(m, vec2(-0.018, -0.880), vec2(-0.034, -0.886), 0.021, 0.017), sfStroke(m, vec2(0.082, -0.880), vec2(0.096, -0.886), 0.021, 0.017)), 0.0, cB, pw);
    float s3 = min(sfStroke(m, vec2(-0.052, -0.070), vec2(-0.100, -0.225), 0.032, 0.025), sfStroke(m, vec2(-0.100, -0.225), vec2(-0.072, -0.360), 0.025, 0.019));
    sfLay(col, s3, LIT(-0.085, 0.03), cA, pw);
    float s4 = clamp((-0.270 - m.y) / 0.530, 0.0, 1.0), s5 = 0.012 * sin(m.y * 9.0);
    float s6 = abs(m.x - 0.032 + 0.020 * s4 + s5 * s4) - (0.066 + 0.150 * s4 * (0.55 + 0.45 * s4));
    s6 = max(s6 * 0.92, max(m.y + 0.270, -0.800 + 0.012 * sin(m.x * 34.0) - m.y));
    vec3 cG = vec3(0.155, 0.110, 0.190);
    float s7 = abs(sin((m.x - 0.032 + 0.020 * s4) / (0.066 + 0.150 * s4) * 5.2 + 0.6));
    cG *= 0.72 + 0.75 * smoothstep(0.10, 0.75, s7) * smoothstep(0.02, 0.35, s4) + 0.20 * (1.0 - smoothstep(0.02, 0.35, s4));
    sfLay(col, s6, LIT(-0.02, 0.14), cG, pw);
    float s13 = min(sfStroke(m, vec2(0.088, -0.092), vec2(0.196, -0.212), 0.033, 0.026), sfStroke(m, vec2(0.196, -0.212), vec2(0.322, -0.196), 0.026, 0.020));
    s13 = min(s13, sfStroke(m, vec2(0.330, -0.194), vec2(0.362, -0.184), 0.024, 0.017));
    sfLay(col, s13, 0.35, cA, pw);
    float s8 = sfJoin(sfStroke(m, vec2(-0.034, -0.062), vec2(0.092, -0.062), 0.038, 0.038), sfStroke(m, vec2(0.030, -0.080), vec2(0.032, -0.262), 0.078, 0.062), 0.040);
    s8 = max(s8, -0.292 - m.y);
    sfLay(col, s8, LIT(0.000, 0.08), cD, pw);
    float s9 = 0.008 * sin(m.y * 44.0 + 1.2) * smoothstep(0.0, -0.20, m.y);
    float s10 = sfJoin(sfOval(m, vec2(0.056, 0.068), vec2(0.073, 0.086)), sfStroke(m, vec2(0.050, 0.040) , vec2(0.026 , -0.165), 0.068, 0.050) + s9, 0.030);
    vec3 cH = cF * (0.80 + 0.40 * smoothstep(0.25, 0.9, abs(sin((m.x + 0.12 * m.y + s9) * 95.0))));
    sfLay(col, s10, LIT(0.030, 0.07), mix(cF, cH, smoothstep(0.012, 0.004, pw)), pw);

    sfLay(col, sfStroke(m, vec2(-0.058, -0.124), vec2(-0.096, -0.152), 0.027, 0.019), 0.6, cA, pw);
    sfLay(col, min(sfStroke(m, vec2(0.196, 0.066), vec2(0.100, -0.068), 0.050, 0.041), sfStroke(m, vec2(0.100, -0.068), vec2(-0.022, -0.110), 0.041, 0.033)), 0.35, cB * 1.12, pw);
    #undef LIT
    return col;
}

// where each of the 24 old leather spines sits across spines.jpg
const vec2 SPINE[24] = vec2[24](vec2(0.0015, 0.0455), vec2(0.0510, 0.0775), vec2(0.0830, 0.1200), vec2(0.1250, 0.1730), vec2(0.1780, 0.2205), vec2(0.2255, 0.2665), vec2(0.2710, 0.2960), vec2(0.3010, 0.3460), vec2(0.3510, 0.3935), vec2(0.3985, 0.4355), vec2(0.4405, 0.4760), vec2(0.4810, 0.5185), vec2(0.5235, 0.5610), vec2(0.5660, 0.5895), vec2(0.5945, 0.6355), vec2(0.6400, 0.6645), vec2(0.6695, 0.7060), vec2(0.7110, 0.7500), vec2(0.7555, 0.7910), vec2(0.7960, 0.8315), vec2(0.8365, 0.8735), vec2(0.8785, 0.9030), vec2(0.9085, 0.9500), vec2(0.9550, 0.9985));

// Three unrelated noises from one small picture that repeats: r and g are soft
// clouds, b is fine grit. f is how many times the picture repeats to the metre; a cloud's largest shapes are
// a quarter of the picture across, a grain of the grit a thirty-second.
vec3 nz(vec2 p, vec2 dx, vec2 dy, vec2 f) { return textureGrad(noiseTex, p * f, dx * f, dy * f).rgb; }
// scattered round specks, at most f to the metre each way: 1 inside one, 0 outside
float specks(vec2 w, float f, float often) {
    vec2 c = floor(w * f), q = fract(w * f);
    if (hash1(c + 17.3) > often) return 0.0;
    return smoothstep(0.22, 0.10, length(q - (vec2(hash1(c + 3.1), hash1(c + 8.9)) * 0.56 + 0.22)) / (0.35 + 0.65 * hash1(c + 5.5)));
}
// Exposed brick with patches of old plaster, drawn rather than taken from a picture so it is sharp with your nose
// on it. w is metres along the wall. lean comes back as how the surface tilts there (along the wall, up
// the wall), so the light can catch the worn edges of the bricks and the sunk joints.
vec3 wallColor(vec2 w, vec2 dx, vec2 dy, float bias, out vec2 lean) {
    float fw = max(length(dx), length(dy)) + 1e-4;
    float nearA = 1.0 - smoothstep(0.0015, 0.0045, fw), nearB = 1.0 - smoothstep(0.0006, 0.0016, fw);   // detail that only shows from close by
    const float BW = 0.216, BH = 0.063;                                           // an old Dutch brick and its joint: 204 x 51 mm, 12 mm of mortar
    float row = floor(w.y / BH);
    float xs = w.x / BW + 0.5 * mod(row, 2.0) + 0.16 * (hash1(vec2(row, 3.7)) - 0.5);    // laid by hand: no row starts quite where it should
    vec2 id = vec2(floor(xs), row);
    float r = hash1(id), r2 = hash1(id + 7.7), r3 = hash1(id + 13.1);
    vec2 c = vec2(fract(xs) - 0.5, fract(w.y / BH) - 0.5) * vec2(BW, BH);         // from the brick's middle
    vec3 nA = nz(w, dx, dy, vec2(1.5));                                           // clouds a hand across, grit of 2 cm
    vec3 nB = nz(w + vec2(r, r2) * 3.1, dx, dy, vec2(3.5));                       // each brick's own clouds
    vec3 nE = nz(w, dx, dy, vec2(6.5));                                           // grit of 5 mm
    vec3 nC = vec3(0.5); float drag = 0.5;
    if (nearA > 0.0) {                                                            // from close by: the grain of the face
        nC = nz(w, dx, dy, vec2(22.0));
        drag = nz(w + r * 0.9, dx, dy, vec2(0.8, 13.0)).b;
    }
    float wob = (nA.b - 0.5) * 0.0020 + (nE.b - 0.5) * 0.0016 * nearA;            // its edges are not ruled
    vec2 hb = vec2(BW, BH) * 0.5 - vec2(0.0050 + 0.0030 * r2, 0.0050 + 0.0022 * r3);                 // half the brick: the joints vary in width
    float rad = 0.004 + 0.006 * r3;                                               // corners knocked round
    vec2 q = abs(c) - (hb - rad);
    float e = rad - (length(max(q, 0.0)) + min(max(q.x, q.y), 0.0)) + wob;        // inside the brick: metres from its edge
    e -= smoothstep(0.50, 0.68, nB.g) * step(0.72, r2) * 0.012 * smoothstep(0.022, 0.0, e);         // a few have a piece broken off
    float brick = smoothstep(-fw, fw, e);
    vec2 dir = (q.x > 0.0 && q.y > 0.0 ? normalize(q) : (q.x > q.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0))) * sign(c);
    lean = dir * smoothstep(0.0038, 0.0, abs(e - 0.0006)) * 1.05                   // the worn arris, falling into the joint
         + (nC.rg - 0.47) * 0.75 * brick * nearA;                                 // and a face that was never flat
    // the clay, as the kiln left it
    vec3 clay = mix(vec3(0.060, 0.026, 0.016), vec3(0.100, 0.047, 0.021), r);                      // red to orange
    clay = mix(clay, vec3(0.034, 0.021, 0.018), smoothstep(0.72, 0.90, r2));                       // some overburnt, near plum
    clay = mix(clay, vec3(0.090, 0.058, 0.033), smoothstep(0.86, 0.97, r3) * 0.8);                 // a few pale
    clay *= 0.70 + 0.60 * nB.r;                                                                    // cloudy firing marks across a face
    clay *= 1.0 - 0.38 * smoothstep(0.55, 0.75, nB.g);                                             // scorched patches
    clay = mix(clay, vec3(0.105, 0.097, 0.082), smoothstep(0.52, 0.80, nA.r) * smoothstep(0.3, 0.9, r3) * 0.30);   // lime bloom on some
    if (nearA > 0.0) {
        clay *= 1.0 + nearB * (0.16 * (drag - 0.5) + 0.24 * (nC.b - 0.5));                         // the wire's drag marks, grit
        clay *= 1.0 - nearA * (0.55 * specks(w, 105.0, 0.30) + 0.35 * specks(w + 0.37, 230.0, 0.22) * nearB);   // pits, and pinholes
        clay *= 1.0 + 0.45 * nearA * specks(w + 1.91, 150.0, 0.07);                                // the odd pale grain of grog
    }
    clay *= 1.0 - 0.35 * smoothstep(0.010, 0.0, e);                                                // soot along the arris
    vec3 mortar = vec3(0.058, 0.053, 0.044) * (0.72 + 0.42 * nE.b + 0.26 * (nC.b - 0.5) * nearB);  // sandy lime mortar, gone grey
    mortar *= (0.84 + 0.16 * smoothstep(-0.006, -0.002, e)) * (1.0 - 0.3 * smoothstep(0.5, 0.8, nA.g));   // a little sunk in the joint, sooty in places
    vec3 col = mix(mortar, clay, brick);
    float n = fbm(w * 0.85 + bias * 13.0) + (w.y - 1.5) * 0.06 + bias + (nA.r - 0.47) * 0.05 + (nA.b - 0.5) * 0.022;
    float cover = smoothstep(0.585, 0.592 + fw * 3.0, n);
    float lip = smoothstep(0.55, 0.585, n) * (1.0 - cover);
    lean *= 1.0 - smoothstep(0.004, 0.012, fw);
    if (cover + lip <= 0.0) return col;
    vec3 nP = nz(w, dx, dy, vec2(0.575)), nS = nz(w + 9.0, dx, dy, vec2(0.55, 0.125));
    vec3 plaster = mix(vec3(0.086, 0.076, 0.058), vec3(0.056, 0.052, 0.045), nP.r)                 // old lime plaster, yellowed and grey with smoke
                 * (0.92 + 0.10 * nA.b + 0.10 * (nC.b - 0.5) * nearB);
    if (nearA > 0.0) plaster *= 1.0 - 0.30 * nearA * specks(w + 2.3, 80.0, 0.12);                  // pocked
    plaster *= 1.0 - 0.35 * smoothstep(0.55, 0.78, nS.g);                          // old water stains, run downwards
    float crack = smoothstep(0.006 + fw * 2.0, 0.0, abs(nz(w + 21.0, dx, dy, vec2(0.775)).r - 0.47)) * smoothstep(0.61, 0.68, n);
    plaster *= 1.0 - 0.32 * crack;                                                 // hairline cracks, away from the edges
    plaster *= 0.84 + 0.16 * smoothstep(0.592, 0.65, n);                           // dirtier toward its broken edge
    float thin = (1.0 - smoothstep(0.592, 0.625, n)) * smoothstep(0.35, 0.75, nE.b);                 // worn thin: the brick shows through in specks
    plaster = mix(plaster, col * 1.1, thin * 0.7);
    lean = mix(lean, (nz(w, dx, dy, vec2(9.5)).rg - 0.47) * 0.30 * (1.0 - smoothstep(0.004, 0.012, fw)), cover);   // plaster: the trowel's waves
    return mix(col * (1.0 - 0.45 * lip), plaster, cover);
}
// Stained furniture wood, drawn so the grain stays sharp from any distance. g: metres along and across the
// grain. It comes back around 1: how light the wood is there. A top or a side is glued up from boards a
// hand wide, each from its own tree: one sawn near the heart shows arches, one sawn further out long lines.
float woodGrain(vec2 g, vec2 dx, vec2 dy, float fw) {
    const float BOARD = 0.13;
    float bi = floor(g.y / BOARD), yb = (fract(g.y / BOARD) - 0.5) * BOARD;
    float r1 = hash1(vec2(bi, 1.7)), r2 = hash1(vec2(bi, 5.3)), r3 = hash1(vec2(bi, 9.1));
    vec3 nA = nz(g + vec2(r1 * 7.0, 0.0), dx, dy, vec2(0.33, 1.75));                                // r: how the figure wanders; g: light and dark stretches
    float depth = 0.018 + 0.10 * r1 + 0.030 * sin(g.x * 1.7 + r2 * 6.28) + 0.014 * nA.r;            // how far from the heart the saw passed
    float rr = length(vec2(yb + (r3 - 0.5) * 0.09, depth));
    float t = rr * 105.0 + 0.5 * nA.r + 0.25 * nA.b;                                               // one growth ring every 9.5 mm
    float late = pow(0.5 + 0.5 * sin(6.2832 * t), 3.0) * (0.55 + 0.45 * hash1(vec2(floor(t), bi)));     // the dark line of each year's late wood, no two alike
    late *= 1.0 - smoothstep(0.0016, 0.0050, fw);
    float v = (0.80 + 0.36 * nA.g) * (0.92 + 0.16 * r2) * (1.0 - 0.22 * late);
    float nearF = 1.0 - smoothstep(0.0003, 0.0010, fw);
    if (nearF > 0.0) {                                                                             // from close by:
        float fibre = nz(g, dx, dy, vec2(1.4, 69.0)).b - 0.5;                                      // the fibres,
        float pore = smoothstep(0.66, 0.92, nz(g + 0.37, dx, dy, vec2(3.4, 47.0)).b);              // open pores, dark with old polish,
        float joint = smoothstep(0.0009, 0.0002, BOARD * 0.5 - abs(yb));                           // and a hairline where two boards meet
        v *= (1.0 + nearF * (0.15 * fibre - 0.26 * pore)) * (1.0 - 0.14 * joint * nearF);
    }
    return v;
}
vec3 wood(vec2 g, vec2 dx, vec2 dy, vec3 stain) {
    float v = woodGrain(g, dx, dy, max(length(dx), length(dy)) + 1e-5);
    return stain * v * mix(vec3(0.90, 0.96, 1.06), vec3(1.08, 1.0, 0.92), clamp(v - 0.5, 0.0, 1.0));     // warmer where it is lighter
}
// which way most of the light comes from at a place in the room (no shadows: the baked light has those)
vec3 mainLight(vec3 p) {
    vec3 a = vec3(0.0, 2.78, 0.45) - p, b = vec3(-2.50, 1.90, 0.0) - p, c = vec3(1.95, 1.45, -1.95) - p;
    return normalize(a * (7.0 / ((1.0 + dot(a, a)) * length(a))) + b * (4.5 / ((1.0 + dot(b, b)) * length(b))) + c * (3.0 / ((1.0 + dot(c, c)) * length(c))) + vec3(0.0, 0.04, 0.0));
}
vec3 tile(sampler2D s, vec2 uv, vec2 dx, vec2 dy) { return srgb(textureGrad(s, fract(uv), dx, dy).rgb); }
vec3 once(sampler2D s, vec2 uv, vec2 dx, vec2 dy) { return srgb(textureGrad(s, uv, dx, dy).rgb); }

const vec3 MOON = vec3(-0.389, 0.815, -0.430);      // toward the window, the city light comes from there
const vec3 MOON_C = vec3(0.45, 0.62, 1.00);
// --- the city outside -----------------------------------------------------------------------------
// A place, not a backdrop. Towers stand on a street grid, one to a lot; the look is walked across the
// lots it passes over and stops at the first wall, roof or street it meets. So near towers slide in
// front of far ones as you move about the room, and every edge and window stays sharp however far off
// it is. All in metres. The room is ALT up a building of its own; a boulevard runs straight out from
// under the window, to the tallest tower in the city.
const float LOT = 36.0, ALT = 34.0, FOG = 430.0;
const vec2 GRID = vec2(-18.3, -9.5);                  // a corner of the lot the boulevard starts in
const float HERO_ROW = -12.0;                         // the row of lots the boulevard ends at
// The sign BUILD THE PARALLEL. It hangs on the front of the third tower on the boulevard's left side, square
// to the street, so that from the room you look it in the face, in the window's second row of panes: a black board
// in a steel frame, bolted to the wall where a column of windows would be, with windows to its left and right. (From the
// room you see the front from about -32 to its corner at -18.3: the nearer tower hides the rest. Where it hangs, the bars of the window leave it free from the middle of the room.) Its neon is the Logos orange: SIGN_NEON is the light that the haze, the
// exposure and the film's curve turn into #F55702 (orange500) on the screen, or nearly: the haze leaves a little blue in it; SIGN_HALO is what it throws on wall and air. (signAt)
const vec2 SIGN_LOT = vec2(-1.0, -4.0);
const float SIGN_CORNER = -122.6, SIGN_W = 1.45;                          // that front, how far off; half the board's width
const vec2 SIGN_AT = vec2(-23.375, SIGN_CORNER + 0.4);                    // the middle of the board, and of the second bay from the corner (see lotOf): across, and how far off
const float SIGN_LINE = 2.12, SIGN_HI = 71.8, SIGN_LO = SIGN_HI - 18.0 * SIGN_LINE - 1.4;        // a letter to a line; its top and its foot: all of it is in the window from the door on
const vec3 SIGN_NEON = vec3(1.150, 0.042, 0.001), SIGN_HALO = vec3(1.00, 0.17, 0.020);

// the colour of distance, looking along rd: the city's own light held in the haze, warm and bright low
// down over the streets, deep blue overhead
vec3 cityHaze(vec3 rd) {
    float e = clamp(rd.y, 0.0, 1.0);
    // a city's night sky: its own light held in the air, dusky and warm low down, a deep slate overhead (never plain black or blue)
    return mix(vec3(0.070, 0.050, 0.038), vec3(0.022, 0.018, 0.017), smoothstep(0.0, 0.60, e)) + vec3(0.085, 0.045, 0.018) * exp(-e * 6.0);
}
vec3 citySky(vec3 rd) {
    float e = max(rd.y, 0.0);
    vec2 q = rd.xz / (e + 0.18) * 1.4 + vec2(time * 0.004, 0.0);
    float cl = vnoise(q) * 0.55 + vnoise(q * 2.7 + 9.1) * 0.30 + vnoise(q * 6.1 + 2.3) * 0.15;      // low cloud, lit from below
    vec3 s = cityHaze(rd) + vec3(0.060, 0.044, 0.034) * smoothstep(0.38, 0.78, cl) * smoothstep(0.02, 0.30, e) * (1.0 - 0.65 * e);
    float clear = 1.0 - smoothstep(0.30, 0.70, cl);
    vec2 sq = rd.xz / (e + 0.35) * 120.0;                                                           // a few stars, where the cloud lets them through
    float st = hash1(floor(sq));
    s += vec3(0.055, 0.055, 0.050) * step(0.985, st) * smoothstep(0.16, 0.03, length(fract(sq) - 0.5)) * smoothstep(0.18, 0.45, e) * clear * fract(st * 91.7);
    float md = 1.0 - dot(rd, MOON);                                                                 // and the moon, high up
    s += vec3(0.60, 0.62, 0.60) * smoothstep(1.15e-4, 0.80e-4, md) * (0.35 + 0.65 * clear) + vec3(0.030, 0.032, 0.034) * exp(-md / 0.006);
    float ph = fract(time / 53.0);                                                                  // something flying over, far off: a steady white light, a red one that winks
    vec3 fd = normalize(vec3(mix(-1.1, 1.1, ph), 0.40 + 0.05 * sin(ph * 6.2832), -1.0)), fe = rd - fd;
    s += vec3(0.50, 0.50, 0.44) * exp(-dot(fe, fe) / 1.6e-6);
    fe.x += 0.0045;
    s += vec3(0.85, 0.07, 0.03) * exp(-dot(fe, fe) / 1.6e-6) * step(0.72, fract(time * 0.8));
    return s;
}
// How tall the building on lot c is (0: an open lot), and the first of its own four numbers. Asked of
// every lot the look crosses, so it is kept cheap; the rest of the building is worked out only if the
// look comes low enough to meet it.
float lotTop(vec2 c, out float rx) {
    rx = hash1(c + 0.37);
    float top = 30.0 + 170.0 * rx * rx;
    if (fract(rx * 73.1) < 0.07) top = 0.0;                              // a square, a car park
    if (c.y == -1.0 && abs(c.x) < 3.0) top = 11.0 + 14.0 * rx;          // straight across the street they are low: the view opens over them
    if (c.x == 0.0) top = c.y < HERO_ROW ? 40.0 + 150.0 * rx : 0.0;      // the boulevard; beyond its end the city goes on
    if (c == vec2(-1.0, -2.0)) top = 124.0;                              // the two that frame the view: one tall,
    if (c == vec2(1.0, -2.0)) top = 61.0;                                // one that lets the towers behind it show,
    if (c == SIGN_LOT) top = max(top, 120.0);                            // the one the sign hangs on, and nothing in front of it
    if (c == SIGN_LOT + vec2(0.0, 1.0)) top = min(top, 33.0);            // (said outright: these numbers come out differently on another card)
    if (c == vec2(0.0, HERO_ROW)) top = 318.0;                           // and the tower the boulevard ends at
    return top;
}
// its footprint lo..hi, and its four numbers
void lotOf(vec2 c, float rx, out vec2 lo, out vec2 hi, out vec4 r) {
    r = vec4(rx, hash1(c * 1.31 + 17.1), hash1(c.yx + 5.9), hash1(c * 0.73 + 41.3));
    if (c == SIGN_LOT) r = vec4(0.05, 0.35, 0.50, 0.30);                 // (said outright: eleven bays, 2.45 m each, and the sign hangs in the middle of one)
    vec2 org = GRID + c * LOT;
    vec2 a = 3.5 + 5.5 * r.zw, b = 3.5 + 5.5 * r.wy;                    // how far it stands back from the edges of its lot
    if (c.x == 1.0) a.x = 2.0;                                           // the boulevard's two sides are built right up to it
    if (c.x == -1.0) b.x = 2.0;
    if (c == SIGN_LOT) b = vec2(0.0, GRID.y + (c.y + 1.0) * LOT - SIGN_CORNER);   // (its front is where the sign needs it, and it comes up to the pavement)
    if (c == vec2(0.0, HERO_ROW)) { a = vec2(5.0); b = vec2(5.0); }
    lo = org + a; hi = org + LOT - b;
}
// most towers step in toward the top; a low building carries a stair head on its roof
void tierOf(vec2 lo, vec2 hi, float top, vec4 r, out vec2 lo2, out vec2 hi2, out float top2) {
    vec2 s = hi - lo;
    if (top > 70.0) { lo2 = lo + s * (0.10 + 0.22 * r.w); hi2 = hi - s * (0.10 + 0.22 * r.z); top2 = r.y < 0.30 ? 0.0 : top * (1.10 + 0.30 * r.y); }
    else { lo2 = lo + s * vec2(0.15 + 0.5 * r.z, 0.2 + 0.4 * r.w); hi2 = lo2 + vec2(5.0, 4.0); top2 = top + 3.4; }
    if (top > 300.0) { lo2 = lo + 5.5; hi2 = hi - 5.5; top2 = top + 44.0; }
}
// where the look meets a block lo..hi, or -1; n: the face it meets
float blockHit(vec3 o, vec3 inv, vec3 lo, vec3 hi, out vec3 n) {
    vec3 t0 = (lo - o) * inv, t1 = (hi - o) * inv, a = min(t0, t1), b = max(t0, t1);
    float tn = max(max(a.x, a.y), a.z), tf = min(min(b.x, b.y), b.z);
    n = tn == a.x ? vec3(-sign(inv.x), 0.0, 0.0) : (tn == a.y ? vec3(0.0, -sign(inv.y), 0.0) : vec3(0.0, 0.0, -sign(inv.z)));
    return (tn > tf || tn < 0.0) ? -1.0 : tn;
}
// How much of the pixel the block fills at P on its face n: 1 inside, falling to 0 over the last pixel
// before an edge that is the block's outline (an edge with another of its faces beyond it is not one).
// w: one pixel there, in metres.
float blockCover(vec3 o, vec3 P, vec3 n, vec3 rd, vec3 lo, vec3 hi, float w) {
    float cov = 1.0;
    vec3 an = abs(n);
    if (an.x < 0.5) {                                                    // the edges at lo.x and hi.x
        vec3 k = cross(rd, an.y > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0));      // they run along z on a roof, up a wall
        float s = abs(k.x) / max(length(k), 1e-4) / w;
        if (o.x > lo.x) cov *= clamp((P.x - lo.x) * s, 0.0, 1.0);
        if (o.x < hi.x) cov *= clamp((hi.x - P.x) * s, 0.0, 1.0);
    }
    if (an.z < 0.5) {
        vec3 k = cross(rd, an.y > 0.5 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0));
        float s = abs(k.z) / max(length(k), 1e-4) / w;
        if (o.z > lo.z) cov *= clamp((P.z - lo.z) * s, 0.0, 1.0);
        if (o.z < hi.z) cov *= clamp((hi.z - P.z) * s, 0.0, 1.0);
    }
    if (an.y < 0.5 && o.y < hi.y) {                                      // the top of a wall, seen from below the roof
        vec3 k = cross(rd, an.x > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0));
        cov *= clamp((hi.y - P.y) * abs(k.y) / max(length(k), 1e-4) / w, 0.0, 1.0);
    }
    return cov;
}
// A wall of the building on lot c, at P: bays and storeys of windows, some lit, in a wall of concrete or
// brick. Near, a window shows its bars, its blind and the light falling off below the ceiling; far off (or
// seen along the wall) the windows run together into the light the whole floor, then the whole wall, gives.
// The windows are fitted to the wall: a whole number of bays between a solid pier at each corner, a whole
// number of storeys between the ground floor (or the ledge a set-back top stands on) and the parapet. No
// window is cut by an edge or by the roof. ytop: where this part of the building ends.
// The sign down a tower: BUILD THE PARALLEL, a letter to a line, in bent neon tube. A letter is a few straight
// runs of tube in a box 1.22 wide and 1.6 tall; this is how far p is from the nearest run.
const int SIGN_TEXT[18] = int[18](0, 1, 2, 3, 4, 11, 5, 6, 7, 11, 8, 9, 10, 9, 3, 3, 7, 3);      // B U I L D . T H E . P A R A L L E L
float signLetter(int ch, vec2 p) {
    float d = 1e9;
#define RUN(ax, ay, bx, by) d = min(d, lamSeg(p, vec2((ax) * 1.22, ay), vec2((bx) * 1.22, by)))
    if (ch == 0) { RUN(-0.5, -0.8, -0.5, 0.8); RUN(-0.5, 0.8, 0.25, 0.8); RUN(0.25, 0.8, 0.5, 0.58); RUN(0.5, 0.58, 0.5, 0.22); RUN(0.5, 0.22, 0.25, 0.0); RUN(0.25, 0.0, -0.5, 0.0);
                   RUN(0.25, 0.0, 0.5, -0.22); RUN(0.5, -0.22, 0.5, -0.58); RUN(0.5, -0.58, 0.25, -0.8); RUN(0.25, -0.8, -0.5, -0.8); }                    // B
    else if (ch == 1) { RUN(-0.5, 0.8, -0.5, -0.5); RUN(-0.5, -0.5, -0.2, -0.8); RUN(-0.2, -0.8, 0.2, -0.8); RUN(0.2, -0.8, 0.5, -0.5); RUN(0.5, -0.5, 0.5, 0.8); }   // U
    else if (ch == 2) { RUN(0.0, 0.8, 0.0, -0.8); }                                                                                                       // I
    else if (ch == 3) { RUN(-0.5, 0.8, -0.5, -0.8); RUN(-0.5, -0.8, 0.5, -0.8); }                                                                         // L
    else if (ch == 4) { RUN(-0.5, 0.8, -0.5, -0.8); RUN(-0.5, 0.8, 0.15, 0.8); RUN(0.15, 0.8, 0.5, 0.45); RUN(0.5, 0.45, 0.5, -0.45); RUN(0.5, -0.45, 0.15, -0.8); RUN(0.15, -0.8, -0.5, -0.8); }   // D
    else if (ch == 5) { RUN(-0.5, 0.8, 0.5, 0.8); RUN(0.0, 0.8, 0.0, -0.8); }                                                                             // T
    else if (ch == 6) { RUN(-0.5, 0.8, -0.5, -0.8); RUN(0.5, 0.8, 0.5, -0.8); RUN(-0.5, 0.0, 0.5, 0.0); }                                                 // H
    else if (ch == 7) { RUN(0.5, 0.8, -0.5, 0.8); RUN(-0.5, 0.8, -0.5, -0.8); RUN(-0.5, -0.8, 0.5, -0.8); RUN(-0.5, 0.0, 0.3, 0.0); }                     // E
    else if (ch == 8 || ch == 10) { RUN(-0.5, -0.8, -0.5, 0.8); RUN(-0.5, 0.8, 0.25, 0.8); RUN(0.25, 0.8, 0.5, 0.58); RUN(0.5, 0.58, 0.5, 0.22); RUN(0.5, 0.22, 0.25, 0.0); RUN(0.25, 0.0, -0.5, 0.0);
                                    if (ch == 10) RUN(0.05, 0.0, 0.5, -0.8); }                                                                            // P, and R
    else if (ch == 9) { RUN(-0.5, -0.8, 0.0, 0.8); RUN(0.0, 0.8, 0.5, -0.8); RUN(-0.3, -0.15, 0.3, -0.15); }                                              // A
#undef RUN
    return d;
}
vec3 wallOf(vec3 P, vec3 n, vec3 rd, float t, float px, vec2 c, vec4 r, vec2 lo, vec2 hi, float top, float base, float ytop) {
    bool hero = top > 300.0;
    float side = abs(n.x) > 0.5 ? 1.0 : 0.0, u = side > 0.5 ? P.z : P.x;                 // u: metres along the wall
    float kind = hero ? 0.9 : fract(r.x * 5.3);                                          // to 0.4: windows punched in a wall; to 0.7: bands of window; above: all glass
    vec2 bay = vec2(mix(1.5, 3.4, r.z), mix(3.1, 4.0, r.w)), win = vec2(mix(0.40, 0.80, r.y), mix(0.44, 0.66, fract(r.x * 9.7)));
    if (kind > 0.4) win.x = 0.97;
    if (kind > 0.7) { bay.x = 1.6; win = vec2(0.90, 0.84); }
    float ea = side > 0.5 ? lo.y : lo.x, eb = side > 0.5 ? hi.y : hi.x;                  // the wall's two corners
    float pier = kind > 0.7 ? 0.7 : 1.4, cap = kind > 0.7 ? 1.3 : 2.1;                   // solid wall at each corner, and under the roof
    float y0 = base > 1.0 ? base + 1.0 : 5.2;
    vec2 fit = max(vec2(1.0), floor(vec2(eb - ea - 2.0 * pier, ytop - cap - y0) / bay + 0.5));     // how many bays, how many storeys
    bay = max(vec2(eb - ea - 2.0 * pier, ytop - cap - y0), vec2(0.5)) / fit;
    vec2 q = vec2(u - ea - pier, P.y - y0) / bay, id = floor(q), f = fract(q);
    float slant = max(abs(dot(n, rd)), 0.03), w1 = px * t;                               // w1: one pixel, in metres, across the look
    vec2 fw = vec2(w1 / slant, w1) / bay;                                                // one pixel, in bays and storeys
    vec2 within = smoothstep(-0.5 * fw, 0.5 * fw, q) * smoothstep(-0.5 * fw, 0.5 * fw, fit - q);    // inside the piers, under the parapet
    if (base > 1.0 && ytop - base < 9.0) within = vec2(0.0);                             // a stair head has no windows
    if (c == SIGN_LOT && n.z > 0.5 && abs(P.x - SIGN_AT.x) < 1.3 && P.y > SIGN_LO - 0.5 && P.y < SIGN_HI + 0.5) within = vec2(0.0);      // wall, behind the sign
    vec2 far = smoothstep(vec2(0.30), vec2(0.90), fw);                                   // 1: too far, or too slanted, to tell one from the next
    vec2 e0 = (1.0 - win) * 0.5;
    vec2 a = mix(smoothstep(e0 - fw * 0.5, e0 + fw * 0.5, f) * smoothstep(e0 - fw * 0.5, e0 + fw * 0.5, 1.0 - f), win, far);
    float glass = a.x * a.y * within.x * within.y;
    // who is in
    float seed = c.x * 17.0 + c.y * 31.0 + side * 7.0;
    float busy = kind > 0.7 ? 0.10 + 0.22 * r.y : 0.10 + 0.36 * r.y * r.y, storey = hash1(vec2(id.y, seed));
    if (hero) busy = P.y > top ? 1.0 : mix(0.26, 0.90, smoothstep(140.0, 318.0, P.y));   // the tall tower is lit like a lantern: more and more toward its top
    float bf = min(busy * (storey > 0.86 ? 2.6 : (storey < 0.20 ? 0.15 : 1.0)), hero ? 1.0 : 0.95);   // a floor that works late, a floor gone home
    vec2 room = vec2(floor(id.x / (kind > 0.4 && kind <= 0.7 ? 2.0 + floor(r.z * 4.0) : 1.0)), id.y);   // a band of window lights up a room at a time
    float h0 = hash1(room + seed), h1 = hash1(room * 1.37 + seed + 3.3), h2 = hash1(room.yx + seed + 8.1);
    float on = step(h0, bf), lit = mix(mix(on, bf, far.x), busy, far.y);
    // A building is lit one way: homes by warm lamps, offices by whiter tubes. A room differs from the next
    // only a little, in how warm and how bright; none is blue.
    const vec3 warm = vec3(0.62, 0.34, 0.12), white = vec3(0.50, 0.43, 0.30);
    float pc = hero ? 0.25 : (kind > 0.7 ? 0.85 : (r.w > 0.70 ? 0.55 : 0.06));           // how far toward white this building's light is
    vec3 tone = mix(warm, white, clamp(pc + 0.30 * (h1 - 0.5), 0.0, 1.0));
    vec3 light = mix(tone * (0.42 + 0.58 * h2), mix(warm, white, pc) * 0.68, max(far.x, far.y));
    // inside a window
    float near = (1.0 - smoothstep(0.02, 0.10, fw.x)) * (1.0 - smoothstep(0.02, 0.10, fw.y));
    if (near > 0.0 && glass > 0.0) {
        vec2 wq = clamp((f - e0) / win, 0.0, 1.0), wm = win * bay;                       // across and up the window; its size in metres
        float d = 0.60 + 0.40 * wq.y;                                                    // brighter up by the ceiling, where the lamps are
        float blind = 1.0 - 0.75 * hash1(id + seed + 21.7);                              // a blind, part of the way down
        d *= mix(1.0, 0.50, smoothstep(-w1, w1, (wq.y - blind) * wm.y) * step(0.35, h2));
        float panes = wm.x > 1.7 ? 3.0 : 2.0, bx = abs(fract(wq.x * panes + 0.5) - 0.5) / panes * wm.x;     // metres to the nearest bar
        d *= 1.0 - 0.85 * (1.0 - smoothstep(0.025, 0.025 + w1 / slant, bx)) * step(bx, wm.x / panes * 0.25);
        d *= 1.0 - 0.6 * (1.0 - smoothstep(0.02, 0.02 + w1, abs(wq.y - 0.72) * wm.y)) * step(0.5, h1);       // a rail across, in some
        if (h2 > 0.975 && kind <= 0.7) light *= 0.45 + 0.35 * vnoise(vec2(time * 2.6, h0 * 57.0));   // a room lit only by its television
        light *= mix(1.0, d, near);
    }
    vec3 dark = vec3(0.0130, 0.0115, 0.0100) * (kind > 0.7 ? 1.7 : 1.0) * (0.75 + 0.5 * h2)       // a dark room behind glass: a little of the street on its ceiling,
              + cityHaze(vec3(rd.x, 0.12, rd.z)) * (0.10 + 0.90 * pow(1.0 - slant, 4.0)) * (kind > 0.7 ? 0.55 : 0.30);   // and the sky in the pane, most seen along the wall
    // what it is built of: concrete, sandstone or brick, or the dark frame of a glass tower; lit by the streets below and the glow of the sky
    vec3 wall = (kind > 0.7 ? vec3(0.020, 0.019, 0.018) : (r.z < 0.38 ? vec3(0.046, 0.042, 0.037) : (r.z < 0.70 ? vec3(0.056, 0.044, 0.031) : vec3(0.052, 0.027, 0.018))))
              * (0.70 + 0.55 * r.w) * (1.0 - 0.30 * side);
    wall *= 0.90 + 0.20 * vnoise(vec2(u * 0.21 + seed, P.y * 0.07));                                // weathered unevenly
    wall *= 1.0 - 0.30 * near * (1.0 - smoothstep(0.0, 0.10 / bay.y + fw.y, min(f.y, 1.0 - f.y)));  // the line of each floor
    wall *= vec3(1.0) + vec3(2.2, 1.7, 1.1) * exp(-P.y / 16.0);                                     // the street's light, from below: warm
    wall += vec3(0.0070, 0.0066, 0.0062) * max(dot(n, MOON), 0.0);
    if (base > 1.0 && fract(r.w * 4.7) > 0.40) wall += vec3(0.070, 0.045, 0.020) * exp(-(P.y - base) / 7.0);   // lamps on the ledge wash up a set-back top
    vec3 col = mix(wall, mix(dark, light, lit), glass);
    if (base < 1.0 && P.y < 5.2) {                                                                  // at street level: shop fronts
        // Nothing to look at: a plain ground floor, darker than the wall above. Here and there a door with a
        // small lamp over it, or a window with a low light on behind it. No colours.
        float sh = hash1(vec2(floor(u / 7.0), seed)), bu = (fract(u / 7.0) - 0.5) * 7.0;
        col = mix(col, wall * 0.72, smoothstep(4.6, 4.2, P.y));
        if (sh < 0.30) {
            float door = smoothstep(0.90, 0.78, abs(bu)) * smoothstep(2.55, 2.40, P.y);
            col = mix(col, vec3(0.004, 0.004, 0.005), door);
            col += warm * 0.10 * exp(-length(vec2(bu, P.y - 2.95)) / 0.55);                          // the lamp over it, and its light on the wall
        } else if (sh < 0.62) {
            float pane = smoothstep(1.55, 1.42, abs(bu)) * smoothstep(0.95, 1.10, P.y) * smoothstep(2.95, 2.80, P.y);
            col = mix(col, mix(vec3(dot(warm, vec3(0.33))), warm, 0.45) * 0.16, pane * (1.0 - 0.6 * smoothstep(0.04, 0.0, abs(bu))));   // (one upright bar down its middle)
        }
    }
    // the neon of the sign that hangs before this wall lies on it (see SIGN_AT)
    if (c == SIGN_LOT) col += SIGN_HALO * 0.13 * exp(-length(vec3(max(abs(P.x - SIGN_AT.x) - SIGN_W, 0.0), P.z - SIGN_AT.y, max(max(SIGN_LO - P.y, P.y - SIGN_HI), 0.0))) / 3.2) * (1.0 - 0.7 * glass);
    // the top of a tall tower: a line of light round it
    if (top > 150.0 && r.z > 0.35 && base < 1.0) col += (hero ? vec3(0.95, 0.66, 0.08) : vec3(0.46, 0.40, 0.30) * 0.7) * smoothstep(top - 1.5 - w1, top - 1.1, P.y);
    return col;
}
// a roof: tar and gravel, a paler kerb round it, the sky's light on it
vec3 roofOf(vec3 P, vec2 lo, vec2 hi, vec2 c) {
    float e = min(min(P.x - lo.x, hi.x - P.x), min(P.z - lo.y, hi.y - P.z));
    return (vec3(0.0200, 0.0185, 0.0170) * (0.7 + 0.6 * vnoise(P.xz * 0.33 + c * 3.1)) + vec3(0.0110, 0.0100, 0.0095)) * (1.0 + 0.7 * smoothstep(0.9, 0.5, e));
}
// how much of a pixel w wide, centred on x, lies between lo and hi
float band(float x, float lo, float hi, float w) { return clamp((min(x + 0.5 * w, hi) - max(x - 0.5 * w, lo)) / w, 0.0, 1.0); }
// the street: wet tarmac, a warm pool under each lamp. The boulevard is a made road: two lanes each way,
// painted lines, crossings at the corners, kerbs and pavements, and cars with their lamps on.
vec3 streetOf(vec3 P, vec3 rd, float t, float px) {
    float fz = px * t / max(-rd.y, 0.02);                                   // one pixel, in metres along the look
    vec2 g = (P.xz - GRID) / LOT, id = floor(g);
    vec3 col = vec3(0.0070, 0.0062, 0.0055);
    vec2 lq = (fract(P.xz / 18.0) - 0.5) * 18.0;
    vec3 lamp = vec3(0.085, 0.050, 0.018) * exp(-dot(lq, lq) / (22.0 + fz * fz)) * 22.0 / (22.0 + fz * fz) + vec3(0.014, 0.008, 0.003);
    col += lamp;
    if (id.x == 0.0 && id.y > HERO_ROW) {
        float fx = (fract(g.x) - 0.5) * LOT, ax = abs(fx);                  // metres from the middle of the boulevard
        float zb = abs((fract(g.y) - 0.5) * LOT);                           // and from the middle of the block: the corners are at 18
        float wx = max(px * t, 1e-3), wz = max(fz, 1e-3);                   // a pixel across the road, and along it
        float lit = dot(lamp, vec3(4.0, 5.0, 8.0)) + 0.10;                  // how much light there is here to paint with
        col *= 0.80 + 0.40 * vnoise(P.xz * vec2(1.3, 0.22)) * exp(-wz * 0.25);                           // worn in the wheel tracks, patched
        // the wet road gives the lamps back as long streaks toward whoever is looking
        col += vec3(0.060, 0.034, 0.012) * exp(-lq.x * lq.x / (1.6 + wx * wx)) * exp(-abs(lq.y + 3.0) / 6.0) * step(ax, 9.0) * 0.55;
        vec3 white = vec3(0.115, 0.112, 0.100) * lit, yellow = vec3(0.150, 0.100, 0.012) * lit;
        float open = 1.0 - band(zb, 10.0, 18.0, wz);                        // the lines stop short of each corner
        float dash = mix(band(mod(P.z, 9.0), 0.0, 3.0, wz), 0.333, smoothstep(3.0, 8.0, wz));
        col = mix(col, white, band(ax, 4.92, 5.08, wx) * dash * open);                                   // between the two lanes
        col = mix(col, yellow, (band(ax, 0.16, 0.30, wx)) * open);                                       // down the middle, double
        col = mix(col, white, band(ax, 8.62, 8.76, wx) * open);                                          // along the edge
        col = mix(col, white, band(zb, 10.0, 10.45, wz) * band(ax, 0.3, 8.7, wx));                       // stop lines
        float zebra = mix(band(mod(fx + 0.3, 1.2), 0.0, 0.6, wx), 0.5, smoothstep(0.5, 1.4, wx));
        col = mix(col, white, zebra * band(zb, 11.2, 14.4, wz) * band(ax, 0.0, 8.7, wx));                // crossings
        float kerb = band(ax, 9.05, 9.35, wx), pave = band(ax, 9.35, 18.0, wx);
        vec2 slab = abs(fract(P.xz / vec2(0.9, 1.8)) - 0.5);
        float joint = (1.0 - smoothstep(0.44, 0.49, max(slab.x, slab.y))) * exp(-wz * 0.9) + (1.0 - exp(-wz * 0.9));
        col = mix(col, vec3(0.034, 0.033, 0.031) * lit * (0.74 + 0.26 * joint) * (0.9 + 0.2 * vnoise(P.xz * 0.6)), pave);
        col = mix(col, vec3(0.060, 0.058, 0.054) * lit, kerb);
        for (int k = 0; k < 4; k++) {
            float lane = k < 2 ? -3.2 - 3.6 * float(k) : 3.2 + 3.6 * float(k - 2), dirn = k < 2 ? 1.0 : -1.0;    // left of the middle they come this way
            float s = P.z / 24.0 - dirn * time * (0.42 + 0.06 * float(k)) + float(k) * 0.37;
            float hh = hash1(vec2(floor(s), float(k) + 3.0));
            if (hh < 0.42) continue;                                        // a gap in the traffic
            float kind = fract(hh * 37.7), dx = fx - lane - (fract(hh * 91.3) - 0.5) * 0.5;
            float f = (fract(s) - 0.5) * 24.0 * dirn;                       // metres ahead of the middle of the car
            float hl = 2.10 + 0.30 * fract(hh * 17.0), hw = 0.91;           // half its length and width
            // what its lamps do to the road: a pool of light ahead, a red smear behind, its own shadow under it
            col += vec3(0.60, 0.55, 0.42) * 0.050 * exp(-dx * dx / (2.0 + wx * wx) - (f - hl - 6.0) * (f - hl - 6.0) / (18.0 + wz * wz));
            col += vec3(0.50, 0.035, 0.012) * 0.045 * exp(-dx * dx / (0.9 + wx * wx) - (f + hl + 2.2) * (f + hl + 2.2) / (5.0 + wz * wz));
            col *= 1.0 - 0.75 * band(dx, -hw - 0.30, hw + 0.30, wx) * band(f, -hl - 0.30, hl + 0.30, wz) * exp(-wz * 0.5);
            // the car itself, from above: body, glass, roof
            vec3 paint = kind < 0.30 ? vec3(0.020, 0.022, 0.026) : (kind < 0.55 ? vec3(0.300, 0.305, 0.310) : (kind < 0.72 ? vec3(0.240, 0.022, 0.016)
                       : (kind < 0.86 ? vec3(0.400, 0.260, 0.020) : vec3(0.030, 0.075, 0.160))));
            vec3 body = paint * lit * (0.70 + 0.30 * smoothstep(hl, hl - 1.1, abs(f))) + MOON_C * 0.0025;
            float shape = band(dx, -hw, hw, wx) * band(f, -hl, hl, wz);
            shape *= 1.0 - smoothstep(0.55, 0.95, abs(dx) / hw) * smoothstep(hl - 0.55, hl, abs(f)) * exp(-wz);     // rounded at the corners
            vec3 glassC = vec3(0.0030, 0.0042, 0.0065) + MOON_C * 0.006 + lamp * 0.10;
            float glass = band(dx, -0.76, 0.76, wx) * band(f, -1.35, 0.90, wz);
            float roof = band(dx, -0.70, 0.70, wx) * band(f, -0.74, 0.20, wz);
            vec3 car = mix(mix(body, glassC, glass), body * 1.30 + MOON_C * 0.004, roof);
            if (kind >= 0.72 && kind < 0.86) car = mix(car, vec3(0.55, 0.40, 0.06), band(dx, -0.22, 0.22, wx) * band(f, -0.38, -0.14, wz));   // a taxi's roof light
            col = mix(col, car, shape);
            // its lamps: two points at each end with a small halo, sharp from close by; from far off one glow, so the stream still reads
            float e2 = (abs(dx) - 0.62) * (abs(dx) - 0.62);
            float sx = 0.014 + wx * wx, sz = 0.014 + wz * wz, hx = 0.11 + wx * wx, hz = 0.11 + wz * wz;
            float far = smoothstep(0.7, 2.6, wz), len = 1.5 + fz;
            float fa = (f - hl + 0.05) * (f - hl + 0.05), fb = (f + hl - 0.05) * (f + hl - 0.05);
            col += vec3(0.60, 0.55, 0.42) * (3.6 * 0.014 / sqrt(sx * sz) * exp(-e2 / sx - fa / sz) + 0.55 * 0.11 / sqrt(hx * hz) * exp(-e2 / hx - fa / hz)
                                             + far * 1.5 / len * exp(-dx * dx / (1.0 + wx * wx) - fa / (len * len)));
            col += vec3(0.50, 0.035, 0.012) * (3.0 * 0.014 / sqrt(sx * sz) * exp(-e2 / sx - fb / sz) + 0.50 * 0.11 / sqrt(hx * hz) * exp(-e2 / hx - fb / hz)
                                               + far * 1.3 / len * exp(-dx * dx / (1.0 + wx * wx) - fb / (len * len)));
        }
        col += vec3(0.012, 0.009, 0.005);
    }
    return col;
}
// The sign, where the look goes through its plane at P: its own light and colour, and (a) how much it covers. w: one pixel, in metres.
vec4 signAt(vec2 P, float w) {
    vec2 q = vec2(P.x - SIGN_AT.x, P.y);
    float edge = max(abs(q.x) - SIGN_W, max(SIGN_LO - q.y, q.y - SIGN_HI));                  // metres outside the board
    vec3 glow = SIGN_HALO * 0.05 * exp(-max(edge, 0.0) / 1.7);                             // the wet air round it takes some of the light
    if (edge > 0.5 * w) {
        // the brackets: five on each side, from the frame to the wall it is bolted to
        float arm = 0.0, each = (SIGN_HI - SIGN_LO - 3.0) / 4.0, dy = abs(mod(P.y - SIGN_LO - 1.5 + 0.5 * each, each) - 0.5 * each);
        if (P.y > SIGN_LO && P.y < SIGN_HI) arm = clamp((0.13 - dy) / w + 0.5, 0.0, 1.0) * clamp((0.42 - edge) / w + 0.5, 0.0, 1.0);
        return vec4(glow + arm * (vec3(0.020, 0.018, 0.016) + SIGN_HALO * 0.05), arm);
    }
    float ly = (SIGN_HI - 0.70 - P.y) / SIGN_LINE, li = floor(ly);
    int ch = (li < 0.0 || li > 17.0) ? 11 : SIGN_TEXT[int(li)];
    const float K = 1.02;                                                                   // the letter's own measure, in metres
    float sd = ch > 10 ? 1e9 : signLetter(ch, vec2(q.x, (0.5 - fract(ly)) * SIGN_LINE) / K), aa = w / K + 1e-4;
    float tube = clamp((0.135 - sd) / aa + 0.5, 0.0, 1.0) * min(1.0, 0.25 / aa + 0.35);
    float live = 1.0 - 0.60 * (li == 14.0 ? step(0.955, vnoise(vec2(time * 6.0, 3.7))) : 0.0);      // one letter has a tired tube
    vec3 c = vec3(0.007, 0.007, 0.008) + live * (SIGN_NEON * tube + SIGN_HALO * 0.10 * exp(-sd * 4.2) * (1.0 - tube));
    float rim = clamp((0.15 - abs(edge + 0.15)) / w + 0.5, 0.0, 1.0);                        // the frame, with a thin line of light just inside it
    c = mix(c, vec3(0.050, 0.044, 0.036) + SIGN_HALO * 0.03, rim);
    c += SIGN_NEON * 0.22 * clamp((0.045 - abs(edge + 0.42)) / w + 0.5, 0.0, 1.0) * min(1.0, 0.09 / w + 0.4);
    float cov = clamp(0.5 - edge / w, 0.0, 1.0);
    return vec4(mix(glow, c, cov), cov);
}
vec3 city(vec3 ro, vec3 rd, float px) {
    if (rd.z > -0.03) rd = normalize(vec3(rd.xy, -0.03));                   // (a bead of rain can bend the look round too far)
    vec3 o = ro + vec3(0.0, ALT, 0.0);
    vec3 inv = 1.0 / mix(rd, vec3(1e-6), lessThan(abs(rd), vec3(1e-6)));
    vec3 haze = cityHaze(rd);
    vec2 c = floor((o.xz - GRID) / LOT);
    vec2 sg = vec2(rd.x < 0.0 ? -1.0 : 1.0, -1.0), ad = max(abs(rd.xz), vec2(1e-5));
    vec2 tNext = ((c + max(sg, 0.0)) * LOT + GRID - o.xz) * sg / ad, tStep = LOT / ad;
    float tg = rd.y < 0.0 ? -o.y / rd.y : 1e9;                               // where the look comes down to the street
    vec3 col = vec3(0.0); float seen = 1.0, tIn = 0.0, tSign = (SIGN_AT.y - o.z) * inv.z;
    for (int i = 0; i < 64; i++) {
        float tOut = min(tNext.x, tNext.y);
        if (tSign > tIn && tSign <= tOut) {                                  // the sign on its wall: before anything in this lot
            vec2 P = o.xy + rd.xy * tSign;
            if (tSign < tg && abs(P.x - SIGN_AT.x) < 16.0 && P.y > SIGN_LO - 14.0 && P.y < SIGN_HI + 14.0) {
                vec4 s = signAt(P, px * tSign);
                col += seen * exp(-tSign / (FOG * 2.0)) * s.rgb; seen *= 1.0 - s.a;
            }
        }
        float rx, top = c.y < 0.0 ? lotTop(c, rx) : 0.0;
        if (top > 0.0 && o.y + rd.y * (rd.y > 0.0 ? tIn : tOut) < (top > 300.0 ? top + 66.0 : max(top * 1.40, top + 3.4) + 12.0)) {    // (a look that passes over it and its light needs no more)
            vec2 lo, hi; vec4 r;
            lotOf(c, rx, lo, hi, r);
            vec2 lo2, hi2; float top2;
            tierOf(lo, hi, top, r, lo2, hi2, top2);
            vec3 nA, nB;
            float tA = blockHit(o, inv, vec3(lo.x, 0.0, lo.y), vec3(hi.x, top, hi.y), nA);
            float tB = top2 > top ? blockHit(o, inv, vec3(lo2.x, top, lo2.y), vec3(hi2.x, top2, hi2.y), nB) : -1.0;
            float seen0 = seen, tSolid = 1e9;
            for (int k = 0; k < 2; k++) {                                    // the nearer of its two parts first
                bool first = tA >= 0.0 && (tB < 0.0 || tA <= tB), useA = (k == 0) == first;
                float tt = useA ? tA : tB;
                if (tt < 0.0 || tt > tg || seen < 0.01) continue;
                vec3 P = o + rd * tt, n = useA ? nA : nB;
                vec3 bl = useA ? vec3(lo.x, 0.0, lo.y) : vec3(lo2.x, top, lo2.y), bh = useA ? vec3(hi.x, top, hi.y) : vec3(hi2.x, top2, hi2.y);
                float cov = blockCover(o, P, n, rd, bl, bh, px * tt);
                vec3 s = n.y > 0.5 ? roofOf(P, bl.xz, bh.xz, c) : wallOf(P, n, rd, tt, px, c, r, bl.xz, bh.xz, top, bl.y, bh.y);
                col += seen * cov * mix(mix(vec3(0.034, 0.029, 0.028), haze, smoothstep(0.0, 150.0, P.y)), s, exp(-tt / FOG));   // low down the haze holds the streets' light
                seen *= 1.0 - cov;
                tSolid = min(tSolid, tt);
            }
            if (max(top, top2) > 118.0) {                                    // a red light on a mast over a tall one, slowly beating
                vec3 v = vec3((lo2.x + hi2.x) * 0.5, max(top, top2) + (top > 300.0 ? 16.0 : 8.0), (lo2.y + hi2.y) * 0.5) - o;
                float tb = dot(v, rd), rr = max(0.42, 1.1 * px * tb);
                float d2 = dot(v, v) - tb * tb;
                float beat = 0.25 + 0.75 * pow(0.5 + 0.5 * sin(time * 1.5 + r.x * 40.0), 6.0);
                if (tb > 0.0) col += (tb < tSolid ? seen0 : seen) * vec3(0.95, 0.10, 0.04) * beat * (exp(-d2 / (rr * rr)) + 0.14 * exp(-d2 / (rr * rr * 12.0))) * min(1.0, 0.9 / rr) * exp(-tb / FOG);
            }
            if (seen < 0.01) return col;
        }
        if (tg <= tOut) return col + seen * mix(haze, streetOf(o + rd * tg, rd, tg, px), exp(-tg / FOG));
        if (tOut > 1250.0 || (rd.y > 0.0 && o.y + rd.y * tOut > 386.0)) break;
        tIn = tOut;
        if (tNext.x < tNext.y) { tNext.x += tStep.x; c.x += sg.x; } else { tNext.y += tStep.y; c.y -= 1.0; }
    }
    return col + seen * citySky(rd);
}

// The baked light: one picture, 1152 square, 92 texels to the metre; floor and ceiling side by side, then
// the back and front walls, then the left and right. Each texel holds the light arriving there, as
// (log2(light + 0.01) + 6.64) / 10 so that dark corners keep as many steps as bright ones.
const float LM_S = 92.0, LM_N = 1152.0;
const vec2 LM_FLOOR = vec2(2.0, 2.0), LM_CEIL = vec2(496.0, 2.0), LM_BACK = vec2(2.0, 431.0), LM_FRONT = vec2(496.0, 431.0),
           LM_LEFT = vec2(2.0, 722.0), LM_RIGHT = vec2(496.0, 722.0);
vec3 baked(vec3 p, vec3 n, float lod) {
    vec2 o, m;
    if (n.y > 0.5) { o = LM_FLOOR; m = vec2(p.x - X0, p.z - Z0); }
    else if (n.y < -0.5) { o = LM_CEIL; m = vec2(p.x - X0, p.z - Z0); }
    else if (n.z > 0.5) { o = LM_BACK; m = vec2(p.x - X0, p.y); }
    else if (n.z < -0.5) { o = LM_FRONT; m = vec2(p.x - X0, p.y); }
    else if (n.x > 0.5) { o = LM_LEFT; m = vec2(p.z - Z0, p.y); }
    else { o = LM_RIGHT; m = vec2(p.z - Z0, p.y); }
    return exp2(textureLod(lightTex, (o + m * LM_S) / LM_N, lod).rgb * 10.0 - 6.64) - 0.01;
}
// The desk's top, the small table's and the reading bookcase's are baked as well, twice as fine, in the
// strip down the right of the picture: the true shadow of everything standing on them. Each is turned a
// quarter (z runs across the picture, x down it). lo is the top's least z and x.
const float LT_S = 176.0;
const vec2 LT_DESK = vec2(992.0, 4.0), LT_DESK_LO = vec2(-2.22, -1.90), LT_TABLE = vec2(992.0, 453.0), LT_TABLE_LO = vec2(-0.22 + TBZ, 1.54),
           LT_CASE = vec2(992.0, 583.0), LT_CASE_LO = vec2(-2.295, 0.725);
vec3 bakedTop(vec3 p, vec2 org, vec2 lo) { return exp2(textureLod(lightTex, (org + (p.zx - lo) * LT_S) / LM_N, 0.0).rgb * 10.0 - 6.64) - 0.01; }
// What the room's own surfaces send back onto a thing standing in it: the baked light where a line along
// n meets a wall, the floor or the ceiling, taken soft, times roughly what brick and board give back.
vec3 probe(vec3 p, vec3 n) {
    vec3 inv = 1.0 / mix(n, vec3(1e-4), lessThan(abs(n), vec3(1e-4)));
    vec3 tp = (mix(vec3(X0, 0.0, Z0), vec3(X1, RH, Z1), step(0.0, n)) - p) * inv;
    float t = min(min(tp.x, tp.y), tp.z);
    vec3 sn = t == tp.x ? vec3(-sign(n.x), 0.0, 0.0) : (t == tp.y ? vec3(0.0, -sign(n.y), 0.0) : vec3(0.0, 0.0, -sign(n.z)));
    vec3 q = clamp(p + n * t, vec3(X0 + 0.22, 0.22, Z0 + 0.22), vec3(X1 - 0.22, RH - 0.22, Z1 - 0.22));   // the soft sample stays inside its wall
    q = mix(q, p + n * t, abs(sn));
    return baked(q, sn, 4.0) * vec3(0.20, 0.135, 0.095) + vec3(0.010, 0.011, 0.013);
}
// The same for the cat, and for what is round and smooth: what one line meets jumps from wall to floor (from one
// of her hairs to the next, or across a vase), so all three sides it leans toward are asked, each as much as it leans.
vec3 catProbe(vec3 p, vec3 n) {
    vec3 w = max(n * n - 0.02, 0.0), q = clamp(p + n * 0.9, vec3(X0, 0.0, Z0) + 0.22, vec3(X1, RH, Z1) - 0.22), sum = vec3(0.0);
    w /= w.x + w.y + w.z;
    if (w.y > 0.0) sum += w.y * baked(vec3(q.x, n.y > 0.0 ? RH : 0.0, q.z), vec3(0.0, -sign(n.y), 0.0), 4.0);
    if (w.x > 0.0) sum += w.x * baked(vec3(n.x > 0.0 ? X1 : X0, q.y, q.z), vec3(-sign(n.x), 0.0, 0.0), 4.0);
    if (w.z > 0.0) sum += w.z * baked(vec3(q.x, q.y, n.z > 0.0 ? Z1 : Z0), vec3(0.0, 0.0, -sign(n.z)), 4.0);
    return sum * vec3(0.20, 0.135, 0.095) + vec3(0.010, 0.011, 0.013);
}
// a lamp's glint on a polished surface, with no shadow: the baked light says whether the place is lit at all
vec3 glint(vec3 p, vec3 n, vec3 rd, float spec, float shin, vec3 lp, vec3 lc, float power) {
    vec3 L = lp - p; float d2 = dot(L, L); L *= inversesqrt(d2);
    float ndl = dot(n, L);
    if (ndl <= 0.0) return vec3(0.0);
    return lc * power / (1.0 + d2) * spec * pow(max(dot(n, normalize(L - rd)), 0.0), shin) * ndl;
}
// lights: ceiling bulb, wall lamp, reading lamp (these three cast shadows), screens, window
const vec3 LP0 = vec3(0.0, 2.78, 0.45),    LC0 = vec3(1.00, 0.70, 0.45);
const vec3 LP2 = vec3(1.95, 1.45, -1.95),  LC2 = vec3(1.00, 0.62, 0.30);
const vec3 LP3 = vec3(-0.52, 1.05, -1.35), LC3 = vec3(0.40, 0.85, 1.00);
const vec3 LP4 = vec3(-0.675, 2.05, -1.85), LC4 = vec3(0.35, 0.55, 1.00);

vec3 pointLight(vec3 p, vec3 n, vec3 rd, vec3 alb, float spec, float shin, vec3 lp, vec3 lc, float power, float range) {
    vec3 L = lp - p; float d2 = dot(L, L), d = sqrt(d2); L /= d;
    float ndl = dot(n, L);
    if (ndl <= 0.0 || d > range) return vec3(0.0);
    float att = power / (1.0 + d2) * smoothstep(range, range * 0.4, d);
    vec3 hv = normalize(L - rd);
    return lc * att * (alb * ndl + spec * pow(max(dot(n, hv), 0.0), shin) * ndl);
}

// The mirror ball's spots. A place is lit by one of the three lamps when the mirror that would send that
// lamp's light there is facing just so; the mirrors sit in rings round the ball, so the spots lie in rows
// that wheel round the room as it turns. Which mirror: the one whose facing is half way between the lamp
// and the place, as seen from the ball.
vec2 ballMirror(vec3 m, out float ring, out float cell, out float nk, out float latc, out float lonc) {
    float cs = cos(spin), sn = sin(spin);
    vec3 q = vec3(cs * m.x + sn * m.z, m.y, -sn * m.x + cs * m.z);                    // in the ball's own, turning frame
    float lat = asin(clamp(q.y, -1.0, 1.0));
    ring = floor(lat / BALL_DL + 0.5); latc = ring * BALL_DL;
    nk = max(floor(6.2832 * cos(latc) / BALL_DL + 0.5), 1.0);
    float dlon = 6.2832 / nk, lon = atan(q.z, q.x) + ring * 0.37;
    cell = floor(lon / dlon); lonc = (cell + 0.5) * dlon;
    return vec2((lon - lonc) * cos(lat), lat - latc);                                 // how far m is from the middle of that mirror, across and up
}
vec3 ballSpots(vec3 p, vec3 n) {
    vec3 d = p - BALL; float dist = length(d); d /= dist;
    float ndl = -dot(n, d);
    if (ndl <= 0.0 || dist < BALL_R + 0.03) return vec3(0.0);
    vec3 sum = vec3(0.0);
    float rho = 0.0105 + 0.004 / dist;                                                // how far off a mirror's facing may be: the lamp is not a point, nor the mirror
    for (int k = 0; k < 3; k++) {
        vec3 l = normalize((k == 0 ? PIN0 : (k == 1 ? PIN1 : PIN2)) - BALL), m = d + l;
        float m2 = dot(m, m);
        if (m2 < 0.15) continue;                                                      // (a mirror nearly edge-on to its lamp sends next to nothing)
        m *= inversesqrt(m2);
        float ring, cell, nk, latc, lonc;
        vec2 e = ballMirror(m, ring, cell, nk, latc, lonc);
        float hsh = hash1(vec2(ring * 7.0 + float(k), mod(cell, nk)));
        float spot = smoothstep(rho, rho * 0.55, max(abs(e.x), abs(e.y)) * 0.6 + length(e) * 0.4);     // a small square with soft corners
        sum += (k == 0 ? PINC0 : (k == 1 ? PINC1 : PINC2)) * spot * (0.55 + 0.45 * hsh) * step(0.06, hsh) * dot(m, l);
    }
    if (dot(sum, vec3(1.0)) < 0.004) return vec3(0.0);
    return sum * ndl * 7.0 / (0.8 + 0.2 * dist * dist) * (0.82 + 0.18 * pow(0.5 + 0.5 * sin(time * 12.566), 3.0));   // and it beats, twice a second
}

vec3 halo(vec3 ro, vec3 rd, float tmax, vec3 lp, vec3 c);
float segD(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
float cover(float d, float w) { return clamp(0.5 - d / w, 0.0, 1.0); }            // how much of a pixel w wide lies inside an edge d away (inside: below 0)
float rectD(vec2 p, vec2 c, vec2 hs) { vec2 q = abs(p - c) - hs; return max(q.x, q.y); }
// A painted picture is shown exactly as it was painted: the room's light does not touch it. This is the glow
// that comes out of the camera (haze, exposure, film curve, gamma) as the colour c, t metres away.
vec3 asPainted(vec3 c, float t) {
    vec3 y = min(pow(clamp(c, 0.0, 1.0), vec3(2.2)), 0.995);
    vec3 a = 2.51 - 2.43 * y, b = 0.03 - 0.59 * y;
    vec3 x = (sqrt(b * b + 0.56 * a * y) - b) / (2.0 * a) / 1.35;         // back through the film curve and the exposure
    float k = exp(-t * 0.05);
    return max((x - vec3(0.004, 0.006, 0.006) * (1.0 - k)) / k, 0.0);     // and the haze
}
#ifndef BAKE
vec3 lightOn(vec3 p, vec3 n);
// Paper catches the light of the room as everything else does: as bright as the lamps make it there, its
// colours kept as they were painted.
vec3 paperLit(vec3 c, vec3 p, vec3 n) {
    vec3 L = lightOn(p + n * 0.01, n);
    float l = dot(L, vec3(0.3, 0.5, 0.2));
    return c * mix(0.46, 0.84, smoothstep(0.02, 1.3, l)) * mix(vec3(1.0), clamp(L / max(l, 1e-3), 0.7, 1.3), 0.16);
}
// A title on a spine, read out of the Reading Shelf's picture. at: where, in dots; gx, gy: how far that
// moves from one pixel of the view to the next, across and down. Books are mostly looked down on, so a
// pixel covers a long thin piece of the label: it is read as several short pieces side by side along
// its length, each as fine as its width allows, and the letters stay sharp instead of smearing the long way.
vec4 spineLabel(vec2 at, vec2 gx, vec2 gy) {
    float lx = dot(gx, gx), ly = dot(gy, gy);
    vec2 longer = lx > ly ? gx : gy, shorter = lx > ly ? gy : gx;
    float taps = clamp(ceil(sqrt(max(lx, ly) / max(min(lx, ly), 1e-8)) - 0.25), 1.0, 6.0);
    vec4 sum = vec4(0.0);
    vec2 all = vec2(RB_TEX, booksTall);
    for (int i = 0; i < 6; i++) {
        if (float(i) >= taps) break;
        sum += textureGrad(readingTex, (at + longer * ((float(i) + 0.5) / taps - 0.5)) / all, longer / (taps * all), shorter / all);
    }
    return sum / taps;
}
#endif
// Her ball of wool. One yarn, wound round it in flat skeins: each lies across the ones before it, its strands side by side,
// round and twisted, and the skein under it is dark along its edge. q is a point of the ball in the ball's own frame
// (woolTurn says how it has rolled), pix how much of it one pixel covers: what is finer than that is left out, so it never crawls.
vec3 woolIn(vec3 v) { vec3 t = 2.0 * cross(-woolTurn.xyz, v); return v + woolTurn.w * t + cross(-woolTurn.xyz, t); }
vec3 woolOut(vec3 v) { vec3 t = 2.0 * cross(woolTurn.xyz, v); return v + woolTurn.w * t + cross(woolTurn.xyz, t); }
const int SKEINS = 13;
float woolYarn(vec3 q, float pix, out vec3 dn) {
    const float N = 8.0, W = 0.31;                                                  // strands in a skein; half its width
    float under = 1.0, d = 0.0; vec3 a = vec3(0.0, 1.0, 0.0);
    for (int i = 0; i < SKEINS; i++) {
        float k = float(i), y = 1.0 - (2.0 * k + 1.0) / float(SKEINS), g = k * 2.39996 + 0.7, r = sqrt(1.0 - y * y);
        a = normalize(vec3(r * cos(g), y * 0.9 + 0.1, r * sin(g)));
        d = dot(q, a) - 0.20 * sin(k * 4.7);
        if (abs(d) < W || i == SKEINS - 1) break;
        under *= mix(0.42, 1.0, smoothstep(0.0, 0.085, abs(d) - W));                // the shade of a skein that lies over this one
    }
    float s = (d / W * 0.5 + 0.5) * N, c = fract(s) * 2.0 - 1.0;                    // across one strand: -1..1
    vec3 at = normalize(a - q * dot(q, a) + 1e-5), al = cross(q, at);                // over the ball: across the strands, and along them
    vec3 u = normalize(cross(a, vec3(0.31, 0.17, 0.93))), v = cross(a, u);
    float th = atan(dot(q, v), dot(q, u)) / 6.2832;                                  // how far round, 0..1
    float ply = fract(th * 84.0 + c * 0.55 + floor(s) * 0.37) * 2.0 - 1.0;            // the twist of it
    float near = smoothstep(0.075, 0.022, pix), close = smoothstep(0.034, 0.010, pix);
    float hairs = vnoise(vec2(th * 700.0 + s * 9.0, s * 11.0)) + vnoise(vec2(th * 1500.0 - s * 23.0, s * 5.0)) - 1.0;      // loose fibres, every way
    dn = (at * c * 0.80 + al * ply * 0.20 * close) * near;
    float tone = mix(0.80, 0.47 + 0.55 * sqrt(max(1.0 - c * c, 0.0)), near) * mix(1.0, (0.88 + 0.17 * sqrt(max(1.0 - ply * ply, 0.0))) * (1.0 + 0.42 * hairs), close);
    return tone * under * (0.94 + 0.12 * fract(floor(s) * 0.618));
}
// How far the point looked at moves, from one pixel to the next, on the face it lies on: worked out from the look and the
// face alone. (dFdx compares two neighbours, and it knows the neighbour only as long as every pixel does the same sum: asked
// inside one material's own lines, at the edge of a thing, it answers with nonsense. The picture was then read as coarse as it
// goes, and slivers of its gold or ink ran along the edge in broken steps. So the look's own steps, rdx and rdy, are taken once,
// at the very start of main, and nothing in here asks dFdx again.)
vec3 stepOn(Hit h, vec3 rd, vec3 d) { float f = dot(rd, h.n); return h.t * (d - rd * (dot(d, h.n) / (abs(f) < 0.02 ? (f < 0.0 ? -0.02 : 0.02) : f))); }
// (where a face is turned, its picture still asks dFdx: an answer past what the look can move is nonsense, and counts as none)
vec2 sane(vec2 d, float most) { return dot(d, d) <= most * most ? d : vec2(0.0); }
vec3 shade(Hit h, vec3 rd, vec3 p, vec2 uv, vec2 dx, vec2 dy) {
    vec3 n = h.n, px = stepOn(h, rd, rdx), py = stepOn(h, rd, rdy);
    vec3 alb = vec3(0.1); vec3 emit = vec3(0.0); float spec = 0.04, shin = 24.0;
    if (h.m == M_FLOOR)        { alb = tile(floorTex, uv, dx, dy) * vec3(0.42, 0.52, 0.62); spec = 0.26; shin = 70.0;
        vec2 e = abs(p.xz - vec2(DART_LINE - 0.011, DART.z)) - vec2(0.011, 0.300);                                    // the brass line you throw from, let into the boards
        if (max(e.x, e.y) < 0.004) { float w = (length(px) + length(py)) * 0.5 + 1e-5, on = 1.0 - smoothstep(-w, w, max(e.x, e.y));
            alb = mix(alb * mix(0.35, 1.0, smoothstep(0.0, 0.003, max(e.x, e.y))), vec3(0.34, 0.225, 0.080) * (0.8 + 0.3 * vnoise(p.xz * vec2(900.0, 40.0))), on); spec = mix(spec, 1.0, on); shin = mix(shin, 50.0, on); }
    }
    else if (h.m == M_CEIL)    { alb = tile(woodTex, uv, dx, dy) * vec3(0.16, 0.13, 0.11); }
    else if (h.m == M_WALL || h.m == M_BRICK) {
        vec2 lean;
        alb = wallColor(uv, dx, dy, h.m == M_BRICK ? -0.1 : (abs(n.z) > 0.5 ? 0.0 : 0.03), lean);
        vec3 along = abs(n.z) > 0.5 ? vec3(n.z, 0.0, 0.0) : vec3(0.0, 0.0, n.x);      // the way w.x runs on this wall
        n = normalize(n + along * lean.x + vec3(0.0, lean.y, 0.0));
    }
    else if (h.m == M_REVEAL)  { alb = vec3(0.13, 0.12, 0.10); }
    else if (h.m == M_WINDOW)  {
        float blur = max(length(dx), length(dy));
        vec3 c = city(cam, rd, max(blur * 1.55 / max(length(p - cam), 0.2), 0.0003));
        // old glass: a little mist along the bottom and in the corners of each pane, and grime (no beads of rain:
        // from the room they showed as dark specks on the city)
        vec2 q = fract(uv * WIN_N), cell = WIN_S / WIN_N;
        float e = min(min(q.x, 1.0 - q.x) * cell.x, min(q.y, 1.0 - q.y) * cell.y);
        float mist = smoothstep(0.06, 0.0, e) * 0.3 * (0.4 + 0.8 * vnoise(uv * WIN_S * 27.0))
                   + smoothstep(0.70, 1.0, q.y) * 0.3 * vnoise(uv * WIN_S * vec2(20.8, 5.0) + 4.0);
        c = mix(c, vec3(0.024, 0.034, 0.042), clamp(mist, 0.0, 0.6)) * (0.92 + 0.08 * vnoise(uv * WIN_S * 120.0));
        alb = vec3(0.0); emit = c * 1.5 + vec3(0.012, 0.008, 0.004) * pow(1.0 - abs(rd.z), 2.0);
        spec = 0.22; shin = 600.0;                                              // the lamps glint in it, small and sharp
    }
    else if (h.m == M_FRAME)   { alb = vec3(0.016, 0.020, 0.018) * (0.7 + 0.6 * vnoise(p.xy * 40.0)); spec = 0.12; shin = 30.0; }
    else if (h.m == M_PAINT)   {                       // oil on canvas under old varnish
        alb = once(paintingTex, uv, dx, dy) * 2.3;                                  // a dark old picture: lift it so the picture light can show it
        vec2 e = PIC_H - abs(p.xy - PIC_C);                                        // metres in from the canvas's edge
        float near = smoothstep(2.6, 0.8, length(p - cam));
        float crack = smoothstep(0.035, 0.0, abs(fbm(p.xy * 26.0) - 0.5)) * near;  // craquelure, seen only close up
        alb *= (1.0 - 0.35 * crack) * (0.94 + 0.08 * sin(p.x * 2300.0) * sin(p.y * 2300.0) * near);
        alb *= 0.45 + 0.55 * smoothstep(0.0, 0.035, min(e.x, e.y));                // the frame's lip shades the edge
        spec = 0.30; shin = 55.0;
    }
    else if (h.m == M_GILT)    {                       // an old Dutch frame: black-stained wood cut in fine ripples, a slip of dull gold by the canvas
        vec2 q = abs(p.xy - PIC_C) - PIC_H;                                        // beyond the canvas, across and up
        float t = clamp(max(q.x, q.y) / PIC_W, 0.0, 1.0);                          // 0 at the canvas, 1 at the outer edge
        bool side = q.x > q.y;                                                     // a left or right bar; else top or bottom
        float l = side ? p.y : p.x;                                                // along the bar
        float near = smoothstep(3.0, 1.1, length(p - cam));                        // the fine cutting shows only from close by
        // across the bar: the slip rising from the canvas, a flat rippled band, a broad round, a step down at the back
        float round = sin(clamp((t - 0.38) / 0.48, 0.0, 1.0) * 3.1416);            // 1 on the crown of the round
        float slope = (t < 0.13 ? 1.5 : 0.0) + (t > 0.38 && t < 0.86 ? 2.0 * cos((t - 0.38) / 0.48 * 3.1416) : 0.0) - (t > 0.90 ? 1.8 : 0.0);
        float cut = (step(0.17, t) * step(t, 0.33) + step(0.42, t) * step(t, 0.82)) * near;       // where the ripples are
        float wave = sin(l * 6.2832 / 0.011);
        bool face = n.z > 0.5;
        if (face) {
            vec2 across = side ? vec2(sign(p.x - PIC_C.x), 0.0) : vec2(0.0, sign(p.y - PIC_C.y));
            vec2 along = side ? vec2(0.0, 1.0) : vec2(1.0, 0.0);
            n = normalize(vec3(-across * slope * 0.5 + along * wave * cut * 0.4, 1.0));
        }
        float rub = smoothstep(0.50, 0.82, vnoise(p.xy * 38.0 + 3.0)) * (0.25 + 0.75 * round) + smoothstep(0.93, 1.0, t) * 0.6;   // handled for centuries: worn on the crown and the corners
        vec3 black = vec3(0.016, 0.013, 0.011) * (0.75 + 0.5 * vnoise(vec2(l * 240.0, t * 9.0)));     // the stain, with the grain running along the bar
        alb = mix(black, vec3(0.060, 0.036, 0.020), clamp(rub, 0.0, 1.0) * 0.8);                       // down to the brown wood where it is rubbed
        alb *= 1.0 - 0.22 * cut * (0.5 - 0.5 * wave);                                                 // dust lies in the cuts
        spec = 0.14 * (1.0 - 0.6 * clamp(rub, 0.0, 1.0)); shin = 26.0;                                // waxed once, dull now
        if (face && t < 0.13) {                                                                       // the slip: old gold leaf, gone brown and thin
            alb = mix(vec3(0.030, 0.021, 0.010), vec3(0.120, 0.082, 0.030), 0.35 + 0.65 * vnoise(p.xy * 120.0));
            alb = mix(alb, vec3(0.075, 0.028, 0.018), smoothstep(0.60, 0.85, vnoise(p.xy * 60.0 + 9.0)) * 0.6);   // the red ground shows through
            spec = 0.22; shin = 30.0;
        }
        if (face && min(q.x, q.y) > 0.0) alb *= 1.0 - 0.55 * smoothstep(0.0022, 0.0006, abs(q.x - q.y));   // the mitre at each corner, opened a hair
        if (h.n.y > 0.5) { alb = mix(alb, vec3(0.050, 0.046, 0.040), 0.65); spec = 0.02; }             // dust on the ledges
    }
    else if (h.m == M_DARKWOOD){ alb = wood(uv, dx, dy, vec3(0.027, 0.0128, 0.0060)); spec = 0.04; shin = 45.0; }
    else if (h.m == M_WOOD)    {
        alb = wood(uv, dx, dy, vec3(0.050, 0.0225, 0.0098)); spec = 0.15; shin = 80.0;
        if (h.k > -0.5) alb *= 1.0 + 0.7 * smoothstep(0.0040, 0.0, edgeDist(h)) * (0.4 + 0.6 * vnoise(uv * 60.0));   // the stain rubbed off its edges by years of sleeves
        if (h.o == 5 && n.y > 0.5 && abs(p.y - 0.64 - TBY) < 0.002) {                // on the small table: the headphones' lead, lying in a slack curve
            vec2 q = vec2(p.x, p.z - TBZ);
            alb *= (1.0 - 0.50 * smoothstep(0.070, 0.036, length(q - RAKIJA))) * (1.0 - 0.42 * smoothstep(0.038, 0.017, length(q - GLASS1))) * (1.0 - 0.42 * smoothstep(0.038, 0.017, length(q - GLASS2))) * (1.0 - 0.50 * smoothstep(0.078, 0.042, length(q - VASE.xz)));   // where the bottle, the glasses and the vase stand
            if (q.x > 1.746 && q.x < 1.858 && q.y > -0.227 && q.y < -0.109) {
                float d = 1e9; vec2 a = CORD0;
                for (int i = 1; i <= 14; i++) {
                    float t = float(i) / 14.0, s = 1.0 - t;
                    vec2 b = s * s * s * CORD0 + 3.0 * s * s * t * CORD1 + 3.0 * s * t * t * CORD2 + t * t * t * CORD3;
                    d = min(d, segD(q, a, b)); a = b;
                }
                float w = max(length(px), length(py)) + 1e-5;
                alb *= 1.0 - 0.5 * smoothstep(0.0075, 0.0015, d);                       // its shadow
                alb = mix(alb, vec3(0.014) + vec3(0.035) * smoothstep(0.0009, 0.0, abs(d - 0.0005)), cover(d - 0.0017, w));
            }
        }
    }
    else if (h.m == M_HATCH)   {                                                   // the hatch: the bookcases' wood outside and in, a brass rim, a bulb
        vec3 q = h.lp, ln = h.ln;
        if (h.k > 1.5) { alb = vec3(0.10, 0.075, 0.045); spec = 1.0; shin = 120.0; emit = hatchLit() ? vec3(2.3, 1.32, 0.52) * (0.94 + 0.06 * sin(time * 3.0)) * min(hatchFlare(), 2.4) : vec3(0.010, 0.007, 0.004); }
        else {
            alb = wood(uv, dx, dy, vec3(0.036, 0.0158, 0.0070)); spec = 0.10; shin = 70.0;
            if (h.k > 0.5) alb *= mix(0.42, 1.0, smoothstep(-BAY_DEEP, 0.0, q.x));
            else if (ln.x > 0.7) {
                float w = 0.7 * h.t * (length(rdx) + length(rdy)) + 1e-5, d = bayD(q.zy);
                vec2 e = abs(q.zy - vec2(0.0, HATCH_TOP * 0.5 + 0.008)) - vec2(0.25, HATCH_TOP * 0.5 - 0.008) + 0.020;      // a moulding a little in from its edges
                alb *= 1.0 - 0.60 * cover(abs(max(e.x, e.y)) - 0.0016, w);
                alb *= mix(0.45, 1.0, smoothstep(0.0, 0.016, d - 0.029));                                             // the rim's own shade on the wood
                float rim = cover(abs(d - 0.0145) - 0.0145, w);
                vec2 m = vec2(-q.z, q.y - 0.158) / 0.150;                                                             // the mark, let into the wood in brass
                float mk = abs(m.x) < 0.42 && abs(m.y) < 0.55 ? cover(markAt(m) * 0.150, w) : 0.0;
                if (rim + mk > 0.0) {
                    vec2 out2 = normalize(q.zy - BAY), tilt = vec2(0.0);
                    if (rim > 0.0) {                                                                                  // rounded, with eight bolts let into it
                        tilt = out2 * clamp((d - 0.0145) / 0.0145, -1.0, 1.0) * 0.85;
                        float an = atan(q.y - BAY.y, q.z), st = 0.78539816, near = (floor(an / st) + 0.5) * st;
                        vec2 b = q.zy - BAY - vec2(cos(near), sin(near)) * (BAY_R + 0.0145); float bd = length(b) - 0.0062;
                        if (bd < 0.0) tilt = b / 0.0062 * 0.8;
                        rim *= 1.0 - 0.75 * cover(abs(bd) - 0.0009, w);
                    }
                    n = normalize(toWorld(normalize(vec3(1.0, tilt.y, tilt.x)), HATCH_C, HATCH_S));
                    vec3 rf = reflect(rd, n); float br = max(rim, mk);
                    alb = mix(alb, vec3(0.10, 0.066, 0.024), br); spec = mix(spec, 1.5, br); shin = mix(shin, 90.0, br);
                    emit = br * mix(vec3(0.010, 0.007, 0.004), vec3(0.20, 0.125, 0.05), smoothstep(-0.5, 0.9, rf.y)) * (0.55 + 0.45 * sin(rf.x * 7.0 + rf.z * 5.0));
                    if (hatchLit() && d < 0.029) emit += br * vec3(0.17, 0.095, 0.035) * max(0.0, -dot(tilt, out2) + 0.25) * min(hatchFlare(), 2.0);      // its inner edge catches the bulb
                }
            }
        }
    }
    else if (h.m == M_LINK)    {                                                   // a cable box: the computer's plastic, brass sockets, small lamps, and a plate
        bool c3 = h.k > 1.5, c2 = h.k > 0.5; vec3 at = c3 ? LINK_C : c2 ? LINK_B : LINK_A, hs = c3 ? LINK_CH : c2 ? LINK_BH : LINK_AH, q = (c3 ? p : h.lp) - at; float nx = c3 ? n.x : h.ln.x;
        alb = vec3(0.235, 0.198, 0.132) * (0.94 + 0.08 * vnoise(q.zy * 260.0 + q.x * 190.0)); spec = 0.26; shin = 60.0;
        if (nx > 0.7) {
            float w = 0.7 * h.t * (length(rdx) + length(rdy)) + 1e-5; vec4 r = linkRows(h.k); vec2 f = vec2(-q.z, q.y), e = abs(f) - hs.zy + 0.011;
            alb *= 1.0 - 0.45 * cover(abs(max(e.x, e.y)) - 0.0010, w);                                                     // a seam round its front
            float col1 = clamp(floor(f.x / r.w + 0.5), -2.0, 2.0), fx = f.x - col1 * r.w;
            float so = min(length(vec2(fx, f.y - r.y)), length(vec2(fx, f.y - r.z))), lm = length(vec2(fx, f.y - r.x));
            float ring = min(cover(abs(so - 0.0085) - 0.0025, w) + cover(abs(lm - 0.0092) - 0.0018, w), 1.0), hole = cover(so - 0.0060, w), glass = cover(lm - 0.0074, w);
            alb = mix(alb, vec3(0.30, 0.17, 0.065), ring); spec = mix(spec, 0.8, ring); alb = mix(alb, vec3(0.004), hole);
            if (glass > 0.0) {                                                                                             // by the computer they light one after the other when a book has come; between the shelves, while privacy is on, a light goes round
                float on = hatchPing / HATCH_RUN * 5.0 - (col1 + 2.0), lit = c3 ? step(0.8, privacy) * (0.30 + 0.70 * pow(0.5 + 0.5 * cos(time * 1.6 - (col1 + 2.0) * 1.2566), 6.0))
                         : parcels > 0.5 && on > 0.0 ? smoothstep(0.0, 0.25, on) * exp(-max(on - 0.8, 0.0) * 1.2) : 0.0;
                alb = mix(alb, vec3(0.105, 0.050, 0.014), glass); spec = mix(spec, 0.9, glass); shin = mix(shin, 140.0, glass);
                emit += glass * (c3 ? vec3(0.28, 0.95, 0.42) : vec3(1.15, 0.60, 0.20)) * lit * (1.0 - 0.45 * lm / 0.0074);
            }
            vec2 g = f - vec2(0.0, c3 ? -0.102 : -0.044), ph = vec2(hs.z - 0.014, c3 ? 0.044 : 0.030);                        // the plate: two lines, or three
            float d = rectD(g, vec2(0.0), ph);
            if (c2 && d < w) {
                float rows = c3 ? 3.0 : 2.0, line = clamp(floor((ph.y - 0.003 - g.y) / (2.0 * ph.y - 0.006) * rows), 0.0, rows - 1.0), tall = (2.0 * ph.y - 0.006) / rows, wide = 2.0 * ph.x - 0.008;
                vec2 u = vec2(0.5 + g.x / wide, 0.5 - (g.y - (ph.y - 0.003 - (line + 0.5) * tall)) / wide * 4.0), k = vec2(1.0, 4.0 / 3.0) * w / wide;       // (a row of the sheet is four times as wide as it is tall)
                vec3 ink = abs(u.y - 0.5) < 0.5 ? textureGrad(labelTex, vec2(u.x, (2.0 + u.y) / 3.0), vec2(k.x, 0.0), vec2(0.0, k.y)).rgb : vec3(0.0);
                alb = mix(alb, mix(vec3(0.011, 0.020, 0.017), vec3(0.62, 0.60, 0.52), line < 0.5 ? ink.r : line < 1.5 ? ink.g : 0.0), cover(d, w));
                if (line > 1.5) alb = mix(alb, vec3(0.80, 0.52, 0.03), ink.b);
                spec = 0.3;
            }
        }
    }
    else if (h.m == M_BEIGE)   {                                                   // the computers' cases: yellowed plastic
        bool black = crtOf(p.x) == 1.0;                                            // the one in the middle is of black plastic
        alb = (black ? vec3(0.0160, 0.0138, 0.0120) : vec3(0.235, 0.198, 0.132)) * (0.94 + 0.08 * vnoise(p.xy * 260.0 + p.z * 190.0)); spec = black ? 0.34 : 0.26; shin = black ? 85.0 : 60.0;
        vec3 q = p - (h.lo + h.hi) * 0.5, hs = (h.hi - h.lo) * 0.5;
        if (hs.x > 0.15) {                                                         // a monitor, not the mouse
            if (n.y > 0.7 && q.z < -0.02 && abs(q.x) < 0.14 && q.z > -hs.z + 0.03)         // slots for the heat, across the back of the top
                alb *= 1.0 - 0.75 * step(0.55, fract(q.x * 55.0)) * smoothstep(3.0, 1.0, length(p - cam));
            if (n.z > 0.7 && q.y < -0.125) {                                       // under the screen: a disk slot and a light
                if (abs(q.y + 0.150) < 0.0035 && q.x > 0.045 && q.x < 0.150) alb = black ? vec3(0.002) : vec3(0.03);
                if (length(vec2(q.x + 0.150, q.y + 0.150)) < 0.0055) { alb = vec3(0.02); emit = vec3(0.10, 0.55, 0.16); }
            }
            alb *= 1.0 - 0.25 * smoothstep(0.012, 0.0, abs(q.z - hs.z + 0.045)) * step(abs(n.z), 0.5);   // the seam where the front is joined on
            // the maker's mark: a small one under the screen, a large one on each side
            vec3 m = n.z > 0.7 ? vec3(q.x, q.y + 0.150, 0.034) : abs(n.x) > 0.7 ? vec3((n.x > 0.0 ? -q.z : q.z) - 0.010, q.y, 0.130) : vec3(9.0, 9.0, 1.0);
            if (abs(m.x) < m.z * 0.42 && abs(m.y) < m.z * 0.55) {
                float w = max(length(px), length(py)) + 1e-6, md = markAt(m.xy / m.z) * m.z;
                alb = mix(alb, black ? vec3(0.62, 0.61, 0.58) : vec3(0.016, 0.016, 0.017), cover(md, w));
                spec = mix(spec, 0.45, cover(md, w));
            }
        }
    }
    else if (h.m == M_SCREEN)  {
        vec2 f = faceUV(p, h.lo, h.hi), sz = vec2(0.376, 0.296);
        vec2 qd = abs(f - 0.5) * sz - (sz * 0.5 - 0.018 - 0.022);
        float d = length(max(qd, 0.0)) - 0.022;                                   // metres outside the glass (inside: below 0)
        if (d > 0.0) {                                                              // the bezel: a dark lip sloping in to the glass
            alb = (crtOf(p.x) == 1.0 ? vec3(0.0075, 0.0066, 0.0058) : vec3(0.060, 0.057, 0.050)) * (0.55 + 0.9 * f.y); spec = 0.2; shin = 30.0;
        } else {
            vec3 c = once(screensTex, uv, dx, dy);
            float aa = clamp(1.0 - length(vec2(dx.y, dy.y)) * 140.0, 0.0, 1.0);    // scanlines fade out when tiny
            float lines = 1.0 - 0.22 * aa * (0.5 + 0.5 * cos(uv.y * 240.0 * 6.2832));
            vec2 sf = vec2(fract(uv.x * 3.0), uv.y) - 0.5;
            float roll = 0.10 * exp(-pow((fract(uv.y - time * 0.11 + h.k * 0.37) - 0.5) * 9.0, 2.0));       // the slow band old tubes have
            alb = vec3(0.004);
            emit = (c * (1.45 + roll + 0.04 * sin(time * 50.0 + p.y * 600.0)) * lines + vec3(0.004, 0.006, 0.006)) * (1.0 - 1.5 * dot(sf * sf, vec2(1.0)));
            emit *= smoothstep(0.0, 0.010, -d);                                     // the lip's shadow on the glass
            emit += vec3(0.020, 0.026, 0.030) * smoothstep(0.42, 0.0, length((sf - vec2(-0.22, -0.26)) * vec2(1.0, 1.7)));   // the room's light on the bulge
            spec = 0.7; shin = 160.0;
            n = normalize(n + vec3(sf.x, -sf.y, 0.0) * 0.5);                          // the glass bulges toward you
        }
    }
    else if (h.m == M_KEYS)    {                                                   // a row of keys: caps of beige plastic, the ones round the edge a darker grey
        float row = mod(h.k, 10.0), cl = floor(h.k / 10.0 + 0.01);
        float side = min(crtOf(p.x), 1.0), KX = KB.x + crtX(side) - 0.14;          // whose keyboard it is
        float u = (p.x - KX) / KU, w = max(length(px), length(py)) + 1e-6;       // in keys from the field's left; a pixel, in metres
        vec2 span;
        if (cl < 0.5) span = keySpan(row, u);
        else if (cl < 1.5) { float k = clamp(floor(u - 15.5), 0.0, 2.0); span = 15.5 + vec2(k, k + 1.0); }
        else { float k = clamp(floor(u - 19.0), 0.0, 3.0); span = 19.0 + vec2(k, k + 1.0); if (row > 4.5 && u < 21.0) span = vec2(19.0, 21.0); }
        float wide = span.y - span.x, mid = (span.x + span.y) * 0.5;
        float ex = min(u - span.x, span.y - u) * KU, ez = min(p.z - h.lo.z, h.hi.z - p.z);    // metres to the key's side, and to its front or back
        bool grey = cl > 0.5 && cl < 1.5 || row < 0.5 || (cl < 0.5 && (row > 4.5 ? wide < 5.0 : (span.x < 0.01 || span.y > 14.99)))
                 || (cl > 1.5 && (span.y > 22.99 || row < 1.5));
        bool black = side == 1.0;
        vec3 cap = black ? (grey ? vec3(0.0140, 0.0124, 0.0110) : vec3(0.0230, 0.0205, 0.0185)) : grey ? vec3(0.165, 0.152, 0.120) : vec3(0.330, 0.298, 0.222);
        alb = cap * (0.95 + 0.07 * vnoise(p.xz * 1100.0));
        float near = smoothstep(0.0011, 0.0004, w);
        if (n.y > 0.5) {
            // a cap's top is smaller than its foot: its shoulders slope away to each side, and the top is dished
            float sx = smoothstep(0.0042, 0.0012, ex), sz = smoothstep(0.0046, 0.0018, ez);
            vec3 tilt = vec3(sign(u - mid) * 0.95 * sx, 0.0, (p.z - h.lo.z < h.hi.z - p.z ? -0.80 : 0.80) * sz);
            tilt.x += (wide > 5.0 ? 0.0 : -0.30) * (u - mid) / wide * (1.0 - sx);
            n = normalize(n + tilt * mix(0.35, 1.0, near));
            alb *= 1.0 - 0.16 * max(sx, sz);
            // its legend, up in the corner: read as lettering from where you stand
            vec2 lq = vec2((u - span.x) * KU - 0.0042, p.z - h.lo.z - 0.0044) / vec2(0.00105, 0.00092), li = floor(lq);
            if (wide < 5.0 && li.x >= 0.0 && li.x < 3.0 && li.y >= 0.0 && li.y < 5.0) {
                float on = step(0.42, hash1(vec2(min(li.x, 2.0 - li.x) + 3.0 * li.y, span.x * 7.3 + row * 31.0 + cl * 57.0)));
                alb = mix(alb, grey || black ? vec3(0.60, 0.58, 0.52) : vec3(0.050, 0.047, 0.040), 0.90 * on * near);
            }
            if (cl < 0.5 && row > 2.5 && row < 3.5 && (abs(span.x - 4.75) < 0.01 || abs(span.x - 7.75) < 0.01))      // the two home keys have a bar to feel for
                alb *= 1.0 - 0.30 * near * smoothstep(0.0006, 0.0002, abs(p.z - h.hi.z + 0.0052)) * step(abs(u - mid) * KU, 0.0028);
        } else alb *= 0.80;                                                         // its skirt
        alb = mix(black ? vec3(0.004) : vec3(0.030, 0.028, 0.024), alb, smoothstep(0.0006 - w, 0.0006 + w, ex) * (span.y > span.x ? 1.0 : 0.0));   // the slit between two keys
        spec = 0.22; shin = 50.0;
    }
    else if (h.m == M_KBCASE)  {                                                   // the keyboard's case: yellowed plastic, a well under each block of keys
        float side = min(crtOf(p.x), 1.0), KX = KB.x + crtX(side) - 0.14;
        alb = (side == 1.0 ? vec3(0.0180, 0.0160, 0.0142) : vec3(0.385, 0.360, 0.290)) * (0.94 + 0.08 * vnoise(p.xz * 320.0)); spec = 0.20; shin = 40.0;
        if (n.y > 0.5) {
            float u = (p.x - KX) / KU, zz = p.z - KB.z;
            float row = zz < 0.0205 ? 0.0 : (zz < 0.0245 ? -1.0 : 1.0 + floor((zz - 0.026) / KU + 0.08));
            bool well = false;
            if (zz > -0.0015 && row >= 0.0 && row <= 5.0) {
                if (u > -0.08 && u < 15.08) { vec2 sp = keySpan(row, clamp(u, 0.001, 14.999)); well = row > 0.5 || sp.y > sp.x || fract(u) < 0.08 || fract(u) > 0.92; }
                else if (u > 15.42 && u < 18.58) well = row <= 2.0 || row == 5.0 || (row == 4.0 && u > 16.42 && u < 17.58);
                else if (u > 18.92 && u < 23.08) well = row >= 1.0;
            }
            if (well) alb = side == 1.0 ? vec3(0.005) : vec3(0.040, 0.038, 0.033);
            for (int i = 0; i < 3; i++) {                                           // three lamps over the number pad, the first lit
                float d = length(vec2(p.x - KX - (20.0 + float(i)) * KU, zz - 0.0100));
                if (d < 0.0021) { alb = vec3(0.02, 0.05, 0.03); if (i == 0) emit = vec3(0.10, 0.55, 0.16) * smoothstep(0.0021, 0.0010, d); }
            }
            float lip = p.z - (h.hi.z - 0.020);                                      // a shallow groove across the rest for the hands
            alb *= 1.0 - 0.22 * smoothstep(0.0009, 0.0, abs(lip));
        }
    }
    else if (h.m == M_MOUSE)   {
        float w = max(length(px), length(py)) + 1e-6;
        bool black = min(crtOf(p.x), 1.0) == 1.0;
        if (h.k > 1.5) { alb = black ? vec3(0.012) : vec3(0.165, 0.158, 0.140); spec = 0.10; shin = 20.0; }                       // a lead
        else if (h.k > 0.5) {                                                                                // the mat: black cloth, stitched round
            alb = vec3(0.016, 0.017, 0.020) * (0.75 + 0.5 * vnoise(p.xz * 2600.0));
            alb += vec3(0.020) * smoothstep(0.0008, 0.0002, abs(edgeDist(h) - 0.004)) * step(0.5, n.y) * step(0.5, fract((p.x + p.z) * 320.0));
        } else {                                                                                             // the mouse: a beige shell, two buttons at the front
            vec3 q = p - (h.lo + h.hi) * 0.5;
            alb = (black ? vec3(0.034, 0.030, 0.027) : vec3(0.420, 0.395, 0.325)) * (0.95 + 0.07 * vnoise(p.xz * 420.0)); spec = 0.40; shin = 70.0;
            float g = 1.0;
            if (n.y > 0.15 || n.z < -0.5) {
                g = min(g, smoothstep(0.0003, 0.0007 + w, abs(q.z + 0.010)));                                // where the buttons end,
                if (q.z < -0.010) { g = min(g, smoothstep(0.0003, 0.0007 + w, abs(q.x))); alb *= 1.05; }     // and the line between the two
            }
            if (abs(n.y) < 0.75) g = min(g, smoothstep(0.0002, 0.0006 + w, abs(q.y + 0.0085)));              // the shell meets its base
            alb = mix(vec3(0.040, 0.037, 0.030), alb, g);
        }
    }
    else if (h.m == M_CASE)    {
        alb = wood(uv, dx, dy, vec3(0.036, 0.0158, 0.0070)); spec = 0.10; shin = 70.0;
        if (h.o == 4 && abs(h.lp.z) < 0.4425 && h.lp.x < 0.1475 && h.lp.y < 0.6115 && h.lp.y > 0.0605)   // inside the reading bookcase
            alb *= mix(0.22, 0.95, smoothstep(-0.135, 0.148, h.lp.x));
#ifndef BAKE
        if (h.o == 4 && h.ln.y > 0.5 && abs(h.lp.z) < 0.4425 && h.lp.x < 0.1475 && (abs(h.lp.y - 0.06) < 0.001 || abs(h.lp.y - 0.36) < 0.001))
            alb *= readingFoot(h.lp);                                              // (the two boards of it: darker at the foot of each book standing there)
#endif
    }
    else if (h.m == M_PLATE)   {                                                   // the enamel plate above a switch (privacy, party), or the brass one under the frame
        alb = vec3(0.010, 0.020, 0.017); spec = 0.55; shin = 110.0;                 // deep green-black enamel
        if (h.k > 2.5) {                                                           // under the picture most readers like: brass, the words set by the app
            alb = vec3(0.34, 0.225, 0.080) * (0.85 + 0.3 * vnoise(vec2(p.x * 60.0, p.y * 2600.0))); spec = 1.3; shin = 55.0;
            if (n.z < -0.5) {
                vec2 per = vec2(-0.57336 / 0.408, -0.05556 / 0.06), f = vec2(0.28668, 0.5) + (p.xy - vec2(LIKED_X, 1.31)) * per;
#ifndef BAKE
                float ink = textureGrad(artTex, f, px.xy * per, py.xy * per).a;
                alb = mix(alb, vec3(0.010, 0.008, 0.006), ink); spec = mix(spec, 0.2, ink);
#endif
                vec2 e = vec2(0.204 - abs(p.x - LIKED_X), 0.030 - abs(p.y - 1.31));
                alb *= 1.0 - 0.55 * smoothstep(0.0008, 0.0003, abs(min(e.x, e.y) - 0.0035));
                if (length(vec2(abs(p.x - LIKED_X) - 0.194, p.y - 1.31)) < 0.0032) { alb = vec3(0.05, 0.035, 0.015); spec = 1.4; }
            }
        } else if (h.k > 0.5 && h.k < 1.5) {                                       // under the empty frame: brass, the words cut in and filled dark
            alb = vec3(0.34, 0.225, 0.080) * (0.85 + 0.3 * vnoise(vec2(p.z * 60.0, p.y * 2600.0))); spec = 1.3; shin = 55.0;
            if (n.x < -0.5) {
                vec2 f = vec2(0.5 + (p.z - ART_Z) / 0.20, (1.0 + (h.hi.y - p.y) / (h.hi.y - h.lo.y)) / 3.0);     // letters run to the reader's right: toward +z on this wall
                vec2 per = vec2(1.0 / 0.20, -1.0 / 3.0 / (h.hi.y - h.lo.y));
                float ink = textureGrad(labelTex, f, px.zy * per, py.zy * per).r;
                alb = mix(alb, vec3(0.010, 0.008, 0.006), ink); spec = mix(spec, 0.2, ink);
                vec2 e = vec2(0.125 - abs(p.z - ART_Z), min(p.y - h.lo.y, h.hi.y - p.y));
                alb *= 1.0 - 0.55 * smoothstep(0.0008, 0.0003, abs(min(e.x, e.y) - 0.0035));              // a scored line round it
                if (length(vec2(abs(p.z - ART_Z) - 0.116, p.y - 1.31)) < 0.0032) { alb = vec3(0.05, 0.035, 0.015); spec = 1.4; }   // a screw at each end
            }
        } else if (n.z < -0.5) {
            bool pty = h.k > 1.5, on = pty ? partyOn > 0.5 : privacy > 0.5;
            float cx = pty ? 0.80 : -0.80;
            vec2 f = vec2(0.5 + (cx - p.x) / 0.16 + (pty ? PARTY_SHIFT : 0.0), (h.hi.y - p.y) / (h.hi.y - h.lo.y) / 3.0);   // (the top third of the lettering picture) letters run to the reader's right: toward -x on this wall
            vec2 per = vec2(-1.0 / 0.16, -1.0 / 3.0 / (h.hi.y - h.lo.y)), fx = px.xy * per, fy = py.xy * per;
            vec3 t = textureGrad(labelTex, f, fx, fy).rgb;                          // r: PRIVACY:   g: ON   b: OFF
            if (pty) t.r = textureGrad(labelTex, f + vec2(0.0, 1.0 / 3.0), fx, fy).g;       // PARTY: is in the row under it, in green
            vec3 cream = vec3(0.62, 0.60, 0.52);
            alb = mix(alb, cream, t.r);
            if (on) { alb = mix(alb, vec3(0.80, 0.52, 0.03), t.g); emit = vec3(0.085, 0.055, 0.003) * t.g; }   // ON in signal yellow, a little bright of its own
            else alb = mix(alb, vec3(0.34, 0.12, 0.05), t.b);                       // OFF in rust
            vec2 e = vec2(0.095 - abs(p.x - cx), min(p.y - h.lo.y, h.hi.y - p.y));            // metres in from the plate's edges
            alb = mix(alb, cream * 0.8, smoothstep(0.0007, 0.0002, abs(min(e.x, e.y) - 0.0025)));   // a fine line round it
            if (length(vec2(abs(p.x - cx) - 0.0865, p.y - 1.41)) < 0.0030) { alb = vec3(0.105, 0.070, 0.026); spec = 1.2; shin = 60.0; emit = vec3(0.0); }   // a brass screw at each end
        }
    }
    else if (h.m == M_PILOT)   {                                                   // a switch's pilot light: a bead of glass, lit while its switch is on (amber for privacy, plum for the party)
        bool pty = p.x > 0.0;
        alb = pty ? vec3(0.055, 0.010, 0.032) : vec3(0.06, 0.035, 0.008); spec = 0.9; shin = 90.0;
        if (pty ? partyOn > 0.5 : privacy > 0.5) emit = (pty ? vec3(1.0, 0.22, 0.62) : vec3(1.0, 0.70, 0.10)) * 1.5;
    }
    else if (h.m == M_SIGN)    {                                                   // UNDER CONSTRUCTION: a card in signal yellow, warning stripes above and below the words
        vec3 q = h.lp - h.lo, s = h.hi - h.lo;
        bool wall = abs(h.ln.x) > 0.5;                                              // pinned to the right wall's canvas it runs along z; standing on the table, along its own x
        vec2 m = wall ? vec2(h.ln.x > 0.0 ? s.z - q.z : q.z, q.y) : vec2(h.ln.z > 0.0 ? q.x : s.x - q.x, q.y), size = wall ? s.zy : s.xy;   // metres from the reader's left and from the bottom
        alb = vec3(0.80, 0.60, 0.045); spec = 0.22; shin = 40.0;
        if (wall || abs(h.ln.z) > 0.5) {
            const vec3 INK = vec3(0.012, 0.016, 0.014);
            float w = (length(px) + length(py)) * 0.5 + 1e-5, band = size.y * 0.20, pitch = size.y * 0.17;
            float st = abs(fract((m.x + m.y) / pitch) - 0.5) * 2.0;                                       // stripes, leaning
            float stripe = mix(smoothstep(0.5 - 2.0 * w / pitch, 0.5 + 2.0 * w / pitch, st), 0.5, smoothstep(0.25, 0.6, w / pitch));
            float edge = min(min(m.x, size.x - m.x), min(m.y, size.y - m.y));
            alb = mix(alb, INK, stripe * (1.0 - smoothstep(band - w, band + w, min(m.y, size.y - m.y))) * smoothstep(0.0, w, edge - size.y * 0.035));
            float tw = min(size.x * 0.90, (size.y - 2.0 * band) * 0.86 * 3.15);                          // the words: a picture 3.15 times as long as it is tall
            vec2 tq = (m - size * 0.5) / vec2(tw, tw / 3.15) + 0.5;
            if (tq.x > 0.0 && tq.x < 1.0 && tq.y > 0.0 && tq.y < 1.0) {
                vec2 tu = vec2(0.5 + (tq.x - 0.5) * 0.787, (2.0 - tq.y) / 3.0);                            // (the middle 806 of the second row's 1024 dots)
                alb = mix(alb, INK, textureGrad(labelTex, tu, sane(dFdx(tu), 8.0 * w / tw), sane(dFdy(tu), 8.0 * w / tw)).b);
            }
            alb = mix(alb, INK, 1.0 - smoothstep(0.0, w, abs(edge - size.y * 0.035) - size.y * 0.008));  // a line round it
        }
    }
    else if (h.m == M_BOARD)   {                                                   // the contributors' board: dark oak, its lettering laid on in gold leaf
        alb = wood(uv, dx, dy, vec3(0.0190, 0.0092, 0.0044)); spec = 0.10; shin = 60.0;
        if (n.z < -0.5) {
            vec2 f = vec2(BOARD_C.x + BOARD_H.x - p.x, BOARD_C.y + BOARD_H.y - p.y) / (2.0 * BOARD_H) * vec2(1.0, BOARD_V);    // letters run to the reader's right: toward -x on this wall
            vec2 fx = px.xy / (-2.0 * BOARD_H) * vec2(1.0, BOARD_V), fy = py.xy / (-2.0 * BOARD_H) * vec2(1.0, BOARD_V), tx = vec2(1.0 / BOARD_PX.x, 0.0), ty = vec2(0.0, 1.0 / BOARD_PX.y);
            // The letters are in the picture's red, the ruled lines and the border in its green. A line finer than a pixel is bright
            // where it falls on one row of them and faint where it falls between two, and as you move that runs along it as a
            // flicker: so the lines are read a little wider than a pixel, and every place of them gets the same light.
            vec2 v = vec2(textureGrad(boardTex, f, fx, fy).r, textureGrad(boardTex, f, fx * 1.7, fy * 1.7).g);
            float dots = max(length(fx * BOARD_PX), length(fy * BOARD_PX)), far = smoothstep(0.5, 1.0, dots);      // how many of its dots one pixel spans
            vec2 cut = clamp((v - 0.5) / max(1.5 * dots, 0.02) + 0.5, 0.0, 1.0);                           // read from close the picture is enlarged: cut each edge clean again
            v = mix(cut, v, far);
            float ink = max(v.x, v.y), fine = 1.0 - far;                                                   // (what is finer than a pixel, the relief and the grain of the leaf, could only sparkle: left out)
            vec2 g = vec2(textureGrad(boardTex, f + tx, fx, fy).r - textureGrad(boardTex, f - tx, fx, fy).r,
                          textureGrad(boardTex, f + ty, fx, fy).r - textureGrad(boardTex, f - ty, fx, fy).r);
            n = normalize(n + vec3(g, 0.0) * 0.45 * fine);                                                 // the leaf stands a hair proud of the wood: its edges catch the light
            alb = mix(alb, vec3(0.60, 0.40, 0.09) * (1.0 + 0.18 * fine * (2.0 * vnoise(p.xy * 380.0) - 1.0)), ink);            // leaf, not paint: never quite even
            spec = mix(spec, 1.25, ink); shin = mix(shin, 42.0, ink);
        }
    }
    else if (h.m == M_SISAL)   {                                                   // the dartboard: sisal in its twenty beds, wires between them, numbers on a dark ring
        vec2 q = vec2(DART.z - p.z, p.y - DART.y); float w = (length(px) + length(py)) * 0.5 + 1e-5, r = length(q);      // to the right and up, as you face it
        alb = vec3(0.0105, 0.0100, 0.0092); spec = 0.10; shin = 22.0;
        if (h.k < 0.5) {
            float a = atan(q.x, q.y) / 6.28318530 * 20.0 + 0.5, bed = mod(floor(a), 20.0), off = (fract(a) - 0.5);           // which bed, from the 20 round with the clock
            bool even = mod(bed, 2.0) < 0.5;
            vec3 red = vec3(0.300, 0.020, 0.016), green = vec3(0.010, 0.098, 0.034), pale = vec3(0.400, 0.300, 0.165), dark = vec3(0.0125, 0.0118, 0.0110);
            vec3 field = even ? dark : pale, ring = even ? red : green;
            float in3 = smoothstep(0.099 - w, 0.099 + w, r) - smoothstep(0.107 - w, 0.107 + w, r), in2 = smoothstep(0.162 - w, 0.162 + w, r) - smoothstep(0.170 - w, 0.170 + w, r);
            vec3 c = mix(field, ring, clamp(in3 + in2, 0.0, 1.0));
            c = mix(green, c, smoothstep(0.0159 - w, 0.0159 + w, r)); c = mix(red, c, smoothstep(0.00635 - w, 0.00635 + w, r));
            float fine = 1.0 - smoothstep(0.0006, 0.0022, w);
            c *= mix(1.0, 0.72 + 0.56 * vnoise(q * 1500.0), fine) * (0.90 + 0.20 * vnoise(q * 90.0));                          // the ends of the fibres
            float worn = exp(-dot((q - vec2(0.0, 0.103)) * vec2(26.0, 30.0), (q - vec2(0.0, 0.103)) * vec2(26.0, 30.0)));        // where everybody aims
            c *= 1.0 - 0.28 * worn * (0.5 + 0.5 * vnoise(q * 420.0));
            alb = mix(c, alb, smoothstep(0.170 - w, 0.170 + w, r));
            // the wires, as wide as they are, or as faint as they get
            float wide = 0.0007, soft = max(w, 0.0004);
            float dr = min(min(min(abs(r - 0.099), abs(r - 0.107)), min(abs(r - 0.162), abs(r - 0.170))), min(abs(r - 0.0159), abs(r - 0.00635)));
            float da = r > 0.0159 && r < 0.170 ? (0.5 - abs(off)) * 0.314159 * r : 1.0, dd = min(dr, da);
            float wire = (1.0 - smoothstep(wide, wide + soft, dd)) * min(1.0, 2.0 * wide / soft);
            // the numbers, bent out of wire too: out of the picture the contributors' board has its letters from
            vec2 nq = vec2(q.x + DART_R, DART_R - q.y) / (2.0 * DART_R);
            if (r > 0.172 && r < 0.222) { vec2 f = nq * DART_NUM.zw + DART_NUM.xy, sc = DART_NUM.zw / (2.0 * DART_R);
                float v = textureGrad(boardTex, f, vec2(-px.z, -px.y) * sc, vec2(-py.z, -py.y) * sc).b; wire = max(wire, 0.92 * v); }
            wire = max(wire, (1.0 - smoothstep(0.0010, 0.0010 + soft, abs(r - 0.2225))) * min(1.0, 0.002 / soft));
            alb = mix(alb, vec3(0.46, 0.44, 0.40), wire); spec = mix(spec, 1.1, wire); shin = mix(shin, 60.0, wire);
            // each dart's shadow runs down from where it stands in the board
            for (int i = 0; i < 3; i++) {
                vec4 d = i == 0 ? dart0 : i == 1 ? dart1 : dart2;
                if (d.y <= 0.0 || d.x > DART.x + 0.05) continue;
                float gap = max(d.x - DART.x, 0.0); vec2 e = vec2(p.z - d.z, d.y - p.y - gap * 2.2) / vec2(1.0, 1.0); float dn = clamp(e.y, 0.0, 0.070);
                alb *= 1.0 - (0.62 - 5.0 * dn) * (1.0 - smoothstep(0.0012 + 0.02 * dn, 0.0042 + 0.07 * dn, length(vec2(e.x, e.y - dn))));
            }
        }
    }
    else if (h.m == M_SLATE)   {                                                   // the slates in its doors, and what is chalked on them
        float w = (length(px) + length(py)) * 0.5 + 1e-5, smear = vnoise(p.zy * vec2(9.0, 26.0)) * vnoise(p.zy * 5.0 + 3.0);
        alb = vec3(0.0125, 0.0150, 0.0145) * (0.85 + 0.3 * vnoise(p.zy * 60.0)) + vec3(0.016) * smear; spec = 0.08; shin = 18.0;
        if (h.ln.x > 0.5) {
            vec2 lo = vec2(h.lo.z, h.lo.y) + 0.022, size = vec2(DOOR_W, 2.0 * DART_H) - 0.044, f = vec2(1.0 - (p.z - lo.x) / size.x, 1.0 - (p.y - lo.y) / size.y);
            vec4 at = h.k < 0.5 ? DART_YOURS : DART_THEIRS; vec2 sc = at.zw / size;
            if (f.x > 0.0 && f.x < 1.0 && f.y > 0.0 && f.y < 1.0) {
                float v = textureGrad(boardTex, at.xy + f * at.zw, vec2(-px.z, -px.y) * sc, vec2(-py.z, -py.y) * sc).b;
                v *= mix(1.0, 0.45 + 0.85 * smoothstep(0.25, 0.70, vnoise(p.zy * 900.0)), 1.0 - smoothstep(0.0008, 0.0030, w));      // chalk skips on the grain of the slate
                alb = mix(alb, vec3(0.62, 0.60, 0.54), clamp(v, 0.0, 1.0) * 0.92);
            }
        }
    }
    else if (h.m == M_CHALK)   { alb = vec3(0.62, 0.60, 0.55); spec = 0.05; shin = 12.0; }
    else if (h.m == M_DART)    {                                                   // a dart: steel point, knurled brass barrel, black shaft, flights
        float k = mod(h.k, 10.0); bool theirs = h.k > 9.5;
        if (k < 0.5) { alb = vec3(0.32); spec = 1.4; shin = 90.0; }
        else if (k < 1.5) { float w = length(px) + length(py); alb = vec3(0.34, 0.225, 0.080) * (h.lo.x > 0.048 && h.lo.x < 0.076 ? mix(0.55 + 0.45 * step(0.35, fract(h.lo.x * 700.0)), 0.84, smoothstep(0.0003, 0.0012, w)) : 1.0); spec = 1.3; shin = 60.0; }
        else if (k < 2.5) { alb = vec3(0.012); spec = 0.5; shin = 60.0; }
        else {
            alb = theirs ? vec3(0.225, 0.035, 0.135) : vec3(0.950, 0.720, 0.045); spec = 0.35; shin = 50.0;       // yours yellow, hers plum
            emit = alb * 0.030; alb *= 0.80 + 0.20 * smoothstep(0.0, 0.004, min(0.157 - h.lo.x, h.lo.x - 0.112));
        }
    }
    else if (h.m == M_BALL)    {                                                   // the mirror ball: rings of small flat mirrors, each holding one piece of the room
        float ring, cell, nk, latc, lonc;
        vec2 e = abs(ballMirror(n, ring, cell, nk, latc, lonc)) / vec2(6.2832 / nk * cos(latc) + 1e-4, BALL_DL) * 2.0;   // 0 in the middle of a mirror, 1 at its edge
        float a = lonc - ring * 0.37, cs = cos(spin), sn = sin(spin);
        vec3 ml = vec3(cos(latc) * cos(a), sin(latc), cos(latc) * sin(a));
        vec3 r = reflect(rd, normalize(vec3(cs * ml.x - sn * ml.z, ml.y, sn * ml.x + cs * ml.z)));   // the look, thrown off that mirror
        vec3 env = mix(vec3(0.034, 0.021, 0.012), vec3(0.012, 0.010, 0.009), smoothstep(-0.3, 0.5, r.y));     // the floor below it, the ceiling above
        env += DIM * (LC0 * 5.0 * pow(max(dot(r, normalize(LP0 - BALL)), 0.0), 90.0) + LC1 * 2.4 * pow(max(dot(r, normalize(LP1 - BALL)), 0.0), 120.0)
                    + LC2 * 2.2 * pow(max(dot(r, normalize(LP2 - BALL)), 0.0), 120.0));                   // the lamps,
        env += MOON_C * 0.12 * pow(max(dot(r, normalize(vec3(-0.675, 2.05, Z0) - BALL)), 0.0), 14.0)       // the window,
             + LC3 * 0.10 * pow(max(dot(r, normalize(LP3 - BALL)), 0.0), 40.0);                            // the screens,
        env += party * 3.2 * (PINC0 * pow(max(dot(r, normalize(PIN0 - BALL)), 0.0), 50.0) + PINC1 * pow(max(dot(r, normalize(PIN1 - BALL)), 0.0), 50.0)
                            + PINC2 * pow(max(dot(r, normalize(PIN2 - BALL)), 0.0), 50.0));                // and its own three lamps
        float w = (length(px) + length(py)) / (BALL_R * BALL_DL);                               // one pixel, in mirrors
        float grout = mix(smoothstep(0.78, 0.92, max(e.x, e.y)), 0.26, smoothstep(0.15, 0.6, w));
        alb = vec3(0.035); spec = 0.5; shin = 120.0;
        emit = env * (1.0 - 0.8 * grout) * (0.72 + 0.28 * hash1(vec2(ring * 3.0, mod(cell, nk))));
    }
    else if (h.m == M_PIN)     {                                                   // a small black lamp under a beam, turned to face the ball; its lens lights when the party is on
        alb = vec3(0.012); spec = 0.35; shin = 50.0;
        float face = dot(n, normalize(BALL - h.lo));
        if (face > 0.80) {
            alb = vec3(0.02, 0.022, 0.025); spec = 1.0; shin = 200.0;
            emit = (h.lo.x < -0.1 ? PINC0 : (h.lo.x > 0.1 ? PINC1 : PINC2)) * party * 3.0 * smoothstep(0.80, 0.86, face);
        }
    }
    else if (h.m == M_SIGNAL)  { alb = vec3(0.10, 0.07, 0.01); spec = 0.8; shin = 80.0;
                                 emit = vec3(0.012, 0.009, 0.002); }
    else if (h.m == M_BOOK) {
        float seed = fract(h.k), lying = step(2.0, h.k);
#ifndef BAKE
        bool mine = h.k < 0.0;                                                     // a book of the reader's own: h.k is the number of its label (from 0), below nought, and what its look is chosen by
        float dots = h.o == 4 ? RB_DOTS : 0.5 * RB_DOTS;                           // (in the large bookcases the labels are half as fine)
        if (mine) seed = (floor(seed * 256.0) + 0.5) / 256.0;                      // (the same look wherever on the board it stands)
#endif
        vec3 lp = h.lp - h.lo, sz = h.hi - h.lo, bn = h.ln;                        // in the bookcase's own frame
        vec2 ur = SPINE[int(floor(hash1(vec2(seed, 9.1)) * 23.999))];
        float tint = 0.78 + 0.3 * hash1(vec2(seed, 4.4));
        vec3 cov = srgb(textureLod(spinesTex, vec2((ur.x + ur.y) * 0.5, 0.5), 7.0).rgb) * tint * 0.5;   // the cover: the spine's colour, duller
        if (bn.x > 0.5) {                                                           // the spine, facing the room
            float v = lying > 0.5 ? lp.z / sz.z : lp.y / sz.y;                      // along the spine
            float w = lying > 0.5 ? lp.y / sz.y : lp.z / sz.z;                      // across it
            if (hash1(vec2(seed, 11.7)) > 0.5) w = 1.0 - w;
            float du = (ur.y - ur.x) / (lying > 0.5 ? sz.y : sz.z) / 3.0, dv = 0.98 / (lying > 0.5 ? sz.z : sz.y) / 3.0;
            vec2 gx = lying > 0.5 ? vec2(dx.y * du, dx.x * dv) : vec2(dx.x * du, dx.y * dv);
            vec2 gy = lying > 0.5 ? vec2(dy.y * du, dy.x * dv) : vec2(dy.x * du, dy.y * dv);
            vec3 sc = textureGrad(spinesTex, vec2(mix(ur.x, ur.y, w), 0.99 - 0.98 * v), gx, gy).rgb;
            float gold = smoothstep(0.42, 0.62, dot(sc, vec3(0.3, 0.5, 0.2))) * smoothstep(0.10, 0.24, sc.r - sc.b);
            alb = srgb(sc);
            alb = mix(vec3(dot(alb, vec3(0.3, 0.5, 0.2))), alb, 0.82) * tint * 0.78;   // under warm light they read redder: calm them
            spec = 0.10 + 0.9 * gold; shin = 30.0 + 60.0 * gold;
            float across = (w - 0.5) * 1.3;                                         // spines are round
            n = normalize(vec3(1.0, lying > 0.5 ? across : 0.0, lying > 0.5 ? 0.0 : across));
            if (h.o == 4) n = toWorld(n, READ_C, READ_S);                          // the small bookcase is turned
            if (h.o == 9) n = toWorld(n, HATCH_C, HATCH_S);                        // and so is the hatch
#ifndef BAKE
            if (mine && h.k > -1000.0) {
                // Its title, on a label down the spine: in the middle of it, as long as the book
                // allows (16 cm at most) and 3 mm short of each side. It reads from the head down, the
                // letters' heads to the right (toward -z here), as on any English spine.
                vec2 size = vec2(min(0.160, sz.y - 0.050), sz.z - 0.006), on = vec2(0.5 * (sz.y + size.x) - lp.y, lp.z - 0.003);
                vec2 gx = vec2(-dx.y, dx.x) * (dots / 3.0), gy = vec2(-dy.y, dy.x) * (dots / 3.0);
                float least = 0.5 * h.t * (length(rdx) + length(rdy)) * dots;       // a pixel is never smaller than this on the label (at a book's edge the slopes above are not known)
                if (dot(gx, gx) < 0.25 * least * least) gx = vec2(0.0, least);
                if (dot(gy, gy) < 0.25 * least * least) gy = vec2(least, 0.0);
                float reach = (abs(gx.x) + abs(gy.x) + abs(gx.y) + abs(gy.y)) / dots;
                if (on.x > -reach && on.y > -reach && on.x < size.x + reach && on.y < size.y + reach) {
                    float slot = -1.0 - floor(h.k);
                    vec2 from = h.o == 4 ? vec2(mod(slot, 4.0) * 512.0 + 16.0, floor(slot / 4.0) * 141.0 + 71.0) : vec2(mod(slot, 8.0) * 256.0 + 8.0, floor(slot / 8.0) * 56.0 + 2118.0);
                    vec4 t = spineLabel(from + clamp(on, vec2(-0.002), size + 0.002) * dots, gx, gy);   // premultiplied: clear where the leather shows
                    alb = mix(alb, srgb(clamp(t.rgb / max(t.a, 1e-3), 0.0, 1.0)), t.a);
                    spec = mix(spec, 0.07, t.a); shin = mix(shin, 26.0, t.a);
                }
            }
#endif
        } else if ((lying < 0.5 && bn.y > 0.5) || (lying > 0.5 && abs(bn.z) > 0.5)) { // the page edges
            float e = lying > 0.5 ? min(lp.y, sz.y - lp.y) : min(lp.z, sz.z - lp.z);
            alb = e < 0.0025 ? cov : vec3(0.26, 0.22, 0.15) * (0.85 + 0.15 * vnoise(h.lp.zx * 400.0));
        } else alb = cov * 0.9;
#ifndef BAKE
        if (mine && h.o == 4) alb *= mix(0.66, 1.0, smoothstep(0.0, 0.020, lp.y));             // and at its foot, where it meets the board, less light gets in
#endif
        if (h.o == 4 && h.lp.y < 0.61) {                                           // in the reading bookcase: the board above shades them
            float top = h.lp.y > 0.36 ? 0.612 : 0.34;
            alb *= mix(0.45, 1.0, smoothstep(0.0, 0.16, top - h.lp.y)) * mix(0.55, 1.0, smoothstep(-0.115, 0.13, h.lp.x));
        }
    }
    else if (h.m == M_LEATHER) {                                                   // the armchair: old oxblood hide, in the chair's own frame
        alb = tile(leatherTex, uv, dx, dy) * vec3(0.40, 0.62, 0.80); spec = 0.30; shin = 26.0;
        vec3 lq = h.lp, ln = h.ln;
        if (h.k > 1.5 && h.k < 2.5 && ln.z > 0.9) {                                // the back is buttoned: each pillow pulled in at its corners
            vec2 bq = vec2(lq.x / 0.085, (lq.y - 0.455) / 0.14);
            float bs = 0.5 * (bq.x + bq.y), bt = 0.5 * (bq.y - bq.x);                // across the diamonds, both ways
            vec2 fs = vec2(fract(bs), fract(bt)), sn = sin(3.14159 * fs), cs = cos(3.14159 * fs);
            float puff = sn.x * sn.y;
            float field = smoothstep(0.31, 0.26, abs(lq.x)) * smoothstep(0.40, 0.45, lq.y) * smoothstep(0.96, 0.91, lq.y);
            vec2 gs = 1.5708 * vec2(cs.x * sn.y, sn.x * cs.y) / sqrt(max(puff, 0.03));
            ln = normalize(ln / ln.z + vec3(-vec2((gs.x - gs.y) / 0.17, (gs.x + gs.y) / 0.28) * 0.011 * field, 0.0));   // (on the round of its edge as well: the light runs on over it without a step)
            alb *= mix(1.0, mix(0.40, 1.10, smoothstep(0.0, 0.5, puff)), field);     // dark in the folds, worn pale on the crowns
            vec2 rs = vec2(bs - floor(bs + 0.5), bt - floor(bt + 0.5)), bo = vec2((rs.x - rs.y) * 0.085, (rs.x + rs.y) * 0.14);
            if (length(bo) < 0.0115 && field > 0.5) { alb *= 0.8; ln = normalize(vec3(bo, 0.010)); spec = 0.55; shin = 50.0; }   // the button
            n = toWorld(ln, CHAIR_C, CHAIR_S);
        }
        else if (h.k > 0.5 && h.k < 1.5) {                                         // the seat cushion: a piped seam round it, the middle sat pale
            alb *= 1.0 - 0.5 * smoothstep(0.04, 0.0, abs(ln.y - 0.72));
            if (ln.y > 0.9) alb *= 1.0 + 0.22 * smoothstep(0.26, 0.0, length(lq.xz - vec2(0.0, 0.08)));
        }
        else if (h.k > 3.5) alb *= 1.0 + 0.30 * smoothstep(0.35, 0.95, ln.y) * (0.5 + fbm(lq.xz * 9.0));      // the arms' rolls: worn where hands rest
        if (ln.z > 0.9 && (h.k < 0.5 || (h.k > 2.5 && h.k < 3.5))) {                // brass nails: up both edges of each arm's front, along the foot of the base
            vec2 nd = h.k < 0.5 ? vec2((fract(lq.x / 0.022) - 0.5) * 0.022, lq.y - 0.137)
                                : vec2(abs(abs(lq.x) - 0.40) - 0.026, (fract(lq.y / 0.022) - 0.5) * 0.022);
            bool on = h.k < 0.5 ? abs(lq.x) < 0.30 : (lq.y > 0.165 && lq.y < 0.475);
            if (on && length(nd) < 0.0050) {
                alb = vec3(0.105, 0.070, 0.026); spec = 1.3; shin = 70.0;
                n = toWorld(normalize(vec3(nd, 0.0045)), CHAIR_C, CHAIR_S);
            } else if (on) alb *= 1.0 - 0.35 * smoothstep(0.009, 0.005, length(nd));   // the hide dimpled round each one
        }
    }
    else if (h.m == M_BRASS)   {                                                   // old brass: dark, and bright only where it mirrors the lamps
        vec3 rf = reflect(rd, n);
        alb = vec3(0.10, 0.066, 0.024); spec = 1.5; shin = 90.0;
        emit = mix(vec3(0.010, 0.007, 0.004), vec3(0.20, 0.125, 0.05), smoothstep(-0.5, 0.9, rf.y)) * (0.55 + 0.45 * sin(rf.x * 7.0 + rf.z * 5.0));
        if (n.y < -0.5 && h.o != 9 && h.o < 20) emit = ((p.z < Z0 + 0.2 && p.y > PIC_C.y) || p.z > Z1 - 0.2) ? vec3(0.17, 0.095, 0.036) : vec3(1.3, 0.75, 0.30);   // looking up into a shade: the lit inside (the picture light's is small and dim)
        if (h.o > 19 && h.k > 5.5) {                                                // no brass: a cord or a cable of the cable boxes, in woven cloth
            alb = h.k < 6.5 ? vec3(0.30, 0.225, 0.135) : h.k < 7.5 ? vec3(0.175, 0.026, 0.018) : h.k < 8.5 ? vec3(0.030, 0.090, 0.078) : h.k < 9.5 ? vec3(0.380, 0.215, 0.020) : vec3(0.014, 0.013, 0.012);
            vec3 lp = h.o == 20 ? p : h.lp;
            alb *= 0.8 + 0.2 * sin((lp.y + lp.z) * 1500.0) * sin((lp.y - lp.z) * 1500.0 + lp.x * 900.0) * smoothstep(1.6, 0.5, h.t); spec = 0.04; shin = 12.0; emit = vec3(0.0);
        }
    }
    else if (h.m == M_BULB)    { emit = vec3(6.0, 4.6, 3.0); }
    else if (h.m == M_SHADE)   {                                                   // the reading lamp's cloth shade, lit from inside: brightest low down, by the bulb
        alb = vec3(0.16, 0.12, 0.08);
        float weave = 1.0 - 0.10 * (1.0 - smoothstep(0.0006, 0.002, max(length(px), length(py)))) * step(0.5, fract(p.y * 900.0));
        emit = vec3(0.30, 0.15, 0.052) * (n.y == 0.0 ? mix(1.55, 0.62, smoothstep(1.44, 1.66, p.y)) * weave : 0.2);
    }
    else if (h.m == M_GLASS)   { alb = vec3(0.0); spec = 1.3; shin = 160.0; emit = vec3(0.070, 0.078, 0.080) * pow(1.0 - abs(dot(n, rd)), 2.0) + vec3(0.012, 0.014, 0.014); }   // only its glints; main() adds what is behind it
    else if (h.m == M_SMALLFRAME) {                                                   // a small gilt frame, its picture filling it
        alb = vec3(0.150, 0.095, 0.036); spec = 0.35; shin = 30.0;                  // its sides and back: the same gold, rubbed and in the dark
        if (h.ln.z > 0.5) {
            vec2 m = vec2(abs(h.lp.x), abs(h.lp.y - 0.127));                          // from the middle of the frame
            float fr = max(m.x - 0.084, m.y - 0.111);                                  // above 0: the frame's moulding
            float mw = max(length(px), length(py)) + 1e-5;                            // a pixel, in metres
            if (fr > 0.0) {                                                            // 16 mm of it: a fillet by the glass, a hollow, a round, and the outer edge
                float upright = step(m.y - 0.111, m.x - 0.084);                       // the side pieces; they meet the others in a mitre
                vec2 out2 = mix(vec2(0.0, sign(h.lp.y - 0.127)), vec2(sign(h.lp.x), 0.0), upright);
                float along = mix(h.lp.x, h.lp.y, upright), f = fr / 0.016;
                float tilt = f < 0.17 ? -0.75 : f < 0.52 ? mix(-0.70, 0.35, (f - 0.17) / 0.35) * -1.0 : f < 0.90 ? mix(-0.85, 0.85, (f - 0.52) / 0.38) : 1.1;
                float near = smoothstep(0.0035, 0.0012, mw);                          // (from across the room it is one piece of gold)
                n = normalize(n + toWorld(vec3(out2 * tilt * mix(0.35, 0.8, near), 0.0), SFRAME_C, SFRAME_S));
                float worn = vnoise(vec2(along * 260.0, fr * 900.0) + upright * 31.0), old = vnoise(vec2(along * 42.0, fr * 120.0) + upright * 7.0);
                alb = vec3(0.300, 0.190, 0.058) * (0.78 + 0.34 * old);
                alb = mix(alb, vec3(0.190, 0.060, 0.026), 0.45 * smoothstep(0.76, 0.92, worn) * smoothstep(0.35, 0.75, f) * near);       // the red ground shows where hands have been
                float groove = max(cover(abs(f - 0.17) * 0.016 - 0.00045, mw), cover(abs(f - 0.52) * 0.016 - 0.00045, mw));
                alb *= 1.0 - 0.70 * groove;                                             // dust in the grooves
                alb *= 1.0 - 0.55 * cover(abs((m.x - 0.084) - (m.y - 0.111)) * 0.7071 - 0.00025, mw);                                      // the mitred corners
                alb *= 0.12 + 0.88 * smoothstep(0.0, 0.0020, fr);                       // the fillet drops to the glass: dark there, and so is the picture's own edge
                spec = (1.0 - 0.7 * groove) * smoothstep(0.0004, 0.0024, fr); shin = 46.0;
            }
            else {                                                                          // the picture in the frame
                vec2 q = vec2(h.lp.x, h.lp.y - 0.127) / 0.111;
                vec3 col = sframePicture(q, mw / 0.111 * 0.75);
                col *= 1.0 - 0.16 * smoothstep(0.65, 1.30, length(m / vec2(0.084, 0.111)));
                col *= 1.0 - 0.72 * smoothstep(0.0032, 0.0, -fr);
                alb = srgb(col) * 0.80 * (0.95 + 0.10 * fbm(h.lp.xy * 60.0));
                spec = 0.6; shin = 220.0;                                               // under glass
            }
        }
    }
    else if (h.m == M_BOOM)    {                                                   // the cassette player: a black case, a brushed aluminium face
        vec3 q = h.lp;                                                             // in its own frame: x along it, y up from the table, z out of its face
        float w = max(length(px), length(py)) + 1e-5;                    // a pixel, in metres
        alb = vec3(0.017, 0.017, 0.019) * (0.8 + 0.4 * vnoise(q.xy * 1400.0 + q.z * 900.0)); spec = 0.22; shin = 26.0;      // grained black plastic
        if (h.ln.z > 0.5) {
            vec2 f = q.xy;
            float m = cover(rectD(f, vec2(0.0, 0.1865), vec2(0.189, 0.0205)), w);                 // the strip across the top: brushed along its length
            alb = mix(alb, vec3(0.21, 0.21, 0.20) * (0.80 + 0.40 * vnoise(vec2(f.x * 70.0, f.y * 4000.0))), m); spec = mix(spec, 0.9, m); shin = mix(shin, 55.0, m);
            m = cover(abs(f.y - 0.1630) - 0.0006, w) * step(abs(f.x), 0.189);                     // a bright line under it
            alb = mix(alb, vec3(0.30), m); spec = mix(spec, 1.5, m);
            m = cover(rectD(f, vec2(0.0, 0.0265), vec2(0.040, 0.0042)), w);                       // and a small plate under the door
            alb = mix(alb, vec3(0.19, 0.19, 0.18) * (0.80 + 0.40 * vnoise(vec2(f.x * 70.0, f.y * 4000.0))), m); spec = mix(spec, 0.9, m);
            float d = rectD(f, vec2(-0.053, 0.187), vec2(0.115, 0.0145));                         // the tuning scale, behind glass
            if (d < w) {
                m = cover(d, w);
                vec3 c = vec3(0.010, 0.011, 0.012);
                float band = cover(abs(f.y - 0.187) - 0.0068, w) * step(abs(f.x + 0.053), 0.110);
                float tx = (f.x + 0.163) / 0.0044, ti = floor(tx + 0.5);                          // a mark every 4.4 mm, a long one every fifth
                float tick = cover(abs(tx - ti) * 0.0044 - 0.00035, w) * step(mod(ti, 5.0) < 0.5 ? 0.1815 : 0.1870, f.y) * smoothstep(0.0024, 0.0009, w);
                c = mix(c, mix(vec3(0.40, 0.36, 0.26), vec3(0.03), tick * 0.85), band);
                vec3 e = band * vec3(0.060, 0.040, 0.013) * (1.0 - tick);                         // lit from behind
                float nd = cover(abs(f.x + 0.021) - 0.0006, w);                                   // the needle
                c = mix(c, vec3(0.50, 0.03, 0.02), nd); e = mix(e, vec3(0.10, 0.004, 0.003), nd);
                alb = mix(alb, c, m); emit += e * m; spec = mix(spec, 1.2, m); shin = mix(shin, 200.0, m);
            }
            vec2 sc = vec2(f.x < 0.0 ? -0.128 : 0.128, 0.087);                                    // a speaker either side
            float r = length(f - sc);
            if (r < 0.0705 + w) {
                if (r > 0.0640) {                                                                 // its bright ring, rounded over
                    m = cover(max(r - 0.0705, 0.0640 - r), w);
                    alb = mix(alb, vec3(0.26), m); spec = mix(spec, 1.7, m); shin = mix(shin, 90.0, m);
                    n = normalize(n + toWorld(vec3((f - sc) / r, 0.0), BOOM_C, BOOM_S) * ((r - 0.06725) / 0.00325) * 0.7 * m);
                } else {                                                                          // steel punched with holes; faintly, the cone behind
                    vec2 g = f / 0.0036; float row = floor(g.y / 0.866 + 0.5), odd = 0.5 * mod(row, 2.0);
                    float hd = (length(g - vec2(floor(g.x - odd + 0.5) + odd, row * 0.866)) - 0.31) * 0.0036;
                    float hole = mix(cover(hd, w), 0.35, clamp(w / 0.0016 - 0.4, 0.0, 1.0));      // from far off the holes run together
                    vec3 behind = vec3(0.004) + vec3(0.010, 0.009, 0.008) * smoothstep(0.020, 0.015, r) + vec3(0.006) * smoothstep(0.004, 0.0, abs(r - 0.050));
                    alb = mix(vec3(0.030, 0.030, 0.032), behind, hole) * (1.0 - 0.5 * smoothstep(0.054, 0.064, r)); spec = mix(0.6, 0.05, hole); shin = 50.0;
                }
            }
            d = rectD(f, vec2(0.0, 0.082), vec2(0.058, 0.040));                                   // the cassette door: a bright frame, a smoked window
            if (d < w) {
                m = cover(d, w);
                float win = cover(rectD(f, vec2(0.0, 0.082), vec2(0.055, 0.037)), w);
                vec3 t = vec3(0.008, 0.008, 0.009);                                               // behind the window: the cassette
                t = mix(t, vec3(0.026, 0.026, 0.028), cover(rectD(f, vec2(0.0, 0.081), vec2(0.050, 0.032)), w));
                vec3 paper = f.y < 0.0715 ? vec3(0.20, 0.05, 0.02) : vec3(0.26, 0.24, 0.19);      // its label, a rust band along the foot
                float wr = min(abs(f.y - 0.1045 - 0.0007 * sin(f.x * 1700.0) * sin(f.x * 610.0)),          // two lines in pencil
                               abs(f.y - 0.0985 - 0.0007 * sin(f.x * 1500.0 + 2.0) * sin(f.x * 530.0)) + step(0.012, f.x));
                paper = mix(paper, vec3(0.02, 0.025, 0.06), cover(wr - 0.00045, w) * step(abs(f.x + 0.004), 0.036) * smoothstep(0.0016, 0.0006, w));
                t = mix(t, paper, cover(rectD(f, vec2(0.0, 0.088), vec2(0.045, 0.021)), w));
                vec3 reel = vec3(0.005);                                                          // the window on the reels: more tape on the left one
                vec2 r1 = f - vec2(-0.0213, 0.0835), r2 = f - vec2(0.0213, 0.0835), rr = length(r1) < length(r2) ? r1 : r2;
                reel = mix(reel, vec3(0.045, 0.028, 0.018), max(cover(length(r1) - 0.0135, w), cover(length(r2) - 0.0085, w)));
                reel = mix(reel, vec3(0.30, 0.30, 0.28), cover(length(rr) - 0.0050, w) * (0.55 + 0.45 * step(0.0, sin((atan(rr.y, rr.x) + spin * 5.0) * 6.0))) * step(0.0022, length(rr)));
                t = mix(t, reel, cover(rectD(f, vec2(0.0, 0.0835), vec2(0.030, 0.0075)), w));
                alb = mix(alb, mix(vec3(0.24), t, win), m); spec = mix(spec, mix(1.6, 1.1, win), m); shin = mix(shin, mix(90.0, 180.0, win), m);
            }
            vec2 mc = vec2(f.x < 0.0 ? -0.026 : 0.026, 0.1425);                                   // two meters, lit from behind, their needles at rest
            d = rectD(f, mc, vec2(0.021, 0.0105));
            if (d < w) {
                m = cover(d, w);
                float face = cover(d + 0.0014, w);
                vec2 pv = f - vec2(mc.x, mc.y - 0.017);                                           // from the needle's pivot, below the window
                float ang = atan(pv.x, pv.y), rad = length(pv);
                vec3 dial = vec3(0.42, 0.37, 0.25);
                dial = mix(dial, ang > 0.38 ? vec3(0.45, 0.04, 0.02) : vec3(0.03), cover(abs(rad - 0.0205) - 0.00035, w) * step(abs(ang), 0.82));
                float ta = ang / 0.164;
                dial = mix(dial, vec3(0.03), cover(abs(ta - floor(ta + 0.5)) * 0.164 * rad - 0.0003, w) * step(abs(rad - 0.0222), 0.0017) * step(abs(ang), 0.86));
                float na = (mc.x > 0.0 ? -0.57 : -0.62)                                              // with the party on they jump to the music
                         + party * clamp(0.66 + 0.36 * sin(time * 12.566 + mc.x * 30.0) * sin(time * 2.9) + 0.22 * sin(time * 7.1 + mc.x * 60.0), 0.0, 1.22);
                dial = mix(dial, vec3(0.02), cover(segD(pv, vec2(0.0), vec2(sin(na), cos(na)) * 0.0245) - 0.00035, w));
                alb = mix(alb, mix(vec3(0.008), dial, face), m); emit += face * m * vec3(0.16, 0.10, 0.03); spec = mix(spec, 1.0, m); shin = mix(shin, 160.0, m);
            }
            m = cover(length(f - vec2(0.0, 0.1425)) - 0.0019, w);                                 // a small lamp between them: it is on
            alb = mix(alb, vec3(0.30, 0.20, 0.02), m); emit += vec3(1.0, 0.72, 0.10) * 1.3 * m;
            m = cover(abs(length(f - vec2(-0.176, 0.028)) - 0.0050) - 0.0013, w);                 // the socket the headphones go in
            alb = mix(alb, vec3(0.26), m); spec = mix(spec, 1.6, m);
        } else if (h.ln.y > 0.5) alb *= 1.0 - 0.6 * cover(rectD(q.xz, vec2(0.0, 0.028), vec2(0.086, 0.020)), w);      // the well the keys sit in
    }
    else if (h.m == M_BRIGHT)  {                                                   // the player's bright metal
        alb = vec3(0.20, 0.20, 0.19); spec = 1.1; shin = 60.0;
        if (h.k < 9.5) {                                                           // keys: brushed caps; the one that records has a red spot
            alb *= 0.82 + 0.36 * vnoise(vec2(h.lp.x * 3000.0, h.lp.z * 90.0));
            if (h.ln.y > 0.5 && h.k < 0.5 && length(h.lp.xz - (h.lo.xz + h.hi.xz) * 0.5 - vec2(0.0, 0.004)) < 0.0030) { alb = vec3(0.45, 0.03, 0.02); spec = 0.4; }
        } else if (h.k < 19.5) {                                                   // knobs: a milled edge, a turned face with a mark
            vec2 a = h.lp.xy - h.lo.xy; float ang = atan(a.y, a.x);
            if (h.ln.z > 0.5) { alb *= 0.9 + 0.1 * sin(length(a) * 5200.0); if (abs(ang - (h.k < 10.5 ? 2.2 : 0.7)) < 0.10 && length(a) > 0.0045) alb = vec3(0.02); }
            else alb *= 0.55 + 0.6 * step(0.5, fract(ang * 9.5));
        } else if (h.k > 29.5) { alb = vec3(0.065); spec = 0.9; shin = 110.0; }    // the aerial: chrome, seen mostly as what it mirrors
    }
    else if (h.m == M_PHONES)  {                                                   // headphones: sprung steel, black cups with a turned cap, leather pads
        float w = max(length(px), length(py)) + 1e-5;
        vec3 hide = vec3(0.040, 0.020, 0.013) * (0.75 + 0.5 * vnoise(h.lp.xz * 700.0 + h.lp.y * 500.0));
        if (h.k > 1.5) {                                                           // the cushion inside the band
            alb = hide; spec = 0.28; shin = 30.0;
            n = normalize(n + vec3(0.0, (h.lp.y - h.lo.y - 0.013) / 0.013 * 0.7, 0.0));
        } else if (h.k > 0.5) {                                                    // the band: wrapped in hide over the top, bare steel where it slides into the cups
            float a = atan(h.lp.x - h.lo.x, h.lp.z - h.lo.z), y = h.lp.y - h.lo.y;
            if (abs(a) < 1.05) { alb = hide * 0.75 * (1.0 - 0.4 * step(abs(abs(y - 0.014) - 0.0105), 0.0007)); spec = 0.3; shin = 35.0; }     // a line of stitching near each edge
            else { alb = vec3(0.085, 0.085, 0.082) * (0.85 + 0.3 * vnoise(vec2(y * 2600.0, a * 6.0))); spec = 1.3; shin = 80.0; }
        } else {
            float rr = length(h.lp.xz - h.lo.xz), y = h.lp.y - h.lo.y;             // from the cylinder's axis, and up from its foot
            vec3 away = toWorld(vec3(h.lp.x - h.lo.x, 0.0, h.lp.z - h.lo.z) / max(rr, 1e-4), PHONES_C, PHONES_S);
            if (h.hi.x - h.lo.x > 0.042) {                                         // a pad: soft hide, rounded over
                alb = hide; spec = 0.28; shin = 30.0;
                if (h.ln.y < 0.5) n = normalize(n + vec3(0.0, (y - 0.008) / 0.008 * 0.8, 0.0));
                else if (rr > 0.021) { n = normalize(n + away * ((rr - 0.0325) / 0.0115) * 0.9); alb *= 1.0 - 0.55 * smoothstep(0.027, 0.021, rr); }   // its face: a ring of hide,
                else { alb = vec3(0.009, 0.009, 0.010); spec = 0.04; }             // and the cloth over the speaker, sunk in the middle
            } else if (h.ln.y > 0.5) {                                             // the cap, face up: dark turned metal, a ring of signal yellow
                alb = vec3(0.016); spec = 0.35; shin = 40.0;
                float m = cover(rr - 0.0300, w);
                alb = mix(alb, vec3(0.070, 0.070, 0.074) * (0.85 + 0.25 * sin(rr * 9000.0) * smoothstep(0.0005, 0.00015, w)), m); spec = mix(spec, 1.3, m); shin = mix(shin, 80.0, m);
                alb = mix(alb, vec3(0.80, 0.52, 0.03), cover(abs(rr - 0.0335) - 0.0009, w));
                alb = mix(alb, vec3(0.025), cover(abs(rr - 0.0070) - 0.0005, w));
            } else { alb = vec3(0.017); spec = 0.4; shin = 50.0; }
        }
    }
    else if (h.m == M_TAPE)    {                                                   // a cassette in its case: clear plastic over a paper card
        float w = max(length(px), length(py)) + 1e-5;
        float seed = hash1(vec2(h.k * 1.731, 4.17));
        vec3 card = seed < 0.20 ? vec3(0.30, 0.075, 0.03) : seed < 0.38 ? vec3(0.085, 0.12, 0.06) : seed < 0.52 ? vec3(0.15, 0.05, 0.10) : seed < 0.68 ? vec3(0.36, 0.26, 0.15)
                  : seed < 0.80 ? vec3(0.09, 0.12, 0.15) : seed < 0.92 ? vec3(0.46, 0.44, 0.36) : vec3(0.74, 0.48, 0.03);
        vec3 q = h.lp - (h.lo + h.hi) * 0.5;
        alb = vec3(0.022, 0.024, 0.026); spec = 1.0; shin = 150.0;                 // the case's clear edge, dark against what is behind it
        if (h.ln.z > 0.5) {                                                        // its spine: the card's colour, a white field, a title in pencil
            float m = cover(rectD(q.xy, vec2(0.0), vec2(0.0520, 0.0068)), w);
            vec3 c = card * (0.9 + 0.2 * vnoise(q.xy * 900.0));
            float wr = abs(q.y - 0.0009 * sin(q.x * 1500.0 + h.k * 3.0) * sin(q.x * 470.0 + h.k));
            vec3 field = mix(vec3(0.50, 0.48, 0.40), vec3(0.03, 0.03, 0.05),
                             cover(wr - 0.0005, w) * step(-0.036, q.x) * step(q.x, -0.036 + 0.062 * (0.4 + 0.6 * hash1(vec2(h.k, 9.3)))) * smoothstep(0.0018, 0.0007, w));
            c = mix(c, field, cover(rectD(q.xy, vec2(-0.006, 0.0), vec2(0.034, 0.0042)), w) * step(seed, 0.92));
            alb = mix(alb, c, m); spec = mix(spec, 0.8, m);
        } else if (h.ln.y > 0.5) {                                                 // the top one of a pile, face up: its card through the lid
            float m = cover(rectD(q.xz, vec2(0.0), vec2(0.0515, 0.0320)), w);
            vec3 c = mix(card * 0.9, vec3(0.48, 0.46, 0.38), cover(rectD(q.xz, vec2(0.0, -0.006), vec2(0.041, 0.015)), w));
            c = mix(c, vec3(0.03, 0.03, 0.05), cover(abs(q.z + 0.006 - 0.001 * sin(q.x * 1300.0 + h.k) * sin(q.x * 410.0)) - 0.0006, w) * step(abs(q.x + 0.006), 0.028) * smoothstep(0.0018, 0.0007, w));
            alb = mix(alb, c, m); spec = mix(spec, 0.9, m);
        }
    }
    else if (h.m == M_CANVAS)  {                       // the frame that is yours, and the one by the door: a cream mat round a stretched linen canvas, and on it what hangs there (artTex)
        bool byDoor = h.o == 18;
        vec2 a = vec2(byDoor ? LIKED_X - p.x : p.z - ART_Z, p.y - 1.85), m = abs(a);      // along the wall to the reader's right, and up
        float inner = max(m.x - 0.43, m.y - 0.29);                                 // below 0: the canvas
        float near = smoothstep(3.5, 1.0, length(p - cam));
        if (inner < 0.0) {
            float weave = sin(a.x * 2500.0) * sin(p.y * 2500.0);
            alb = vec3(0.150, 0.132, 0.100) * (0.9 + 0.12 * weave * near) * (0.85 + 0.3 * fbm(vec2(a.x + (byDoor ? 4.0 : ART_Z), p.y) * 9.0));
#ifndef BAKE
            vec2 per = vec2(1.0 / 0.86, -0.44444 / 0.58), f = a * per + vec2(0.5, byDoor ? 0.77778 : 0.22222);      // (800 of the sheet's 1800 lines each)
            vec4 t = byDoor ? textureGrad(artTex, f, -px.xy * vec2(per.x, -per.y), -py.xy * vec2(per.x, -per.y)) : textureGrad(artTex, f, px.zy * per, py.zy * per);      // premultiplied: clear while nothing hangs
            alb *= 1.0 - t.a;                                                      // what you hung, as painted: no lamp tints it
            spec *= 1.0 - t.a;
            emit += asPainted(paperLit(t.rgb / max(t.a, 1e-3), p, h.n), length(p - cam)) * t.a;
#endif
            alb *= 1.0 - 0.45 * smoothstep(0.012, 0.0, -inner);                    // the mat's shadow on it
        } else alb = vec3(0.145, 0.138, 0.118) * (0.95 + 0.05 * vnoise(vec2(a.x, p.y) * 600.0)) * (1.0 + 0.25 * smoothstep(0.004, 0.0, inner));
    }
    else if (h.m == M_EASEL || h.m == M_STACK) {       // a stretched canvas: on the easel the sheet you are painting, in the stack the pictures you kept
        vec2 e = h.hi.xy - h.lo.xy, q = (h.lp.xy - h.lo.xy) / e;
        float near = smoothstep(3.5, 1.0, h.t);
        if (h.ln.z > 0.5) {
            float weave = sin(h.lp.x * 2500.0) * sin(h.lp.y * 2500.0);
            vec2 ed = min(q, 1.0 - q) * e;
            alb = vec3(0.150, 0.140, 0.118) * (0.92 + 0.10 * weave * near) * (0.9 + 0.2 * fbm(h.lp.xy * 9.0));       // primed, bare
#ifndef BAKE
            vec4 t = vec4(0.0);
            if (h.m == M_EASEL || h.k > 0.5) {
                float cell = h.m == M_EASEL ? 0.0 : h.k;
                vec2 f = (vec2(mod(cell, 2.0), floor(cell * 0.5)) + vec2(clamp(q.x, 0.004, 0.996), clamp(1.0 - q.y, 0.004, 0.996))) * 0.5;
                vec2 g = vec2(q.x, -q.y) * 0.5;
                float most = 4.0 * max(length(px), length(py)) / min(e.x, e.y);
                vec2 gx = sane(dFdx(g), most), gy = sane(dFdy(g), most);
                t = textureGrad(stationTex, f, gx, gy);                  // premultiplied: clear where there is no picture
            }
            if (h.m == M_STACK) t += (1.0 - t.a) * vec4(vec3(1.0 - 0.38 * smoothstep(0.009, 0.0, min(ed.x, ed.y))), 1.0);      // in the stack too a bare one is white paper, as on the easel; darker at its rim, where one stands before the other
            alb *= 1.0 - t.a;                                                      // the picture, as painted: no lamp tints it
            spec *= 1.0 - t.a;
            if (t.a > 0.0) emit += asPainted(paperLit(t.rgb / max(t.a, 1e-3), p, h.n), h.t) * t.a;
#endif
            alb *= 1.0 - 0.18 * smoothstep(0.006, 0.0, min(ed.x, ed.y));           // the canvas turns over the stretcher's edge
        } else if (h.ln.z < -0.5) {                                                // from behind: the stretcher's bars and the canvas's back
            vec2 ed = min(q, 1.0 - q) * e;
            alb = min(ed.x, ed.y) < 0.035 ? vec3(0.070, 0.045, 0.022) * (0.8 + 0.4 * vnoise(h.lp.xy * vec2(8.0, 160.0))) : vec3(0.105, 0.095, 0.075);
        } else alb = vec3(0.135, 0.125, 0.105) * (0.9 + 0.1 * vnoise(h.lp.xy * 300.0));       // its side: canvas, tacked
    }
    else if (h.m == M_PALETTE) {                       // a wooden palette, used: dabs of the studio's colours round its edge, a thumb hole
        vec2 q = (p.xz - h.lo.xz) / 0.105;
        alb = vec3(0.085, 0.052, 0.024) * (0.8 + 0.4 * vnoise(q * vec2(40.0, 4.0)));
        if (h.n.y > 0.5) {
            for (int i = 0; i < 7; i++) {
                float a = 0.55 + float(i) * 0.62, r = 0.19 + 0.05 * hash1(vec2(float(i), 3.0));
                vec2 dq = q - 0.66 * vec2(cos(a), sin(a));
                float blob = smoothstep(r, r - 0.05, length(dq) + 0.05 * vnoise(q * 14.0 + float(i)));
                vec3 pc = i == 0 ? vec3(0.96, 0.96, 0.94) : i == 1 ? vec3(1.0, 0.83, 0.16) : i == 2 ? vec3(0.88, 0.54, 0.17) : i == 3 ? vec3(0.78, 0.27, 0.17)
                        : i == 4 ? vec3(0.85, 0.47, 0.61) : i == 5 ? vec3(0.20, 0.42, 0.60) : vec3(0.18, 0.40, 0.26);
                alb = mix(alb, srgb(pc) * 0.21, blob);
            }
            alb = mix(alb, srgb(vec3(0.52, 0.50, 0.36)) * 0.2, smoothstep(0.30, 0.20, length(q - vec2(-0.05, 0.10)) + 0.10 * vnoise(q * 9.0)));   // where they were mixed
            alb = mix(alb, vec3(0.012), smoothstep(0.125, 0.105, length((q - vec2(-0.52, -0.42)) / vec2(1.0, 0.72))));                          // the thumb hole
            spec = 0.25; shin = 60.0;
        }
    }
    else if (h.m == M_WOOL)    {                                                   // her ball of wool, turning as it rolls
        vec3 q = woolIn(h.n), dn; float rim = 1.0 - max(dot(h.n, -rd), 0.0);
        float pix = 0.5 * h.t * (length(rdx) + length(rdy)) / 0.05 / max(1.0 - rim, 0.22);          // how much of the ball one pixel covers, in its radii
#ifdef BAKE
        float down = 0.5;
#else
        float down = 0.45 * noise3(q * 29.0) + 0.55 * noise3(q * 83.0 + 3.0);                         // fluffy: down lies over the strands, and they show through where it is thin
#endif
        alb = vec3(0.80, 0.43, 0.026) * mix(woolYarn(q, pix, dn), 0.52 + 0.55 * down, 0.22 + 0.38 * down) * (1.0 + 0.75 * rim * rim);             // (it takes the light along its edge)
        n = normalize(n + woolOut(dn) * 0.75);
        spec = 0.05; shin = 8.0;
    }
    else if (h.m == M_VASE) {                                                       // off-white stoneware, matte, with the clay's own specks
        vec3 q = h.lo; float th = atan(q.z, q.x);
        alb = vec3(0.50, 0.468, 0.395) * (0.96 + 0.05 * vnoise(vec2(th * 40.0, q.y * 800.0)) + 0.03 * vnoise(vec2(th * 11.0, q.y * 260.0)));
        float sp = vnoise(vec2(th * 60.0, q.y * 1150.0)); alb *= 1.0 - 0.45 * smoothstep(0.90, 0.97, sp);
        alb *= 0.55 + 0.45 * smoothstep(0.0, 0.010, q.y);                            // where it stands
        if (q.y > VASE_H - 0.004 && length(q.xz) < 0.0305) alb = vec3(0.020, 0.024, 0.014);      // into its mouth: dark, between the stems
        spec = 0.07; shin = 12.0;
    }
    else if (h.m == M_BLOOM) {                                                      // the flowers: 0 petals from above, -1 from below, 1 a bud, 2 a calyx, 3 a stem, 4 a leaf
        vec3 q = p - vec3(VASE.x, VASE.y + VASE_H + TBY, VASE.z + TBZ);
        float deep = mix(0.42, 1.0, smoothstep(0.0, 0.13, length(q * vec3(1.0, 0.85, 1.0))));      // less light gets down among the stems
        if (h.k < 0.5) { alb = srgb(h.lo) * vec3(0.52, 1.10, 1.75) * (h.k < -0.5 ? 0.62 : 1.0); emit = alb * vec3(0.04, 0.06, 0.10); }
        else if (h.k < 2.5) alb = srgb(h.lo) * 1.05;
        else if (h.k < 3.5) alb = vec3(0.105, 0.145, 0.060) * (0.9 + 0.2 * vnoise(vec2(q.y * 90.0, q.x * 40.0)));
        else {
            float u = h.lo.x, v = h.lo.y;
            alb = mix(vec3(0.085, 0.135, 0.040), vec3(0.150, 0.200, 0.085), fract(h.lo.z * 0.37)) * (0.86 + 0.20 * vnoise(vec2(v * 7.0 + h.lo.z, u * 5.0)));
            alb *= 1.0 + 0.45 * smoothstep(0.10, 0.0, abs(v)) - 0.22 * smoothstep(0.75, 1.0, abs(v));      // its rib, and its edge
        }
        alb *= deep; spec = 0.05; shin = 14.0;
    }
    else if (h.m == M_MUS)     {                                                      // the mouse: 0 his back, 1 his head, 2 an ear, 3 bare skin, 4 an eye; 10 inside his hole, 11 its bitten edge
        if (h.k > 9.5) {
            vec2 q = vec2(p.z + p.x, p.y);
            alb = vec3(0.215, 0.120, 0.078) * (0.55 + 0.8 * vnoise(q * vec2(300.0, 340.0)));
            if (h.k < 10.5) alb *= 0.30 * smoothstep(MUS_X - 0.095, MUS_X + 0.005, p.x);
            spec = 0.0;
        } else {
            vec3 q = h.lo; float hair = vnoise(vec2(q.x * 420.0, q.z * 900.0 + q.y * 700.0)), rim = pow(1.0 - max(dot(n, -rd), 0.0), 2.0);
            if (h.k < 1.5) { alb = mix(vec3(0.560, 0.520, 0.470), vec3(0.690, 0.665, 0.620), smoothstep(-0.55, 0.15, n.y)) * (0.80 + 0.28 * hair) * (1.0 + 0.25 * rim); spec = 0.06; shin = 14.0; n = normalize(n + 0.22 * (hair - 0.5)); }
            else if (h.k < 2.5) { alb = mix(vec3(0.600, 0.520, 0.470), vec3(0.480, 0.250, 0.225), smoothstep(0.1, 0.7, dot(n, vec3(cos(mus.w), 0.0, sin(mus.w))))); spec = 0.05; shin = 14.0; emit = alb * rim * 0.03; }
            else if (h.k < 3.5) { alb = vec3(0.430, 0.235, 0.210); spec = 0.10; shin = 20.0; }
            else { alb = vec3(0.004); spec = 0.9; shin = 90.0; emit = vec3(0.10, 0.075, 0.045) * smoothstep(0.80, 0.97, dot(n, normalize(vec3(0.0, 0.7, 0.0) - rd))); }
            alb *= smoothstep(MUS_X - 0.10, MUS_X + 0.02, mus.x);                                    // (in his hole he is in the dark, but for his eyes)
        }
    }
    else if (h.m == M_HOOP)    {
        if (h.k > 1.5) {                                                            // the ball: rubber, orange, with its dark seams
            vec4 qt = hoopTurn + float(late); vec3 tq = 2.0 * cross(-qt.xyz, h.n), q = h.n + qt.w * tq + cross(-qt.xyz, tq);
            float w = (length(px) + length(py)) * 0.5 / 0.045 / max(dot(h.n, -rd), 0.25) + 1e-4;
            float d = min(min(abs(q.x), abs(q.y)), abs(length(vec2(abs(q.x) - 1.02, q.y * 0.86)) - 0.60)), seam = smoothstep(0.030 + w, 0.030 - w * 0.5, d);
            float grain = mix(vnoise(vec2(atan(q.z, q.x) * 26.0, q.y * 34.0)), 0.5, smoothstep(0.02, 0.08, w));
            alb = mix(vec3(0.600, 0.175, 0.030) * (0.80 + 0.40 * grain), vec3(0.018, 0.012, 0.010), seam); spec = 0.07; shin = 18.0;
        } else if (h.k > 0.5) {                                                     // the plate: white, a line round it, the small square, and the maker's mark over it
            vec2 f = p.xy - PLATE_C.xy; float w = (length(px) + length(py)) * 0.5 + 1e-5; f.x = -f.x;
            alb = vec3(0.50, 0.49, 0.45);
            if (n.z < -0.5) {
                float line = cover(abs(rectD(f, vec2(0.0), vec2(0.186, 0.126))) - 0.0035, w), box_ = cover(abs(rectD(f, vec2(0.0, -0.045), vec2(0.060, 0.045))) - 0.0035, w);
                alb = mix(alb, vec3(0.460, 0.070, 0.010), max(line, box_));
                vec2 m = f - vec2(0.0, 0.062); if (abs(m.x) < 0.04 && abs(m.y) < 0.04) alb = mix(alb, vec3(0.020), cover(markAt(m / 0.066) * 0.066, w));
            }
            spec = 0.015; shin = 30.0;
        } else if (h.k > 0.1) { alb = vec3(0.020); spec = 0.03; shin = 30.0; }              // the straps it hangs by
        else { alb = vec3(0.560, 0.090, 0.012); spec = 0.22; shin = 60.0; }
    }
    else if (h.m == M_TREAT)   { alb = vec3(0.34, 0.185, 0.080) * (0.75 + 0.5 * vnoise(h.n.xz * 9.0 + h.n.y * 7.0)); spec = 0.10; shin = 10.0; }   // a small baked biscuit
    else if (h.m == M_SAND)    {                                                                      // the sand in her tray: fine grains, raked in long furrows, one corner she has dug
        float g = hash1(floor(p.xz * 1100.0)), lump = vnoise(p.xz * 60.0) * 0.6 + vnoise(p.xz * 190.0) * 0.4;
        float dug = smoothstep(0.085, 0.03, length(p.xz - vec2(TRAY_LO.x + 0.12, TRAY_HI.z - 0.12)));
        float rake = sin((p.x + 0.012 * sin(p.z * 21.0)) * 330.0) * (1.0 - dug);                         // the furrows, a little wavy
        alb = vec3(0.640, 0.585, 0.470) * (0.74 + 0.20 * lump + 0.12 * g) * (1.0 + 0.13 * rake) * (1.0 - 0.22 * dug * (0.5 + 0.5 * vnoise(p.xz * 90.0)));
        alb *= mix(0.50, 1.0, smoothstep(0.0, 0.035, edgeDist(h)));                                      // the tray's walls shade its edges
    }
    else if (h.m == M_BOWL)    {                                                                      // her bowls: enamel on steel. Dark green outside, cream inside; the rim grey on the water one, yellow on the food one
        bool food = h.k > 9.5; float kind = h.k - (food ? 10.0 : 0.0);
        const vec3 INK = vec3(0.0075, 0.0185, 0.0152), CREAM = vec3(0.83, 0.83, 0.76);
        float r = length(p.xz - h.lo.xz), hy = (p.y - h.lo.y) / BOWL_H;
        spec = 1.1; shin = 140.0;
        if (kind < 0.5) { alb = INK * 2.6 * (0.9 + 0.2 * vnoise(vec2(atan(p.z - h.lo.z, p.x - h.lo.x) * 9.0, hy * 5.0))); alb = mix(alb, vec3(0.012), smoothstep(0.10, 0.0, hy) * 0.6); }   // (and where it stands, a worn foot)
        else if (kind > 2.5) alb = food ? vec3(0.86, 0.50, 0.020) : vec3(0.50, 0.53, 0.51);
        else if (kind > 1.5) alb = CREAM * (0.50 + 0.40 * smoothstep(0.0, 1.0, hy));                     // down the inside it is in its own shade
        else {
            float rr = r / (BOWL_R0 - BOWL_T + 0.02);
            if (!food) { alb = CREAM * vec3(0.30, 0.36, 0.34) * (1.0 - 0.30 * rr * rr); spec = 1.9; shin = 260.0; }      // water: the cream bottom seen through it, and the lamp on its top
            else if (bowl > 0.02) {                                                                    // dry food: small brown pellets
                vec2 c = mat2(0.8, -0.6, 0.6, 0.8) * p.xz * 135.0; c.x += 0.5 * floor(c.y) + 0.3 * hash1(vec2(floor(c.y), 3.0));
                vec2 f = fract(c) - 0.5; float id = hash1(floor(c));
                alb = vec3(0.30, 0.160, 0.070) * (0.50 + 0.80 * id) * (1.0 - 1.9 * dot(f, f)); spec = 0.12; shin = 12.0;
            }
            else alb = CREAM * (0.52 + 0.14 * rr);                                                     // empty: the bottom of the bowl, licked clean
        }
    }
    else if (h.m == M_JAR)     { alb = vec3(0.12, 0.125, 0.12) * (0.85 + 0.25 * vnoise(vec2(atan(h.n.z, h.n.x) * 6.0, p.y * 60.0))); spec = 0.9; shin = 120.0; }   // a glazed jar
    else if (h.m == M_DOOR)    {                       // a panelled door, dark stained: two columns of three sunk panels
        vec2 dq = vec2(p.x + 0.49, p.y), cs = vec2(0.49, 0.7333);
        vec2 pf = (fract(dq / cs) - 0.5) * cs, hq = abs(pf) - (cs * 0.5 - 0.085);
        float dd = max(hq.x, hq.y);                                                 // below 0: in a panel
        alb = wood(uv, dx, dy, vec3(0.0225, 0.0094, 0.0040)) * (dd < 0.0 ? 0.78 : 1.0);
        alb *= 1.0 - 0.6 * smoothstep(0.005, 0.0, abs(dd));                        // the line where a panel meets its frame
        if (dd > -0.028 && dd < 0.0) n = normalize(vec3(hq.x > hq.y ? -sign(pf.x) * 0.8 : 0.0, hq.x > hq.y ? 0.0 : -sign(pf.y) * 0.8, -1.0));   // the sloped edge of a panel
        alb *= 1.0 - 0.5 * smoothstep(0.012, 0.0, min(min(dq.x, 0.98 - dq.x), 2.2 - dq.y));       // the gap round the door
        vec2 sh = abs(p.xy - PLATE_C.xy + vec2(0.0, 0.030)) - PLATE_H.xy;
        alb *= 1.0 - 0.60 * smoothstep(0.050, -0.030, length(max(sh, 0.0)) + min(max(sh.x, sh.y), 0.0));       // the shade of the hoop's plate
        spec = 0.07; shin = 80.0;
    }
    else if (h.m == M_BLUEBOOK){                                                   // a cloth-bound ledger with a paper label
        alb = vec3(0.030, 0.048, 0.075) * (0.8 + 0.4 * vnoise(p.xz * 900.0));
        if (n.y > 0.5) {
            vec2 f = (p.xz - h.lo.xz) / (h.hi.xz - h.lo.xz), lq = abs(f - vec2(0.5, 0.34)) - vec2(0.30, 0.13);
            if (max(lq.x, lq.y) < 0.0) {
                alb = vec3(0.34, 0.31, 0.24);
                if (abs(f.y - 0.30) < 0.012 || abs(f.y - 0.38) < 0.008) alb = f.x > 0.26 && f.x < 0.74 ? vec3(0.05) : alb;   // two written lines
            }
            alb *= 1.0 - 0.4 * smoothstep(0.02, 0.0, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));      // worn edges
        } else if (abs(n.x) > 0.5 && p.x > h.lo.x + 0.01 || abs(n.z) > 0.5 && p.z > h.lo.z + 0.01) alb = vec3(0.30, 0.27, 0.21) * (0.8 + 0.2 * sin(p.y * 2400.0));   // page edges
    }
    else if (h.m == M_PAPER)   { alb = vec3(0.42, 0.40, 0.35); }
    else if (h.m == M_LAMBDA)  {                                                   // printed plastic, cyan: matt, with the fine lines of its layers up close
        float lines = 0.5 + 0.5 * sin(h.lp.z * 15700.0);                           // printed lying down: 0.4 mm layers, seen on its sides
        alb = vec3(0.016, 0.250, 0.310) * (1.0 - 0.10 * lines * (1.0 - abs(h.ln.z)) * smoothstep(0.9, 0.3, h.t));
        alb *= 0.92 + 0.08 * vnoise(h.lp.xy * 900.0);                              // the slight tooth of a printed face
        spec = 0.42; shin = 90.0;                                                  // smooth plastic: a small bright glint
    }
    else if (h.m == M_NOTE)    {                                                   // a pad of sticky notes: signal yellow, its sheets seen edge-on
        alb = vec3(0.74, 0.50, 0.030) * (n.y > 0.5 ? 1.0 - 0.07 * step(p.z, h.lo.z + 0.019) : 0.80 + 0.20 * smoothstep(0.35, 0.65, fract(p.y * 1300.0)));   // (the top sheet's sticky strip, along the back)
    }
    else if (h.m == M_NOTES)   {                                                   // the notes board: cork, and the notes pinned to it
        alb = vec3(0.235, 0.125, 0.052) * (0.66 + 0.50 * vnoise(p.xy * 430.0)) * (0.86 + 0.28 * vnoise(p.xy * 90.0 + 7.0));
        alb = mix(alb, vec3(0.060, 0.030, 0.012), 0.75 * smoothstep(0.74, 0.90, vnoise(p.xy * 250.0 + 3.0)));     // the dark grains in it
        if (n.z > 0.5) {
            vec2 f = faceUV(p, vec3(NOTES_LO, 0.0), vec3(NOTES_HI, 0.0));
            vec2 per = vec2(1.0, -1.0) / (NOTES_HI - NOTES_LO);
            vec4 t = textureGrad(notesTex, f, px.xy * per, py.xy * per);                                               // premultiplied: clear where the cork shows
            alb = mix(alb, srgb(clamp(t.rgb / max(t.a, 1e-3), 0.0, 1.0)), t.a);
            spec = 0.04 * t.a; shin = 20.0;
        }
    }
    else if (h.m == M_BLACK)   { alb = vec3(0.02); spec = 0.3; shin = 40.0; }
    else if (h.m == M_OFFICE) {                                                    // the desk's chair: black hide on black steel
        vec3 ln = h.ln, lq = h.lp;
        bool steel = h.k < 0.5 || (h.k > 3.5 && h.k < 5.5);
        if (steel) {
            vec3 rf = reflect(rd, n);
            bool wheel = h.k > 4.5;
            alb = vec3(0.012); spec = wheel ? 0.05 : 0.35; shin = wheel ? 16.0 : 60.0;
            if (wheel) alb *= smoothstep(0.002, 0.005, abs(dot(lq - 0.5 * (h.lo + h.hi), normalize(h.hi - h.lo))));      // a castor is two wheels side by side
            else emit = vec3(0.022, 0.015, 0.009) * smoothstep(-0.3, 0.9, rf.y);
        } else {
            float hide = dot(tile(leatherTex, uv, dx, dy), vec3(0.6, 1.2, 1.6)), open = 1.0;
            spec = 0.055; shin = 30.0;
            if (h.k < 2.5) {                                                       // seat and back: soft, and drawn in by one seam across
                bool back = h.k > 1.5;
                vec3 q = back ? backIn(lq - OFFICE_BACK) : lq;
                if (back) ln = backIn(ln);
                float v = back ? q.y - 0.030 : q.z + 0.015, face = smoothstep(0.55, 0.95, back ? ln.z : ln.y);
                float near = exp(-abs(v) * 16.0) * face;
                float fold = (vnoise(vec2(q.x * 46.0 + sign(v) * 9.0, v * 7.0)) - 0.5) * near * smoothstep(0.0, 0.010, abs(v));   // the hide gathers toward it
                float puff = sign(v) * exp(-abs(v) * 34.0) * 0.85 * face;
                vec2 bend = vec2(fold * 1.1 + q.x * 1.3 * face, puff + v * 1.1 * face);                                 // (and bulges between the seams)
                if (back) ln += vec3(bend.x, -bend.y, 0.0); else ln += vec3(bend.x, 0.0, -bend.y);
                open = mix(1.0, mix(0.35, 1.0, smoothstep(0.0, 0.006, abs(v))), face) * (1.0 + 0.5 * fold);
                ln = normalize(ln);
                if (back) ln = backOut(ln);
            }
            alb = vec3(0.0130, 0.0110, 0.0095) * (0.55 + 1.7 * hide) * open;      // (a touch warm, so that the window's blue light leaves it black)
            n = officeIn(ln);
            emit = vec3(0.010, 0.007, 0.005) * pow(1.0 - clamp(abs(dot(n, rd)), 0.0, 1.0), 3.0);
        }
    }

    if (h.m == M_BULB || h.m == M_SHADE) emit *= mix(1.0, 0.22, party);              // with the party on the lamps go down
    bool useBake = lit > 0.5 && capture < 2.5;
    vec3 E = vec3(-1.0);
    if (useBake) {
        if (h.m == M_FLOOR || h.m == M_CEIL || h.m == M_WALL || h.m == M_BRICK || h.m == M_DOOR) {
            E = baked(p, h.n, 0.0);                                              // the room itself: lit beforehand
            if (h.m == M_FLOOR && chairOut > 0.0) {                               // (with the desk's chair in its place: rolled out it takes its dark along)
                vec2 k = p.xz - OFFICE.xz;
                E *= 1.0 - 0.55 * chairOut * exp(-dot(k, k) * 16.0);
            }
            if (h.m == M_WALL || h.m == M_BRICK) {                               // and the wall's relief, by where most of the light comes from
                vec3 L = mainLight(p);
                E *= mix(1.0, clamp(max(dot(n, L), 0.0) / max(dot(h.n, L), 0.14), 0.30, 1.9), 0.85);
            }
        } else if (h.n.y > 0.5) {                                                // and the three tops
            if (h.m == M_WOOD && h.o == 2 && abs(p.y - 0.80) < 0.002) E = bakedTop(p, LT_DESK, LT_DESK_LO);
            else if (h.m == M_WOOD && h.o == 5 && abs(p.y - 0.64 - TBY) < 0.002) E = bakedTop(p, LT_TABLE, LT_TABLE_LO);
            else if (h.m == M_CASE && h.o == 4 && abs(p.y - READ_HI.y) < 0.002) {
                E = bakedTop(p, LT_CASE, LT_CASE_LO);
            }
        }
    }
    // a book waits in the hatch: its bulb shines on the books, the inside of the case and, through the window, the floor
    if (hatchLit()) {
        float glow = (0.94 + 0.06 * sin(time * 3.0)) * min(hatchFlare(), 2.2);
        if (h.o == 9 && inHatch(h.lp) && !(h.m == M_HATCH && h.k > 1.5)) { float r = length(h.lp - BAY_BULB); emit += (alb + 0.004) * vec3(1.00, 0.62, 0.27) * 0.14 / (0.022 + r * r) * (0.55 + 0.45 * max(0.0, dot(h.ln, (BAY_BULB - h.lp) / max(r, 1e-3)))) * glow; }
        else if (h.m == M_FLOOR) { vec2 e = p.xz - HATCH.xz - vec2(0.0, 0.30); emit += alb * vec3(1.00, 0.62, 0.27) * 0.22 * exp(-14.0 * dot(e, e * vec2(1.0, 0.7))) * smoothstep(-0.30, -0.16, e.y) * glow; }
    }
    // Every shadow is asked for here, in one loop: three lamps, the city's light, the mirror ball's spots.
    // (Asked for one by one, each has the shadow's whole program to itself, and the machine is slower for it.)
    vec3 lampC[3] = vec3[3](vec3(0.0), vec3(0.0), vec3(0.0)), cityC = vec3(0.0), spots = vec3(0.0);
    for (int k = E.x >= 0.0 ? 4 : 0; k < 5; k++) {
        vec3 L = MOON, c = vec3(0.0), from = p + n * 0.004; float d = 0.0, much = 1.0;
        if (k < 3) {
            float power = k == 0 ? 7.0 : k == 1 ? 4.5 : 3.0, range = k == 0 ? 10.0 : k == 1 ? 6.5 : 5.5;
            L = (k == 0 ? LP0 : k == 1 ? LP1 : LP2) - p; float d2 = dot(L, L); d = sqrt(d2); L /= d;
            float ndl = dot(n, L);
            if (ndl <= 0.0 || d > range) continue;
            float att = power / (1.0 + d2) * smoothstep(range, range * 0.4, d);
            much = smoothstep(0.03, 0.08, att * ndl);                            // (a lamp that barely reaches is not worth a shadow: it comes in with the light, so that no edge shows)
            c = (k == 0 ? LC0 : k == 1 ? LC1 : LC2) * att * (alb * ndl + spec * pow(max(dot(n, normalize(L - rd)), 0.0), shin) * ndl);
        } else if (k == 3) {                                                     // city light through the window: only where the line toward it goes out through the glass
            float ndm = dot(n, MOON);
            if (ndm <= 0.0 || MOON.z >= 0.0) continue;
            d = (Z0 - p.z) / MOON.z - 0.05;
            float pane = paneMask(faceUV(p + MOON * (d + 0.05), WIN_LO, WIN_HI));
            if (pane <= 0.0) continue;
            c = MOON_C * alb * ndm * pane * 1.6;
        } else {
            if (party <= 0.004) continue;
            c = ballSpots(p, h.n);
            if (c.x + c.y + c.z <= 0.0) continue;
            L = BALL - p; d = length(L); L /= d; d -= BALL_R + 0.02; from = p + h.n * 0.004;
        }
        if (much > 0.0 && shadows > 0.5) c *= mix(1.0, shadow(from, L, d), much);
        if (k < 3) lampC[k] = c; else if (k == 3) cityC = c; else spots = c;
    }
    {
        if (E.x >= 0.0) {
            vec3 c = alb * E * DIM + emit;
            if (party > 0.004) c += alb * spots * party;
            if (spec > 0.05) {
                float open = clamp(dot(E, vec3(0.5)) * 3.0, 0.0, 1.0);
                c += open * DIM * (glint(p, n, rd, spec, shin, LP0, LC0, 7.0) + glint(p, n, rd, spec, shin, LP1, LC1, 4.5) + glint(p, n, rd, spec, shin, LP2, LC2, 3.0));
            }
            return c;
        }
    }
    float ao = occlusion(p, n);
    vec3 col = alb * ao * (useBake ? (h.m >= M_VASE ? catProbe(p, n) : probe(p, n)) : mix(vec3(0.05, 0.04, 0.03), vec3(0.09, 0.11, 0.12), n.y * 0.5 + 0.5));
    col += lampC[0] * mix(0.6, 1.0, ao) + lampC[1] + lampC[2];
    col *= DIM;
    if (party > 0.004) col += alb * spots * party;
    col += pointLight(p, n, rd, alb, spec, shin, LP3, LC3, 0.9, 3.2);
    if (h.m != M_FRAME && h.m != M_WINDOW) col += pointLight(p, n, rd, alb, spec, shin, LP4, LC4, 1.2, 4.5) * ao;      // the window's own glow doesn't light its bars
    if (h.o == 8 && p.y > 1.0) col += pointLight(p, n, rd, alb, spec, shin, NOTES_LAMP, vec3(1.0, 0.76, 0.46), 1.15, 2.0) * DIM;        // the light over the notes board, on it and its frame
    if (h.o == 12) col += pointLight(p, n, rd, alb, spec, shin, BOARD_LAMP, vec3(1.0, 0.74, 0.42), 1.25, 2.1) * DIM;     // the light over the contributors' board, on it and its frame
    if (h.o == 17) col += pointLight(p, n, rd, alb, spec, shin, DART_LAMP, vec3(1.0, 0.76, 0.46), 0.95, 1.8) * DIM;     // the light over the dartboard, on it, its doors and the darts
    if (h.m == M_PAINT || h.m == M_GILT)                                       // the picture light, on the painting and its frame only
        col += pointLight(p, n, rd, alb, spec, shin, vec3(PIC_C.x, PIC_C.y + PIC_H.y + PIC_W + 0.07, Z0 + 0.20), vec3(1.0, 0.74, 0.42), h.m == M_PAINT ? 2.5 : 1.3, 1.7) * DIM;
    col += cityC;
    col += emit;
    return col;
}

// --- the picture ----------------------------------------------------------------------------------
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
// a soft glow around a lamp you can see
vec3 halo(vec3 ro, vec3 rd, float tmax, vec3 lp, vec3 c) {
    vec3 v = lp - ro; float tc = dot(v, rd);
    if (tc < 0.05 || tc > tmax + 0.12) return vec3(0.0);
    float a2 = max(dot(v, v) - tc * tc, 0.0) / (tc * tc);
    return c * (0.22 / (1.0 + a2 / 0.0005) + 0.05 / (1.0 + a2 / 0.01));
}

// the lamps' light on something that is not part of the room (your arms): no shadows, so it costs little
vec3 lamp(vec3 p, vec3 n, vec3 lp, vec3 lc, float power, float range) {
    vec3 L = lp - p; float d2 = dot(L, L), d = sqrt(d2);
    return lc * power / (1.0 + d2) * smoothstep(range, range * 0.4, d) * max(dot(n, L / d), 0.0);
}
vec3 lightOn(vec3 p, vec3 n) {
    return mix(vec3(0.05, 0.04, 0.03), vec3(0.09, 0.11, 0.12), n.y * 0.5 + 0.5)
         + (lamp(p, n, LP0, LC0, 7.0, 10.0) + lamp(p, n, LP1, LC1, 4.5, 6.5) + lamp(p, n, LP2, LC2, 3.0, 5.5)) * DIM
         + lamp(p, n, LP3, LC3, 0.9, 3.2) + lamp(p, n, LP4, LC4, 1.2, 4.5);
}
// --- the name on the bottle ---------------------------------------------------------------------------
// RAKIJA, written with a round pen: how far p is from the nearest stroke. One unit is a letter's height;
// the word starts at 0 and is 4.08 wide.
float rakijaD(vec2 p) {
    vec2 q = p;                                                                    // R
    float d = segD(q, vec2(0.0, 0.0), vec2(0.0, 1.0));
    d = min(d, segD(q, vec2(0.0, 1.0), vec2(0.30, 1.0)));
    d = min(d, segD(q, vec2(0.0, 0.48), vec2(0.30, 0.48)));
    if (q.x >= 0.30) d = min(d, abs(length(q - vec2(0.30, 0.74)) - 0.26));
    d = min(d, segD(q, vec2(0.26, 0.48), vec2(0.56, 0.0)));
    for (int i = 0; i < 2; i++) {                                                  // A, twice
        q = p - vec2(i == 0 ? 0.82 : 3.46, 0.0);
        d = min(d, segD(q, vec2(0.0, 0.0), vec2(0.31, 1.0)));
        d = min(d, segD(q, vec2(0.31, 1.0), vec2(0.62, 0.0)));
        d = min(d, segD(q, vec2(0.12, 0.34), vec2(0.50, 0.34)));
    }
    q = p - vec2(1.70, 0.0);                                                       // K
    d = min(d, segD(q, vec2(0.0, 0.0), vec2(0.0, 1.0)));
    d = min(d, segD(q, vec2(0.54, 1.0), vec2(0.0, 0.40)));
    d = min(d, segD(q, vec2(0.19, 0.58), vec2(0.56, 0.0)));
    d = min(d, segD(p - vec2(2.52, 0.0), vec2(0.0, 0.0), vec2(0.0, 1.0)));         // I
    q = p - vec2(2.78, 0.0);                                                       // J
    d = min(d, segD(q, vec2(0.42, 1.0), vec2(0.42, 0.24)));
    d = min(d, q.y <= 0.24 ? abs(length(q - vec2(0.21, 0.24)) - 0.21) : length(q - vec2(0.0, 0.24)));
    return d;
}
// what a ray sees where it lands, ready for the screen (before gamma). air is the light hanging in
// front of it (lamp glow, dust in the window light).
// from light to what the eye is shown: the air in between, the exposure, the film's curve
vec3 shown(vec3 c, float t, vec3 air) {
    c += air;
    c = mix(c, vec3(0.004, 0.006, 0.006), 1.0 - exp(-t * 0.05));         // a little haze
    c *= 1.35;                                                             // exposure
    return clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);   // filmic
}
vec3 colourOf(Hit h, vec3 ro, vec3 rd, vec2 uv, vec2 dx, vec2 dy, vec3 air) {
    vec3 c = shade(h, rd, ro + rd * h.t, uv, dx, dy);
#ifndef BAKE
    c *= catShade(ro + rd * h.t, h.m == M_CAT);
#endif
    return shown(c, h.t, air);
}
#ifndef BAKE
// The cat's own look (she is found by catHit, on the ray from your eye only).
vec3 catCoat = vec3(0.25, 0.5, 0.88);                 // what her coat's picture held at the point last coloured (the hairs past her edge are cut out of it)
vec4 catRim = vec4(0.0);                              // the hairs past her edge, at this point of the picture: their colour, and how much of the point they cover
vec3 catColour(Hit h, vec3 rd, vec3 p) {
    vec3 n = h.n; vec3 alb = vec3(0.1);
        // Her coat is short black hair, and black hair gives back almost nothing: what you see of it is the
        // light that glances off the hairs themselves. So she is near black all over, and the lamps lay a dull
        // sheen on her that is never one smooth patch, because her coat lies in locks, and every lock leans
        // its own way and takes the light or misses it by itself. The locks, the hairs in them (a picture
        // of black fur) and the dark down between them come from her coat's picture, laid along her the
        // way hair lies: back from her nose along her body, down her legs, along her tail. Her face is a
        // picture too, laid on the front of her head.
        vec3 lp = h.lp, q = toHead(lp), nl = h.ln;
        float pix = 0.5 * (length(rdx) + length(rdy));                        // how wide a point of the picture is, a metre off
        vec3 ns = fromCatDir(nl);
        float ndv = max(dot(ns, -rd), 0.0);
        float lod = log2(max(h.t * pix * 8300.0, 1.0));                                 // (a point of her coat's picture is 0.12 mm across her hairs)
        const vec2 LAY = vec2(0.115, 0.230);                                            // how much of her one square of the picture covers: across the hairs, along them
        const vec3 EVEN = vec3(0.25, 0.5, 0.88);                                        // what the picture holds on the whole
        float leg = h.lo.y, tailF = h.lo.x;                                             // on her legs (when she is on them); on her tail
        vec3 g = normalize(mix(vec3(-1.0, -0.30, 0.0), vec3(-0.15, -1.0, 0.0), leg));   // the way her hair runs here
        vec3 coat;
        if (tailF > 0.5) {                                                              // round her tail, along its length
            float best = 1.0, run = 0.0, sofar = 0.0; vec3 from = cb7[0].xyz;
            for (int i = 0; i < 7; i++) {
                vec3 k0 = kT(i).xyz, k1 = kT(i + 1).xyz, ab = k1 - k0; float len = length(ab), u = clamp(dot(lp - k0, ab) / (len * len), 0.0, 1.0), dd = length(lp - k0 - ab * u);
                if (dd < best) { best = dd; run = sofar + u * len; from = k0 + ab * u;       // (the lie of the hair turns evenly from one piece of her tail to the next)
                    g = normalize(ab / len + (u > 0.5 ? normalize(kT(min(i + 2, 7)).xyz - k1 + ab * 1e-4) * (u - 0.5) : normalize(k0 - kT(max(i - 1, 0)).xyz + ab * 1e-4) * (0.5 - u)) - ab / len * abs(u - 0.5)); }
                sofar += len;
            }
            vec3 a = normalize(cross(g, vec3(0.31, 0.95, 0.05))), b = cross(g, a), rel = lp - from;
            coat = catFur(vec2(atan(dot(rel, a), dot(rel, b)) * 0.0366, run) / LAY, lod);
        } else {                                                                        // on her body: laid flat from two sides, each where it lies best
            vec3 a = normalize(cross(g, vec3(0.0, 0.0, 1.0))), b = cross(g, a);
            float wa = abs(dot(nl, a)), wb = abs(dot(nl, b)), wg = abs(dot(nl, g)), v = dot(lp, g);
            wa = wa * wa * wa + 0.004; wb = wb * wb * wb; wg = wg * wg; wg *= wg;
            coat = (catFur(vec2(dot(lp, b), v) / LAY, lod) * wa + catFur(vec2(dot(lp, a) + 0.031, v) / LAY, lod) * wb
                  + catFur(vec2(dot(lp, b) + 0.017, -dot(lp, a)) / LAY, lod) * wg) / (wa + wb + wg); // (on her chest and her rump, where it would run straight into her, it runs down; on top of her paws, forward)
            coat = clamp(EVEN + (coat - EVEN) * ((wa + wb + wg) * inversesqrt(wa * wa + wb * wb + wg * wg)), 0.0, 1.0);   // (two lays mixed are flatter than either: made up for)
        }
        catCoat = coat;
        float s = coat.x * 4.0;                                                          // her hairs: about 1 on the whole, a single lit hair several times that
        float drift = noise3((lp - g * dot(lp, g) * 0.72) * 46.0) - 0.5;                 // whole patches of her coat lean together, a little
        float nap = mix(0.40, 1.0, smoothstep(0.34, 1.0, h.lo.z));                        // on her legs and her face the hair is shorter and lies closer: the locks show less
        float lean = (coat.y - 0.5) * nap + 0.60 * drift;                                // how this lock leans: out from her (more than 0) or in
        float deep = 1.0 - 0.80 * nap * (1.0 - coat.z);                                  // down between two locks little light gets in, or out again
        vec3 grain = fromCatDir(g);
        vec3 flat_ = grain - ns * dot(grain, ns), downT = vec3(0.0, -1.0, 0.0) - ns * (-ns.y);
        grain = normalize(mix(downT, flat_, smoothstep(0.15, 0.55, length(flat_))) + 1e-4);
        vec3 hairT = normalize(grain + ns * (0.26 + 1.30 * lean));                       // a hair: it lies back along her, its tip a little off her skin
        float turn = smoothstep(-0.02, 0.40, ndv);                                               // where her side turns away from you, you look across the tips of the hairs: dark
        float tv = dot(hairT, -rd), side = 1.0 - tv * tv;                                // a hair seen from the side shows its whole length; one that points at you, only its end
        float pile = (0.45 + 0.55 * side) * (1.0 - 0.30 * max(tv, 0.0));
        alb = vec3(0.0027, 0.0028, 0.0032) * (0.30 + 0.70 * s) * deep * mix(0.50, 1.0, turn);
        float gloss = 0.027 * (0.15 + 0.85 * s) * deep * turn;                                // (it is the lit hairs that shine: between them there is nothing to)
        if (tailF < -0.5) {                                                             // her hat
            float white = step(tailF, -1.5), fine = 1.0 - smoothstep(0.10, 0.75, h.t * pix * 900.0);
            float tuft = noise3(q * 420.0), hair = noise3(q * 1900.0) - 0.5, nub = noise3(q * vec3(1500.0, 1100.0, 1500.0)) - 0.5;
            vec3 bump = vec3(noise3(q * 760.0 + 7.0), noise3(q * 760.0 + 19.0), noise3(q * 760.0 + 41.0)) - 0.5;
            n = normalize(n + bump * mix(0.16, 0.75, white) * fine);
            float under = smoothstep(-0.004, 0.012, dot(q - vec3(-0.0030, 0.0395, -0.0020), vec3(-0.1483, 0.9640, -0.2207)) - 0.0075);         // the roll keeps the light off the foot of the cone
            alb = mix(vec3(0.185, 0.0050, 0.0065) * (0.35 + 0.65 * under) * (1.0 + 0.55 * nub * fine), vec3(0.50, 0.485, 0.455) * (0.45 + 0.85 * tuft + 0.60 * hair * fine), white);
            gloss = mix(0.010, 0.016, white) * (0.4 + 0.6 * ndv); pile = mix(0.92, 1.0, white); lean = 0.0; side = 1.0;
            coat = vec3(0.25, 0.5 + 0.9 * (tuft - 0.5), 1.0); catCoat = coat;            // (what the hairs past its edge are cut from)
        }
        // her face
        vec3 nh = headDir(h.ln);
        vec2 fuv = vec2(0.5 - q.z / 0.138, 0.484 - (q.y - 0.005) / 0.138);
        float onFace = h.hi.x * smoothstep(0.05, 0.40, nh.x) * step(length(q), 0.105) * smoothstep(-0.052, -0.040, q.y) * smoothstep(-0.037, -0.027, q.x)      // (the front of her head, and not a shoulder that is near it)
                     * smoothstep(0.0, 0.03, fuv.x) * smoothstep(1.0, 0.97, fuv.x) * smoothstep(0.0, 0.03, fuv.y);
        vec3 lightIn = vec3(0.0), glow = vec3(0.0);
        if (onFace > 0.0) {
            vec3 raw = textureLod(catTex, vec2(fuv.x * 0.5, fuv.y), log2(max(h.t * 10.0, 1.0))).rgb;
            float notHer = clamp(raw.b - max(raw.r, raw.g), 0.0, 1.0);                   // the picture's own background was painted pure blue
            onFace *= 1.0 - smoothstep(0.06, 0.45, notHer);
            vec3 ph = srgb(clamp((raw - vec3(0.0, 0.0, notHer)) / max(1.0 - notHer, 0.25), 0.0, 1.0));
            float eye = smoothstep(0.10, 0.30, ph.r - ph.b) * smoothstep(0.012, 0.004, abs(q.y - 0.005) - 0.004);   // the yellow of her eyes
            vec3 face = ph * mix(0.34, 1.0, eye);
            // Her eyes: over the picture, a pupil as wide as the light and her mood make it, with the lamp in
            // it; and her lids. A blink comes down from above. When she is content they close from both sides.
            float u = abs(q.z) - 0.0198, v = q.y - 0.0056, x2 = clamp(1.0 - u * u / (0.0118 * 0.0118), 0.0, 1.0);
            if (x2 > 0.0 && abs(v) < 0.013) {
                float slant = 0.20 * u, upper = slant + 0.0078 * pow(x2, 0.6), lower = slant - 0.0070 * pow(x2, 0.8), fine = 0.00022 + 0.5 * h.t * pix;
                float iris = smoothstep(lower - fine, lower + fine, v) * smoothstep(upper + fine, upper - fine, v);
                float rx = mix(0.0016, 0.0056, kWide), pup = length(vec2(u / rx, (v - 0.0002) / 0.0060));
                face = mix(face, vec3(0.0016, 0.0018, 0.0019), iris * (1.0 - smoothstep(1.0 - fine / rx, 1.0 + fine / rx, pup)));
                float lampX = q.z + 0.0018 - sign(q.z) * 0.0198;
                face += vec3(0.55, 0.52, 0.46) * iris * smoothstep(1.0, 0.45, length(vec2(lampX / 0.0011, (v - 0.0026) / 0.0014)));
                float top = mix(upper, lower, kShut * (1.0 - 0.42 * kHappy)) + 0.0010 * kHappy * kShut * u / 0.0118, bottom = mix(lower, upper, kShut * 0.42 * kHappy);
                float lid = iris * (1.0 - smoothstep(bottom - fine, bottom + fine, v) * smoothstep(top + fine, top - fine, v)) * step(0.004, kShut);
                vec3 fur = srgb(textureLod(catTex, vec2(fuv.x * 0.5, fuv.y - 0.088 - 0.4 * (upper - v)), log2(max(h.t * 10.0, 1.0))).rgb) * 0.34;      // a lid is fur too: hers from just above her eye,
                fur *= 1.0 - 0.75 * exp(-pow((v - (v > 0.5 * (top + bottom) ? top : bottom)) / 0.0005, 2.0));                                       // with a dark line where it ends
                face = mix(face, fur, lid);
                eye *= 1.0 - lid;
            }
            // her mouth, when she has something to say
            float mouth = kMouth * smoothstep(1.0, 0.55, length(vec2(q.z / 0.0076, (q.y + 0.0250 + 0.0030 * kMouth) / (0.0006 + 0.0046 * kMouth))));
            face = mix(face, vec3(0.030, 0.006, 0.007) * (0.35 + 0.65 * smoothstep(-0.028, -0.022, q.y)), mouth);
            alb = mix(alb, face, onFace); gloss *= 1.0 - 0.75 * onFace; pile = mix(pile, 1.0, onFace);
            glow = ph * 0.050 * eye * onFace;                                            // her eyes hold a little light of their own
            n = normalize(mix(n, h.n, 0.6 * onFace));
        }
        vec3 irr = lit > 0.5 ? catProbe(p, n) : mix(vec3(0.05, 0.04, 0.03), vec3(0.09, 0.11, 0.12), n.y * 0.5 + 0.5);
        const vec3 SHEEN = vec3(0.88, 0.94, 1.0);                                        // light off black hair is the light's own colour, a little cooler
        // the light of the whole room: on her coat, and a little of it off her hairs, most off the locks that lean out to it
        vec3 c = irr * (alb * 2.2 + SHEEN * (gloss * 0.26 * side * clamp(1.0 + 3.4 * lean, 0.0, 2.4)));
        for (int i = 0; i < 5; i++) {
            vec3 lpos = i == 0 ? LP0 : i == 1 ? LP1 : i == 2 ? LP2 : i == 3 ? LP3 : LP4, lcol = i == 0 ? LC0 : i == 1 ? LC1 : i == 2 ? LC2 : i == 3 ? LC3 : LC4;
            float power = i == 0 ? 7.0 : i == 1 ? 4.5 : i == 2 ? 3.0 : i == 3 ? 0.9 : 1.2, range = i == 0 ? 10.0 : i == 1 ? 6.5 : i == 2 ? 5.5 : i == 3 ? 3.2 : 4.5;
            vec3 L = lpos - p; float d2 = dot(L, L), dl = sqrt(d2); L /= dl;
            float att = power / (1.0 + d2) * smoothstep(range, range * 0.4, dl) * (i < 3 ? DIM : 1.0);
            float wrap = clamp((dot(n, L) + 0.30) / 1.30, 0.0, 1.0);                    // fur is lit a little past its edge
            if (att * wrap < 0.01) continue;
            if (i < 3 && shadows > 0.5 && att * wrap > 0.04) att *= shadow(p + h.n * 0.012, L, dl);
            // each lamp's sheen: a broad soft band across the lie of the hairs, and every lock has moved it its own way
            float th = dot(hairT, normalize(L - rd)), s2 = max(1.0 - th * th, 0.0), band = s2 * s2; band *= band; band *= band;
            c += att * wrap * (lcol * alb * pile + mix(vec3(dot(lcol, vec3(0.333))), lcol, 0.45) * SHEEN * (gloss * band));
        }

        if (party > 0.004) c += ballSpots(p, n) * (alb * 1.6 + SHEEN * (gloss * 0.9 * side)) * party;      // the mirror ball's spots run over her as over everything else
        return c + glow;
}
// The hairs that stand out past her edge. A ray that only just missed her came nearest her coat at one point
// (at, in her own frame; by: how far off; part: what part of her that is). This finds the place on her coat
// under that point, so that the hairs there can be given the very colours of the coat they grow from, and
// says whether her hair reaches this ray at all.
const float FUR_OUT = 0.0055;                                                           // how far her longest hairs stand out, on her body (m)
bool catEdge(vec3 rd, float t, float by, vec3 at, vec3 part, inout Hit hc) {
    if (by >= FUR_OUT * part.z * (1.0 + 0.6 * max(part.x, 0.0))) return false;                    // (more on her tail, less on her face and legs, none on her ears)
    vec3 d = toCat(rd, false), e1 = normalize(cross(d, vec3(0.31, 0.95, 0.05))), e2 = cross(d, e1);
    vec2 slope = vec2(catSD(at + e1 * 0.0016), catSD(at + e2 * 0.0016)) - by;          // which way is out from her: it is square to the ray, at its nearest point
    vec3 away = normalize(e1 * slope.x + e2 * slope.y + e1 * 1e-7);
    vec3 g = normalize(mix(vec3(-1.0, -0.30, 0.0), vec3(-0.15, -1.0, 0.0), part.y));    // the way her hair runs there (as in catColour)
    if (part.x > 0.5) {
        float best = 1.0;
        for (int i = 0; i < 7; i++) {
            vec3 k0 = kT(i).xyz, ab = kT(i + 1).xyz - k0; float dd = length(at - k0 - ab * clamp(dot(at - k0, ab) / dot(ab, ab), 0.0, 1.0));
            if (dd < best) { best = dd; g = normalize(ab); }
        }
    }
    hc.t = t; hc.ln = away; hc.n = fromCatDir(away); hc.m = M_CAT; hc.lo = part;
    hc.lp = at - away * by - g * (by * 2.2);                                            // (her hair lies back: what stands this far out grew from further up her)
    return true;
}
// How much of a point of the picture those hairs cover: all of it right at her coat, then less and less. The
// locks that lie on top and lean out reach furthest, in tufts, and each tuft ends in its own few hairs.
float catEdgeCover(float by, vec3 part) {
    float far = by / (FUR_OUT * part.z * (1.0 + 0.6 * max(part.x, 0.0)));
    float stands = catCoat.z * clamp(0.50 + 1.7 * (catCoat.y - 0.5), 0.0, 1.0) * (0.70 + 0.30 * min(catCoat.x * 4.0, 2.0));
    return max(1.0 - smoothstep(0.0, 0.16, far), smoothstep(far - 0.15, far + 0.15, stands) * (1.0 - far * far));
}
#endif

#ifdef BAKE
// --- working the room's light out beforehand --------------------------------------------
// Each texel of the light picture is a place on a wall, the floor or the ceiling. Rays go from it to a
// point in each lamp (so every thing in the room throws its true, soft shadow), out through the window
// toward the city's light, and around the half of the room it faces, to gather what the room throws back.
// time is the frame's number: each frame takes different rays, and the light is the average of the frames.
vec2 rnd2(vec2 px, float k) {
    return vec2(hash(px * 0.7313 + vec2(time * 0.173 + k * 1.31, k * 0.71)), hash(px.yx * 1.2137 + vec2(k * 2.97 + 31.7, time * 0.311)));
}
void lampOf(int k, out vec3 lp, out vec3 lc, out float power, out float range, out vec3 rad) {
    if (k == 0)      { lp = LP0; lc = LC0; power = 7.0; range = 10.0; rad = vec3(0.05); }               // ceiling bulb
    else if (k == 1) { lp = LP1; lc = LC1; power = 4.5; range = 6.5;  rad = vec3(0.04); }               // wall lamp
    else if (k == 2) { lp = LP2; lc = LC2; power = 3.0; range = 5.5;  rad = vec3(0.07, 0.03, 0.07); }   // reading lamp
    else if (k == 3) { lp = LP3; lc = LC3; power = 0.9; range = 3.2;  rad = vec3(0.62, 0.10, 0.05); }   // the screens' glow
    else if (k == 4) { lp = LP4; lc = LC4; power = 1.2; range = 4.5;  rad = vec3(0.90, 0.50, 0.10); }   // the window's glow
    else if (k == 5) { lp = vec3(PIC_C.x, PIC_C.y + PIC_H.y + PIC_W + 0.045, Z0 + 0.17); lc = vec3(1.0, 0.74, 0.42); power = 0.55; range = 1.7; rad = vec3(0.17, 0.004, 0.004); }   // the picture light
    else if (k == 6) { lp = BOARD_LAMP + vec3(0.0, -0.03, 0.03); lc = vec3(1.0, 0.74, 0.42); power = 0.55; range = 1.9; rad = vec3(0.19, 0.004, 0.004); }           // the light over the contributors' board
    else if (k == 8) { lp = DART_LAMP + vec3(0.03, -0.03, 0.0); lc = vec3(1.0, 0.76, 0.46); power = 0.45; range = 1.8; rad = vec3(0.004, 0.004, 0.17); }          // the light over the dartboard
    else { lp = NOTES_LAMP + vec3(0.0, -0.03, -0.03); lc = vec3(1.0, 0.76, 0.46); power = 0.45; range = 1.8; rad = vec3(0.15, 0.004, 0.004); }                     // the light over the notes board
}
void main() {
    vec2 px = qt_TexCoord0 * LM_N;
    vec3 p, n; vec2 a;
    if (px.y < 428.0) {
        bool up = px.x > 493.0;                                                 // ceiling, right of the floor
        a = clamp((px - (up ? LM_CEIL : LM_FLOOR)) / LM_S, vec2(0.0), vec2(X1 - X0, Z1 - Z0));
        p = vec3(X0 + a.x, up ? RH : 0.0, Z0 + a.y); n = vec3(0.0, up ? -1.0 : 1.0, 0.0);
    } else if (px.y < 719.0) {
        bool front = px.x > 493.0;
        a = clamp((px - (front ? LM_FRONT : LM_BACK)) / LM_S, vec2(0.0), vec2(X1 - X0, RH));
        p = vec3(X0 + a.x, a.y, front ? Z1 : Z0); n = vec3(0.0, 0.0, front ? -1.0 : 1.0);
    } else {
        bool right = px.x > 493.0;
        a = clamp((px - (right ? LM_RIGHT : LM_LEFT)) / LM_S, vec2(0.0), vec2(Z1 - Z0, RH));
        p = vec3(right ? X1 : X0, a.y, Z0 + a.x); n = vec3(right ? -1.0 : 1.0, 0.0, 0.0);
    }
    bool top = px.x > 988.0;
    if (top) {                                                                  // the three tops, down the right
        vec2 t;
        if (px.y < 444.0)      { t = (px - LT_DESK) / LT_S;  p = vec3(clamp(LT_DESK_LO.y + t.y, -1.90, 0.55), 0.80, clamp(LT_DESK_LO.x + t.x, -2.22, -1.42)); }
        else if (px.y < 578.0) { t = (px - LT_TABLE) / LT_S; p = vec3(clamp(LT_TABLE_LO.y + t.y, 1.54, 2.22), 0.64 + TBY, clamp(LT_TABLE_LO.x + t.x, LT_TABLE_LO.x, LT_TABLE_LO.x + 0.68)); }
        else if (px.y < 763.0) { t = (px - LT_CASE) / LT_S;  p = vec3(clamp(LT_CASE_LO.y + t.y, 0.725, 1.675), READ_HI.y, clamp(LT_CASE_LO.x + t.x, -2.295, -1.98)); }
        else { fragColor = vec4(0.0, 0.0, 0.0, 1.0); return; }
        n = vec3(0.0, 1.0, 0.0);
    }
    if (px.y > 1010.5) { fragColor = vec4(0.0, 0.0, 0.0, 1.0); return; }
    vec3 o = p + n * 0.006;
    if (top) {                                                                  // under a thing that stands on it: dark, so its foot meets its shadow
        noGlass = true;
        Hit hu = trace(p + vec3(0.0, 0.05, 0.0), vec3(0.0, -1.0, 0.0));
        noGlass = false;
        if (hu.t < 0.0485) { fragColor = vec4(vec3(clamp((log2(0.012 + 0.01) + 6.64) / 10.0, 0.0, 1.0)), 1.0); return; }
    }
    vec3 t1 = abs(n.y) > 0.5 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0), t2 = cross(n, t1);
    vec3 E = vec3(0.0);
    const int SETS = 4, BOUNCE = 6;
    for (int it = 0; it < SETS; it++) {
        float k0 = float(it) * 40.0;
        // the lamps
        noLamps = true; noGlass = true;
        for (int k = 0; k < 9; k++) {
            vec3 lp, lc, rad; float power, range;
            lampOf(k, lp, lc, power, range, rad);
            for (int j = 0; j < 2; j++) {
                vec2 r = rnd2(px, k0 + float(k * 2 + j)), r2 = rnd2(px, k0 + 20.0 + float(k * 2 + j));
                vec3 L = lp + (vec3(r, r2.x) * 2.0 - 1.0) * rad - p;
                float d2 = dot(L, L), d = sqrt(d2); L /= d;
                float ndl = dot(n, L);
                if (ndl <= 0.0 || d > range) continue;
                Hit hs = trace(o, L);
                if (hs.t < d - 0.03) continue;                                  // something stands in the way
                vec3 c = lc * (power / (1.0 + d2) * smoothstep(range, range * 0.4, d) * ndl);
                if (k == 2 && L.y < 0.0 && L.y > -0.78) c *= vec3(0.55, 0.40, 0.26);   // out through the cloth of the reading lamp's shade
                E += c * 0.5;
            }
        }
        // the city's light, through the panes
        for (int j = 0; j < 2; j++) {
            vec2 r = rnd2(px, k0 + 30.0 + float(j)), r2 = rnd2(px, k0 + 33.0 + float(j));
            vec3 d = normalize(MOON + (vec3(r, r2.x) - 0.5) * 0.10);
            float ndm = dot(n, d);
            if (ndm <= 0.0) continue;
            Hit hs = trace(o, d);
            if (hs.m == M_WINDOW) E += MOON_C * (ndm * 1.6 * 0.85 * 0.5);
        }
        // what the room throws back, and how open the place is
        noLamps = false;
        vec3 back = vec3(0.0); float open = 0.0;
        for (int k = 0; k < BOUNCE; k++) {
            vec2 r = rnd2(px, k0 + 36.0 + float(k) * 0.5);
            float ph = 6.2832 * r.x, sr = sqrt(r.y);
            vec3 d = normalize((t1 * cos(ph) + t2 * sin(ph)) * sr + n * sqrt(max(1.0 - r.y, 0.0)));
            Hit hb = trace(o, d);
            open += smoothstep(0.0, 0.5, hb.t);
            if (hb.m == M_BULB) continue;                                       // the lamps are counted above
            back += min(shade(hb, d, o + d * hb.t, surfaceUV(hb), vec2(0.0), vec2(0.0)), vec3(3.0));
        }
        noGlass = false;
        E += back / float(BOUNCE);
        E += mix(vec3(0.05, 0.04, 0.03), vec3(0.09, 0.11, 0.12), n.y * 0.5 + 0.5) * (0.35 * open / float(BOUNCE));   // light that has bounced more than once
    }
    E /= float(SETS);
    fragColor = vec4(clamp((log2(E + 0.01) + 6.64) / 10.0, 0.0, 1.0), 1.0);
}
#else
// One leg through its stride, gu 0..1 (0 the heel comes down, 0.6 the toe leaves): how far the boot is ahead
// of you (-) or behind (+), the same for the knee, how far the boot is off the floor, how bent the knee is.
// On the floor the leg is straight and slides back under you. Then the knee goes: it bends and comes forward
// while the boot is still behind, the boot follows tucked close under it, and at the end the shin swings out
// and the heel comes down. (The body picture's own heights: ankle 0.478, knee 0.590.)
vec4 legAt(float gu) {
    gu = fract(gu);
    float sw = clamp((gu - 0.60) / 0.40, 0.0, 1.0);
    float kp = clamp(sw / 0.72, 0.0, 1.0);          kp = kp * kp * kp * (10.0 + kp * (6.0 * kp - 15.0));   // the knee: early
    float gs = clamp((sw - 0.12) / 0.88, 0.0, 1.0); gs = gs * gs * gs * (10.0 + gs * (6.0 * gs - 15.0));   // the boot: after it
    float gait = gu < 0.60 ? 1.0 - 2.0 * gu / 0.60 : 2.0 * gs - 1.0;
    float kneeUp = gu < 0.60 ? 0.0 : sin(3.14159 * kp);
    float go = -gait * (gait > 0.0 ? 0.190 : 0.130);      // it reaches further ahead of you than it trails behind: behind, it is under you
    float kneeAt = gu < 0.60 ? 0.495 * go : 0.495 * mix(0.130, -0.190, kp) - 0.040 * kneeUp;
    float over = 0.478 + go - (0.590 + kneeAt - 0.040);   // the boot cannot be left behind its own knee
    go -= 0.5 * (over + sqrt(over * over + 0.0005));
    return vec4(go, kneeAt, gu < 0.60 ? 0.0 : sin(3.14159 * gs), kneeUp);
}

// Where a hand is held when it does nothing but be yours: how far down the view the arm sits (in the picture's
// own heights) and how it is turned. am: how much of it is in view (0: hanging below it).
const float HAND_REST = 0.20;                             // (low: they hang, they are not put up)
vec2 handAt(int i, float am) {
    float side = float(i), sw = sin(stride + (1.0 - side) * 3.14159 - 0.38);        // +1: this arm is at the front of its swing (an arm follows its leg a moment late)
    sw = sw * (1.25 - 0.25 * sw * sw);                                              // it hangs a little at each end of the swing
    float lift = 0.5 + 0.5 * sw; lift = lift * lift * (3.0 - 2.0 * lift);
    lift = mix(HAND_REST + 0.04 * side + 0.010 * sin(1.35 * time + 0.5 * side), lift, striding);   // standing: not quite alike, and breathing
    lift = mix(lift, 0.90 + 0.04 * side, leap);                                     // in a jump both come up together (not quite alike)
    float own = 1.0;
    if (i == 1 && toss > 0.0 && toss < 1.0) {                                       // a throw: up with the thing in it, whipped down past its place, and home (Main.qml's hand() is the same sum)
        float up = smoothstep(0.0, 0.42, toss) * (1.0 - smoothstep(0.47, 0.60, toss)), dip = smoothstep(0.49, 0.62, toss) * (1.0 - smoothstep(0.66, 0.97, toss));
        lift = mix(lift, 1.45, up) - 0.30 * dip; own = 1.0 - max(up, dip);
    }
    float tilt = clamp(pitch, -0.45, 1.2) * 0.75 * (1.0 - leap);                    // looking up they sink out of it, looking down they come a little into it
    float down = max(mix(0.80, mix(0.56, 0.06, lift), am) + 0.012 * sin(2.0 * stride) * striding + (tilt > 0.0 ? tilt * own : tilt), -0.18);      // (never so high that the sleeve ends in the view)
    return vec2(down, (1.0 - 2.0 * side) * mix(0.16, -0.06 - 0.10 * leap, lift) * am);  // back: flatter and lower; forward: more upright; thrown up: turned in a little
}
void main() {
    late = int(gl_FragCoord.x) >> 20;
    vec2 q = qt_TexCoord0;
    vec2 ndc = vec2(q.x * 2.0 - 1.0, 1.0 - q.y * 2.0);
    float cp = cos(pitch), sp = sin(pitch), cy = cos(yaw), sy = sin(yaw);
    vec3 f = vec3(-sy * cp, sp, -cy * cp), r = vec3(cy, 0.0, -sy), u = cross(r, f);
    if (dizzy > 0.001) {
        // The third rakija. Your head sways and tips, the room swims, and you see two of everything: every
        // other small square of the picture looks a little to one side, the rest a little to the other.
        float a = time * 2.4, eye = mod(floor(gl_FragCoord.x * 0.5) + floor(gl_FragCoord.y * 0.5), 2.0) * 2.0 - 1.0;
        float yw = yaw + dizzy * (0.085 * sin(a) + eye * 0.020 * (1.0 + 0.5 * sin(a * 0.7))), pt = pitch + dizzy * 0.050 * sin(a * 1.31 + 1.0), roll = dizzy * 0.085 * sin(a * 0.83 + 2.0);
        cp = cos(pt); sp = sin(pt); cy = cos(yw); sy = sin(yw);
        f = vec3(-sy * cp, sp, -cy * cp); r = vec3(cy, 0.0, -sy); u = cross(r, f);
        vec3 r2 = r * cos(roll) + u * sin(roll); u = u * cos(roll) - r * sin(roll); r = r2;
        ndc += dizzy * 0.030 * vec2(sin(ndc.y * 3.0 + time * 3.1), cos(ndc.x * 2.6 + time * 2.7));
    }
    vec3 rd = normalize(f + (ndc.x * aspect * r + ndc.y * u) * tanFov);
    rdx = dFdx(rd); rdy = dFdy(rd);                   // from one pixel to the next: taken here, where every pixel does the same (stepOn)
    if (sip > 0.0745 && sip < 0.0755 && touch.w > 0.0 && touch.w < 1.0) {             // in your hand, on its way up from the table or back to it: where the finger ends are (see below)
        vec3 g0 = vec3(GLASS1.x, 0.67 + TBY, GLASS1.y + TBZ), gw = g0 - cam;
        float gd = max(dot(gw, f), 0.25), gc = smoothstep(0.0, 0.44, touch.w) * (1.0 - smoothstep(0.58, 1.0, touch.w));
        vec2 gs = vec2(dot(gw, r), -dot(gw, u)) / (gd * tanFov);                        // across and down, in halves of the view's height
        gs = mix(vec2(gs.x + 0.20, 1.72), gs, gc);
        gOff = cam + f * gd + (r * gs.x - u * gs.y) * gd * tanFov - g0; gCarried = true;
    }
    catNear = 1.0; catSeen = false;
    // Twice round only for glass: first what you see, then what is behind it. (One loop and not two calls,
    // or the whole room is in the program twice, and a machine takes twice as long to make it ready.)
    Hit h; vec3 p = cam, col = vec3(0.0), behind = vec3(0.0), bent = rd, air = vec3(0.0); vec2 uv, dx, dy;
    bool clean = capture > 0.5;                       // a picture to turn into a photo: no glow, no lens
    float furNear = 1.0, furT = 0.0; vec3 furP = vec3(0.0), furF = vec3(0.0); bool furSeen = false;
    for (int pass = 0; pass < 2; pass++) {
    Hit hb = trace(p, bent);
    if (pass == 0) {
    h = hb;
    dartsHit(cam, rd, h);
    // (read so, the chip does not work out beforehand, and keep, all that follows from where you stand)
    hoopHit(cam + float(late), rd, h);
    catHit(cam, rd, h);                               // she is looked for once, along the line from your eye: kept out of trace() and shade(), the room's own work is no slower for her
    furNear = catNear; furT = catNearT; furP = catNearP; furF = catNearF; furSeen = catSeen;       // (kept now: other rays are sent later)
    p = cam + rd * h.t;
    uv = surfaceUV(h);
    dx = dFdx(uv); dy = dFdy(uv);
    vec3 sx = stepOn(h, rd, rdx), sy_ = stepOn(h, rd, rdy);
    if (dot(dx, dx) > min(0.01, 16.0 * dot(sx, sx))) dx = vec2(0.0);           // more than the look itself moves: across an edge between two surfaces, no slope
    if (dot(dy, dy) > min(0.01, 16.0 * dot(sy_, sy_))) dy = vec2(0.0);
    if (capture > 1.5) {                              // depth for the photo tools: metres / 16 in 16 bits
        float v = floor(clamp(h.t / 16.0, 0.0, 1.0) * 65535.0 + 0.5);
        fragColor = vec4(floor(v / 256.0) / 255.0, mod(v, 256.0) / 255.0, 0.0, 1.0);
        return;
    }
    // light that hangs in the air: glow round the lamps and dust in the city light
    if (!clean) {
        air += halo(cam, rd, h.t, vec3(0.0, 2.84, 0.45), vec3(1.0, 0.75, 0.5)) * DIM;
        air += halo(cam, rd, h.t, vec3(-2.54, 1.95, LP1.z), vec3(1.0, 0.6, 0.3)) * DIM;
        if (hatchLit()) air += halo(cam, rd, h.t, HATCH + vec3(0.0, BAY_BULB.y, -0.02), vec3(1.0, 0.62, 0.28)) * (0.035 + 0.006 * sin(time * 3.0)) * hatchFlare();
        air += halo(cam, rd, h.t, vec3(1.95, 1.47, -1.95), vec3(1.0, 0.6, 0.3) * 0.6) * DIM;
        if (partyOn > 0.5) air += halo(cam, rd, h.t, vec3(0.80, 1.320, Z1 - 0.012), vec3(1.0, 0.25, 0.62) * 0.22);
        if (party > 0.004) air += (halo(cam, rd, h.t, PIN0, PINC0) + halo(cam, rd, h.t, PIN1, PINC1) + halo(cam, rd, h.t, PIN2, PINC2)) * party * 0.55
                                + halo(cam, rd, h.t + BALL_R, BALL, vec3(0.9, 0.8, 0.9)) * party * 0.30;
        if (privacy > 0.5) air += halo(cam, rd, h.t, vec3(-0.80, 1.320, Z1 - 0.012), vec3(1.0, 0.72, 0.15) * 0.22);
        // dust in the window's light: it falls from the window down and into the room, inside this box
        vec3 inv = 1.0 / mix(rd, vec3(1e-6), lessThan(abs(rd), vec3(1e-6)));
        vec3 t0 = (vec3(WIN_LO.x, 0.0, Z0) - cam) * inv, t1 = (vec3(WIN_HI.x + 1.45, WIN_HI.y, Z0 + 1.60) - cam) * inv;
        vec3 ta = min(t0, t1), tb3 = max(t0, t1);
        float ta1 = max(max(max(ta.x, ta.y), ta.z), 0.0), tb1 = min(min(min(tb3.x, tb3.y), tb3.z), min(h.t, 6.0));
        if (tb1 > ta1) {
            float beam = 0.0, jit = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));   // a still, fine dither
            for (int i = 0; i < 4; i++) {
                vec3 b = cam + rd * mix(ta1, tb1, (float(i) + jit) / 4.0);
                beam += paneMask(faceUV(b + MOON * ((Z0 - b.z) / MOON.z), WIN_LO, WIN_HI));
            }
            air += MOON_C * beam / 4.0 * (tb1 - ta1) * 0.012;
        }
    }
    {   // her coat; or, on a ray that only just missed her, the hairs that stand out past her edge
        Hit hc = h;
        bool rim = h.m != M_CAT && furSeen && furT < h.t && catEdge(rd, furT, furNear, furP, furF, hc);
        if (h.m == M_CAT || rim) {
            vec3 cc = shown(catColour(hc, rd, rim ? cam + rd * furT - hc.n * furNear : p), hc.t, air);
            if (!rim) { col = cc; break; }
            catRim = vec4(cc, catEdgeCover(furNear, furF));
        }
    }
    } else { uv = surfaceUV(hb); dx = vec2(0.0); dy = vec2(0.0); }
    vec3 seen = colourOf(pass == 0 ? h : hb, pass == 0 ? cam : p, bent, uv, dx, dy, pass == 0 ? air : vec3(0.0));
    if (pass > 0) { behind = seen; break; }
    col = seen;
    if (h.m != M_GLASS) break;
    {   // which way the look goes on behind the glass
        float r = h.hi.x - h.lo.x;
        bool mouth = r > 0.02 && r < 0.03 && h.n.y > 0.5 && length(p.xz - h.lo.xz - vec2(0.0, TBZ) - (gCarried && length(h.lo.xz - GLASS1) < 0.01 ? gOff.xz : vec2(0.0))) < 0.019;    // straight down into a glass: nothing to bend it
        bent = mouth ? rd : refract(rd, h.n, 0.87);
        if (dot(bent, bent) < 0.5) bent = rd;
        noGlass = true;
    }
    }
    noGlass = false;
    if (h.m == M_GLASS) {                                    // glass: what is behind it, bent and tinted, under its own glints
        // Which piece this is: the bottle's body, its shoulder (a ball), its neck and lip, or one of the small glasses.
        vec3 off = gCarried && length(h.lo.xz - GLASS1) < 0.01 ? gOff : vec3(0.0);
        float r = h.hi.x - h.lo.x, ly = p.y - TBY - off.y;                      // ly: height in the table's own frame
        bool body = r > 0.04, shot = r > 0.02 && r < 0.03;
        vec2 axis = h.lo.xz + vec2(0.0, TBZ) + off.xz;                                   // where it stands
        float Ri = (body ? 0.045 : 0.022) - 0.003;                              // the inside of its wall
        float level = body ? 0.800 - 0.007 * sips : 0.686, foot = body ? 0.650 : 0.654;   // the rakija's surface (the bottle goes down a glass at a time); the top of the thick glass foot
        if (shot && length(h.lo.xz - GLASS1) < 0.01) level = mix(foot, level, glass);     // the glass you drink from, the one nearer your hand: emptied, then poured again
        bool mouth = shot && h.n.y > 0.5 && length(p.xz - axis) < Ri;           // looking straight down into a glass: nothing to bend the view
        float fres = mouth ? 0.0 : pow(1.0 - abs(dot(h.n, rd)), 3.0);
        // How far the look runs through rakija: in at the side below its surface, or down through its surface from above.
        float path = 0.0, sheen = 0.0;
        float flat2 = max(dot(bent.xz, bent.xz), 1e-4), down = max(-bent.y, 1e-3);
        if (body || shot) {
            if (!mouth && abs(h.n.y) < 0.5 && ly < level && ly > foot) {
                float across = 2.0 * Ri * max(-dot(h.n.xz, bent.xz), 0.0) / flat2;           // to the far wall
                path = min(across, bent.y < 0.0 ? (ly - foot) / down : (level - ly) / max(bent.y, 1e-3));
            } else if (bent.y < 0.0 && ly >= level) {
                vec3 s = p + bent * ((ly - level) / down);                                    // where the look meets the surface, if it does
                vec2 e = s.xz - axis;
                if (dot(e, e) < Ri * Ri) {
                    float out2 = (-dot(e, bent.xz) + sqrt(max(dot(e, bent.xz) * dot(e, bent.xz) - flat2 * (dot(e, e) - Ri * Ri), 0.0))) / flat2;   // on to the wall
                    path = min(out2, (level - foot) / down);
                    sheen = 0.03 + 0.5 * pow(1.0 - down, 4.0);                               // the surface throws back the room, most at a low angle
                }
            }
        }
        vec3 through = path > 0.0 ? exp(-vec3(1.1, 4.2, 19.0) * path) : vec3(0.92, 0.96, 0.94);   // plum brandy from the barrel: gold, deeper where there is more of it
        float much = path > 0.0 ? 1.0 - exp(-path * 75.0) : 0.0;                           // how much rakija the look passes through, 0..1
        col += behind * through * (1.0 - 0.6 * fres) * (1.0 - 0.60 * much);                // (what is behind it shows less, the more of it there is)
        if (path > 0.0) {
            // Rakija in a lit room is bright: the lamps' light comes through it from every side. Pale gold where
            // it is thin, honey where the look runs the whole width of the bottle.
            // It holds its gold from wherever you stand: light reaches the spirit from this side, from the far
            // side and from above, and whichever is brightest shows through. (Lit from your side only, it went
            // clear and dark when you stood between it and the lamp.)
            vec3 toYou = normalize(vec3(-rd.x, 0.45, -rd.z));
            vec3 lamp = max(max(lightOn(p, toYou), lightOn(p, vec3(-toYou.x, toYou.y, -toYou.z))), lightOn(p, vec3(0.0, 1.0, 0.0)));
            vec3 gold = mix(vec3(1.00, 0.78, 0.13), vec3(0.96, 0.58, 0.045), smoothstep(0.0, 0.085, path));
            float edge = mouth ? 0.0 : 1.0 - abs(dot(h.n, rd));                               // toward the side of the bottle or glass, as you see it
            col += gold * lamp * much * 0.27 * (1.0 - 0.50 * edge * edge);                    // clear spirit: deepest and darkest at its edges
            col += vec3(0.075, 0.062, 0.040) * lamp * sheen;
        }
        if (!mouth && abs(h.n.y) < 0.5 && (body || shot)) {
            col += vec3(0.11, 0.095, 0.060) * exp(-pow((ly - level) / 0.0013, 2.0));        // the bright line where the surface meets the glass,
            col *= 1.0 - 0.22 * exp(-pow((ly - level + 0.0035) / 0.0022, 2.0));              // darker just under it,
            col += vec3(0.035, 0.036, 0.034) * exp(-pow((ly - foot) / 0.0016, 2.0));        // and the line of the foot
        }
        if (shot && (h.n.y > 0.5 ? !mouth : ly > 0.6985)) col += vec3(0.034, 0.036, 0.036);   // the rim of a glass catches the light
        if (body && ly > 0.700 && ly < 0.772 && abs(h.n.y) < 0.5) {              // the bottle's paper label, all the way round
            // A printed label, three times round so one face looks at the room and one at the chair: cream paper,
            // a gold band and a fine rule along each edge, a plum with its leaf, the name, and an ornament under it.
            const float LH = 0.018, LR = 0.045, THIRD = 2.0943951;                 // a letter's height, the bottle's radius, a third of the way round
            float th = atan(h.n.z, h.n.x) - 2.76;                                  // 0 where the name faces the middle of the room
            vec3 paper = vec3(0.50, 0.455, 0.345) * (0.90 + 0.10 * vnoise(vec2(th * 40.0, p.y * 600.0)));
            float aa = max(length(dFdx(p)), length(dFdy(p))) / LH + 1e-4;          // one pixel, in letter heights
            float sy = (ly - 0.736) / LH;                                          // up from the middle of the label, in letter heights (it runs from -2 to 2)
            float su = -(mod(th + THIRD * 0.5, THIRD) - THIRD * 0.5) * LR / LH;    // along it from the middle of a face, to the reader's right
            float u = su + 2.04, v = sy + 0.78;                                    // the name's own frame
            float ink = 0.0;
            if (u > -0.3 && u < 4.4 && v > -0.3 && v < 1.3) ink = 1.0 - smoothstep(0.082 - aa, 0.082 + aa, rakijaD(vec2(u, v)));
            float gap = mod(th, THIRD) - THIRD * 0.5;                              // 0 half way between two faces
            ink = max(ink, 1.0 - smoothstep(0.13 - aa, 0.13 + aa, abs(gap * LR / LH) + abs(sy)));                     // a diamond between them
            ink = max(ink, 1.0 - smoothstep(0.020 - aa, 0.020 + aa, abs(abs(sy) - 1.52)));                             // a fine rule inside each band
            float orn = max(abs(sy + 1.14) - 0.016, max(0.30 - abs(su), abs(su) - 1.45));                              // under the name: a rule each side
            ink = max(ink, 1.0 - smoothstep(-aa, aa, orn));
            ink = max(ink, 1.0 - smoothstep(0.085 - aa, 0.085 + aa, abs(su) + abs(sy + 1.14)));                        // of a small diamond
            paper = mix(paper, vec3(0.030, 0.022, 0.018), ink * (0.86 + 0.14 * vnoise(vec2(th * 300.0, p.y * 2500.0))));   // brown-black ink
            float band = smoothstep(1.66 - aa, 1.66 + aa, abs(sy));                                                    // the gold bands
            paper = mix(paper, vec3(0.50, 0.33, 0.070) * (0.85 + 0.30 * vnoise(vec2(th * 90.0, p.y * 900.0))), band);
            vec2 pl = vec2(su, sy - 0.95) / 1.25;                                                                             // the plum, over the name
            float leaf = length(vec2(dot(pl - vec2(0.33, 0.20), vec2(0.82, 0.57)) / 0.25, dot(pl - vec2(0.33, 0.20), vec2(-0.57, 0.82)) / 0.095)) - 1.0;
            paper = mix(paper, mix(vec3(0.045, 0.110, 0.040), vec3(0.090, 0.180, 0.060), smoothstep(-0.6, 0.2, leaf)), 1.0 - smoothstep(-aa * 6.0, aa * 6.0, leaf));
            float stem = length(pl - vec2(0.02, 0.27) - vec2(0.09, 0.15) * clamp(dot(pl - vec2(0.02, 0.27), vec2(0.09, 0.15)) / 0.0306, 0.0, 1.0)) - 0.022;
            paper = mix(paper, vec3(0.060, 0.040, 0.020), 1.0 - smoothstep(-aa, aa, stem));
            float plum = length(pl / vec2(0.31, 0.34)) - 1.0;
            vec3 skin = mix(vec3(0.085, 0.030, 0.100), vec3(0.230, 0.110, 0.290), smoothstep(0.16, 0.0, length(pl - vec2(-0.10, 0.11))));
            skin *= 1.0 - 0.35 * smoothstep(0.035, 0.0, abs(pl.x - 0.05 - 0.10 * pl.y * pl.y));                        // the crease down it
            paper = mix(paper, skin, 1.0 - smoothstep(-aa * 3.0, aa * 3.0, plum));
            vec3 c = paper * lightOn(p, h.n) * 1.35;
            col = clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
        }
    }
    // The privacy switch has just been thrown, and the room answers. Turned on: a ring of signal-yellow light
    // leaves the switch and crosses every surface, a few fainter rings following it like ripples. Turned off: a
    // duller ring is drawn back in to the switch from the far corners. Either way the lamps dip for an instant,
    // as they do when a relay closes.
    if (!clean && flip < 2.6) {
        const vec3 SW = vec3(-0.80, 1.33, Z1 - 0.03);
        const float SPEED = 4.4, FAR = 5.9;                                // metres a second; the farthest corner from the switch
        bool on = privacy > 0.5;
        float x = (on ? SPEED * flip : FAR - SPEED * flip) - length(p - SW);    // how far this point is inside the ring
        float px1 = max(length(dFdx(p)), length(dFdy(p))) + 1e-5;         // one pixel, in metres, so the ring's edge stays clean far off
        float ring = exp(-pow(x / (0.022 + px1), 2.0));                    // the ring itself
        float glow = 0.30 * exp(-pow(x / (x > 0.0 ? 0.32 : 0.07), 2.0));   // its light on what it has just passed
        float train = x > 0.0 ? 0.42 * pow(0.5 + 0.5 * cos(6.2831853 * x / 0.26), 14.0) * exp(-x / 0.85) : 0.0;   // the ripples inside it
        if (!on) train *= smoothstep(0.0, 0.18, flip);
        col += (on ? vec3(1.0, 0.78, 0.13) : vec3(0.82, 0.27, 0.10)) * (ring + glow + train) * 0.62;
        col *= 1.0 - 0.24 * exp(-flip * 13.0);
    }
    // Your own legs and feet, from pictures taken from your own eyes looking down at yourself: one
    // standing, one sitting. The picture is not laid on the screen: it is seen again from where it was taken.
    // Each point of the view is a direction from your eyes; turned into your body's own frame (ahead, to your
    // right, down) that direction is a point of the picture. So your boots stand on the room's floor, at
    // their true size and distance, and stay where they are however you turn your head. What stands nearer
    // your eyes than your legs do (the desk over your knees, the cat at your feet) hides them. Walking, each
    // boot goes forward and back in its turn. (One picture holds arms and legs.)
    const float LEGS_TOP = 0.19;            // down to here the legs' picture is not yours: the vase's flowers lie in its upper strip
    const float ARMS_U = 0.242014, LEGS_U = 0.242982, SEAT_U = 0.439013, LEGS_W = 0.195063, GLASS_U = 0.635044, GLASS_STEP = 0.121975, GLASS_W = 0.121007;
    // the ball of wool's own shadow, close under it
    if (musDo.w > 0.5 && cam.y + rd.y * h.t < 0.006 && h.m != M_MUS) {              // and the mouse's
        vec2 dm = cam.xz + rd.xz * h.t - mus.xz; dm = vec2(cos(mus.w) * dm.x + sin(mus.w) * dm.y, cos(mus.w) * dm.y - sin(mus.w) * dm.x);
        col *= 1.0 - 0.62 * smoothstep(1.25, 0.45, length((dm + vec2(0.004 + 0.012 * musDo.y, 0.0)) / vec2(0.056 - 0.018 * musDo.y, 0.030)));
    }
    if (wool.y > 0.01 && cam.y + rd.y * h.t < 0.03 && h.m != M_WOOL) {
        vec3 F0 = cam + rd * h.t;
        vec2 dw = F0.xz - (wool.xz + (wool.xz - vec2(0.0, 0.45)) * (wool.y / 2.78));
        col *= 1.0 - 0.52 * smoothstep(0.085 + 0.25 * (wool.y - 0.05), 0.02, length(dw)) / (1.0 + 3.0 * (wool.y - 0.05));
    }
    if (cam.y + rd.y * h.t < 0.006 && !(h.m == M_HOOP)) {                             // and of the hoop's ball
        vec2 db = cam.xz + float(late) + rd.xz * h.t - hoopBall.xz; float up1 = hoopBall.y + float(late) - 0.045;
        col *= 1.0 - 0.55 * smoothstep(0.075 + 0.25 * up1, 0.015, length(db)) / (1.0 + 3.0 * up1);
    }
    // The shadow you throw. The lamp in the ceiling is above and to one side of you, so on the floor on the
    // far side of you lie the shadows of your legs, stretching away from your boots, and beyond them the
    // broad one of your body and head. Each point of the floor looks back toward the lamp, and asks whether
    // some part of you is in the way: for your legs, the picture itself, seen from your own eyes at the
    // height that part of you has; for the rest of you, a round column on your shoulders.
    // Your body has a direction of its own: you look about, and it stays; it follows when it must (bodyYaw). And
    // when you go down on your heels your legs are under you: they and their shadow go from your view together.
    float bs = sin(bodyYaw), bc = cos(bodyYaw), low0 = 1.45 - sitLow - cam.y, legsOn = 1.0 - smoothstep(0.10, 0.30, low0), seated = smoothstep(0.05, 0.27, sitLow);
    vec3 br = vec3(bc, 0.0, -bs);
    // what your right hand is busy with: then it is neither on your thigh nor swinging
    float use1 = max(max(sip, touch.w), toss > 1.0 ? toss - 1.0 : 0.0), free1 = use1 > 0.0 ? 1.0 - smoothstep(0.0, 0.10, use1) * (1.0 - smoothstep(0.90, 1.0, use1)) : 1.0;
    float tossAmt = toss > 1.0 ? 0.0 : smoothstep(0.0, 0.10, toss) * (1.0 - smoothstep(0.80, 0.98, toss));
    if (!clean && h.t < 4.0 && cam.y + rd.y * h.t < 0.03 && seated < 0.5 && legsOn > 0.01) {
        const vec3 LAMP = vec3(0.0, 2.78, 0.45);
        vec3 F = cam + rd * h.t;
        vec2 away = F.xz - cam.xz;
        if (dot(away, away) < 2.6 * 2.6) {
            float shade = 0.0, num = 0.0, den = 0.0;      // (the heights are blended, not laid over each other: or the shadow of a leg is a ladder)
            const float TILT = -0.0873, WIDE = 0.880;
            float ct0 = cos(TILT), st0 = sin(TILT);
            for (int k = 0; k < 5; k++) {
                float hk = k == 0 ? 0.05 : k == 1 ? 0.22 : k == 2 ? 0.44 : k == 3 ? 0.68 : 0.95;
                vec3 d = F + (LAMP - F) * (hk / LAMP.y) - vec3(cam.x, min(cam.y, 1.45), cam.z);   // the point at that height on the way to the lamp, from your eyes
                float ah = -(d.x * bs + d.z * bc), ac = dot(d, br), dn = -d.y;
                float a1o = ah * ct0 - dn * st0, d1o = dn * ct0 + ah * st0;
                if (d1o < 0.25) continue;
                vec2 lo = vec2(0.5 + ac / d1o / WIDE, 0.5 - a1o / d1o / WIDE);
                if (lo.x < 0.02 || lo.x > 0.98 || lo.y < 0.20 || lo.y > 0.98) continue;
                float upo = 0.05 + 0.85 * smoothstep(0.478, 0.700, lo.y) + 0.18 * smoothstep(0.700, 0.76, lo.y);
                // (The picture's sheet has other things above your boots and beside you. Out of focus they would run
                // into this and lie on the floor as a shade with straight edges: so the soft picture is not read
                // nearer to them than it is blurred, and what it says dies away toward the picture's edges.)
                float lodK = 5.4 + 1.6 * hk, rowK = LEGS_TOP + 2.0 * exp2(lodK) / 1598.0;                 // the higher the part, the softer its shadow
                vec3 ts = textureLod(armsTex, vec2(LEGS_U + lo.x * LEGS_W, max(lo.y, rowK)), lodK).rgb;
                float there = 1.0 - clamp(ts.b - max(ts.r, ts.g), 0.0, 1.0);
                there *= smoothstep(0.02, 0.12, lo.x) * smoothstep(0.98, 0.88, lo.x) * smoothstep(0.20, rowK, lo.y) * (1.0 - smoothstep(0.58, 0.76, lo.y));      // (and toward your hips: from your belt up the round column below is your shadow)
                float wk = 1.0 - smoothstep(0.10, 0.34, abs(upo - hk));                                 // how much this height has to say about this row of the picture
                num += wk * smoothstep(0.25, 0.75, there) * (1.0 - 0.35 * hk); den += wk;
            }
            shade = num / max(den, 0.30);
            // your body and head: from your belt to the top of your head
            vec2 s0 = LAMP.xz + (cam.xz - LAMP.xz) * (LAMP.y / (LAMP.y - 1.0)), s1 = LAMP.xz + (cam.xz - LAMP.xz) * (LAMP.y / (LAMP.y - 1.62));
            vec2 pa = F.xz - s0, ba = s1 - s0;
            float along = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0), rad = mix(0.30, 0.36, along);
            shade = max(shade, 0.62 * smoothstep(rad * 1.45, rad * 0.45, length(pa - ba * along)));
            col *= 1.0 - 0.68 * shade * legsOn * (1.0 - 2.0 * seated);
        }
    }
    // The net under the hoop's ring: a tube that narrows, knotted in diamonds, looked at through its near side and at its far
    // one. It swells and swings for a moment when a ball has come through (hoopBall.w).
    if (sBox(cam + float(late), 1.0 / rd, vec3(-0.125, RING.y - NET_H - 0.02, RING.z - 0.125), vec3(0.125, RING.y, RING.z + 0.125)) < h.t) {
        float swell = hoopBall.w + float(late), low1 = 0.060 + 0.012 * swell, tall = NET_H * (1.0 - 0.10 * swell), k = (0.103 - low1) / tall, left = 1.0; vec3 o = cam + float(late) - RING;
        float r0 = 0.103 + k * o.y, a = dot(rd.xz, rd.xz) - k * k * rd.y * rd.y, b = dot(o.xz, rd.xz) - r0 * k * rd.y, c = dot(o.xz, o.xz) - r0 * r0, q = b * b - a * c;
        float foot = 0.5 * (length(rdx) + length(rdy)), seen = 0.0;
        if (q > 0.0 && a > 1e-6) for (int i = 0; i < 2; i++) {
            float t = (-b + (i == 0 ? -1.0 : 1.0) * sqrt(q)) / a; vec3 e = o + rd * t; float s = -e.y / tall;
            if (t <= 0.0 || t > h.t || s < 0.0 || s > 1.0) continue;
            float rr = length(e.xz), turn = atan(e.z, e.x) / 6.2832 * 12.0 + 0.10 * swell * sin(s * 9.0 + time * 14.0), rows = s * 2.5, cell = 6.2832 * rr / 12.0;
            vec2 u = vec2(turn + rows, turn - rows); vec2 g = (0.5 - abs(fract(u) - 0.5)) * cell * 0.62;       // to the nearest cord of each way
            float px1 = max(foot * t, 1e-5) * mix(1.0, 1.8, 1.0 - abs(dot(normalize(e.xz), rd.xz))), wide = 0.0034;
            float on = clamp((0.5 * (wide + px1) - min(g.x, g.y)) / px1, 0.0, 1.0) * min(1.0, wide / px1);
            seen += left * on * (i == 0 ? 1.0 : 0.62); left *= 1.0 - on;
        }
        if (left < 0.999) col = col * left + vec3(0.60, 0.58, 0.53) * seen * lightOn(RING - vec3(0.0, 0.08, 0.10), vec3(0.0, 0.5, -0.866));
    }
    // The down of the wool, all over it: hairs cut through at ten heights, from their ends inwards, fewer the farther out. And its
    // loose end, thinner than most pixels, so each of its pieces covers as much of one as it is wide there.
    vec3 wo = wool.xyz + float(late) - cam; float wb = dot(wo, rd), wd2 = dot(wo, wo) - wb * wb;
    if (wool.y > 0.01 && wb > 0.0 && wd2 < 0.040) {
        float cover = 0.0, near = wb, lit = 1.0, foot = 0.5 * (length(rdx) + length(rdy)); vec3 up = vec3(0.0, 1.0, 0.0);
        if (wd2 < 0.00384 && wb - 0.062 < h.t) {
            float soft = clamp(foot * wb / 0.0018, 0.0, 1.0), left = 1.0, tone = 0.0;
            for (int i = 0; i < 10; i++) {
                float e = 1.0 - (float(i) + 0.5) / 10.0, r = 0.0485 + 0.0135 * e, in2 = r * r - wd2;                // e: 1 at the ends of the longest hairs, 0 at the yarn
                if (in2 <= 0.0) continue;
                float t = wb - sqrt(in2); if (t > h.t + 0.002) break;
                vec3 o = (rd * t - wo) / r, q = woolIn(o); q += 0.22 * e * (vec3(noise3(q * 6.0), noise3(q.yzx * 6.0 + 9.0), noise3(q.zxy * 6.0 + 21.0)) - 0.5);     // they curl
                float hair = mix(0.55 * noise3(q * 38.0) + 0.45 * noise3(q * 83.0 + 5.0), 0.5, 0.6 * soft);
                float side = 1.0 + dot(o, rd), on = smoothstep(0.28 + 0.46 * e, 0.50 + 0.46 * e, hair) * mix(0.10, 0.60, side * (2.0 - side));      // seen from above the strands show through
                if (left > 0.999) { up = o; near = t; }
                tone += left * on * (0.60 + 0.62 * e); left *= 1.0 - on;
            }
            cover = 1.0 - left; lit = cover > 0.001 ? tone / cover : 1.0;
        }
        for (int g = 0; g < 2; g++) {
            mat4 T = g == 0 ? thr0 : thr1;
            vec3 so = vec3(T[0].w, T[1].w, T[2].w) + float(late) - cam; float sb = dot(so, rd);
            if (dot(so, so) - sb * sb > T[3].w * T[3].w) continue;
            for (int i = 0; i < 4; i++) {
                vec3 a = T[i].xyz + float(late), ab = (i < 3 ? T[i + 1].xyz : g == 0 ? thr1[0].xyz : a) + float(late) - a, w0 = cam - a;
                float bq = dot(rd, ab), cq = dot(ab, ab), dq = dot(rd, w0), den = cq - bq * bq, sgm = den > 1e-9 ? clamp((dot(ab, w0) - bq * dq) / den, 0.0, 1.0) : 0.0, tw = max(sgm * bq - dq, 0.0);
                float px1 = max(foot * tw, 1e-5), wide = 0.0034, c1 = clamp((0.5 * (wide + px1) - length(w0 + rd * tw - ab * sgm)) / px1, 0.0, 1.0) * min(1.0, wide / px1);
                if (tw < h.t + 0.003 && c1 > cover) { cover = c1; near = tw; lit = 0.85; up = vec3(0.0, 1.0, 0.0); }
            }
        }
        if (cover > 0.004) col = mix(col, vec3(0.80, 0.43, 0.026) * lit * lightOn(cam + rd * near, normalize(up - 0.45 * rd)), cover);
    }
    if (furSeen) {
        // The ends of her fur, past the edge of her: a ray that came within a few millimetres of her coat goes
        // through them (see catEdge: they were given their colour when she was).
        col = mix(col, catRim.rgb, catRim.a);
        // her whiskers: four a side, fine dark hairs that show against anything lighter than she is
        vec3 qo = toHead(toCat(cam, true)), qd = headDir(toCat(rd, false));
        float px = length(rdx) + length(rdy), cover = 0.0, tw;
        if (px < 0.01 && dot(qo, qo) - dot(qo, qd) * dot(qo, qd) < 0.0130) {
            for (int i = 0; i < 8; i++) {
                float z = i < 4 ? 1.0 : -1.0, k = float(i < 4 ? i : i - 4);
                vec3 a = vec3(0.0465 - 0.0030 * k, -0.0170 - 0.0032 * k, 0.0150 * z);
                vec3 b = a + vec3(0.004 - 0.010 * k + (mod(k, 2.0) < 0.5 ? 0.012 : -0.012), 0.012 - 0.013 * k, 0.074 * z);      // (they fan out to the front as well: in one plane they would fall together, seen along it)
                float wc = whisker(qo, qd, a, b, px * 0.5, tw);
                if (tw < h.t + 0.002) cover = max(cover, wc);
            }
            col = mix(col, vec3(0.36, 0.34, 0.31), cover * 0.80);
        }
    }
    if (!clean && pitch < -0.25 && legsOn > 0.01) {
        float ahead = -(rd.x * bs + rd.z * bc), across = dot(rd, br), down = -rd.y;      // this direction, in your body's frame
        // the picture's own axis: almost straight down when you stand (your toes a hand's breadth ahead of
        // your eyes), well forward when you sit (your knees are out in front); and how wide it sees
        float tilt = radians(mix(-5.0, 26.0, seated)), wide = 2.0 * mix(0.440, 0.550, seated);
        float ct = cos(tilt), st = sin(tilt);
        float a1 = ahead * ct - down * st, d1 = down * ct + ahead * st;
        if (d1 > 0.30) {
            vec2 l = vec2(0.5 + across / d1 / wide, 0.5 - a1 / d1 / wide);               // the point of the picture (0,0 its top left)
            bool round1 = seated > 0.5 && l.y > 0.90 && l.y < 2.20 && abs(l.x - 0.5) < 0.78;                    // (sitting: your back, past the picture's lower edge)
            if ((l.x > 0.0 && l.x < 1.0 && l.y > 0.10 && l.y < 1.50) || round1) {      // (from well above your boots: a boot that swings forward goes up the picture)
                // walking: below the knee each leg goes forward (up the picture) and back in its turn; the boot
                // moves whole, the trouser leg above it lengthens and shortens
                const float ANKLE = 0.478, HEM = 0.700;
                // A step is not a pendulum. The foot on the floor goes back under you steadily, for a little
                // more than half the time; then it is picked up and swung forward quickly, nearer your eyes
                // while it is in the air, and set down. Your head sways over the foot that carries you, so
                // your feet, which stay where they are on the floor, shift the other way in your view.
                float walking = striding * (1.0 - seated);
                l.x = 0.5 + (l.x - 0.5) / 1.07;                                           // (a little more of you than the lens made of it)
                // your hips turn as you walk: the hip of the leg that is swinging comes forward with it
                float hipA = -0.013 * sin(stride) * walking;                              // (a little: the walk is in the knees, not the hips)
                vec2 hp = l - vec2(0.5, 1.02);
                l = vec2(0.5, 1.02) + vec2(hp.x * cos(hipA) - hp.y * sin(hipA), hp.x * sin(hipA) + hp.y * cos(hipA));
                float side = l.x < 0.5 ? 1.0 : -1.0;
                float gu = fract((stride - 1.5708) / 6.2831853 + (side > 0.0 ? 0.0 : 0.5));
                // A leg is two parts, thigh and shin, and they swing one after the other (legAt). Every corner
                // of that is rounded off, so nothing in the stride starts or stops with a jerk.
                const float KNEE = 0.590;
                vec4 lg = (legAt(gu - 0.035) + 2.0 * legAt(gu) + legAt(gu + 0.035)) * 0.25 * vec4(walking, walking, 1.0, 1.0);
                float go = lg.x, kneeAt = lg.y, lift = lg.z, kneeUp = lg.w;
                float low = 1.0 - smoothstep(0.56, 0.74, l.y);                            // how far down the leg this is: 1 at the boot
                l.x -= cos(stride - 0.3) * 0.011 * walking * (0.45 + 0.55 * low);
                // (Everything that one leg does and the other does not must die away toward the line between
                // them and toward your hips, where the two are one body: or you come apart down the middle.)
                float apart = smoothstep(0.012, 0.075, abs(l.x - 0.5));
                // The knee. It is a joint of its own between hip and ankle: when the leg swings it goes first,
                // forward and up toward your eyes, and the boot hangs back under it, then swings through.
                float kneeGo = kneeAt * apart;
                vec2 boot = vec2(0.5 - side * 0.100, 0.385 + go);
                l = mix(l, boot + (l - boot) / (1.0 + 0.095 * lift * walking), low);       // the lifted boot is nearer, so larger
                l.x += side * 0.012 * lift * walking * low * smoothstep(0.012, 0.075, abs(l.x - 0.5));   // and passes a little closer to the other
                // the boot lands on its heel, toe up (seen from above it is shorter), rolls flat, and leaves the floor from the toe, heel up
                float heel = max(smoothstep(0.84, 1.0, gu), 1.0 - smoothstep(0.0, 0.09, gu)), toe = smoothstep(0.48, 0.60, gu) * (1.0 - smoothstep(0.62, 0.74, gu));
                if (l.y < ANKLE + go) l.y = ANKLE + go + (l.y - ANKLE - go) / (1.0 - 0.11 * heel * walking + 0.07 * toe * walking);
                float v = l.y < ANKLE + go ? l.y - go
                        : l.y < KNEE + kneeGo ? ANKLE + (l.y - ANKLE - go) * (KNEE - ANKLE) / (KNEE + kneeGo - ANKLE - go)
                        : l.y < HEM ? KNEE + (l.y - KNEE - kneeGo) * (HEM - KNEE) / (HEM - KNEE - kneeGo) : l.y;
                float bent = kneeUp * walking * apart * exp(-pow((v - KNEE) / 0.070, 2.0));   // how much this point is part of a lifted knee
                l.x = (0.5 - side * 0.108) + (l.x - (0.5 - side * 0.108)) / (1.0 + 0.24 * bent);   // nearer your eyes, so wider
                // Sitting, your body stays while you look about, so you can look over your shoulder at your own back:
                // further round than the picture goes. There the jumper goes on in its own cloth and closes round
                // the back of you, well behind where you can look, and nearer your eyes the further up you it is. (vb: how far back, xb: how far across.)
                float vb = v, xb = l.x - 0.4885, back = round1 ? smoothstep(0.90, 0.97, vb) : 0.0;
                float fade = round1 ? 1.0 : smoothstep(1.50, 1.25, v);
                v = v > 0.90 ? 0.90 + 0.098 * (1.0 - exp(-(v - 0.90) / 0.098)) : v;      // towards the picture's lower edge your jumper is drawn out, and so carries on past it
                // how high above the floor this part of you is, and so how far along this line of sight
                // (sitting, your thighs lie a forearm below your eyes whatever the seat, and your boots are on the floor out in front)
                float eyeH = min(cam.y, 1.45);
                float up = seated > 0.5 ? (eyeH - 0.56) * smoothstep(0.425, 0.465, v) + 0.20 * smoothstep(0.66, 0.72, v) + 0.12 * smoothstep(1.05, 1.70, round1 ? vb : 0.0)
                                        : 0.90 * smoothstep(ANKLE, HEM, v) + 0.18 * smoothstep(HEM, 0.76, v);
                float far = (eyeH - up) / max(down, 0.05);
                float seen = smoothstep(far - 0.20, far - 0.09, h.t) * fade * legsOn;             // nothing of the room is in front of it
                // your boots' shadow on the floor, close under them: you stand there
                if (cam.y + rd.y * h.t < 0.03) {
                    vec2 sh = vec2((abs(l.x - 0.5) - 0.100) / 0.082, (v - 0.385) / 0.128);
                    col *= 1.0 - 0.34 * smoothstep(1.40, 0.45, length(sh)) * (1.0 - 0.4 * seated) * legsOn * smoothstep(1.60, 1.47, cam.y);
                }
                if (seen > 0.004) {
                    vec2 off = vec2(a1, across) / d1;
                    float lodL = log2(max(1612.0 * 2.0 * tanFov * abs(dFdy(q.y)) * (1.0 + dot(off, off)) / wide, 1.0));
                    vec2 uvL = vec2((seated > 0.5 ? SEAT_U : LEGS_U) + clamp(l.x, 0.002, 0.998) * LEGS_W, clamp(v, 0.002, 0.998));
                    vec3 t = textureLod(armsTex, uvL, lodL).rgb;
                    float al = 1.0 - clamp((t.b - max(t.r, t.g)) * 1.03, 0.0, 1.0);      // the picture's ground is pure blue: how blue is how much is not you
                    al *= seated > 0.5 ? 1.0 : smoothstep(LEGS_TOP - 0.010, LEGS_TOP + 0.005, v);   // (above your boots the sheet holds other things: they are not you)
                    // The same picture, out of focus, says how near the edge of you a point is. Just outside
                    // you it is the shade you throw on the seat and the floor you rest on; just inside, the
                    // way a leg turns away from the eye towards its edge. That is what makes it a body and
                    // not a cut-out.
                    const float lodS = 5.2;            // (the same however coarsely the picture is drawn: it is, while you move, and the shade must not jump when you stop)
                    float rowS = seated > 0.5 ? 0.0 : LEGS_TOP + 2.0 * exp2(lodS) / 1598.0;    // (not read nearer the other things on the sheet than it is blurred: see the shadow you throw)
                    vec3 ts = textureLod(armsTex, vec2(uvL.x, max(uvL.y, rowS)), lodS).rgb;
                    float body = (1.0 - clamp(ts.b - max(ts.r, ts.g), 0.0, 1.0)) * (seated > 0.5 ? 1.0 : smoothstep(LEGS_TOP, rowS, v)), rim = 0.0;
                    vec3 cloth = clamp(vec3(t.rg, t.b - (1.0 - al)) / max(al, 0.02), 0.0, 1.0);
                    vec2 outward = vec2(0.0);
                    if (back > 0.0) {
                        const float LONG = 0.86;                                                             // how far your jumper goes on behind, before it closes
                        float half1 = 0.5118 - 2.417 * pow(max(1.12 - vb, 0.0), 2.0) + 0.06 * smoothstep(1.12, 1.70, vb);                       // the outline goes on where the picture's leaves off
                        vec2 e = vec2(abs(xb) / half1, max(vb - 1.12, 0.0) / LONG), e2 = pow(e, vec2(2.4));
                        float in1 = (1.0 - pow(e2.x + e2.y, 1.0 / 2.4)) * 0.45, over = smoothstep(0.955, 0.995, vb), pl = exp2(lodL) / 1598.0;     // how far inside it this point is
                        outward = normalize(vec2(sign(xb) * pow(e.x, 1.4) / half1, pow(e.y, 1.4) / LONG) + 1e-5);
                        // the light and the soft folds of the front, seen again behind; the knit from where the picture has it flat
                        vec2 fold = vec2(SEAT_U + (0.4885 + clamp(xb * 0.66, -0.335, 0.335)) * LEGS_W, min(1.0 - 0.20 * (1.0 - exp(-(vb - 1.0) / 0.44)), 0.985));
                        vec2 knit = abs(fract(vec2(xb / 0.46, vb / 0.096)) * 2.0 - 1.0);
                        knit = vec2(SEAT_U + (0.39 + 0.23 * knit.x) * LEGS_W, 0.894 + 0.048 * knit.y);
                        cloth = mix(cloth, textureLod(armsTex, fold, 4.5).rgb * textureLod(armsTex, knit, lodL).rgb / max(textureLod(armsTex, knit, max(lodL, 4.0)).rgb, 0.05), back);
                        al = mix(al, smoothstep(-pl, pl, in1), over);
                        body = mix(body, 0.5 + 0.5 * clamp(in1 / 0.045, -1.0, 1.0), over);
                        rim = (1.0 - smoothstep(0.0, 0.11, in1)) * over;
                    }
                    col *= 1.0 - 0.50 * smoothstep(0.04, 0.70, body) * seen * (1.0 - al);
                    if (al > 0.02) {
                        vec3 c = srgb(cloth) * mix(0.50, 1.0, smoothstep(0.50, 0.96, body)) + vec3(0.005);
                        c *= 1.0 - 0.42 * bent * exp(-pow((v - KNEE - 0.022) / 0.010, 2.0));    // the cloth creases behind a bent knee
                        c += vec3(0.017) * bent * exp(-pow((v - KNEE + 0.012) / 0.022, 2.0));     // and is drawn tight over the front of it
                        // Which side of a leg the lamp is on. The out-of-focus picture falls away toward your
                        // edges; where it falls away toward the lamp that side is turned to the light, and the
                        // other side is in your own shade. Turn round under the lamp and it goes round you.
                        vec2 toLamp = vec2(0.0, 0.45) - cam.xz;
                        float off = length(toLamp);
                        if (off > 0.05) {
                            vec2 dl = vec2(dot(toLamp, br.xz), toLamp.x * bs + toLamp.y * bc) / off;      // toward the lamp, in the picture: across, and up the picture is ahead
                            vec2 du = vec2(dl.x * LEGS_W, dl.y) * 0.034;
                            vec3 ta = textureLod(armsTex, vec2(clamp(uvL.x + du.x, (seated > 0.5 ? SEAT_U : LEGS_U) + 0.001, (seated > 0.5 ? SEAT_U : LEGS_U) + LEGS_W - 0.001), clamp(uvL.y + du.y, 0.002, 0.998)), 4.0).rgb;
                            vec3 tb = textureLod(armsTex, vec2(clamp(uvL.x - du.x, (seated > 0.5 ? SEAT_U : LEGS_U) + 0.001, (seated > 0.5 ? SEAT_U : LEGS_U) + LEGS_W - 0.001), clamp(uvL.y - du.y, 0.002, 0.998)), 4.0).rgb;
                            float turn = (tb.b - max(tb.r, tb.g)) - (ta.b - max(ta.r, ta.g));             // above 0: this point faces away from the lamp
                            if (back > 0.0) turn = mix(turn, -0.45 * rim * dot(outward, dl), back);
                            c *= mix(1.0, mix(1.30, 0.50, smoothstep(-0.30, 0.30, turn)), smoothstep(0.05, 0.6, off));
                            // dark cloth is not a hole: along the round of each leg, on the lamp's side, it takes the light
                            c += vec3(0.020, 0.020, 0.023) * smoothstep(0.55, 1.0, body) * smoothstep(0.32, -0.28, turn) * smoothstep(0.05, 0.6, off);
                        }
                        vec3 L = lightOn(cam + vec3(-bs, 0.0, -bc) * 0.15 - vec3(0.0, eyeH - up - 0.02, 0.0), normalize(vec3(bs * 0.3, 1.0, bc * 0.3)));
                        L = mix(vec3(dot(L, vec3(0.3, 0.5, 0.2))), L, 0.5) * 0.50;
                        c *= L * 1.35;
                        // She is in your lap (Logic: the place "lap"). She lies on your legs: where the eye finds her, or the hairs
                        // at her edge, this picture is not laid over her, and under and round her it is in her shade.
                        // (late: what her place decides is worked out here, at the points that show your legs, and nowhere else.)
                        float lapped = 0.0;
                        vec4 her = cat + float(late);
                        if (seated > 0.5 && her.y > 0.44 && her.y < 0.75) {             // (0.44: and as she comes down onto the seat when you get up)
                            vec2 by = her.xz - (cam.xz + vec2(-bs, -bc) * 0.16);
                            if (dot(by, by) < 0.09) {
                                lapped = h.m == M_CAT ? 1.0 : catRim.a;
                                c *= catShade(cam + rd * ((her.y - cam.y) / min(rd.y, -0.001)), false);
                            }
                        }
                        c = clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
                        col = mix(col, c, al * seen * (1.0 - lapped));
                    }
                }
            }
        }
    }
    // Your own arms, from a picture, as you walk: left and right take turns. Each swings forward and up
    // into view, then drops back and out of it, turning a little about the elbow below the corner of the
    // view. When you stop they sink out of it, from wherever the last step left them; look down at yourself while you
    // stand and they come into the view with your look, the same two hands, breathing there. (`hands`: Main.qml.)
    // Sitting you see none. A hand that does something is there for as long as it does it. The room's lamps light them.
    // A throw: your right arm comes up and back with the wool in it, whips forward and down, and lets go.
    // (Past 1 the same hand is scratching her behind the ear: see below.)
    // Every movement of a hand leaves from where that hand is and comes back to it: handAt() is that place, for
    // the left (0) and the right (1); reaching, stroking and throwing all start and end in it.
    float arms = max(leap, hands * (1.0 - smoothstep(0.0, 0.6, seated)));
    bool strokes = toss > 1.001 && toss < 1.999, touches = !strokes && touch.w > 0.001 && touch.w < 0.999;
    if (!clean && max(arms, tossAmt) > 0.02) {
        const float SIZE = 0.62;                                                        // the arms, smaller than in the picture
        float lod = log2(max(2000.0 * abs(dFdx(q.x)) * aspect / 1.7778 / SIZE, 1.0));
        vec3 L = vec3(-1.0);                                                            // (worked out once, and only where there is a hand to light)
        for (int i = 0; i < 2; i++) {
            // (the hand that reaches for something is drawn below, from this very place)
            if (i == 1 && (strokes || touches)) continue;
            float am = i == 1 ? max(sip > 0.5 ? 0.0 : arms * free1, tossAmt) : arms;      // (the glass goes down below the view, and comes back to the table in this same hand)
            if (am < 0.02) continue;
            vec2 pose = handAt(i, am);
            float down = pose.x, ang = pose.y;
            vec2 piv = vec2(i == 0 ? -0.08 * aspect : 1.08 * aspect, 1.30);             // the elbow, below the corner (in view heights)
            vec2 pq = vec2(q.x * aspect, q.y) - piv;
            float ca = cos(ang), sa = sin(ang);
            pq = vec2(ca * pq.x + sa * pq.y, -sa * pq.x + ca * pq.y) / SIZE + piv;
            float ui = i == 0 ? pq.x / 1.7778 : 1.0 - (aspect - pq.x) / 1.7778;         // each arm keeps to its own corner
            float vt = ((pq.y - down) * 1125.0 - 319.0) / 806.0;
            if (vt <= 0.012 || vt >= 0.997 || (i == 0 ? (ui <= 0.0 || ui >= 0.5) : (ui < 0.5 || ui >= 1.0))) continue;
            float al = textureLod(armsTex, vec2(ui * ARMS_U, 0.5 + vt * 0.5), lod).g;
            if (al < 0.01) continue;
            if (L.x < 0.0) {
                L = lightOn(cam + f * 0.45 - u * 0.25, normalize(u * 0.75 - f * 0.66));      // the light where your hands are
                L = mix(vec3(dot(L, vec3(0.3, 0.5, 0.2))), L, 0.5) * 0.36;              // the picture has its own soft light: take half the room's colour
            }
            vec3 c = srgb(textureLod(armsTex, vec2(ui * ARMS_U, vt * 0.5), lod).rgb);
            c *= L * 1.35;
            c = clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
            col = mix(col, c, al);
        }
    }
    // A scratch behind her ear. You are looking at her: your right hand comes up from below the view to the
    // top of her head, works there in small quick strokes, and goes down again. `toss` runs 1 to 2 through it.
    float pet = toss - 1.0;
    // Or it goes to something you use (a switch, the wool on the floor): `touch` is where, and how far along
    // the hand is (0 to 1); at the middle of it the finger is there.
    if (!clean && (strokes || touches)) {
        // The hand is on her: the top of her head, wherever it is in your view, and as large as a hand is at
        // that distance. Toward you your arm grows as near things do, and leaves the view at its foot.
        vec3 hw = cat.xyz + vec3(0.0, 0.17, 0.0) + fromCatDir(kHd.xyz + kHY.xyz * 0.040 - kHX.xyz * 0.012 - vec3(0.0, 0.17, 0.0)) - cam;
        if (touches) hw = touch.xyz - cam;
        float hd = max(dot(hw, f), 0.25);
        vec2 on = vec2((0.5 + 0.5 * dot(hw, r) / (hd * tanFov * aspect)) * aspect, 0.5 - 0.5 * dot(hw, u) / (hd * tanFov));
        float PSIZE = clamp(0.265 / hd, 0.24, 0.80);
        float come = smoothstep(0.0, 0.17, pet) * (1.0 - smoothstep(0.84, 1.0, pet));
        float work = smoothstep(0.15, 0.24, pet) * (1.0 - smoothstep(0.76, 0.86, pet));
        if (touches) { come = smoothstep(0.0, 0.44, touch.w) * (1.0 - smoothstep(0.58, 1.0, touch.w)); work = 0.0; }
        float sc = pet * 56.5;                                                          // nine strokes
        // From where your hand is, and back: the ends of its fingers there, its turn and its size, all three. (In a
        // chair, and with the glass in it, it comes from below the view: there it is on your thigh, or on its way up.)
        vec2 pose = handAt(1, 1.0), piv0 = vec2(1.08 * aspect, 1.30);
        vec2 tip = (vec2(aspect - 0.470 * 1.7778, pose.x + (0.125 * 806.0 + 319.0) / 1125.0) - piv0) * 0.62;
        vec2 home = piv0 + vec2(cos(pose.y) * tip.x - sin(pose.y) * tip.y, sin(pose.y) * tip.x + cos(pose.y) * tip.y);
        float below = max(1.0 - arms, sip > 0.0745 && sip < 0.0755 ? 1.0 : 0.0), turn = (strokes ? -0.16 : 0.20) + 0.07 * work * sin(sc + 0.6);
        home = mix(home, vec2(on.x + 0.10, 1.36), below);
        vec2 at = mix(home, on + (strokes ? vec2(0.022, 0.004) : vec2(0.012, 0.004)) * PSIZE / 0.45, come) + work * vec2(0.021 * sin(sc), 0.013 * sin(sc + 1.2)) * PSIZE;
        float ang = mix(mix(pose.y, turn + 0.12, below), turn, come);
        PSIZE = mix(mix(0.62, PSIZE, below), PSIZE, come);
        vec2 pd = vec2(q.x * aspect, q.y) - at;
        float ca = cos(ang), sa = sin(ang);
        vec2 pe = vec2(ca * pd.x + sa * pd.y, -sa * pd.x + ca * pd.y);
        // how fast it grows: just so fast that the picture of the arm lasts to the foot of the view
        float need = max(1.12 - at.y, 0.05) / max(ca, 0.3), k0 = 0.0, k1 = 40.0;
        for (int i = 0; i < 8; i++) { float k = 0.5 * (k0 + k1); if (log(1.0 + k * need) / (PSIZE * k) > 0.60) k0 = k; else k1 = k; }
        float yy = max(pe.y, 0.0), grow = 1.0 + k1 * yy;
        pe = vec2(pe.x / (PSIZE * grow), pe.y > 0.0 ? log(grow) / (PSIZE * k1) : pe.y / PSIZE);
        float ui = 0.530 + pe.x / 1.7778, vt = 0.125 + pe.y * 1125.0 / 806.0;            // (0.530, 0.125): the ends of your fingers, in the right arm's own picture
        float wide = abs(dFdx(q.x));                                                     // (out here: at the edge of a branch it is not to be had)
        if (vt > 0.012 && vt < 0.997 && ui >= 0.5 && ui < 1.0) {
            float lod = log2(max(2000.0 * wide * aspect / 1.7778 / (PSIZE * grow), 1.0));
            float al = textureLod(armsTex, vec2(ui * ARMS_U, 0.5 + vt * 0.5), lod).g * mix(1.0, smoothstep(0.997, 0.93, vt) * smoothstep(0.999, 0.965, ui), max(come, below)) * smoothstep(0.012, 0.020, vt);
            if (al > 0.01) {
                vec3 L = lightOn(cam + f * mix(0.45, 0.55, come) - u * mix(0.25, 0.10, come), normalize(u * 0.75 - f * 0.66));
                L = mix(vec3(dot(L, vec3(0.3, 0.5, 0.2))), L, 0.5) * 0.36;
                vec3 c = srgb(textureLod(armsTex, vec2(ui * ARMS_U, vt * 0.5), lod).rgb) * L * 1.35;
                c = clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
                col = mix(col, c, al);
            }
        }
    }
    // Drinking: three pictures of your own right hand with the glass, from your own eyes. It comes up
    // from the table full, is tipped to your mouth (nearer and lower: your mouth is below the view), and
    // goes down again empty. `sip` runs 0 to 1 through it.
    if (!clean && sip > 0.001 && sip < 0.999) {
        float rise = smoothstep(0.0, 0.26, sip) * (1.0 - smoothstep(0.78, 1.0, sip));
        float tip = smoothstep(0.30, 0.46, sip) * (1.0 - smoothstep(0.62, 0.76, sip));
        vec2 s = vec2((q.x - 0.5) * aspect, q.y);                                        // the view: across from its middle in view heights, down from its top
        vec2 size = vec2(0.70, 0.81) * 0.92 * (1.0 + 0.18 * tip);                        // the kept part of the picture, in view heights
        vec2 corner = mix(vec2(0.80, 1.98), vec2(0.60, 1.05), rise) + tip * vec2(-0.15, 0.19);   // its lower right corner: your sleeve runs out of the view there
        vec2 t = (s - (corner - size)) / size;
        float lodG = log2(max(1612.0 * abs(dFdy(q.y)) / size.y, 1.0));                   // (out here, as above)
        if (t.x > 0.002 && t.x < 0.998 && t.y > 0.020 && t.y < 0.998) {
            float f2 = smoothstep(0.31, 0.38, sip), f3 = smoothstep(0.42, 0.66, sip);    // full, then tipped, then emptier and emptier
            vec3 w = vec3(1.0 - f2, f2 * (1.0 - f3), f3);
            vec4 sum = vec4(0.0);
            for (int i = 0; i < 3; i++) {
                if (w[i] < 0.01) continue;
                vec3 tx = textureLod(armsTex, vec2(GLASS_U + float(i) * GLASS_STEP + t.x * GLASS_W, t.y), lodG).rgb;
                float al = 1.0 - clamp((tx.b - max(tx.r, tx.g)) * 1.03, 0.0, 1.0);
                sum += vec4(vec3(tx.rg, tx.b - (1.0 - al)), al) * w[i];
            }
            sum *= smoothstep(0.020, 0.036, t.y);                                       // (nothing of the picture reaches so high: its edge stays clear)
            if (sum.a > 0.01) {
                vec3 c = srgb(clamp(sum.rgb / sum.a, 0.0, 1.0));
                vec3 L = lightOn(cam + f * 0.45 - u * 0.25, normalize(u * 0.75 - f * 0.66));
                L = mix(vec3(dot(L, vec3(0.3, 0.5, 0.2))), L, 0.6) * 0.36;
                c *= L * 1.35;
                c = clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
                col = mix(col, c, sum.a);
            }
        }
    }
    // the thing you aim at gets a faint edge of light
    float oid = h.o == 1 && p.z > LP1.z ? 16.0 : float(h.o);              // the bookcase by itself on the door's side is Your Shelf (16); the other two the Parallel Shelf
    bool painted = h.ln.z > 0.5 && (h.m == M_EASEL || h.m == M_STACK);  // (a picture keeps its colours when you aim at it too)
    if (aimId > 0.5 && abs(oid - aimId) < 0.5 && !painted) {
        float rim = pow(1.0 - abs(dot(h.n, rd)), 3.0);
        col *= 1.0 + vec3(0.34, 0.31, 0.21) * (0.4 + rim);               // a gentle lift, so dark faces stay dark
    }
    col = pow(col, vec3(1.0 / 2.2));
    if (!clean) {
        col *= 1.0 - 0.42 * pow(length(q - 0.5) * 1.3, 2.4);               // vignette
        col += (hash(gl_FragCoord.xy + fract(time) * 61.0) - 0.5) / 160.0; // grain, also hides banding
    }
    fragColor = vec4(col * (clean ? 1.0 : fade), 1.0) * qt_Opacity;
}
#endif
