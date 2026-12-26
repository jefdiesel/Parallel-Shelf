// A picture painted at the easel, and how it is drawn. A picture is strokes, not dots: small enough
// to keep and to send, and sharp at any size (the easel, a thumbnail, the frame on the wall).
//
// Written down it is one line of letters and digits:
//   <paper> then, for each stroke, "." <colour> <brush> and four characters for each point (x, y)
// Points are on a sheet W wide and H tall; two characters hold a number up to 3843.
// <brush> is one character that says both which tool made the stroke and how wide it is. A shape
// (line, box, round, arrow, triangle, star) is a stroke of two points, corner to corner: eight
// characters, however big. Words are a stroke too: the point they are set on, and after it two
// characters for each letter (its number, so any letter of an alphabet up to 3843 will do).
//
// What a colour and a brush character cannot say, a setting says: ".<which>Y<points>", written just before
// the stroke it is for, and for that stroke only. <which> adds up what it holds, one point for each, in
// this order: 1 any colour, 2 exact width and opacity, 4 one of the later tools, 8 reflections and turns.
// It is a stroke like any other to whoever only checks the shape of a picture (the Shelf does), and the
// stroke after it still names the nearest first tool, colour and width, so a reader that does not know
// settings, or a tool that came later, draws that. A setting that is not exactly right is passed over.

export const W = 1483, H = 1000;                     // the sheet: the shape of the canvas in the wall frame
export const COLOURS = ["#152521", "#F5F5EF", "#FFD328", "#C8452C", "#E08A2B", "#D9799B",
                        "#6B4A2E", "#3F7D4E", "#616E69", "#2E5E8C", "#7FB7D9", "#848E88",
                        "#6C4BA6", "#2F8F8A", "#A8C94A", "#EFC7A4",
                        "#000000", "#FFFFFF", "#8E1F2F", "#F2786B", "#2446A8", "#A9DDF2", "#1F5E3A", "#C9A77A",
                        "#C4C9C2", "#BFE3CF", "#CBB8EE", "#F6C3CF", "#FF3D9A", "#25E6E0", "#9B5CFF", "#7DF25A"];
export const COLOURS_SHOWN = [16, 0, 8, 11, 24, 1, 17, 15,        // as they are laid out to choose from: the greys and skin,
                              18, 6, 22, 20, 12, 28, 30, 29,      // the deep ones and the ones that glow,
                              3, 4, 2, 7, 13, 9, 5, 31,           // the plain ones,
                              19, 23, 14, 25, 10, 21, 26, 27];    // and the light ones
export const COLOURS_FIRST = [0, 3, 4, 2, 7, 9, 17, 6, 15, 5, 12, 10];           // the twelve that lie open
// (New colours and papers go on the end, as tools do: a picture names them by their place.)
export const PAPERS = ["#EFE9D8", "#152521", "#FFD328", "#DCE6EA", "#FFFFFF", "#C9A77A",
                       "#0B0F17", "#FFFFFF", "#FFFFFF", "#FFFFFF", "#24477B", "#F4DAD4"];
export const PAPER_NAMES = ["Cream", "Ink", "Yellow", "Mist", "White", "Kraft", "Night", "Squared", "Lined", "Dotted", "Blueprint", "Rose"];
const RULED = [0, 0, 0, 0, 0, 0, 0, 1, 2, 3, 1, 0];                 // what is printed on a paper: 1 squares, 2 lines, 3 dots
const RULED_IN = ["", "", "", "", "", "", "", "rgba(46,94,140,0.20)", "rgba(46,94,140,0.28)", "rgba(21,37,33,0.34)", "rgba(245,245,239,0.20)", ""];
export const WHITE = "4";                            // the paper a new sheet has
export const PAPERS_SHOWN = [4, 0, 3, 11, 5, 2, 7, 8, 9, 10, 1, 6];      // as they are laid out to choose from: white first, the dark ones last
export const WIDTHS = [4, 10, 22, 46];               // brush widths, on a sheet H tall
// The tools. The first four follow your hand; the last sets words; the rest are a shape drawn from
// corner to corner. (New tools go on the end: a picture names its tools by their place in this list.)
export const TOOLS = ["Brush", "Marker", "Ink pen", "Spray", "Line", "Box", "Round", "Filled box", "Filled round",
                      "Arrow", "Triangle", "Filled triangle", "Star", "Dashed line", "Words"];
export const SHAPES_FROM = 4;
// The tools that came after them. The list above is full (a brush character has no room for a sixteenth), so
// these are named by a setting, by number: the first of them is 15. New ones go on the end here too.
export const MORE_FROM = 15;
export const MORE = ["Brush pen", "Pencil", "Chalk", "Watercolour", "Airbrush", "Glow", "Cut-out", "Area", "Curve",
                     "Rounded box", "Diamond", "Hexagon", "Heart", "Star", "Speech bubble", "Cloud", "Moon", "Leaf",
                     "Paw", "Open book", "Cat", "Key"];
export const PEN = 15, PENCIL = 16, CHALK = 17, WATER = 18, AIR = 19, GLOW = 20, CUT = 21, AREA = 22, CURVE = 23, STAMPS_FROM = 29;
export const BUCKET = 90, DROPPER = 91;               // two things to do with the brush that are not strokes: fill an area, take a colour
export const WORDS = 14;                              // the tool that sets words
export const LETTERS = [34, 56, 92, 150];            // how tall words stand, on a sheet H tall: the four widths
export const WORDS_MAX = 60;                         // letters in one line of words
let face = "serif";                                   // the type words are set in: the room names its own
export function setFace(family) { face = String(family || "serif"); }
let FACES = ["", "", ""];                            // the other types words can be set in: 0 the room's own, 1 plain, 2 as typed
export function setFaces(plain, typed) { FACES = ["", String(plain || ""), String(typed || "")]; }
export const ERASER = "Z";                            // a stroke in the colour of the paper
export const POINTS_MAX = 3600;                      // a full picture: about 14,400 characters
export const ART_MAX = 16000;
export const EFFORT_MAX = 900;                       // and what the later tools may ask of the machine that draws it (see effortOf)
export const WIDTH_MIN = 1, WIDTH_MAX = 240;         // an exact width
export const TALL_MIN = 16, TALL_MAX = 400;          // and how tall words may stand

const D = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ";
const SHAPE = /^[0-9A-Za-z](\.[0-9A-Za-z]{2}([0-9A-Za-z]{4})+)*$/;

function two(n, max) {
    n = Math.max(0, Math.min(max, Math.round(Number(n) || 0)));
    return D[Math.floor(n / 62)] + D[n % 62];
}
function num(s, i) { return D.indexOf(s[i]) * 62 + D.indexOf(s[i + 1]); }

// one stroke written down: colour and width are single characters, pts is [x, y, x, y, ...] on the sheet
export function stroke(colour, width, pts) {
    let out = String(colour)[0] + String(width)[0];
    for (let i = 0; i + 1 < pts.length; i += 2) out += two(pts[i], W) + two(pts[i + 1], H);
    return out;
}
export function join(paper, strokes) {
    return String(paper)[0] + strokes.map(s => "." + s).join("");
}
export function valid(art) {
    art = String(art || "");
    return art.length > 0 && art.length <= ART_MAX && SHAPE.test(art);
}
export function strokesOf(art) { return typeof art === "string" && valid(art) ? art.split(".").slice(1) : []; }
export function paperOf(art) { return valid(art) ? art[0] : "0"; }
export function points(art) {
    let n = 0;
    for (const s of strokesOf(art)) n += (s.length - 2) / 4;
    return n;
}
export function colourOf(c, paper) {
    if (c === ERASER) return PAPERS[D.indexOf(paper) % PAPERS.length];
    return COLOURS[D.indexOf(c) % COLOURS.length];
}
export function widthOf(w) { return WIDTHS[D.indexOf(w) % WIDTHS.length]; }
export function sizeOf(w) { return D.indexOf(w) % WIDTHS.length; }
export function toolOf(w) { return Math.floor(Math.max(0, D.indexOf(w)) / WIDTHS.length) % TOOLS.length; }
export function brushChar(tool, size) { return D[(tool % TOOLS.length) * WIDTHS.length + (size % WIDTHS.length)]; }

// --- the setting before a stroke
const SETS = "Y";                                    // the brush character no tool can have
const HAS_COLOUR = 1, HAS_SIZE = 2, HAS_TOOL = 4, HAS_TURN = 8, FINE = 3844, LEVELS = 245;
export function isSetting(s) { return s.length > 1 && s[1] === SETS; }
export function rgbOf(hex) { const n = parseInt(String(hex || "").slice(1), 16) || 0; return [n >> 16 & 255, n >> 8 & 255, n & 255]; }
export function hexOf(r, g, b) { return "#" + [r, g, b].map(v => (256 + Math.max(0, Math.min(255, Math.round(v)))).toString(16).slice(1)).join("").toUpperCase(); }
// one point holds 14.7 million colours: 245 steps each of red, green and blue
function colourPoint(hex) { const c = rgbOf(hex).map(v => Math.round(v * (LEVELS - 1) / 255)), n = (c[0] * LEVELS + c[1]) * LEVELS + c[2]; return [Math.floor(n / FINE), n % FINE]; }
function colourAt(x, y) { const n = x * FINE + y; return n < LEVELS * LEVELS * LEVELS ? hexOf(...[Math.floor(n / LEVELS / LEVELS), Math.floor(n / LEVELS) % LEVELS, n % LEVELS].map(v => v * 255 / (LEVELS - 1))) : ""; }
export function asWritten(hex) { const p = colourPoint(hex); return colourAt(p[0], p[1]); }          // the colour as a picture can hold it (never more than one step in 255 off)
// `want`: { colour: "#rrggbb", width, alpha (0 to 1), tool (15 or more, or a first tool with a `kind`), kind, turn, both }. "" when there is nothing to say
export function setting(want) {
    let which = 0, out = "";
    const put = (bit, x, y) => { which += bit; out += two(x, FINE - 1) + two(y, FINE - 1); };
    if (want.colour) { const p = colourPoint(want.colour); put(HAS_COLOUR, p[0], p[1]); }
    if (want.width) put(HAS_SIZE, Math.max(1, want.width * 8), Math.max(1, Math.min(100, Math.round((want.alpha || 1) * 100))));
    if (want.tool !== undefined) put(HAS_TOOL, want.tool, want.kind || 0);
    if (want.turn) put(HAS_TURN, want.turn, want.both ? 1 : 0);
    return which ? D[which] + SETS + out : "";
}
// what a setting says, or null when it is not one, or not exactly right
export function readSetting(s) {
    const which = D.indexOf(s[0]);
    if (s[1] !== SETS || which < 1 || which > 15) return null;
    let i = 2;
    const out = {}, take = () => { const p = [num(s, i), num(s, i + 2)]; i += 4; return p; };
    if (s.length !== 2 + 4 * ((which & 1) + (which >> 1 & 1) + (which >> 2 & 1) + (which >> 3 & 1))) return null;
    if (which & HAS_COLOUR) { const p = take(); out.colour = colourAt(p[0], p[1]); }
    if (which & HAS_SIZE) { const p = take(); if (p[0] > 0) out.width = p[0] / 8; if (p[1] > 0 && p[1] <= 100) out.alpha = p[1] / 100; }
    if (which & HAS_TOOL) { const p = take(); if (p[0] === WORDS || (p[0] >= MORE_FROM && p[0] < MORE_FROM + MORE.length)) { out.tool = p[0]; out.kind = p[1]; } }
    if (which & HAS_TURN) { const p = take(); if (p[0] >= 1 && p[0] <= 12) { out.turn = p[0]; out.both = p[1] === 1; } }
    return out;
}
// everything about how a stroke is drawn: from its own two characters, and from the setting before it if it has one
export function lookOf(colour, brush, paper, set) {
    const size = sizeOf(brush), L = { tool: toolOf(brush), size: size, width: WIDTHS[size], tall: LETTERS[size], alpha: 1, colour: colourOf(colour, paper),
                                      erase: colour === ERASER, kind: 0, turn: 0, both: false, plain: !set };
    if (!set) return L;
    if (set.colour && !L.erase) L.colour = set.colour;
    if (set.alpha) L.alpha = set.alpha;
    if (set.tool !== undefined) { L.tool = set.tool; L.kind = set.kind; }
    if (set.width) {
        L.tall = Math.max(TALL_MIN, Math.min(TALL_MAX, set.width));
        L.width = Math.max(WIDTH_MIN, Math.min(WIDTH_MAX, set.width));
        let near = 0;
        for (let i = 1; i < WIDTHS.length; i++) if (L.width >= (WIDTHS[i - 1] + WIDTHS[i]) / 2) near = i;
        L.size = near;
    }
    if (set.turn && L.tool !== WORDS) { L.turn = set.turn; L.both = set.both; }
    return L;
}
// Goes through a picture's strokes: `each(stroke, setting or null)`. A setting is for the stroke right after it.
function through(strokes, each) {
    let set = null;
    for (const s of strokes) {
        if (s.length < 6) continue;
        if (s[1] === SETS) { set = readSetting(s); continue; }
        each(s, set); set = null;
    }
}
// a colour as hue, how full, how light (each 0 to 1), and back
export function hsvOf(hex) {
    const c = rgbOf(hex), a = Math.max(c[0], c[1], c[2]), z = Math.min(c[0], c[1], c[2]), d = a - z;
    const h = !d ? 0 : a === c[0] ? ((c[1] - c[2]) / d + 6) % 6 : a === c[1] ? (c[2] - c[0]) / d + 2 : (c[0] - c[1]) / d + 4;
    return [h / 6, a ? d / a : 0, a / 255];
}
export function ofHsv(h, s, v) {
    const f = (n) => { const q = (n + h * 6) % 6; return 255 * (v - v * s * Math.max(0, Math.min(q, 4 - q, 1))); };
    return hexOf(f(5), f(3), f(1));
}
export function nearestColour(hex) {                 // the paint in the box that is nearest to any colour: its character
    const a = rgbOf(hex); let best = 0, far = 1e9;
    for (let i = 0; i < COLOURS.length; i++) {
        const b = rgbOf(COLOURS[i]), d = 3 * (a[0] - b[0]) * (a[0] - b[0]) + 6 * (a[1] - b[1]) * (a[1] - b[1]) + (a[2] - b[2]) * (a[2] - b[2]);
        if (d < far) { far = d; best = i; }
    }
    return D[best];
}
export function nearestSize(width, list) { let best = 0; for (let i = 1; i < list.length; i++) if (Math.abs(list[i] - width) < Math.abs(list[best] - width)) best = i; return best; }
export function nameOf(tool) { return tool === BUCKET ? "Fill an area" : tool === DROPPER ? "Take a colour" : tool >= MORE_FROM ? MORE[tool - MORE_FROM] || "" : TOOLS[tool] || ""; }
// the first tool that stands in for a later one where a reader's room does not know it yet
export function standIn(tool, solid) {
    if (tool < MORE_FROM) return tool;
    return [0, 0, 0, 1, 1, 0, 0, 0, 0, solid ? 7 : 5, 12, solid ? 8 : 6, solid ? 8 : 6, 12, solid ? 7 : 5, solid ? 8 : 6, solid ? 8 : 6, solid ? 8 : 6, solid ? 8 : 6, solid ? 7 : 5, solid ? 8 : 6, solid ? 7 : 5][tool - MORE_FROM] || 0;
}
// the four first shapes that are two tools, one drawn round its edge and one filled: [outline, filled]
const PAIRS = [[5, 7], [6, 8], [10, 11], [28, 12]];
export function shapeOf(tool, solid) { for (const p of PAIRS) if (tool === p[0] || tool === p[1]) return p[solid ? 1 : 0]; return tool; }
export function familyOf(tool) { for (const p of PAIRS) if (tool === p[1]) return p[0]; return tool; }
export function canBeSolid(tool) { return tool === 5 || tool === 6 || tool === 7 || tool === 8 || (tool >= 10 && tool <= 12) || tool === CUT || (tool > CURVE && tool < MORE_FROM + MORE.length); }
export function isStamp(tool) { return tool >= STAMPS_FROM && tool < MORE_FROM + MORE.length; }
// how wide a shape is for its height when it is left to itself
export function aspectOf(tool) { return { 29: 1.35, 30: 1.55, 31: 0.92, 32: 1, 33: 1.06, 34: 1.42, 35: 0.80, 36: 2.1, 26: 1.12, 27: 1.08, 12: 1.05, 28: 1.05, 10: 1.12, 11: 1.12 }[tool] || 1; }
export function isHand(tool) { return tool < SHAPES_FROM || (tool >= PEN && tool <= CUT); }                    // follows your hand
// A stroke and its reflections: 0 none, 1 left and right, 2 the four quarters of the sheet.
export function mirrored(pts, how) {
    const flip = (fx, fy) => pts.map((v, i) => i % 2 ? (fy ? H - v : v) : (fx ? W - v : v));
    return how === 1 ? [pts, flip(1, 0)] : how === 2 ? [pts, flip(1, 0), flip(0, 1), flip(1, 1)] : [pts];
}
export function isShape(tool) { return (tool >= SHAPES_FROM && tool < WORDS) || (tool > CURVE && tool < MORE_FROM + MORE.length); }
export function isLine(tool) { return tool === 4 || tool === 9 || tool === 13; }      // line, arrow, dashed line: these have a direction, not a box
// words as a stroke's points: where they are set, then a number for each letter
export function wordPoints(x, y, text) {
    const pts = [Math.round(x), Math.round(y)];
    let clean = "";
    for (const ch of String(text || "")) { const c = ch.codePointAt(0); clean += c > 32 && c <= 3843 ? ch : (c === 32 || c === 9 || c === 10 || c === 160 ? " " : ""); }     // what cannot be written down is left out
    for (const ch of clean.replace(/ +/g, " ").trim().slice(0, WORDS_MAX)) pts.push(ch.codePointAt(0));
    return pts;
}
export function wordsOf(pts) {
    let out = "";
    for (let i = 2; i < pts.length; i++) if (pts[i] >= 32) out += String.fromCharCode(pts[i]);
    return out;
}
// words written down as a stroke: the point as any other, then two characters a letter (an odd one out is padded)
export function wordStroke(colour, brush, pts) {
    let out = String(colour)[0] + String(brush)[0] + two(pts[0], W) + two(pts[1], H);
    for (let i = 2; i < pts.length; i++) out += two(pts[i], 3843);
    if (pts.length % 2) out += "00";
    return out;
}
// the points of a stroke as it is written down
export function pointsOf(s) {
    const pts = [];
    if (toolOf(s[1]) === WORDS) {
        pts.push(num(s, 2), num(s, 4));
        for (let i = 6; i + 1 < s.length; i += 2) pts.push(num(s, i));
        return pts;
    }
    for (let i = 2; i + 3 < s.length; i += 4) pts.push(num(s, i), num(s, i + 2));
    return pts;
}

// draws points pts[from..] of one stroke; k is dots on the canvas for one unit of the sheet
function line(ctx, k, pts, from) {
    const n = pts.length / 2;
    ctx.beginPath();
    if (n === 1) {                                    // a tap: a dot
        ctx.arc(pts[0] * k, pts[1] * k, Math.max(0.5, ctx.lineWidth / 2), 0, Math.PI * 2);
        ctx.fill();
        return;
    }
    const a = Math.max(0, from - 1);
    ctx.moveTo(pts[a * 2] * k, pts[a * 2 + 1] * k);
    if (from > 0 || n < 3) {                         // while it is being drawn, and for two points: straight pieces
        for (let i = a + 1; i < n; i++) ctx.lineTo(pts[i * 2] * k, pts[i * 2 + 1] * k);
    } else {                                          // a finished stroke: one curve through the middles
        for (let i = 1; i < n - 1; i++)
            ctx.quadraticCurveTo(pts[i * 2] * k, pts[i * 2 + 1] * k,
                                 (pts[i * 2] + pts[i * 2 + 2]) * k / 2, (pts[i * 2 + 1] + pts[i * 2 + 3]) * k / 2);
        ctx.lineTo(pts[n * 2 - 2] * k, pts[n * 2 - 1] * k);
    }
    ctx.stroke();
}
const NIB = [0.7071, -0.7071];                       // the ink pen's flat nib, held at 45 degrees
// the same scatter every time a picture is drawn: a spray's dots come from its points, not from chance
function scatter(x, y, i) { let h = (Math.imul(x + 1, 73856093) ^ Math.imul(y + 1, 19349663) ^ Math.imul(i + 1, 83492791)) >>> 0; h ^= h >>> 13; return Math.imul(h, 1274126177) >>> 0; }

// one stroke with its own tool; L is how it looks (lookOf); `live`: still under the brush (straight pieces, no smoothing)
function strokeOne(ctx, k, L, pts, live) {
    const tool = L.tool, width = L.width, n = pts.length / 2, c = L.colour;
    if (!n) return;
    ctx.globalAlpha = L.alpha;
    ctx.strokeStyle = c; ctx.fillStyle = c;
    ctx.lineCap = "round"; ctx.lineJoin = "round";
    ctx.lineWidth = Math.max(1, width * k);
    if (tool === WORDS) {                              // words, set about the point: drawn at the sheet's own size and scaled, so they sit the same at any size
        const text = wordsOf(pts);
        if (!text) return;
        ctx.save();
        ctx.translate(pts[0] * k, pts[1] * k); ctx.scale(k, k);
        ctx.font = L.tall + 'px "' + (FACES[L.kind] || face) + '"';
        ctx.textAlign = "center"; ctx.textBaseline = "middle";
        ctx.fillText(text, 0, 0);
        ctx.restore();
        return;
    }
    if (tool >= MORE_FROM) { strokeMore(ctx, k, L, pts, live); return; }
    if (tool >= SHAPES_FROM) {                         // corner to corner
        const ax = pts[0] * k, ay = pts[1] * k, bx = pts[n * 2 - 2] * k, by = pts[n * 2 - 1] * k;
        const x = Math.min(ax, bx), y = Math.min(ay, by), sw = Math.abs(bx - ax), sh = Math.abs(by - ay);
        if (n === 1 || (sw < 0.5 && sh < 0.5)) { ctx.beginPath(); ctx.arc(ax, ay, ctx.lineWidth / 2, 0, Math.PI * 2); ctx.fill(); return; }
        ctx.beginPath();
        if (tool === 4) { ctx.moveTo(ax, ay); ctx.lineTo(bx, by); ctx.stroke(); }
        else if (tool === 9 || tool === 13) {         // an arrow, a dashed line: along the line from where it began
            const len = Math.hypot(bx - ax, by - ay), ux = (bx - ax) / len, uy = (by - ay) / len, lw = ctx.lineWidth;
            if (tool === 13) {
                const dash = Math.max(lw * 2.6, 7 * k), gap = Math.max(lw * 1.8, 5 * k);
                ctx.lineCap = "butt";
                for (let t = 0; t < len; t += dash + gap) { const e = Math.min(len, t + dash); ctx.moveTo(ax + ux * t, ay + uy * t); ctx.lineTo(ax + ux * e, ay + uy * e); }
                ctx.stroke();
            } else {
                const head = Math.min(len, Math.max(lw * 3.4, 18 * k)), half = head * 0.42, cx = bx - ux * head, cy = by - uy * head;
                if (len > head) { ctx.moveTo(ax, ay); ctx.lineTo(cx, cy); ctx.stroke(); }
                ctx.beginPath();
                ctx.moveTo(bx, by); ctx.lineTo(cx - uy * half, cy + ux * half); ctx.lineTo(cx + uy * half, cy - ux * half); ctx.closePath();
                ctx.fill();
            }
        }
        else if (tool === 10 || tool === 11) {        // a triangle: its point where you began, its foot where you let go
            ctx.lineJoin = "miter"; ctx.miterLimit = 4;
            ctx.moveTo((ax + bx) / 2, ay); ctx.lineTo(bx, by); ctx.lineTo(ax, by); ctx.closePath();
            if (tool === 10) ctx.stroke(); else ctx.fill();
        }
        else if (tool === 12) {                        // a star of five points, in the box: point up, or down if you drew upwards
            const cx = x + sw / 2, cy = y + sh / 2, up = by >= ay ? -1 : 1;
            for (let i = 0; i < 10; i++) {
                const a = i * Math.PI / 5, r = i % 2 ? 0.40 : 1;
                const px = cx + Math.sin(a) * r * sw / 2, py = cy + up * Math.cos(a) * r * sh / 2;
                if (i) ctx.lineTo(px, py); else ctx.moveTo(px, py);
            }
            ctx.closePath(); ctx.fill();
        }
        else if (tool === 5) { ctx.lineJoin = "miter"; ctx.rect(x, y, sw, sh); ctx.stroke(); }
        else if (tool === 7) { ctx.rect(x, y, sw, sh); ctx.fill(); }
        else {                                         // round: a circle squeezed into the box
            ctx.save(); ctx.translate(x + sw / 2, y + sh / 2); ctx.scale(Math.max(0.5, sw / 2), Math.max(0.5, sh / 2));
            ctx.arc(0, 0, 1, 0, Math.PI * 2); ctx.restore();
            if (tool === 6) ctx.stroke(); else ctx.fill();
        }
        return;
    }
    if (tool === 2 && n > 1) {                         // ink pen: broad across the nib, a hairline along it
        const hx = NIB[0] * ctx.lineWidth * 0.62, hy = NIB[1] * ctx.lineWidth * 0.62;
        ctx.beginPath();
        for (let i = 0; i + 1 < n; i++) {
            const ax = pts[i * 2] * k, ay = pts[i * 2 + 1] * k, bx = pts[i * 2 + 2] * k, by = pts[i * 2 + 3] * k;
            const f = (bx - ax) * hy - (by - ay) * hx < 0 ? -1 : 1;       // every piece wound the same way, so they add up
            ctx.moveTo(ax - f * hx, ay - f * hy); ctx.lineTo(ax + f * hx, ay + f * hy);
            ctx.lineTo(bx + f * hx, by + f * hy); ctx.lineTo(bx - f * hx, by - f * hy); ctx.closePath();
        }
        if (L.alpha < 1) {                             // seen through: the hairline is part of the same fill, or it would show twice
            const t = Math.max(0.5, ctx.lineWidth * 0.09);
            for (let i = 0; i + 1 < n; i++) {
                const ax = pts[i * 2] * k, ay = pts[i * 2 + 1] * k, bx = pts[i * 2 + 2] * k, by = pts[i * 2 + 3] * k, d = Math.hypot(bx - ax, by - ay) || 1;
                const ox = -(by - ay) / d * t, oy = (bx - ax) / d * t;
                ctx.moveTo(ax - ox, ay - oy); ctx.lineTo(bx - ox, by - oy); ctx.lineTo(bx + ox, by + oy); ctx.lineTo(ax + ox, ay + oy); ctx.closePath();
            }
            ctx.fill();
            return;
        }
        ctx.fill();
        ctx.lineWidth = Math.max(0.8, ctx.lineWidth * 0.16);
        line(ctx, k, pts, live ? 1 : 0);
        return;
    }
    if (tool === 3) {                                  // spray: a cloud of fine dots round every point
        const r = width * 1.7 * k, d = Math.max(0.8, 2.8 * k), m = L.width === WIDTHS[L.size] ? 10 + L.size * 5 : Math.round(Math.min(34, 8 + Math.sqrt(width) * 2.6));
        ctx.beginPath();
        for (let i = 0; i < n; i++) {
            const px = pts[i * 2], py = pts[i * 2 + 1];
            for (let j = 0; j < m; j++) {
                const h = scatter(px, py, i * 16 + j), a = (h & 4095) / 4096 * Math.PI * 2, q = Math.sqrt(((h >>> 12) & 4095) / 4096) * r;
                ctx.rect(px * k + Math.cos(a) * q - d / 2, py * k + Math.sin(a) * q - d / 2, d, d);
            }
        }
        ctx.fill();
        return;
    }
    if (tool === 1) { ctx.globalAlpha = 0.42 * L.alpha; ctx.lineWidth *= 1.5; ctx.lineCap = "butt"; }      // marker: wide, flat, and what is under it shows through
    line(ctx, k, pts, live && n > 2 ? 1 : 0);
    ctx.globalAlpha = 1;
}

// --- the later tools -----------------------------------------------------------------------------

function rgba(hex, a) { const c = rgbOf(hex); return "rgba(" + c[0] + "," + c[1] + "," + c[2] + "," + a.toFixed(4) + ")"; }
function mix(hex, to, q) { const a = rgbOf(hex), b = rgbOf(to); return hexOf(a[0] + (b[0] - a[0]) * q, a[1] + (b[1] - a[1]) * q, a[2] + (b[2] - a[2]) * q); }
const STEPS_MAX = 24000;                             // never more steps along one stroke than this, however long it is
// Even steps along a stroke, five numbers each: x, y, the direction there (ux, uy), and how far along its points.
// `live`: straight from point to point, so what was drawn stays right as points are added; else the finished curve.
let walked = null;                                   // the last walk: a stroke and its reflections are one walk
function walk(pts, step, live) {
    if (walked && walked.pts === pts && walked.n === pts.length && walked.step === step && walked.live === live) return walked.P;
    const P = walkOut(pts, step, live); walked = { pts: pts, n: pts.length, step: step, live: live, P: P };
    return P;
}
// a walk that grows with the stroke under the brush: only what is new of it is worked out
let trail = null;
function walkOn(pts, step, again) {
    const n = pts.length / 2;
    if (again || !trail || trail.pts !== pts || trail.step !== step || trail.n > n) trail = { pts: pts, step: step, n: 1, left: 0, P: [] };
    const P = trail.P;
    for (let i = trail.n; i < n; i++) {
        const ax = pts[i * 2 - 2], ay = pts[i * 2 - 1], dx = pts[i * 2] - ax, dy = pts[i * 2 + 1] - ay, len = Math.hypot(dx, dy);
        if (len < 1e-6) continue;
        let d = trail.left;
        for (; d <= len && P.length < STEPS_MAX * 5; d += step) P.push(ax + dx * d / len, ay + dy * d / len, dx / len, dy / len, i - 1 + d / len);
        trail.left = Math.max(0, d - len);
    }
    trail.n = n;
    if (!P.length) P.push(pts[0], pts[1], 1, 0, 0);
    return P;
}
function walkOut(pts, step, live) {
    const n = pts.length / 2, out = [];
    if (n === 1) return [pts[0], pts[1], 1, 0, 0];
    const line = [pts[0], pts[1], 0];                 // x, y, t
    if (live || n < 3) for (let i = 1; i < n; i++) line.push(pts[i * 2], pts[i * 2 + 1], i);
    else {
        let x0 = pts[0], y0 = pts[1], t0 = 0;
        for (let i = 1; i < n - 1; i++) {
            const cx = pts[i * 2], cy = pts[i * 2 + 1], x1 = (cx + pts[i * 2 + 2]) / 2, y1 = (cy + pts[i * 2 + 3]) / 2, t1 = i + 0.5;
            const m = Math.max(1, Math.min(14, Math.ceil((Math.abs(cx - x0) + Math.abs(cy - y0) + Math.abs(x1 - cx) + Math.abs(y1 - cy)) / 9)));
            for (let j = 1; j <= m; j++) { const q = j / m, a = (1 - q) * (1 - q), b = 2 * q * (1 - q), c = q * q; line.push(a * x0 + b * cx + c * x1, a * y0 + b * cy + c * y1, t0 + (t1 - t0) * q); }
            x0 = x1; y0 = y1; t0 = t1;
        }
        line.push(pts[n * 2 - 2], pts[n * 2 - 1], n - 1);
    }
    let left = 0, ux = 1, uy = 0;
    for (let i = 3; i < line.length; i += 3) {
        const ax = line[i - 3], ay = line[i - 2], dx = line[i] - ax, dy = line[i + 1] - ay, len = Math.hypot(dx, dy);
        if (len < 1e-6) continue;
        ux = dx / len; uy = dy / len;
        let d = left;
        for (; d <= len; d += step) {
            out.push(ax + ux * d, ay + uy * d, ux, uy, line[i - 1] + (line[i + 2] - line[i - 1]) * d / len);
            if (out.length >= STEPS_MAX * 5) return out;
        }
        left = d - len;
    }
    if (!out.length) out.push(pts[0], pts[1], ux, uy, 0);
    return out;
}
// A band along a stroke as one outline: r(i) is half its width at step i, `reach` how many steps make up half a width. The
// direction is taken over that much of the way, so the edge runs smooth; and on the inside of a bend the band is never wider than
// the bend is round, so the outline does not fold over itself.
function band(ctx, k, P, r, reach) {
    const n = P.length / 5, L = [], R = [], U = [], m = Math.max(1, Math.min(12, Math.round(reach)));
    for (let i = 0; i < n; i++) {
        const a = Math.max(0, i - m) * 5, b = Math.min(n - 1, i + m) * 5; let ux = P[b] - P[a], uy = P[b + 1] - P[a + 1]; const d = Math.hypot(ux, uy);
        if (d < 0.5) { ux = P[i * 5 + 2]; uy = P[i * 5 + 3]; U.push(ux, uy); } else U.push(ux / d, uy / d);          // (turned right back: the way it goes just here)
    }
    for (let i = 0; i < n; i++) {
        const x = P[i * 5], y = P[i * 5 + 1], ux = U[i * 2], uy = U[i * 2 + 1], a = Math.max(0, i - m), b = Math.min(n - 1, i + m);
        const turn = Math.atan2(U[a * 2] * U[b * 2 + 1] - U[a * 2 + 1] * U[b * 2], U[a * 2] * U[b * 2] + U[a * 2 + 1] * U[b * 2 + 1]);
        let way = 0; for (let j = a; j < b; j++) way += Math.hypot(P[j * 5 + 5] - P[j * 5], P[j * 5 + 6] - P[j * 5 + 1]);
        const bend = Math.abs(turn) > 0.05 ? way / Math.abs(turn) : 1e9, rl = r(i, 0), rr = r(i, 1), l = turn < 0 ? Math.min(rl, bend) : rl, q = turn > 0 ? Math.min(rr, bend) : rr;
        L.push((x + uy * l) * k, (y - ux * l) * k); R.push((x - uy * q) * k, (y + ux * q) * k);
    }
    const edge = (E, a, z, s) => { for (let i = a; i !== z; i += s) ctx.quadraticCurveTo(E[i * 2], E[i * 2 + 1], (E[i * 2] + E[(i + s) * 2]) / 2, (E[i * 2 + 1] + E[(i + s) * 2 + 1]) / 2); ctx.lineTo(E[z * 2], E[z * 2 + 1]); };
    const cap = (i, s) => {                           // the round end
        const x = P[i * 5], y = P[i * 5 + 1], ux = U[i * 2] * s, uy = U[i * 2 + 1] * s, q = r(i, 0);
        for (let j = 1; j < 14; j++) { const t = Math.PI * j / 14, c = Math.cos(t), e = Math.sin(t); ctx.lineTo((x + (uy * c + ux * e) * q) * k, (y + (-ux * c + uy * e) * q) * k); }
    };
    ctx.moveTo(L[0], L[1]); edge(L, 0, n - 1, 1); cap(n - 1, 1);
    ctx.lineTo(R[n * 2 - 2], R[n * 2 - 1]); edge(R, n - 1, 0, -1); cap(0, -1);
    ctx.closePath();
}
// The tooth of the paper: the same bumps in the same places for every stroke, so chalk over chalk keeps its grain.
// (Laid out askew, so that no rows or columns show.)
const ASKEW = [0.8829, 0.4695];
const SPLIT = [0.2, 0.41, 0.6, 0.82, 1.0, 1.2, 1.36, 1.5].map(a => [Math.cos(a), Math.sin(a)]);
// chalk and pencil: what the paper's bumps take off. g: how coarse they are; `full`: how much of the paper takes colour; `patchy`: how
// much of that comes in patches
function grain(ctx, k, P, from, r, g, full, patchy, seed) {
    const m = Math.ceil(r / g), n = P.length / 5, lone = n === 1, c = ASKEW[0], s = ASKEW[1];
    for (let i = from; i < n; i++) {
        const x = P[i * 5], y = P[i * 5 + 1], ux = P[i * 5 + 2], uy = P[i * 5 + 3];
        ctx.beginPath();
        for (let e = lone ? -m : 0; e <= (lone ? m : 0); e++) for (let j = -m; j <= m; j++) {
            const o = j * g, w = Math.abs(o) / r;
            if (lone ? (e * e + j * j) * g * g > r * r : w > 1) continue;
            const px = x - uy * o + ux * e * g, py = y + ux * o + uy * e * g, ix = Math.floor((px * c + py * s) / g), iy = Math.floor((py * c - px * s) / g), h = scatter(ix, iy, seed);
            const t = ((h & 1023) * (1 - patchy) + (scatter(ix >> 2, iy >> 1, seed + 5) & 1023) * patchy * 0.6 + (scatter((ix + 3) >> 3, (iy + 1) >> 2, seed + 9) & 1023) * patchy * 0.4) / 1023;
            const need = full * (1 - 0.55 * w * w * w * w);
            if (t > need) continue;
            const u = ix + 0.2 + (h >>> 10 & 255) / 425, v = iy + 0.2 + (h >>> 18 & 255) / 425, a = g * k * (0.42 + (h >>> 5 & 63) / 130), b = g * k * (0.42 + (h >>> 22 & 63) / 130);
            const X = (u * c - v * s) * g * k, Y = (u * s + v * c) * g * k, q = SPLIT[h >>> 27 & 7], w0 = q[0] * a, w1 = q[1] * a, z0 = -q[1] * b, z1 = q[0] * b;         // a crumb: small, uneven, lying any way
            ctx.moveTo(X - w0 - z0, Y - w1 - z1); ctx.lineTo(X + w0 - z0, Y + w1 - z1); ctx.lineTo(X + w0 + z0, Y + w1 + z1); ctx.lineTo(X - w0 + z0, Y - w1 + z1); ctx.closePath();
        }
        ctx.fill();
    }
}
// soft round dabs, laid so close that they are one stroke: the airbrush, and the light round a glowing line
function dabs(ctx, k, P, from, r, colour, a, stops) {
    const g = ctx.createRadialGradient(0, 0, 0, 0, 0, r * k);
    for (const q of stops) g.addColorStop(q[0], rgba(colour, a * q[1]));
    ctx.fillStyle = g;
    for (let i = from * 5; i < P.length; i += 5) {
        ctx.save(); ctx.translate(P[i] * k, P[i + 1] * k);
        ctx.fillRect(-r * k, -r * k, 2 * r * k, 2 * r * k);
        ctx.restore();
    }
}
const SOFT = [[0, 1], [0.2, 0.90], [0.4, 0.62], [0.6, 0.32], [0.8, 0.09], [1, 0]];
// how strong one dab is, for many over each other to come to `whole`
function each(whole, over) { return 1 - Math.pow(1 - Math.min(0.985, whole), 1 / Math.max(1, over)); }

// The strokes that can be drawn on as they grow, without drawing them again from the start: how far apart their steps are
function stepOf(L) {
    return L.tool === PEN ? Math.max(1.2, Math.min(5, L.width * 0.18)) : L.tool === AIR ? Math.max(1.5, L.width * 0.17) : L.tool === GLOW ? Math.max(2, (L.width * 1.8 + 6) * 0.30)
         : L.tool === CHALK ? 2.0 + Math.max(0, Math.min(66, L.width - 24)) * 0.03 : L.tool === PENCIL ? 1.35 + Math.max(0, Math.min(50, L.width - 8)) * 0.035 : 0;
}
// how broad the brush pen is at each step: slow is broad, quick is thin; `v` keeps how quick it was at each point
function penHalf(L, pts, P, step, live, k, v) {
    const n = pts.length / 2, R = L.width / 2, m = P.length / 5;
    v = v || [0];
    for (let i = Math.max(1, v.length); i < n; i++) v.push(v[i - 1] * (i === 1 ? 0 : 0.62) + (i === 1 ? 1 : 0.38) * Math.hypot(pts[i * 2] - pts[i * 2 - 2], pts[i * 2 + 1] - pts[i * 2 - 1]));
    v[0] = v[1] || 0;
    const run = live ? (L.width * 1.9 + 10) / step : Math.max(3, Math.min(m / 2.2, (L.width * 1.9 + 10) / step));
    return (i) => {
        const t = P[i * 5 + 4], a = Math.floor(t), q = t - a, s = v[a] + ((v[Math.min(n - 1, a + 1)] || 0) - v[a]) * q;
        const ends = Math.min(1, (i + 0.6) / run, live ? 1 : (m - 1 - i + 0.25) / run);
        return Math.max(0.45 / k, R * (1 - 0.72 * Math.min(1, s / 64)) * Math.sin(ends * Math.PI / 2));
    };
}
function strokeMore(ctx, k, L, pts, live) {
    const tool = L.tool, n = pts.length / 2, small = k < 0.2;         // small: a picture the size of a stamp, where grain is only noise
    if (tool === CHALK || tool === PENCIL || tool === AIR || tool === GLOW) {
        const step = small ? Math.max(stepOf(L), L.width * 0.2) : stepOf(L);
        growing(ctx, k, L, walk(pts, step, live), step, 0, small, pts, live);
        return;
    }
    if (tool === PEN) {                                // a brush with a point: slow is broad, quick is thin, and both ends run out
        const step = stepOf(L), P = walk(pts, step, live), m = P.length / 5, R = L.width / 2;
        if (m < 2) { ctx.beginPath(); ctx.arc(pts[0] * k, pts[1] * k, Math.max(0.5, R * k), 0, Math.PI * 2); ctx.fill(); return; }
        const half = penHalf(L, pts, P, step, live, k, null);
        ctx.beginPath(); band(ctx, k, P, half, R * 0.6 / step); ctx.fill();
        return;
    }
    if (tool === WATER) {                              // a wash: thin, uneven at its edge, and darker where it dried
        const R = L.width / 2, step = Math.max(2.5, L.width * 0.11), P = walk(pts, step, live), m = P.length / 5, sx = pts[0], sy = pts[1], A = L.alpha;
        const rough = (seed) => {                      // slow waves in how wide it is, the same each time it is drawn
            const at = (i, side) => ((scatter(sx + i * 7, sy + side * 131, seed) & 1023) / 1023 - 0.5) * 2;
            return (i, side) => { const f = i / 5, a = Math.floor(f), q = f - a, e = q * q * (3 - 2 * q); return R * (0.94 + 0.07 * (at(a, side) * (1 - e) + at(a + 1, side) * e) + 0.012 * at(i + 900, side)); };
        };
        if (m < 2) { const x = pts[0], y = pts[1]; for (let i = 0; i < 2; i++) P.push(x + 0.5 * (i + 1), y, 1, 0, 0); }
        for (let i = 0; i < (small ? 1 : 3); i++) {
            ctx.globalAlpha = (small ? 0.44 : [0.20, 0.16, 0.13][i]) * A;
            ctx.beginPath(); band(ctx, k, P, rough(11 + i), 3); ctx.fill();
        }
        if (small) return;
        ctx.lineJoin = "round";
        for (const e of [[0.13, 0.10], [0.045, 0.26]]) {
            ctx.globalAlpha = e[1] * A; ctx.lineWidth = Math.max(0.7, L.width * e[0] * k);
            ctx.beginPath(); band(ctx, k, P, rough(11), 3); ctx.stroke();
        }
        return;
    }
    if (tool === CUT || tool === AREA) {                // what your line goes round, or an area that was filled
        const solid = tool === AREA || L.kind === 1;
        ctx.beginPath();
        if (tool === AREA) {
            let start = true;
            for (let i = 0; i < n; i++) {
                if (pts[i * 2] > W) { start = true; continue; }               // (a point off the sheet: the next one begins another edge)
                if (start) ctx.moveTo(pts[i * 2] * k, pts[i * 2 + 1] * k); else ctx.lineTo(pts[i * 2] * k, pts[i * 2 + 1] * k);
                start = false;
            }
        } else if (n < 3 || live) {
            ctx.moveTo(pts[0] * k, pts[1] * k);
            for (let i = 1; i < n; i++) ctx.lineTo(pts[i * 2] * k, pts[i * 2 + 1] * k);
        } else {
            const mx = (i) => (pts[(i % n) * 2] + pts[((i + 1) % n) * 2]) * k / 2, my = (i) => (pts[(i % n) * 2 + 1] + pts[((i + 1) % n) * 2 + 1]) * k / 2;
            ctx.moveTo(mx(0), my(0));
            for (let i = 1; i <= n; i++) ctx.quadraticCurveTo(pts[(i % n) * 2] * k, pts[(i % n) * 2 + 1] * k, mx(i), my(i));
        }
        ctx.closePath();
        if (!solid) { ctx.stroke(); return; }
        ctx.fill();
        if (tool === AREA && L.alpha === 1) { ctx.lineWidth = Math.max(0.5, 1.7 * k); ctx.stroke(); }          // (a hair over the line it stops at, so no light shows between)
        return;
    }
    if (tool === CURVE) {
        const b = n === 4 ? pts : bend(pts);
        ctx.beginPath(); ctx.moveTo(b[0] * k, b[1] * k);
        if (b.length < 8) { ctx.arc(b[0] * k, b[1] * k, ctx.lineWidth / 2, 0, Math.PI * 2); ctx.fill(); return; }
        ctx.bezierCurveTo(b[2] * k, b[3] * k, b[4] * k, b[5] * k, b[6] * k, b[7] * k); ctx.stroke();
        return;
    }
    shapeMore(ctx, k, L, pts);
}
// the tools whose strokes grow: P is the steps along it, drawn from step `from` on
function growing(ctx, k, L, P, step, from, small, pts, live) {
    const A = L.alpha, r = L.width / 2;
    if (L.tool === AIR) { dabs(ctx, k, P, from, r * 1.18, L.colour, each(0.94 * A, 0.95 * r * 1.18 / step), SOFT); return; }
    if (L.tool === GLOW) {
        dabs(ctx, k, P, from, r * 3.6 + 6, L.colour, each(0.60 * A, (r * 3.6 + 6) * 0.9 / step), SOFT);
        ctx.strokeStyle = ctx.fillStyle = L.colour; ctx.globalAlpha = A; ctx.lineWidth = Math.max(0.8, L.width * k);
        const back = Math.max(0, Math.floor(P[Math.max(0, from - 3) * 5 + 4] || 0));          // the bright line again over the last of the light
        line(ctx, k, pts, live && pts.length > 4 ? back + 1 : 0);
        ctx.strokeStyle = ctx.fillStyle = mix(L.colour, "#FFFFFF", 0.80); ctx.lineWidth = Math.max(0.6, L.width * 0.46 * k);
        let far = back; while (far > 0 && Math.hypot(pts[far * 2] - pts[back * 2], pts[far * 2 + 1] - pts[back * 2 + 1]) < L.width) far--;      // (from further back, over the round end just drawn)
        line(ctx, k, pts, live && pts.length > 4 ? far + 1 : 0);
        return;
    }
    if (small) { ctx.globalAlpha = A * (L.tool === CHALK ? 0.74 : 0.70); line(ctx, k, pts, 0); return; }
    // under the grain a thin tone of the colour, as dust that got everywhere: a line seen through, narrower than the stroke
    if (L.tool === CHALK) { ctx.globalAlpha = 0.92 * A; grain(ctx, k, P, from, r, stepOf(L), 0.74, 0.66, 1); return; }
    ctx.globalAlpha = 0.74 * A; grain(ctx, k, P, from, r, stepOf(L), L.width < 9 ? 0.80 : 0.62, 0.42, 2);
}
// A curve with one or two bends, laid along what the hand drew: where it begins, two points that pull it, where it ends
export function bend(pts) {
    const n = pts.length / 2, x0 = pts[0], y0 = pts[1], x3 = pts[n * 2 - 2], y3 = pts[n * 2 - 1];
    if (n < 2 || (Math.hypot(x3 - x0, y3 - y0) < 3 && n < 5)) return [x0, y0];
    if (n < 4) { const mx = n === 3 ? pts[2] : (x0 + x3) / 2, my = n === 3 ? pts[3] : (y0 + y3) / 2; return [x0, y0, x0 + (mx - x0) * 0.67, y0 + (my - y0) * 0.67, x3 + (mx - x3) * 0.67, y3 + (my - y3) * 0.67, x3, y3]; }
    const t = [0]; for (let i = 1; i < n; i++) t.push(t[i - 1] + Math.hypot(pts[i * 2] - pts[i * 2 - 2], pts[i * 2 + 1] - pts[i * 2 - 1]));
    const all = t[n - 1] || 1;
    let a = 0, b = 0, c = 0, ex = 0, ey = 0, fx = 0, fy = 0;
    for (let i = 1; i < n - 1; i++) {
        const q = t[i] / all, p = 1 - q, u = 3 * p * p * q, v = 3 * p * q * q, rx = pts[i * 2] - p * p * p * x0 - q * q * q * x3, ry = pts[i * 2 + 1] - p * p * p * y0 - q * q * q * y3;
        a += u * u; b += u * v; c += v * v; ex += u * rx; ey += u * ry; fx += v * rx; fy += v * ry;
    }
    const det = a * c - b * b;
    if (Math.abs(det) < 1e-9) return [x0, y0, (2 * x0 + x3) / 3, (2 * y0 + y3) / 3, (x0 + 2 * x3) / 3, (y0 + 2 * y3) / 3, x3, y3];
    const X = (v) => Math.max(0, Math.min(W, Math.round(v))), Y = (v) => Math.max(0, Math.min(H, Math.round(v)));
    return [x0, y0, X((c * ex - b * fx) / det), Y((c * ey - b * fy) / det), X((a * fx - b * ex) / det), Y((a * fy - b * ey) / det), x3, y3];
}

// The later shapes, each made in a box one wide and one tall and stretched to the one you drew. X and Y turn a place in
// the box into a place on the canvas; `up` and `back`: drawn upwards, drawn leftwards.
function shapeMore(ctx, k, L, pts) {
    const n = pts.length / 2, ax = pts[0] * k, ay = pts[1] * k, bx = pts[n * 2 - 2] * k, by = pts[n * 2 - 1] * k;
    const x = Math.min(ax, bx), y = Math.min(ay, by), w = Math.abs(bx - ax), h = Math.abs(by - ay), lw = ctx.lineWidth;
    if (n === 1 || (w < 0.5 && h < 0.5)) { ctx.beginPath(); ctx.arc(ax, ay, lw / 2, 0, Math.PI * 2); ctx.fill(); return; }
    const up = by < ay, back = bx < ax, solid = L.kind === 1;
    const X = (v) => x + (back ? 1 - v : v) * w, Y = (v) => y + (up ? 1 - v : v) * h;
    const M = (a, b) => ctx.moveTo(X(a), Y(b)), T = (a, b) => ctx.lineTo(X(a), Y(b)), C = (a, b, c, d, e, f) => ctx.bezierCurveTo(X(a), Y(b), X(c), Y(d), X(e), Y(f));
    const O = 0.5523;                                  // what makes a curve a quarter of a circle
    const round = (cx, cy, rx, ry, other) => {         // an ellipse; `other`: wound the other way, so inside another it is a hole
        const s = other ? -1 : 1;
        M(cx + rx, cy); C(cx + rx, cy + s * ry * O, cx + rx * O, cy + s * ry, cx, cy + s * ry); C(cx - rx * O, cy + s * ry, cx - rx, cy + s * ry * O, cx - rx, cy);
        C(cx - rx, cy - s * ry * O, cx - rx * O, cy - s * ry, cx, cy - s * ry); C(cx + rx * O, cy - s * ry, cx + rx, cy - s * ry * O, cx + rx, cy); ctx.closePath();
    };
    const box = (x0, y0, x1, y1, r) => {               // a box with round corners, r of the canvas
        const rx = Math.min(r / w, (x1 - x0) / 2), ry = Math.min(r / h, (y1 - y0) / 2), qx = rx * (1 - O), qy = ry * (1 - O);
        M(x0 + rx, y0); T(x1 - rx, y0); C(x1 - qx, y0, x1, y0 + qy, x1, y0 + ry); T(x1, y1 - ry); C(x1, y1 - qy, x1 - qx, y1, x1 - rx, y1);
        T(x0 + rx, y1); C(x0 + qx, y1, x0, y1 - qy, x0, y1 - ry); T(x0, y0 + ry); C(x0, y0 + qy, x0 + qx, y0, x0 + rx, y0); ctx.closePath();
    };
    const end = () => { if (solid) ctx.fill(); else ctx.stroke(); };
    ctx.beginPath();
    switch (L.tool) {
    case 24: box(0, 0, 1, 1, Math.min(w, h) * 0.24); end(); return;
    case 25: ctx.lineJoin = "miter"; ctx.miterLimit = 5; M(0.5, 0); T(1, 0.5); T(0.5, 1); T(0, 0.5); ctx.closePath(); end(); return;
    case 26: ctx.lineJoin = "miter"; M(0.25, 0); T(0.75, 0); T(1, 0.5); T(0.75, 1); T(0.25, 1); T(0, 0.5); ctx.closePath(); end(); return;
    case 27: M(0.5, 1); C(0.34, 0.86, 0, 0.62, 0, 0.29); C(0, 0.11, 0.12, 0, 0.26, 0); C(0.37, 0, 0.46, 0.07, 0.5, 0.18);
             C(0.54, 0.07, 0.63, 0, 0.74, 0); C(0.88, 0, 1, 0.11, 1, 0.29); C(1, 0.62, 0.66, 0.86, 0.5, 1); ctx.closePath(); end(); return;
    case 28: ctx.lineJoin = "miter"; ctx.miterLimit = 6;
             for (let i = 0; i < 10; i++) { const a = i * Math.PI / 5, r = i % 2 ? 0.40 : 1, px = 0.5 + Math.sin(a) * r / 2, py = 0.5 - Math.cos(a) * r / 2; if (i) T(px, py); else M(px, py); }
             ctx.closePath(); end(); return;
    case 29: {                                         // a speech bubble, its tail at the lower left (or where you turned it to)
        const r = Math.min(w, h) * 0.24, rx = Math.min(r / w, 0.5), ry = Math.min(r / h, 0.39), qx = rx * (1 - O), qy = ry * (1 - O), f = 0.78;
        M(rx, 0); T(1 - rx, 0); C(1 - qx, 0, 1, qy, 1, ry); T(1, f - ry); C(1, f - qy, 1 - qx, f, 1 - rx, f);
        T(0.42, f); C(0.36, 0.88, 0.27, 0.96, 0.14, 1); C(0.20, 0.93, 0.22, 0.86, 0.22, f);
        T(rx, f); C(qx, f, 0, f - qy, 0, f - ry); T(0, ry); C(0, qy, qx, 0, rx, 0); ctx.closePath(); end(); return;
    }
    case 30: M(0.20, 0.98); C(0.08, 0.98, 0, 0.88, 0, 0.75); C(0, 0.62, 0.08, 0.52, 0.18, 0.51); C(0.17, 0.24, 0.30, 0.02, 0.47, 0.02); C(0.60, 0.02, 0.69, 0.13, 0.73, 0.30);
             C(0.76, 0.28, 0.79, 0.27, 0.82, 0.27); C(0.92, 0.28, 1, 0.42, 1, 0.61); C(1, 0.82, 0.92, 0.98, 0.80, 0.98); ctx.closePath(); end(); return;
    case 31: M(0.66, 0.02); C(0.30, 0.10, 0.18, 0.62, 0.52, 0.80); C(0.68, 0.88, 0.86, 0.85, 1, 0.76); C(0.90, 0.92, 0.72, 1, 0.53, 1); C(0.22, 1, 0, 0.78, 0, 0.50); C(0, 0.20, 0.28, -0.04, 0.66, 0.02); ctx.closePath(); end(); return;
    case 32:                                           // a leaf: two halves and the rib between them
        if (solid) {
            M(0.13, 0.82); C(-0.02, 0.42, 0.34, 0.04, 0.97, 0); C(0.74, 0.18, 0.40, 0.48, 0.13, 0.82); ctx.closePath();
            M(1, 0.03); C(0.98, 0.66, 0.58, 1.02, 0.18, 0.87); C(0.44, 0.52, 0.78, 0.21, 1, 0.03); ctx.closePath();
            M(0.02, 0.96); T(0.13, 0.82); T(0.18, 0.87); T(0.06, 1); ctx.closePath(); ctx.fill();
        } else { M(0.14, 0.86); C(-0.04, 0.42, 0.34, 0.03, 1, 0); C(0.99, 0.66, 0.58, 1.04, 0.14, 0.86); ctx.closePath(); M(0.02, 0.98); C(0.24, 0.66, 0.44, 0.44, 0.72, 0.25); ctx.stroke(); }
        return;
    case 33:                                           // a paw: four toes and the pad
        round(0.115, 0.43, 0.105, 0.150); round(0.345, 0.17, 0.115, 0.168); round(0.655, 0.17, 0.115, 0.168); round(0.885, 0.43, 0.105, 0.150);
        M(0.5, 0.43); C(0.66, 0.43, 0.72, 0.58, 0.80, 0.68); C(0.93, 0.84, 0.82, 1, 0.68, 1); C(0.60, 1, 0.56, 0.955, 0.5, 0.955); C(0.44, 0.955, 0.40, 1, 0.32, 1); C(0.18, 1, 0.07, 0.84, 0.20, 0.68); C(0.28, 0.58, 0.34, 0.43, 0.5, 0.43); ctx.closePath();
        end(); return;
    case 34: {                                         // an open book: two pages falling away from the spine, the boards under them
        const g = solid ? 0.018 : 0;
        for (const s of [0, 1]) {
            const q = (v) => s ? 1 - v : v;
            M(q(0.5 - g), 0.14); C(q(0.40), 0.00, q(0.22), -0.03, q(0.06), 0.04); T(q(0.06), 0.80); C(q(0.22), 0.74, q(0.40), 0.77, q(0.5 - g), 0.90); ctx.closePath();
            if (solid) { M(q(0.03), 0.12); T(q(0), 0.13); T(q(0), 0.92); C(q(0.20), 0.86, q(0.38), 0.88, q(0.5 - g), 1); T(q(0.5 - g), 0.95); C(q(0.38), 0.82, q(0.20), 0.79, q(0.03), 0.86); ctx.closePath(); }
        }
        if (!solid) for (const s of [0, 1]) { const q = (v) => s ? 1 - v : v; M(q(0), 0.14); T(q(0), 0.93); C(q(0.20), 0.86, q(0.40), 0.88, q(0.5), 1); }
        end(); return;
    }
    case 35:                                           // a cat, sitting with its back to you, the tail laid round
        M(0.235, 0.02); C(0.31, 0.06, 0.36, 0.10, 0.395, 0.145); C(0.45, 0.13, 0.52, 0.13, 0.575, 0.145); C(0.61, 0.10, 0.66, 0.06, 0.735, 0.02);
        C(0.755, 0.10, 0.765, 0.19, 0.755, 0.27); C(0.745, 0.35, 0.70, 0.40, 0.655, 0.43); C(0.76, 0.53, 0.83, 0.67, 0.825, 0.81);
        C(0.90, 0.80, 0.915, 0.71, 0.875, 0.63); C(0.855, 0.58, 0.915, 0.545, 0.95, 0.60); C(1.03, 0.74, 1.00, 0.93, 0.82, 0.965); C(0.70, 1.00, 0.40, 1.00, 0.22, 0.985);
        C(0.09, 0.955, 0.10, 0.63, 0.315, 0.43); C(0.27, 0.40, 0.225, 0.35, 0.215, 0.27); C(0.205, 0.19, 0.215, 0.10, 0.235, 0.02); ctx.closePath(); end(); return;
    case 36: {                                         // a key: a ring, a shaft, two teeth
        const a = 0.235, m = 0.40;
        M(0.455, m - 0.105); T(1, m - 0.105); T(1, m + 0.105); T(0.965, m + 0.105); T(0.965, 0.86); T(0.875, 0.86); T(0.875, m + 0.105); T(0.815, m + 0.105); T(0.815, 0.74); T(0.725, 0.74); T(0.725, m + 0.105); T(0.455, m + 0.105);
        C(0.42, 0.70, 0.34, 0.86, a, 0.86); C(0.105, 0.86, 0, 0.66, 0, m); C(0, 0.14, 0.105, -0.06, a, -0.06); C(0.34, -0.06, 0.42, 0.10, 0.455, m - 0.105); ctx.closePath();
        round(0.205, m, 0.092, 0.185, true); end(); return;
    }
    }
}

// a stroke and its reflections and turns about the middle of the sheet
function strokeAll(ctx, k, L, draw) {
    const n = L.turn > 2 ? L.turn : 1, sides = L.turn > 2 ? (L.both ? [1, -1] : [1]) : [1];
    if (!L.turn) { draw(); return; }
    const cx = W * k / 2, cy = H * k / 2;
    const put = (a, fx, fy) => { ctx.save(); ctx.translate(cx, cy); if (a) ctx.rotate(a); ctx.scale(fx, fy); ctx.translate(-cx, -cy); draw(); ctx.restore(); };
    if (L.turn < 3) { put(0, 1, 1); put(0, -1, 1); if (L.turn === 2) { put(0, 1, -1); put(0, -1, -1); } return; }
    for (let i = 0; i < n; i++) for (const s of sides) put(i * 2 * Math.PI / n, s, 1);
}
export function copiesOf(turn, both) { return !turn ? 1 : turn < 3 ? turn * 2 : turn * (both ? 2 : 1); }

// What a stroke asks of the machine, in thousandths of a second or so on the sheet at its largest. Only strokes with a
// setting are counted: what the first tools can ask is held by the length of a picture alone. Past EFFORT_MAX the
// strokes of a picture (a stranger's: the easel stops you before) are drawn plainly, so none can hold the room up.
export function effortOf(L, pts) {
    if (L.plain) return 0;
    const n = pts.length / 2; let len = 0;
    if (L.tool !== WORDS && L.tool !== AREA) for (let i = 2; i + 1 < pts.length; i += 2) len += Math.hypot(pts[i] - pts[i - 2], pts[i + 1] - pts[i - 1]);
    const w = L.width, area = Math.min(8, len * w / (W * H)), t = L.tool;
    let e = 0.05 + n * 0.006 + area * 2;
    if (t === WORDS) e = 0.6;
    else if (t === AIR) e += len / stepOf(L) * 0.008 + (len + w) * w / (W * H) * 24;
    else if (t === GLOW) e += len / stepOf(L) * 0.008 + (len + w * 4) * (w * 3.6 + 12) / (W * H) * 30;
    else if (t === CHALK || t === PENCIL) e += (len + w) * (w + stepOf(L)) / stepOf(L) / stepOf(L) * 0.0030;
    else if (t === WATER) e += area * 12 + Math.min(STEPS_MAX, len / Math.max(2.5, w * 0.11)) * 0.03;
    else if (t === PEN) e += Math.min(STEPS_MAX, len / Math.max(1.2, Math.min(5, w * 0.18))) * 0.005;
    else if (t >= SHAPES_FROM) e += 3 * Math.abs(pts[n * 2 - 2] - pts[0]) * Math.abs(pts[n * 2 - 1] - pts[1]) / (W * H);
    return e * copiesOf(L.turn, L.both);
}
export function effort(art) {
    let e = 0;
    through(strokesOf(art), (s, set) => { if (set) e += effortOf(lookOf(s[0], s[1], art[0], set), pointsOf(s)); });
    return e;
}
// how full a sheet is, 0 to 1 and over: by its points, by its length, by what it asks of the machine
export function fullness(art, spent) { return Math.max(points(art) / POINTS_MAX, art.length / ART_MAX, (spent || 0) / EFFORT_MAX); }

// what is printed on a paper, under everything
function ruled(ctx, w, h, k, paper) {
    const p = D.indexOf(paper) % PAPERS.length, how = RULED[p], g = 50, off = (W - 29 * g) / 2;
    if (!how) return;
    const at = (v) => Math.round(v * k * 2) / 2, t = Math.max(0.5, Math.round(1.3 * k * 2) / 2);
    ctx.fillStyle = RULED_IN[p];
    if (how === 3) { const d = Math.max(1, Math.round(4.4 * k * 2) / 2); for (let x = off; x < W; x += g) for (let y = g; y < H; y += g) ctx.fillRect(at(x) - d / 2, at(y) - d / 2, d, d); return; }
    if (how === 1) for (let x = off; x < W; x += g) ctx.fillRect(at(x), 0, t, h);
    for (let y = how === 2 ? 3 * g : g; y < H; y += how === 2 ? g * 1.2 : g) ctx.fillRect(0, at(y), w, t);
}
function strokeLaid(ctx, k, s, paper, set, plainly, bare) {
    const L = lookOf(s[0], s[1], paper, set), pts = pointsOf(s);
    if (plainly) { L.turn = 0; if (L.tool >= MORE_FROM && isHand(L.tool)) L.tool = toolOf(s[1]); }
    if (!L.erase || bare || !RULED[D.indexOf(paper) % PAPERS.length]) { strokeAll(ctx, k, L, () => strokeOne(ctx, k, L, pts, false)); return; }
    // the eraser on a printed paper: it takes the paint off, and what is printed there comes back
    ctx.globalCompositeOperation = "destination-out";
    strokeAll(ctx, k, L, () => strokeOne(ctx, k, L, pts, false));
    ctx.globalCompositeOperation = "source-over";
}
// the paper slid in under what is painted
function paperUnder(ctx, w, h, k, paper) {
    ctx.globalAlpha = 1; ctx.globalCompositeOperation = "destination-over";
    ruled(ctx, w, h, k, paper);
    ctx.fillStyle = PAPERS[D.indexOf(paper) % PAPERS.length]; ctx.fillRect(0, 0, w, h);
    ctx.globalCompositeOperation = "source-over";
}

// the whole picture on a canvas w by h dots; nothing at all (clear) when there is no picture
// (bare: without what is printed on the paper, to find an area or a colour in what was painted)
export function draw(ctx, w, h, art, bare) {
    ctx.clearRect(0, 0, w, h);
    if (typeof art !== "string" || !valid(art)) return;
    const paper = art[0], k = Math.max(w / W, h / H), printed = !bare && RULED[D.indexOf(paper) % PAPERS.length];         // (never a hair short of an edge)
    ctx.globalAlpha = 1;
    if (!printed) {
        ctx.fillStyle = PAPERS[D.indexOf(paper) % PAPERS.length];
        ctx.fillRect(0, 0, w, h);
    }
    let spent = 0;
    through(strokesOf(art), (s, set) => {
        if (set && spent <= EFFORT_MAX) spent += effortOf(lookOf(s[0], s[1], paper, set), pointsOf(s));
        strokeLaid(ctx, k, s, paper, set, !!set && spent > EFFORT_MAX, bare);
    });
    if (printed) paperUnder(ctx, w, h, k, paper);
    ctx.globalAlpha = 1;
}
// only what was added to a picture since it was `had` characters long: laid over what is already drawn,
// so a new stroke costs one stroke and not the whole picture again
export function drawMore(ctx, h, art, had, w) {
    if (!valid(art)) return;
    const k = Math.max((w || 0) / W, h / H);
    let rubbed = false;
    through(art.slice(had).split("."), (s, set) => { strokeLaid(ctx, k, s, art[0], set, false); if (s[0] === ERASER) rubbed = true; });
    if (rubbed && RULED[D.indexOf(art[0]) % PAPERS.length]) paperUnder(ctx, w || W * k + 1, h, k, art[0]);
    ctx.globalAlpha = 1;
}
// Can the stroke under the brush be drawn on from where it was (`true`), or is it drawn again whole each time?
export function grows(L) { return L.tool < SHAPES_FROM && (L.tool !== 2 || L.alpha === 1) || L.tool === CHALK || L.tool === PENCIL || L.tool === AIR || L.tool === GLOW || L.tool === WATER || (L.tool === PEN && L.alpha === 1); }
// How strongly the sheet with the stroke under the brush is laid over the picture: a stroke seen through is drawn whole and
// the sheet made thin, so where it is drawn on it does not darken. (A wash is even while it is wet; its edge darkens as it dries.)
export function sheer(L) { return L.erase ? 1 : L.tool === 1 ? 0.42 * L.alpha : L.tool === WATER ? 0.42 * L.alpha : L.tool === 0 ? L.alpha : 1; }
let pace = [];
// The stroke under the brush, on a clear sheet laid over the picture. `had`: how many of its points are drawn there
// already (0: start again). Returns how many are now. What is there already is left alone, so a long stroke is as quick as a short one.
export function drawLive(ctx, w, h, paper, L, pts, had) {
    const k = h / H, n = pts.length / 2, on = grows(L) && had > 0 && had < n;
    if (!on) ctx.clearRect(0, 0, w, h);
    if (!n) return 0;
    const see = Object.assign({}, L), tool = L.tool;
    if (sheer(L) !== 1 || L.erase) see.alpha = 1;
    let P = null, from = 0, half = null;
    if (stepOf(L)) {
        P = walkOn(pts, stepOf(L), !on); from = on ? P.length / 5 : 0;
        while (from > 0 && P[(from - 1) * 5 + 4] > had - 1) from--;
        if (tool === PEN) { if (!on) pace = [0]; half = penHalf(L, pts, P, stepOf(L), true, k, pace); }
    }
    strokeAll(ctx, k, see, () => {
        ctx.globalAlpha = see.alpha; ctx.strokeStyle = ctx.fillStyle = see.colour; ctx.lineCap = tool === 1 ? "butt" : "round"; ctx.lineJoin = "round";
        ctx.lineWidth = Math.max(1, see.width * k) * (tool === 1 ? 1.5 : tool === WATER ? 0.94 : 1);
        if (tool === 0 || tool === 1 || tool === WATER) {        // a plain line: the finished curve as far as it is settled, and straight on to the brush
            if (n < 3) { line(ctx, k, pts, 0); return; }
            const mid = (i, o) => (pts[i * 2 + o] + pts[i * 2 + 2 + o]) * k / 2, a = on ? Math.max(1, had - 2) : 1;
            ctx.beginPath();
            if (a === 1) ctx.moveTo(pts[0] * k, pts[1] * k); else ctx.moveTo(mid(a - 1, 0), mid(a - 1, 1));
            for (let i = a; i < n - 1; i++) ctx.quadraticCurveTo(pts[i * 2] * k, pts[i * 2 + 1] * k, mid(i, 0), mid(i, 1));
            ctx.lineTo(pts[n * 2 - 2] * k, pts[n * 2 - 1] * k); ctx.stroke();
        }
        else if (tool === PEN && n > 1 && P.length > 5) {        // (the last steps again: which way they go was not settled)
            const reach = L.width * 0.3 / stepOf(L), a = Math.max(0, from - 2 * Math.min(12, Math.ceil(reach)) - 2);
            ctx.beginPath(); band(ctx, k, a ? P.slice(a * 5) : P, a ? (i) => half(i + a) : half, reach); ctx.fill();
        }
        else if (!on && !P) strokeOne(ctx, k, see, pts, true);
        else if (tool === 3) sprayOn(ctx, k, see, pts, had);
        else if (tool === 2) strokeOne(ctx, k, see, pts.slice(Math.max(0, had - 2) * 2), true);
        else if (P && tool !== PEN) growing(ctx, k, see, P, stepOf(see), from, false, pts, true);
        else strokeOne(ctx, k, see, pts, true);
    });
    if (L.erase && RULED[D.indexOf(paper) % PAPERS.length]) {
        ctx.globalAlpha = 1; ctx.globalCompositeOperation = "source-atop"; ruled(ctx, w, h, k, paper); ctx.globalCompositeOperation = "source-over";
    }
    ctx.globalAlpha = 1;
    return n;
}
function sprayOn(ctx, k, L, pts, had) {               // the spray's dots for the points from `had` on: each point's dots are its own
    const width = L.width, r = width * 1.7 * k, d = Math.max(0.8, 2.8 * k), n = pts.length / 2, m = width === WIDTHS[L.size] ? 10 + L.size * 5 : Math.round(Math.min(34, 8 + Math.sqrt(width) * 2.6));
    ctx.globalAlpha = L.alpha; ctx.fillStyle = L.colour; ctx.beginPath();
    for (let i = had; i < n; i++) for (let j = 0; j < m; j++) {
        const px = pts[i * 2], py = pts[i * 2 + 1], h = scatter(px, py, i * 16 + j), a = (h & 4095) / 4096 * Math.PI * 2, q = Math.sqrt(((h >>> 12) & 4095) / 4096) * r;
        ctx.rect(px * k + Math.cos(a) * q - d / 2, py * k + Math.sin(a) * q - d / 2, d, d);
    }
    ctx.fill();
}

// A finished stroke with the points it does not need left out: where the hand went straight on, a few are as good as
// many. What is drawn stays within a unit of what was (a sheet is 1483 of them wide), and a sheet holds far more.
export function thinned(pts) {
    const n = pts.length / 2, near = 1.05, far = 90;
    if (n < 4) return pts;
    const keep = [0];
    let i = 0;
    while (i < n - 1) {
        let j = i + 1;
        for (let q = i + 2; q < n; q++) {
            const dx = pts[q * 2] - pts[i * 2], dy = pts[q * 2 + 1] - pts[i * 2 + 1], len = Math.hypot(dx, dy);
            if (len > far || len < 0.5) break;
            let ok = true;
            for (let m = i + 1; ok && m < q; m++) {
                const ex = pts[m * 2] - pts[i * 2], ey = pts[m * 2 + 1] - pts[i * 2 + 1], along = (ex * dx + ey * dy) / len;
                ok = Math.abs(ex * dy - ey * dx) / len <= near && along >= 0 && along <= len;
            }
            if (!ok) break;
            j = q;
        }
        keep.push(j); i = j;
    }
    const bent = (a, o, b) => {                        // the drawn curve cuts the corner at o by a quarter of how far o stands off a to b
        const dx = pts[b * 2] - pts[a * 2], dy = pts[b * 2 + 1] - pts[a * 2 + 1], ex = pts[o * 2] - pts[a * 2], ey = pts[o * 2 + 1] - pts[a * 2 + 1], len = Math.hypot(dx, dy);
        return (len < 1 || ex * dx + ey * dy < 0 ? Math.hypot(ex, ey) : Math.abs(ex * dy - ey * dx) / len) > 2.6;
    };
    for (let round = 0; round < 9; round++) {          // where it bends, the curve is held by neighbours close by
        let more = false; const next = [keep[0]];
        for (let q = 1; q < keep.length; q++) {
            const a = keep[q - 1], b = keep[q];
            if (b - a > 1 && ((q > 1 && bent(keep[q - 2], a, b)) || (q + 1 < keep.length && bent(a, b, keep[q + 1])))) { next.push((a + b) >> 1); more = true; }
            next.push(b);
        }
        keep.length = 0; for (const v of next) keep.push(v);
        if (!more) break;
    }
    const out = []; for (const v of keep) out.push(pts[v * 2], pts[v * 2 + 1]);
    return out;
}
// how many of a picture's strokes each move laid down, for one that is taken up again: a setting goes with its stroke
export function movesOf(strokes) {
    const out = []; let held = 0;
    for (const s of strokes) if (isSetting(s)) held++; else { out.push(held + 1); held = 0; }
    if (held) out.push(held);
    return out;
}
// may this tool's strokes be thinned? Not where the points themselves are what is drawn, or how fast they came
export function canThin(tool) { return isHand(tool) && tool !== 3 && tool !== PEN; }

// --- filling an area ------------------------------------------------------------------------------
// data: the picture as dots (r, g, b, a for each), w by h; the area of one colour about (sx, sy), as edges on the sheet: one
// list of points, the edges parted by a point off the sheet. scale: units of the sheet to a dot. [] when there is no area to speak
// of, "all" when it is the whole sheet.
export function areaAt(data, w, h, sx, sy, scale) {
    sx = Math.max(0, Math.min(w - 1, Math.floor(sx))); sy = Math.max(0, Math.min(h - 1, Math.floor(sy)));
    const at = (sy * w + sx) * 4, r = data[at], g = data[at + 1], b = data[at + 2];
    const same = (i) => { const q = i * 4; return Math.abs(data[q] - r) + Math.abs(data[q + 1] - g) + Math.abs(data[q + 2] - b) <= 66; };
    // `gap`: a hole in a line narrower than about twice this is as good as closed. 0: only what is really closed.
    const pour = (gap) => {
        const seen = new Uint8Array(w * h), near = new Uint8Array(w * h), like = (i) => { const v = near[i]; if (v) return v === 1; const ok = same(i); near[i] = ok ? 1 : 2; return ok; };
        let rim = [];
        const room = (i) => {                          // room for a brush of that size
            if (seen[i] || !like(i)) return false;
            if (gap) {
                const x = i % w, y = (i - x) / w; let ok = true;
                for (let d = gap; ok && d > 0; d -= 2) ok = (x < d || like(i - d)) && (x >= w - d || like(i + d)) && (y < d || like(i - d * w)) && (y >= h - d || like(i + d * w));
                if (ok && gap > 2) ok = (x < 2 || y < 2 || like(i - 2 - 2 * w)) && (x >= w - 2 || y < 2 || like(i + 2 - 2 * w)) && (x < 2 || y >= h - 2 || like(i - 2 + 2 * w)) && (x >= w - 2 || y >= h - 2 || like(i + 2 + 2 * w));
                if (!ok) { seen[i] = 2; rim.push(i); return false; }
            }
            return true;
        };
        const todo = [sy * w + sx]; let size = 0;
        while (todo.length) {
            const i = todo.pop(); if (!room(i)) continue;
            const y = Math.floor(i / w), y0 = y * w, y1 = y0 + w - 1; let a = i, z = i;
            seen[i] = 1;
            while (a > y0 && room(a - 1)) seen[--a] = 1;
            while (z < y1 && room(z + 1)) seen[++z] = 1;
            size += z - a + 1;
            for (let d = -w; d <= w; d += 2 * w) if (y + d / w >= 0 && y + d / w < h) {
                let run = false;
                for (let q = a + d; q <= z + d; q++) { const v = seen[q] ? false : room(q); if (v && !run) todo.push(q); run = v; }
            }
        }
        if (size) for (let n = 0; n <= gap + 6 && gap; n++) {   // and out again to the line itself; at the last only into corners, not through a hole and out on the other side
            const next = [];
            if (n > gap) rim = rim.filter((i) => { const x = i % w; let sides = 0; if (!x || seen[i - 1] === 1 || !like(i - 1)) sides++; if (x > w - 2 || seen[i + 1] === 1 || !like(i + 1)) sides++; if (i < w || seen[i - w] === 1 || !like(i - w)) sides++; if (i >= w * h - w || seen[i + w] === 1 || !like(i + w)) sides++; return sides > 2; });
            for (const i of rim) if (seen[i] !== 1) { seen[i] = 1; size++; }
            for (const i of rim) { const x = i % w; if (x && seen[i - 1] !== 1 && like(i - 1)) next.push(i - 1); if (x < w - 1 && seen[i + 1] !== 1 && like(i + 1)) next.push(i + 1); if (i >= w && seen[i - w] !== 1 && like(i - w)) next.push(i - w); if (i < w * h - w && seen[i + w] !== 1 && like(i + w)) next.push(i + w); }
            rim = next;
        }
        return [size, seen];
    };
    let got = pour(3);
    if (got[0] < 40) got = pour(0);                    // (a narrow place: nothing is taken for closed)
    const size = got[0], state = got[1];
    if (size >= w * h - 2) return "all";
    if (size < 6) return [];
    const in_ = new Uint8Array((w + 2) * (h + 2)), V = w + 2;            // the area, with a margin of a dot
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (state[y * w + x] === 1) in_[(y + 1) * V + x + 1] = 1;
    // A line's soft edge is part line and part area: how much of the dot next to the area still belongs to it (0 to 1). So the
    // edge that is written down runs smooth, between the dots, right along the line.
    const off = (i) => { const q = i * 4; return Math.abs(data[q] - r) + Math.abs(data[q + 1] - g) + Math.abs(data[q + 2] - b); };
    const share = (x, y, nx, ny) => {
        if (x < 0 || y < 0 || x >= w || y >= h) return 0;
        const d = off(y * w + x); let most = d;
        for (let n = 1; n < 3; n++) { const ax = x + nx * n, ay = y + ny * n; if (ax >= 0 && ay >= 0 && ax < w && ay < h) most = Math.max(most, off(ay * w + ax)); }
        return most ? 1 - d / most : 1;
    };
    // round every edge of it with the area on the right hand
    const out = new Uint8Array((w + 3) * (h + 3)), E = w + 3, step = [1, E, -1, -E], NX = [0, 1, 0, -1], NY = [-1, 0, 1, 0], rings = [];      // for each corner, which ways an edge leaves it: 1 east, 2 south, 4 west, 8 north
    for (let y = 1; y <= h; y++) for (let x = 1; x <= w; x++) if (in_[y * V + x]) {
        const c = y * E + x;
        if (!in_[(y - 1) * V + x]) out[c] |= 1;
        if (!in_[y * V + x + 1]) out[c + 1] |= 2;
        if (!in_[(y + 1) * V + x]) out[c + E + 1] |= 4;
        if (!in_[y * V + x - 1]) out[c + E] |= 8;
    }
    for (let c = 0; c < out.length; c++) while (out[c]) {
        let ring = []; let q = c, way = out[c] & 1 ? 0 : out[c] & 2 ? 1 : out[c] & 4 ? 2 : 3, twice = 0;
        for (let guard = 0; guard < out.length * 4; guard++) {
            out[q] &= ~(1 << way);
            const nx = q + step[way], x0 = q % E, y0 = Math.floor(q / E), x1 = nx % E, y1 = Math.floor(nx / E);
            const more = share(x0 - 1 - (way > 1 ? 1 : 0), y0 - 1 - (way === 0 || way === 3 ? 1 : 0), NX[way], NY[way]);
            ring.push((x0 + x1) / 2 - 1 + NX[way] * more, (y0 + y1) / 2 - 1 + NY[way] * more); twice += x0 * y1 - x1 * y0;
            q = nx;
            const right = (way + 1) & 3, left = (way + 3) & 3;
            if (out[q] & (1 << right)) way = right; else if (out[q] & (1 << way)) way = way; else if (out[q] & (1 << left)) way = left; else break;
        }
        if (Math.abs(twice) <= 16) continue;
        for (let n = 0; n < 2; n++) {                  // the steps from dot to dot, evened out
            const l = ring.length, even = new Array(l);
            for (let i = 0; i < l; i++) even[i] = (ring[(i + l - 2) % l] + 2 * ring[i] + ring[(i + 2) % l]) / 4;
            ring = even;
        }
        rings.push([Math.abs(twice), ring]);
    }
    rings.sort((a, b) => b[0] - a[0]);
    const pts = [];
    for (const e of rings.slice(0, 60)) {
        const ring = simple(e[1], 0.34);
        if (ring.length < 6) continue;
        if (pts.length) pts.push(FINE - 1, 0);
        for (let i = 0; i < ring.length; i += 2) {
            // (an edge that is the sheet's own edge goes all the way to it)
            const x = ring[i] < 1 ? 0 : ring[i] > w - 1 ? W : ring[i] * scale, y = ring[i + 1] < 1 ? 0 : ring[i + 1] > h - 1 ? H : ring[i + 1] * scale;
            pts.push(Math.round(Math.max(0, Math.min(W, x))), Math.round(Math.max(0, Math.min(H, y))));
        }
    }
    return pts;
}
// a closed edge with the points left out that lie as good as on a line (off by less than `eps`)
function simple(ring, eps) {
    const n = ring.length / 2; if (n < 5) return ring;
    let far = 0, best = -1;
    for (let i = 1; i < n; i++) { const d = Math.hypot(ring[i * 2] - ring[0], ring[i * 2 + 1] - ring[1]); if (d > best) { best = d; far = i; } }
    const keep = new Uint8Array(n + 1), todo = [[0, far], [far, n]]; keep[0] = keep[far] = 1;
    while (todo.length) {
        const s = todo.pop(), a = s[0], b = s[1], ax = ring[a * 2], ay = ring[a * 2 + 1], bx = ring[(b % n) * 2], by = ring[(b % n) * 2 + 1], dx = bx - ax, dy = by - ay, len = Math.hypot(dx, dy);
        let top = eps, at = -1;
        for (let i = a + 1; i < b; i++) { const ex = ring[i * 2] - ax, ey = ring[i * 2 + 1] - ay, d = len < 1e-6 ? Math.hypot(ex, ey) : Math.abs(ex * dy - ey * dx) / len; if (d > top) { top = d; at = i; } }
        if (at > 0) { keep[at] = 1; todo.push([a, at], [at, b]); }
    }
    const out = []; for (let i = 0; i < n; i++) if (keep[i]) out.push(ring[i * 2], ring[i * 2 + 1]);
    return out;
}
// an area written down: as any stroke, but a point off the sheet is kept (it parts two edges)
export function areaStroke(colour, brush, pts) {
    let out = String(colour)[0] + String(brush)[0];
    for (let i = 0; i + 1 < pts.length; i += 2) out += two(pts[i], FINE - 1) + two(pts[i + 1], FINE - 1);
    return out;
}
// A shape's mark, small: what it will look like, drawn with the tool itself. (colour: a character of the box of paints)
export function icon(ctx, w, h, tool, colour, solid) {
    ctx.clearRect(0, 0, w, h);
    const L = lookOf(colour, brushChar(standIn(tool), tool === 3 ? 0 : 1), "1", null);
    L.tool = tool; L.kind = solid ? 1 : 0; L.width = 5.5;
    const side = Math.min(w, h * 1.3) * 0.5, a = aspectOf(tool), wide = a > 1.2 ? 1 : a, box = isStamp(tool) || tool >= CURVE ? [wide * side, wide * side / a] : tool === 12 || tool === 28 ? [side * 0.95, side * 0.9] : [side * 1.12, side * 0.82];
    const k = Math.max(0.2, w / 100 * 0.5 + 0.12), cx = w / 2 / k, cy = h / 2 / k, x = box[0] / 2 / k, y = box[1] / 2 / k;
    const pts = tool === WORDS ? [cx, cy, 65, 97] : tool === CURVE ? [cx - x, cy + y * 0.7, cx - x * 0.5, cy - y * 1.9, cx + x * 0.5, cy + y * 1.9, cx + x, cy - y * 0.7]
              : tool === 9 || tool === 4 ? [cx - x * 0.95, cy + y * 0.9, cx + x * 0.95, cy - y * 0.9] : tool === 13 ? [cx - x * 1.1, cy, cx + x * 1.1, cy] : [cx - x, cy - y, cx + x, cy + y];
    if (tool === WORDS) { L.tall = 0.62 * h / k; L.kind = 0; }
    if (tool === 5 || tool === 7 || tool === 24) for (let i = 0; i < 4; i++) pts[i] = Math.round(pts[i] * k) / k;      // (level edges on whole dots)
    strokeOne(ctx, k, L, pts, false);
    ctx.globalAlpha = 1;
}
// One short stroke of a brush, or one puff of what is sprayed, in one tone: how it looks beside its name
export function mark(ctx, w, h, tool, tone) {
    ctx.clearRect(0, 0, w, h);
    const k = 0.62, L = lookOf("1", brushChar(standIn(tool), 1), "1", null), puff = tool === 3 || tool === AIR, cx = w / 2 / k, cy = h / 2 / k, pts = [];
    L.tool = tool; L.kind = 0; L.turn = 0; L.colour = tone; L.alpha = tool === WATER || tool === 1 ? 1.6 : 1;
    L.width = { 0: 9, 1: 13, 2: 4, 3: 9, 15: 13, 16: 3.4, 17: 10, 18: 14, 19: 20, 20: 4 }[tool] || 9;
    const x = puff ? 1.5 : cx - L.width * 0.5 - 2, y = puff ? 0 : h * 0.16 / k;
    for (let i = 0; i <= 12; i++) { const t = i / 12; pts.push(cx - x + 2 * x * t, cy + y - 2 * y * t); }
    strokeOne(ctx, k, L, pts, false);
    ctx.globalAlpha = 1;
}
// --- the signs on the small buttons ----------------------------------------------------------------------
export function isDim(c) { const v = rgbOf(c); return v[0] * 0.3 + v[1] * 0.59 + v[2] * 0.11 < 66; }
export function isPale(c) { const v = rgbOf(c); return v[0] * 0.3 + v[1] * 0.59 + v[2] * 0.11 > 122; }      // (dark lettering reads on it better than light)
// would this colour not be seen on that one? (white on white)
export function isLost(c, on) { const a = rgbOf(c), b = rgbOf(on); return Math.max(Math.abs(a[0] - b[0]), Math.abs(a[1] - b[1]), Math.abs(a[2] - b[2])) < 40; }
export function sign(ctx, w, h, what, c, d) {
    ctx.clearRect(0, 0, w, h);
    const s = Math.min(w, h) / 24, L = (p, close) => { ctx.beginPath(); ctx.moveTo(p[0], p[1]); for (let i = 2; i < p.length; i += 2) ctx.lineTo(p[i], p[i + 1]); if (close) ctx.closePath(); };
    ctx.save(); ctx.translate((w - 24 * s) / 2, (h - 24 * s) / 2); ctx.scale(s, s);
    ctx.globalAlpha = 1; ctx.strokeStyle = ctx.fillStyle = c; ctx.lineWidth = 1.7; ctx.lineCap = "square"; ctx.lineJoin = "miter";
    const dot = (x, y, r) => { ctx.beginPath(); ctx.arc(x, y, r, 0, Math.PI * 2); ctx.fill(); };
    if (what === "undo" || what === "redo") {
        if (what === "redo") { ctx.translate(24, 0); ctx.scale(-1, 1); }
        L([8.4, 4.6, 4, 9, 8.4, 13.4]); ctx.stroke();
        ctx.beginPath(); ctx.moveTo(4.6, 9); ctx.lineTo(14.6, 9); ctx.bezierCurveTo(18, 9, 20, 11.3, 20, 14.2); ctx.bezierCurveTo(20, 17.1, 18, 19.4, 14.6, 19.4); ctx.lineTo(9.6, 19.4); ctx.stroke();
    } else if (what === "draw") {
        L([4, 20, 5.2, 15.2, 16.4, 4, 20, 7.6, 8.8, 18.8], true); ctx.stroke(); L([13.4, 7, 17, 10.6]); ctx.stroke(); L([4.6, 17.6, 6.4, 19.4, 4, 20], true); ctx.fill();
    } else if (what === "erase") {
        L([3.8, 13.6, 12.6, 4.8, 19.4, 11.6, 12.2, 18.8, 9, 18.8], true); ctx.stroke(); L([8.4, 9, 15.2, 15.8]); ctx.stroke(); L([12.2, 19.6, 20.6, 19.6]); ctx.stroke();
    } else if (what === "bucket") {
        L([4.4, 12.6, 18, 12.6, 11, 19.6], true); ctx.fillStyle = d || c; ctx.fill();
        if (d && isDim(d)) { ctx.globalAlpha = 0.65; ctx.fillStyle = c; ctx.fillRect(4.4, 12.1, 13.2, 1); ctx.globalAlpha = 1; }      // (the level of a dark paint)
        L([11, 4.6, 19, 12.6, 11, 20.6, 3, 12.6], true); ctx.stroke(); L([7.4, 1.8, 11, 5.4]); ctx.stroke();
        ctx.beginPath(); ctx.moveTo(21, 15.4); ctx.bezierCurveTo(22.4, 17.4, 23, 18.6, 23, 19.6); ctx.bezierCurveTo(23, 22.2, 19, 22.2, 19, 19.6); ctx.bezierCurveTo(19, 18.6, 19.6, 17.4, 21, 15.4); ctx.closePath(); ctx.fillStyle = d || c; ctx.fill(); ctx.lineWidth = 1; ctx.stroke();
    } else if (what === "dropper") {
        L([10.4, 13.6, 13.4, 13.6, 7.4, 19.2, 4.4, 20, 5, 17.2], true); ctx.fillStyle = d || c; ctx.fill();
        if (d && isDim(d)) { ctx.globalAlpha = 0.65; ctx.fillStyle = c; ctx.fillRect(7.4, 13, 6, 1); ctx.globalAlpha = 1; }
        L([13.4, 7.4, 4.9, 15.9, 3.8, 20.2, 8.1, 19.1, 16.6, 10.6]); ctx.stroke();
        ctx.fillStyle = c; L([14.4, 6.4, 17.4, 3.4, 20.6, 3.4, 20.6, 6.6, 17.6, 9.6], true); ctx.fill(); ctx.lineWidth = 2.4; L([12, 5.6, 18.4, 12]); ctx.stroke();
    } else if (what === "cut") {
        ctx.beginPath(); ctx.moveTo(5, 16); ctx.bezierCurveTo(1.6, 10, 6, 4.6, 11, 6.4); ctx.bezierCurveTo(14, 7.4, 15, 3.4, 18.6, 5); ctx.bezierCurveTo(23, 7, 21.4, 13, 19, 15.4); ctx.bezierCurveTo(16, 18.4, 12.4, 17, 11, 19); ctx.bezierCurveTo(9.4, 21, 6.6, 19, 5, 16); ctx.closePath();
        ctx.fillStyle = d || c; ctx.fill(); ctx.stroke();
    } else if (what === "guides") { for (const x of [5, 12, 19]) for (const y of [5, 12, 19]) if (x !== 12 || y !== 12) ctx.fillRect(x - 1, y - 1, 2, 2); ctx.fillRect(8.6, 11.4, 6.8, 1.2); ctx.fillRect(11.4, 8.6, 1.2, 6.8); }
    else if (what === "steady") { ctx.globalAlpha = 0.5; L([2.6, 14, 5, 9.6, 6.6, 14.6, 9, 8.6, 10.6, 13]); ctx.stroke(); ctx.globalAlpha = 1; ctx.beginPath(); ctx.moveTo(10.6, 13); ctx.bezierCurveTo(13, 19.4, 16.4, 16, 17.6, 11.6); ctx.bezierCurveTo(18.4, 8.4, 20, 7.4, 21.6, 7.4); ctx.stroke(); }
    else if (what === "large") { L([13.6, 4.4, 19.6, 4.4, 19.6, 10.4]); ctx.stroke(); L([19, 5, 13.8, 10.2]); ctx.stroke(); L([10.4, 19.6, 4.4, 19.6, 4.4, 13.6]); ctx.stroke(); L([5, 19, 10.2, 13.8]); ctx.stroke(); }
    else if (what === "small") { L([20, 10.2, 13.8, 10.2, 13.8, 4]); ctx.stroke(); L([14.4, 9.6, 20, 4]); ctx.stroke(); L([4, 13.8, 10.2, 13.8, 10.2, 20]); ctx.stroke(); L([9.6, 14.4, 4, 20]); ctx.stroke(); }
    else if (what === "plus" || what === "minus") { ctx.fillRect(6, 11.2, 12, 1.6); if (what === "plus") ctx.fillRect(11.2, 6, 1.6, 12); }
    else if (what === "mirror1") { for (const y of [3, 8, 13, 18]) ctx.fillRect(11.3, y, 1.4, 3); L([8.6, 6.6, 8.6, 17.4, 2.8, 17.4], true); ctx.fill(); L([15.4, 6.6, 15.4, 17.4, 21.2, 17.4], true); ctx.lineWidth = 1.3; ctx.stroke(); }
    else if (what === "mirror2") { ctx.fillRect(11.4, 2.6, 1.2, 18.8); ctx.fillRect(2.6, 11.4, 18.8, 1.2); for (const x of [-1, 1]) for (const y of [-1, 1]) { L([12 + x * 2.8, 12 + y * 2.8, 12 + x * 8.4, 12 + y * 2.8, 12 + x * 2.8, 12 + y * 8.4], true); if (x < 0 && y < 0) ctx.fill(); else { ctx.lineWidth = 1.1; ctx.stroke(); } } }
    else if (what === "mirror3" || what === "mirror4") { const n = what === "mirror3" ? 6 : 8; ctx.lineWidth = 1.4; for (let i = 0; i < n; i++) { const a = i * 2 * Math.PI / n - Math.PI / 2; L([12 + Math.cos(a) * 2.6, 12 + Math.sin(a) * 2.6, 12 + Math.cos(a) * 6.6, 12 + Math.sin(a) * 6.6]); ctx.stroke(); dot(12 + Math.cos(a) * 8.7, 12 + Math.sin(a) * 8.7, 1.7); } }
    else if (what === "pictures") { ctx.strokeRect(3.4, 4.4, 17.2, 15.2); L([6.4, 16.6, 10.2, 10.6, 13, 14.4, 14.8, 12, 17.6, 16.6], true); ctx.fill(); dot(16, 8.6, 1.5); }
    else if (what === "sheet") { ctx.fillStyle = d || c; ctx.fillRect(4, 6, 16, 12); ctx.strokeRect(4, 6, 16, 12); }
    else if (what === "cat") {                       // her head, dark, and in it her eyes
        ctx.beginPath(); ctx.moveTo(4, 2.6); ctx.lineTo(9.4, 7.2); ctx.lineTo(14.6, 7.2); ctx.lineTo(20, 2.6); ctx.lineTo(21, 12.6); ctx.bezierCurveTo(21, 18, 16.6, 21.4, 12, 21.4); ctx.bezierCurveTo(7.4, 21.4, 3, 18, 3, 12.6); ctx.closePath(); ctx.fill();
        ctx.fillStyle = d || "#FFD328"; L([5.8, 11.6, 10.4, 14.4, 7.2, 15.2], true); ctx.fill(); L([18.2, 11.6, 13.6, 14.4, 16.8, 15.2], true); ctx.fill();
    }
    else if (what === "room") {                        // a room, looked into: its opening, its far wall, the four edges between
        ctx.strokeRect(3.4, 4.4, 17.2, 15.2); ctx.lineWidth = 1.2; ctx.lineCap = "butt"; ctx.strokeRect(8.6, 8.2, 6.8, 6.6);
        L([3.4, 4.4, 8.6, 8.2]); ctx.stroke(); L([20.6, 4.4, 15.4, 8.2]); ctx.stroke(); L([3.4, 19.6, 8.6, 14.8]); ctx.stroke(); L([20.6, 19.6, 15.4, 14.8]); ctx.stroke();
    } else if (what === "window") {                    // a window of its own, with something solid in it
        ctx.strokeRect(3.4, 4.6, 17.2, 15); ctx.fillRect(3.4, 4.6, 17.2, 3.4);
        ctx.lineWidth = 1.1; ctx.lineCap = "butt"; L([12, 10.4, 15.4, 12.1, 15.4, 15.7, 12, 17.4, 8.6, 15.7, 8.6, 12.1], true); ctx.stroke();
        L([8.6, 12.1, 12, 13.8, 15.4, 12.1]); ctx.stroke(); L([12, 13.8, 12, 17.4]); ctx.stroke();
    }
    else if (what === "more") { L([9, 6, 15, 12, 9, 18]); ctx.stroke(); }
    else if (what === "less") { L([15, 6, 9, 12, 15, 18]); ctx.stroke(); }
    ctx.restore(); ctx.globalAlpha = 1;
}
// does this paper have something printed on it?
export function printed(paper) { return RULED[D.indexOf(paper) % PAPERS.length] > 0; }
// something drawn from another corner of the sheet: for looking closer
export function shifted(ctx, x, y, what) { ctx.save(); ctx.translate(x, y); what(); ctx.restore(); }
// a canvas painted again as it is: a dot beside it, so that only its texture is made anew
export function touch(ctx) { ctx.clearRect(-8, -8, 1, 1); }
// a scrap of a paper with what is printed on it, larger than it would be
export function paperBit(ctx, w, h, paper) { ctx.clearRect(0, 0, w, h); ctx.globalAlpha = 1; ruled(ctx, w, h, RULED[D.indexOf(paper) % PAPERS.length] === 2 ? 0.105 : 0.17, paper); }
// the track of a slider: from thin to wide, or from clear to a colour
export function track(ctx, w, h, at, wedge, paint, T) {
    ctx.clearRect(0, 0, w, h); ctx.globalAlpha = 1;
    const x = 2 + Math.max(0, Math.min(1, at)) * (w - 4), m = h / 2;
    if (wedge) {
        const half = (v) => 0.75 + (h / 2 - 1.75) * v / w, P = (a, b, c) => { ctx.beginPath(); ctx.moveTo(a, m - half(a)); ctx.lineTo(b, m - half(b)); ctx.lineTo(b, m + half(b)); ctx.lineTo(a, m + half(a)); ctx.closePath(); ctx.fillStyle = c; ctx.fill(); };
        P(0, w, T.slate); P(0, x, T.grey);
        return;
    }
    ctx.fillStyle = T.moss; for (let i = 0; i * 4 < w; i++) for (let j = 0; j < 2; j++) if ((i + j) % 2) ctx.fillRect(i * 4, m - 4 + j * 4, 4, 4);
    const g = ctx.createLinearGradient(0, 0, w, 0); g.addColorStop(0, rgba(paint, 0.05)); g.addColorStop(1, rgba(paint, 1));
    ctx.fillStyle = g; ctx.fillRect(0, m - 4, w, 8);
    ctx.strokeStyle = isDim(paint) ? T.grey : T.moss; ctx.lineWidth = 1; ctx.strokeRect(0.5, m - 4.5, w - 1, 9);
}
