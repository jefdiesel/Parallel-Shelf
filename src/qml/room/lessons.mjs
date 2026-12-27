// Learn to draw: fifteen simple pictures to paint on the easel, one area after another. Each area is an edge on the
// sheet and a paint out of the box. What you paint stays as you painted it, over the edge as well: the next areas lie on top.
//
// Your strokes are strokes like any others (and an area filled in for you is one filled area: paint.mjs, areaStroke), so a
// picture made here is a picture like any other: it is kept, hung and shared the same way, and nothing else has to know about lessons. How far a
// picture has come is read off its strokes (endsOf), so Undo and Redo need nothing of their own either.
import * as Paint from "./paint.mjs";

const W = Paint.W, H = Paint.H;
export const CELL = 8, ACROSS = Math.ceil(W / CELL), DOWN = Math.ceil(H / CELL);
export const FULL = 0.92;                            // so much of it, and the next area comes
const OFF = 3843;                                    // a point off the sheet: it parts two edges of one area
const INK = 0, CREAM = 1, YELLOW = 2, RED = 3, ORANGE = 4, PINK = 5, BROWN = 6, GREEN = 7, BLUE = 9, SKY = 10, PURPLE = 12, TEAL = 13, LEAF = 14,
      SKIN = 15, WHITE = 17, CORAL = 19, PALE = 21, FOREST = 22, KRAFT = 23, SILVER = 24, MINT = 25;

// --- the edges ------------------------------------------------------------------------------------
const kept = (x, y) => [Math.round(Math.max(0, Math.min(W, x))), Math.round(Math.max(0, Math.min(H, y)))];
function edge(list) { const out = []; for (const p of list) { const q = kept(p[0], p[1]), n = out.length; if (n < 2 || out[n - 2] !== q[0] || out[n - 1] !== q[1]) out.push(q[0], q[1]); } return out; }
function round(cx, cy, rx, ry, turn) {               // a circle or an oval, `turn` degrees round
    const n = Math.max(20, Math.min(128, Math.round(Math.max(rx, ry || rx) / 1.8))), a = (turn || 0) * Math.PI / 180, out = [];
    for (let i = 0; i < n; i++) { const t = i / n * Math.PI * 2, x = Math.cos(t) * rx, y = Math.sin(t) * (ry || rx); out.push([cx + x * Math.cos(a) - y * Math.sin(a), cy + x * Math.sin(a) + y * Math.cos(a)]); }
    return edge(out);
}
function box(x, y, w, h, r) {                        // a box with round corners
    r = Math.min(r || 0, w / 2, h / 2);
    if (!r) return edge([[x, y], [x + w, y], [x + w, y + h], [x, y + h]]);
    const out = [], n = Math.max(4, Math.round(r / 6));
    [[x + w - r, y + r, -90], [x + w - r, y + h - r, 0], [x + r, y + h - r, 90], [x + r, y + r, 180]].forEach((c) => {
        for (let i = 0; i <= n; i++) { const t = (c[2] + 90 * i / n) * Math.PI / 180; out.push([c[0] + Math.cos(t) * r, c[1] + Math.sin(t) * r]); }
    });
    return edge(out);
}
// a soft edge through these places, back to the first. A place with a third number that is not 0 is a corner.
function soft(list) {
    const n = list.length, out = [];
    for (let i = 0; i < n; i++) {
        const p1 = list[i], p2 = list[(i + 1) % n], p0 = p1[2] ? p1 : list[(i + n - 1) % n], p3 = p2[2] ? p2 : list[(i + 2) % n];
        const steps = Math.max(1, Math.min(18, Math.round(Math.hypot(p2[0] - p1[0], p2[1] - p1[1]) / 11)));
        for (let s = 0; s < steps; s++) {
            const t = s / steps, f = (a, b, c, d) => 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
            out.push([f(p0[0], p1[0], p2[0], p3[0]), f(p0[1], p1[1], p2[1], p3[1])]);
        }
    }
    return edge(out);
}
const flat = (...list) => edge(list);                // straight from place to place
function both() { let out = []; for (const e of arguments) out = out.length ? out.concat([OFF, 0], e) : e.slice(); return out; }      // two or more edges that are one area

const back = (e) => { const out = []; for (let i = e.length - 2; i >= 0; i -= 2) out.push(e[i], e[i + 1]); return out; }      // the same edge the other way round: inside another it is a hole

// The Logos lambda, as it is: its own outline (of tex/lambda.png), 1 tall, about its middle. It is only ever set down
// upright, whole, in its own proportions and in one colour.
const MARK = [-611,-5000,-291,-4986,-3,-4923,221,-4824,413,-4696,611,-4497,741,-4305,841,-4112,1001,-3664,1098,-3216,1158,-2800,1217,-2064,1233,16,1258,945,1331,2257,
    1433,2929,1493,3153,1586,3377,1721,3569,1821,3642,1949,3707,2109,3746,2237,3750,2462,3744,2622,3709,2782,3648,3038,3508,3358,3242,3422,3229,3518,3245,3582,3288,
    3667,3409,3669,3537,3626,3665,3395,4081,3209,4337,2968,4593,2814,4728,2654,4831,2430,4927,2205,4984,1885,5000,1565,4963,1309,4884,1059,4754,895,4625,747,4465,
    601,4241,500,4017,409,3729,311,3121,251,2161,234,913,207,753,157,716,93,738,20,817,-1580,3729,-2046,4625,-2138,4754,-2212,4822,-2340,4890,-2564,4952,-2916,4964,
    -3108,4943,-3300,4889,-3460,4800,-3594,4657,-3658,4529,-3669,4337,-3592,4145,-3130,3537,-2393,2513,-825,241,-159,-848,130,-1520,173,-1680,196,-1872,173,-2416,
    137,-2736,8,-3184,-124,-3440,-228,-3568,-355,-3668,-547,-3768,-803,-3827,-1059,-3823,-1315,-3768,-1571,-3670,-1763,-3536,-1859,-3493,-1891,-3494,-1987,-3546,
    -2038,-3632,-2044,-3760,-2029,-3856,-1904,-4144,-1769,-4369,-1507,-4669,-1310,-4817,-1091,-4919,-851,-4977];
export function lambda(cx, cy, tall) { const out = []; for (let i = 0; i < MARK.length; i += 2) out.push([cx + MARK[i] * tall / 10000, cy + MARK[i + 1] * tall / 10000]); return edge(out); }

// --- the fifteen pictures: a paper, and the areas from the back to the front: what it is, its paint, its edge ---------
export const ALL = [
    { key: "cat", name: "Cat and moon", paper: "3", areas: [
        ["The moon", YELLOW, round(1010, 330, 245)],
        ["The wall", RED, box(0, 800, W, 200)],
        ["The tail", INK, soft([[840, 700], [960, 770], [1090, 740], [1130, 640], [1085, 560], [1125, 530], [1190, 620], [1170, 760], [1050, 850], [900, 840]])],
        ["The cat", INK, soft([[560, 230, 1], [612, 330], [700, 345], [788, 330], [840, 230, 1], [872, 400], [850, 510], [815, 560], [885, 680], [900, 800], [890, 860, 1], [510, 860, 1], [500, 800], [515, 680], [585, 560], [550, 510], [528, 400]])],
        ["The eyes", LEAF, both(round(630, 445, 34, 40), round(770, 445, 34, 40))],
        ["The nose", PINK, soft([[672, 508], [700, 502], [728, 508], [700, 540, 1]])]] },
    { key: "boat", name: "Sailing boat", paper: "3", areas: [
        ["The sun", YELLOW, round(1180, 260, 130)],
        ["The mast", BROWN, box(716, 130, 26, 560, 8)],
        ["The big sail", RED, soft([[760, 160, 1], [960, 330], [1060, 610, 1], [760, 610, 1]])],
        ["The small sail", CREAM, soft([[698, 220, 1], [560, 400], [480, 610, 1], [698, 610, 1]])],
        ["The hull", BROWN, soft([[390, 660, 1], [1130, 660, 1], [1060, 790], [960, 850, 1], [560, 850, 1], [450, 780]])],
        ["The sea", BLUE, soft([[0, 800, 1], [185, 760], [370, 800], [555, 760], [740, 800], [925, 760], [1110, 800], [1295, 760], [W, 800, 1], [W, H, 1], [0, H, 1]])]] },
    { key: "balloon", name: "Hot-air balloon", paper: "3", areas: [
        ["The cloud", WHITE, soft([[120, 420, 1], [130, 340], [220, 310], [290, 240], [390, 260], [440, 330], [520, 350], [530, 420, 1]])],
        ["The hills", GREEN, soft([[0, 850, 1], [240, 770], [520, 850], [860, 780], [1200, 860], [W, 790, 1], [W, H, 1], [0, H, 1]])],
        ["The basket", BROWN, box(800, 730, 140, 110, 18)],
        ["The ropes", INK, both(flat([770, 590], [784, 590], [822, 735], [808, 735]), flat([956, 590], [970, 590], [932, 735], [918, 735]))],
        ["The balloon", ORANGE, soft([[870, 70], [1060, 130], [1145, 290], [1100, 450], [990, 600, 1], [750, 600, 1], [640, 450], [595, 290], [680, 130]])],
        ["The stripe", YELLOW, soft([[870, 70, 1], [955, 170], [975, 300], [945, 460], [915, 600, 1], [825, 600, 1], [795, 460], [765, 300], [785, 170]])]] },
    { key: "cactus", name: "Cactus in a pot", paper: "b", areas: [
        ["The table", KRAFT, box(0, 860, W, 140)],
        ["The arms", FOREST, both(soft([[670, 560, 1], [560, 560], [470, 520], [440, 420], [440, 340], [480, 300], [520, 340], [525, 420], [570, 470], [670, 475, 1]]),
                                  soft([[810, 480, 1], [910, 475], [955, 425], [960, 290], [1000, 250], [1040, 290], [1040, 430], [1005, 525], [920, 565], [810, 565, 1]]))],
        ["The cactus", GREEN, soft([[620, 720, 1], [610, 500], [620, 270], [665, 170], [740, 135], [815, 170], [860, 270], [870, 500], [860, 720, 1]])],
        ["The flower", PINK, soft([[740, 165], [690, 150], [640, 100], [690, 90], [700, 40], [740, 75], [780, 40], [790, 90], [840, 100], [790, 150]])],
        ["The pot", RED, soft([[560, 720, 1], [920, 720, 1], [875, 925, 1], [605, 925, 1]])],
        ["Its rim", CORAL, box(525, 670, 430, 85, 16)]] },
    { key: "fish", name: "Fish", paper: "3", areas: [
        ["The weed", FOREST, both(soft([[1230, 940, 1], [1200, 800], [1250, 680], [1205, 540], [1250, 440, 1], [1275, 550], [1310, 680], [1265, 800], [1300, 940, 1]]),
                                  soft([[1345, 940, 1], [1330, 840], [1370, 740], [1345, 640, 1], [1405, 740], [1385, 840], [1405, 940, 1]]))],
        ["The sand", KRAFT, soft([[0, 900, 1], [300, 860], [700, 905], [1100, 865], [W, 900, 1], [W, H, 1], [0, H, 1]])],
        ["The tail", RED, soft([[900, 470, 1], [1010, 340], [1110, 290], [1090, 390], [1050, 480], [1090, 570], [1110, 670], [1010, 620]])],
        ["The top fin", RED, soft([[520, 330, 1], [600, 210], [740, 180], [790, 240], [800, 350, 1]])],
        ["The body", ORANGE, soft([[270, 490], [390, 350], [580, 285], [780, 340], [960, 475, 1], [780, 625], [580, 680], [390, 620]])],
        ["The stripes", CREAM, both(soft([[525, 300, 1], [600, 292, 1], [630, 480], [600, 675, 1], [525, 668, 1], [560, 480]]), soft([[725, 322, 1], [785, 350, 1], [800, 480], [785, 618, 1], [725, 646, 1], [745, 480]]))],
        ["The eye", INK, round(405, 455, 34)],
        ["The bubbles", WHITE, both(round(200, 330, 34), round(135, 235, 24), round(205, 150, 40))]] },
    { key: "mushroom", name: "Mushrooms", paper: "0", areas: [
        ["The grass", GREEN, soft([[0, 830, 1], [380, 780], [760, 760], [1140, 790], [W, 840, 1], [W, H, 1], [0, H, 1]])],
        ["The stems", KRAFT, both(soft([[560, 480, 1], [820, 480, 1], [800, 640], [840, 800], [830, 880, 1], [550, 880, 1], [540, 800], [580, 640]]), soft([[1080, 690, 1], [1190, 690, 1], [1180, 790], [1200, 890, 1], [1070, 890, 1], [1090, 790]]))],
        ["The big cap", RED, soft([[300, 500, 1], [340, 330], [480, 180], [690, 120], [900, 180], [1040, 330], [1080, 500, 1], [880, 545], [690, 555], [500, 545]])],
        ["The small cap", ORANGE, soft([[970, 700, 1], [1010, 600], [1135, 545], [1260, 600], [1300, 700, 1], [1135, 730]])],
        ["The spots", WHITE, both(round(530, 320, 55, 48), round(735, 235, 62, 50), round(730, 430, 46, 38), round(925, 370, 50, 44))]] },
    { key: "icecream", name: "Ice cream", paper: "3", areas: [
        ["The cone", KRAFT, flat([560, 560], [924, 560], [742, 975])],
        ["The lowest scoop", BROWN, soft([[520, 560, 1], [540, 420], [640, 340], [742, 325], [844, 340], [944, 420], [964, 560, 1], [900, 610], [850, 565], [790, 625], [742, 575], [680, 620], [630, 565], [580, 605]])],
        ["The middle scoop", MINT, round(742, 330, 175, 150)],
        ["The top scoop", PINK, round(742, 190, 135, 118)],
        ["The cherry", RED, round(742, 66, 44)],
        ["The sprinkles", YELLOW, both(box(660, 180, 46, 16, 8), box(770, 145, 16, 46, 8), box(800, 230, 46, 16, 8), box(700, 240, 16, 46, 8))]] },
    { key: "snowman", name: "Snowman", paper: "6", areas: [
        ["The snowflakes", CREAM, both(round(220, 200, 18), round(300, 480, 14), round(180, 640, 16), round(1100, 160, 17), round(1290, 340, 14), round(1220, 620, 18), round(480, 110, 14))],
        ["The snow", SILVER, soft([[0, 860, 1], [370, 820], [740, 850], [1110, 815], [W, 860, 1], [W, H, 1], [0, H, 1]])],
        ["The arms", BROWN, both(flat([570, 560], [390, 430], [375, 370], [408, 385], [425, 430], [590, 530]), flat([914, 560], [1094, 430], [1109, 370], [1076, 385], [1059, 430], [894, 530]))],
        ["The snowman", WHITE, both(round(742, 745, 215, 195), round(742, 505, 160, 150), round(742, 300, 118, 115))],
        ["The eyes and buttons", INK, both(round(700, 280, 16), round(784, 280, 16), round(742, 500, 18), round(742, 580, 18))],
        ["The nose", ORANGE, soft([[735, 300, 1], [870, 330, 1], [738, 340, 1], [722, 320]])],
        ["The scarf", RED, both(soft([[630, 375, 1], [742, 405], [854, 375, 1], [872, 425], [742, 460], [612, 425]]), flat([800, 430], [862, 415], [900, 590], [835, 605]))],
        ["The hat", PURPLE, both(box(590, 185, 304, 40, 16), box(650, 40, 184, 160, 14))]] },
    { key: "whale", name: "Whale", paper: "3", areas: [
        ["The water spout", SKY, both(soft([[585, 330, 1], [570, 220], [500, 150], [420, 170], [385, 230, 1], [395, 120], [480, 80], [570, 110], [603, 180], [636, 110], [725, 80], [810, 120], [820, 230, 1], [785, 170], [705, 150], [636, 220], [621, 330, 1]]))],
        ["The tail", BLUE, soft([[1050, 640, 1], [1130, 520], [1140, 420], [1060, 340], [1040, 260, 1], [1130, 270], [1185, 330], [1240, 270], [1330, 260, 1], [1310, 340], [1230, 420], [1230, 560], [1130, 740, 1]])],
        ["The whale", BLUE, soft([[230, 620], [270, 440], [430, 330], [640, 320], [850, 420], [1010, 600], [1160, 660], [1130, 790], [950, 880], [600, 900], [320, 840]])],
        ["The belly", PALE, soft([[236, 690, 1], [420, 740], [640, 740], [860, 810], [930, 880, 1], [600, 902], [330, 846]])],
        ["The eye", INK, round(410, 590, 26)],
        ["The sea", TEAL, soft([[0, 850, 1], [185, 810], [370, 850], [555, 810], [740, 850], [925, 810], [1110, 850], [1295, 810], [W, 850, 1], [W, H, 1], [0, H, 1]])]] },
    { key: "house", name: "Little house", paper: "3", areas: [
        ["The meadow", LEAF, soft([[0, 820, 1], [370, 780], [740, 800], [1110, 770], [W, 820, 1], [W, H, 1], [0, H, 1]])],
        ["The tree trunk", BROWN, box(1175, 600, 50, 260, 8)],
        ["The tree", GREEN, soft([[1200, 270], [1310, 320], [1360, 440], [1320, 580], [1200, 640], [1080, 580], [1040, 440], [1090, 320]])],
        ["The chimney", BROWN, box(800, 170, 80, 220)],
        ["The wall", CREAM, box(380, 440, 560, 430)],
        ["The roof", RED, flat([300, 460], [660, 140], [1020, 460])],
        ["The door", BLUE, box(590, 620, 140, 250, 12)],
        ["The windows", YELLOW, both(box(430, 540, 115, 115, 8), box(775, 540, 115, 115, 8))]] },
    { key: "sunrise", name: "Lambda sunrise", mark: true, paper: "0", areas: [
        ["The sun", YELLOW, round(742, 410, 340)],
        ["The lambda", INK, lambda(742, 350, 460)],
        ["The far hills", TEAL, soft([[0, 700, 1], [260, 600], [560, 690], [900, 620], [1210, 690], [W, 610, 1], [W, H, 1], [0, H, 1]])],
        ["The near hill", FOREST, soft([[0, 850, 1], [300, 860], [700, 770], [1100, 800], [W, 880, 1], [W, H, 1], [0, H, 1]])],
        ["The trees", INK, both(flat([1130, 850], [1200, 640], [1270, 850]), flat([1230, 880], [1310, 660], [1390, 880]), flat([190, 890], [262, 690], [334, 890]))]] },
    { key: "book", name: "The lambda book", mark: true, paper: "3", areas: [
        ["The table", KRAFT, box(0, 830, W, 170)],
        ["The bookmark", RED, flat([905, 830], [965, 830], [965, 960], [935, 925], [905, 960])],
        ["The pages", CREAM, flat([990, 150], [1060, 150], [1060, 870], [500, 870], [500, 790], [990, 790])],
        ["The cover", FOREST, box(470, 110, 560, 720, 22)],
        ["The spine", INK, box(440, 110, 90, 760, 22)],
        ["The lambda", YELLOW, lambda(790, 460, 420)]] },
    { key: "mug", name: "Lambda mug", mark: true, paper: "b", areas: [
        ["The table", TEAL, box(0, 800, W, 200)],
        ["The steam", WHITE, both(soft([[620, 290, 1], [580, 220], [630, 150], [600, 70, 1], [665, 150], [630, 220], [660, 290, 1]]), soft([[780, 290, 1], [740, 210], [795, 130], [760, 40, 1], [832, 130], [790, 210], [822, 290, 1]]))],
        ["The handle", RED, both(soft([[980, 430, 1], [1110, 420], [1180, 500], [1180, 620], [1100, 720], [970, 740, 1]]), back(soft([[980, 505, 1], [1070, 495], [1105, 530], [1105, 600], [1065, 650], [975, 660, 1]])))],
        ["The mug", INK, soft([[430, 340, 1], [1000, 340, 1], [990, 700], [950, 830], [860, 870, 1], [570, 870, 1], [480, 830], [440, 700]])],
        ["The coffee", BROWN, round(715, 340, 285, 42)],
        ["The lambda", CREAM, lambda(715, 625, 370)]] },
    { key: "rocket", name: "Lambda rocket", mark: true, paper: "6", areas: [
        ["The planet", TEAL, round(1230, 800, 190)],
        ["The stars", CREAM, both(round(240, 210, 17), round(420, 480, 13), round(180, 700, 16), round(1090, 180, 15), round(1330, 380, 18), round(420, 860, 14))],
        ["The flame", ORANGE, soft([[655, 800, 1], [830, 800, 1], [815, 890], [742, 985, 1], [670, 890]])],
        ["The fins", RED, both(soft([[600, 560, 1], [500, 680], [480, 850, 1], [640, 780, 1]]), soft([[884, 560, 1], [984, 680], [1004, 850, 1], [844, 780, 1]]))],
        ["The rocket", CREAM, soft([[742, 40, 1], [860, 180], [915, 380], [905, 600], [850, 810, 1], [634, 810, 1], [579, 600], [569, 380], [624, 180]])],
        ["The nose", RED, soft([[742, 40, 1], [820, 122], [874, 220, 1], [742, 250], [610, 220, 1], [664, 122]])],
        ["The lambda", INK, lambda(742, 475, 300)]] },
    { key: "flag", name: "Lambda flag", mark: true, paper: "3", areas: [
        ["The mountain", SILVER, flat([60, H], [560, 520], [700, 640], [860, 590], [1330, H])],
        ["The snow", WHITE, flat([560, 520], [660, 606], [610, 670], [560, 630], [505, 690], [450, 626])],
        ["The hill", GREEN, soft([[0, 900, 1], [350, 850], [760, 900], [1150, 850], [W, 900, 1], [W, H, 1], [0, H, 1]])],
        ["The pole", BROWN, box(545, 60, 30, 480, 10)],
        ["The flag", YELLOW, soft([[575, 80, 1], [740, 60], [900, 95], [1080, 70, 1], [1080, 480, 1], [900, 505], [740, 470], [575, 490, 1]])],
        ["The lambda", INK, lambda(828, 283, 320)]] }
].map((l) => ({ key: l.key, name: l.name, mark: !!l.mark, paper: l.paper, areas: l.areas.map((a) => ({ name: a[0], paint: a[1], edge: a[2] })) }));

export function byKey(key) { for (const l of ALL) if (l.key === key) return l; return null; }
// another one, by chance: one you have not finished yet, if there is any; never the one you have just had
export function another(done, now, random) {
    const rest = ALL.filter((l) => l.key !== now), fresh = rest.filter((l) => done.indexOf(l.key) < 0), from = fresh.length ? fresh : rest;
    return from[Math.floor((random || Math.random)() * from.length) % from.length].key;
}

// --- written down ---------------------------------------------------------------------------------
// a full area, as strokes: the easel's own way of writing one. `ink`: another paint than its own; `any`: a colour that is not in the box
export function strokesOf(area, ink, any) {
    const want = { tool: Paint.AREA };
    if (any) want.colour = any;
    return [Paint.setting(want), Paint.areaStroke(ink || inkOf(area), Paint.brushChar(0, 0), area.edge)];
}
export function inkOf(area) { return "0123456789abcdefghijklmnopqrstuvwxyz"[area.paint]; }
export function artOf(lesson) { let out = []; for (const a of lesson.areas) out = out.concat(strokesOf(a)); return Paint.join(lesson.paper, out); }

// The picture that hangs on the art page from the start: the lambda in a sun on the horizon, readers on their rings round it,
// and its light on the water in parallel lines. No lesson, only a picture, written down like any other.
function arc(r, from, to) {                          // a piece of a ring, 4 wide
    const out = [], n = 60, at = (i, q) => { const a = from + (to - from) * i / n; return [742 + Math.cos(a) * q, 440 + Math.sin(a) * q]; };
    for (let i = 0; i <= n; i++) out.push(at(i, r));
    for (let i = n; i >= 0; i--) out.push(at(i, r - 4));
    return edge(out);
}
function ring(r) {                                   // from the water up and over, or up to the top of the sheet on both sides
    const low = Math.asin(Math.min(1, 286 / r)), top = r > 440 ? Math.asin(440 / r) : Math.PI / 2;
    return both(arc(r, low, -top), arc(r, Math.PI - low, Math.PI + top));
}
const reader = (r, turn, size) => round(742 + Math.cos(turn * Math.PI / 180) * r, 440 + Math.sin(turn * Math.PI / 180) * r, size, size);
export const HOUSE = artOf({ paper: "1", areas: [
    [8, both(ring(370), ring(470), ring(585), ring(715))],
    [CREAM, both(reader(368, -152, 11), reader(368, -38, 9), reader(468, -118, 10), reader(468, -12, 13), reader(583, -168, 12), reader(583, -44, 10), reader(713, -150, 9), reader(713, -20, 12))],
    [SKY, both(reader(368, -80, 10), reader(468, -172, 13), reader(583, -20, 14), reader(583, -140, 9), reader(713, -4, 10), reader(713, -172, 12))],
    [YELLOW, round(742, 440, 285)],
    [INK, lambda(742, 440, 390)],
    [INK, box(0, 726, W, 274)],
    [CREAM, box(0, 724, W, 5)],
    [8, both(box(90, 768, 270, 5), box(1130, 768, 250, 5), box(180, 812, 210, 5), box(1060, 812, 300, 5), box(60, 858, 380, 5), box(1010, 858, 230, 5), box(240, 906, 250, 5), box(1000, 906, 340, 5))],
    [YELLOW, both(box(472, 752, 540, 24, 12), box(520, 796, 444, 21, 10), box(500, 840, 400, 18, 9), box(590, 884, 330, 15, 7), box(620, 926, 230, 12, 6), box(690, 964, 120, 9, 4))]
].map((a) => ({ paint: a[0], edge: a[1] })) });
// How far a picture has come, read off its strokes: after how many of them each of its areas was full, one after another. What
// is painted for an area counts from where the one before it was full, whatever colour it has. The same strokes with one more
// at the end, or one less, are asked for all the time, so what was found out last time is kept and gone on from.
let read = { lesson: null, strokes: [], ends: [], on: null };
export function endsOf(lesson, strokes) {
    let same = 0;
    if (read.lesson !== lesson) read = { lesson: lesson, strokes: [], ends: [], on: null };
    while (same < read.strokes.length && same < strokes.length && read.strokes[same] === strokes[same]) same++;
    let i = read.strokes.length;
    if (same < i) { read.ends = read.ends.filter((e) => e <= same); read.on = null; i = read.ends.length ? read.ends[read.ends.length - 1] : 0; }
    read.strokes = strokes.slice(0, i);
    for (let from = i; i < strokes.length && read.ends.length < lesson.areas.length; i++) {
        if (Paint.isSetting(strokes[i])) continue;                          // (it belongs to the stroke after it)
        const area = lesson.areas[read.ends.length];
        if (!read.on) read.on = new Uint8Array(ACROSS * DOWN);
        paint(read.on, strokes.slice(from, i + 1), lesson.paper); from = i + 1;
        read.strokes = strokes.slice(0, from);
        if (enough(area, read.on)) { read.ends.push(from); read.on = null; }
    }
    return read.ends.slice();
}
export function doneOf(lesson, strokes) { return endsOf(lesson, strokes).length; }
// full enough: most of it has paint on it, or there is no place left that the dot would lead you to
export function enough(area, on) {
    if (!area.cells) { area.cells = squares(area.edge); area.wide = brushFor(area.cells); }
    const part = share(area.cells, on);
    return part >= FULL || part > 0.8 && !wayThrough(area.cells, on, area.wide).length;
}

// --- how full an area is ----------------------------------------------------------------------------
// The sheet in squares of eight units: which of them lie in the area, and which of those have paint on them.
export function squares(edge) {
    const out = new Uint8Array(ACROSS * DOWN), n = edge.length;
    for (let r = 0; r < DOWN; r++) {
        const y = (r + 0.5) * CELL, cuts = [];
        for (let i = 0, from = 0; i < n; i += 2) {
            if (edge[i] > W) { from = i + 2; continue; }
            const last = i + 2 >= n || edge[i + 2] > W, j = last ? from : i + 2, y0 = edge[i + 1], y1 = edge[j + 1];
            if ((y0 <= y) !== (y1 <= y)) cuts.push([edge[i] + (edge[j] - edge[i]) * (y - y0) / (y1 - y0), y1 > y0 ? 1 : -1]);
        }
        cuts.sort((a, b) => a[0] - b[0]);
        // (inside is where the edges go round it, as the sheet itself fills an area: a second edge the same way adds, the other way is a hole)
        for (let c = 0, deep = 0; c + 1 < cuts.length; c++) { deep += cuts[c][1]; if (deep) for (let x = Math.max(0, Math.ceil(cuts[c][0] / CELL - 0.5)); x < ACROSS && (x + 0.5) * CELL <= cuts[c + 1][0]; x++) out[r * ACROSS + x] = 1; }
    }
    return out;
}
export function count(cells) { let n = 0; for (let i = 0; i < cells.length; i++) n += cells[i]; return n; }
// paint along pts (from the point `from` on), as wide as `wide`: 1 puts it on, 0 takes it off
export function dab(on, pts, wide, value, from) {
    const r = wide / 2 + CELL * 0.35, rr = r * r, n = pts.length / 2;
    const spot = (x, y) => {
        const x0 = Math.max(0, Math.floor((x - r) / CELL)), x1 = Math.min(ACROSS - 1, Math.floor((x + r) / CELL)), y0 = Math.max(0, Math.floor((y - r) / CELL)), y1 = Math.min(DOWN - 1, Math.floor((y + r) / CELL));
        for (let b = y0; b <= y1; b++) for (let a = x0; a <= x1; a++) { const dx = (a + 0.5) * CELL - x, dy = (b + 0.5) * CELL - y; if (dx * dx + dy * dy <= rr) on[b * ACROSS + a] = value; }
    };
    for (let i = Math.max(0, (from || 0) - 1); i < n; i++) {
        const x = pts[i * 2], y = pts[i * 2 + 1];
        if (!i || i < (from || 0)) { spot(x, y); continue; }
        const px = pts[i * 2 - 2], py = pts[i * 2 - 1], steps = Math.max(1, Math.ceil(Math.hypot(x - px, y - py) / Math.max(CELL * 0.75, r * 0.5)));
        for (let s = 1; s <= steps; s++) spot(px + (x - px) * s / steps, py + (y - py) * s / steps);
    }
}
// how wide a tool's mark is, against the width it is set to
export function wideOf(L) { return L.width * (L.tool === 1 ? 1.5 : L.tool === 3 ? 3 : 1); }
// the paint of these strokes, laid on `on`: brushes and lines along their way, a filled box, round or area as what it covers
export function paint(on, strokes, paper) {
    let set = null;
    for (const s of strokes) {
        if (Paint.isSetting(s)) { set = Paint.readSetting(s); continue; }
        const L = Paint.lookOf(s[0], s[1], paper, set), pts = Paint.pointsOf(s), value = L.erase ? 0 : 1; set = null;
        const inside = L.tool === Paint.AREA || L.tool === Paint.CUT && L.kind === 1 ? pts : L.tool === 7 && pts.length > 3 ? box(Math.min(pts[0], pts[2]), Math.min(pts[1], pts[3]), Math.abs(pts[2] - pts[0]), Math.abs(pts[3] - pts[1]))
            : L.tool === 8 && pts.length > 3 ? round((pts[0] + pts[2]) / 2, (pts[1] + pts[3]) / 2, Math.abs(pts[2] - pts[0]) / 2, Math.abs(pts[3] - pts[1]) / 2) : null;
        if (inside) { const c = squares(inside); for (let i = 0; i < c.length; i++) if (c[i]) on[i] = value; }
        else if (Paint.isHand(L.tool) && L.tool !== Paint.CUT || Paint.isLine(L.tool) || L.tool === Paint.CURVE) dab(on, pts, wideOf(L), value);
    }
    return on;
}
// how much of the area has paint on it, 0 to 1
export function share(cells, on) { let all = 0, has = 0; for (let i = 0; i < cells.length; i++) if (cells[i]) { all++; has += on[i]; } return all ? has / all : 1; }
// A brush that suits the area: about as wide as its widest place asks, so that no area is long work and no small one is lost under the brush
export function brushFor(cells) {
    const d = new Float32Array(cells.length); let most = 0;
    for (let y = 0; y < DOWN; y++) for (let x = 0; x < ACROSS; x++) { const i = y * ACROSS + x; if (cells[i]) d[i] = Math.min(y ? d[i - ACROSS] + 1 : 99, x ? d[i - 1] + 1 : 99, x && y ? d[i - ACROSS - 1] + 1.4 : 99, y && x < ACROSS - 1 ? d[i - ACROSS + 1] + 1.4 : 99); }
    for (let y = DOWN - 1; y >= 0; y--) for (let x = ACROSS - 1; x >= 0; x--) {
        const i = y * ACROSS + x; if (!cells[i]) continue;
        d[i] = Math.min(d[i], y < DOWN - 1 ? d[i + ACROSS] + 1 : 99, x < ACROSS - 1 ? d[i + 1] + 1 : 99, x < ACROSS - 1 && y < DOWN - 1 ? d[i + ACROSS + 1] + 1.4 : 99, x && y < DOWN - 1 ? d[i + ACROSS - 1] + 1.4 : 99);
        if (d[i] > most) most = d[i];
    }
    return Math.max(22, Math.min(120, Math.round(most * CELL * 1.5)));
}
// A way for the brush through what is still bare: runs across, each going on from the nearest end of the one before. A list of
// ways, each [x, y, x, y, ...]: the brush is lifted between them.
export function wayThrough(cells, on, wide) {
    const step = Math.max(1, Math.round(wide * 0.72 / CELL)), tuck = Math.floor(wide * 0.32 / CELL), runs = [];
    let top = DOWN, low = -1;
    for (let i = 0; i < cells.length; i++) if (cells[i] && !on[i]) { const y = Math.floor(i / ACROSS); if (y < top) top = y; low = y; }
    if (low < 0) return [];
    const rows = [], first = Math.min(low, top + Math.floor(step / 2));
    for (let y = first; y <= low; y += step) rows.push(y);
    for (const y of rows) for (let x = 0; x < ACROSS; x++) {
        if (!cells[y * ACROSS + x] || on[y * ACROSS + x]) continue;
        let z = x; while (z + 1 < ACROSS && cells[y * ACROSS + z + 1] && !on[y * ACROSS + z + 1]) z++;
        const pull = Math.min(tuck, (z - x) / 2);
        runs.push([(x + pull + 0.5) * CELL, (z - pull + 0.5) * CELL, (y + 0.5) * CELL]); x = z;
    }
    const ways = []; let at = null, now = null;
    while (runs.length) {
        let best = 0, turn = false, least = Infinity;
        for (let i = 0; i < runs.length; i++) for (let e = 0; e < 2; e++) { const d = at ? Math.hypot(runs[i][e] - at[0], (runs[i][2] - at[1]) * 0.8) : runs[i][2] * 10 + runs[i][e] + e * 1e6; if (d < least) { least = d; best = i; turn = e === 1; } }
        const r = runs.splice(best, 1)[0], a = turn ? r[1] : r[0], z = turn ? r[0] : r[1];
        if (!at || least > wide * 2.2) { now = []; ways.push(now); }
        now.push(a, r[2]); if (Math.abs(z - a) > 1) now.push(z, r[2]);
        at = [z, r[2]];
    }
    return ways;
}

// What Bagira says about each: a line for every area, in their order, and one for the finished picture. Short, as
// they stand in a narrow card beside the sheet: seventy letters at the most.
export const SAID = {
    cat: ["The moon first. Round the rim, then inwards. I shout at it at night.",
          "A wall to sit on. Long strokes, side to side, like a tail.",
          "The tail. One slow curve. I know a good tail when I see one.",
          "Now the cat. Black, so you cannot go wrong. Start at the ears.",
          "The eyes. Two small dabs, and she can see you. Sit up straight.",
          "The nose. One touch. Do not tickle.",
          "That is plainly me. Hang it where visitors will see it."],
    boat: ["We begin with the sun. Round the edge first, then fill the middle.",
           "The mast. Straight down, one pull. A crooked one shames us both.",
           "The big sail. Follow the long side, then work your way in.",
           "The small sail. The same again, only less. You know how now.",
           "The hull. Sweep along it, left to right. It has to keep us dry.",
           "The sea. Rock your hand with the waves. I shall stay over here.",
           "She floats. I am not getting in, but I am impressed."],
    balloon: ["A cloud. Small round strokes, as if you were stroking me.",
              "The hills. One long roll from side to side, then fill below it.",
              "The basket. Short strokes across, the way it is woven.",
              "The ropes. Go slowly. The basket hangs on them, and you might.",
              "The balloon. The edge first, then swing your hand across.",
              "The stripe. Top to bottom in one go. Do not look down.",
              "Up it goes, and both of us safely on the floor. Perfect."],
    cactus: ["The table. Long strokes across. No gaps, please. I walk on those.",
             "The arms. Follow each bend slowly, from the tip inwards.",
             "The cactus. Straight up and down. Paint cannot prick you.",
             "The flower. A few light dabs. The last one was delicious.",
             "The pot. Side to side, all the way down to the table.",
             "Its rim. One stroke along. That is where I would push it.",
             "It asks for nothing. We have little in common. Well painted."],
    fish: ["Weed first. Up from the bottom, swaying a little.",
           "The sand. Broad strokes along the floor. Nothing fancy.",
           "The tail. Fan it out from the middle. I am watching closely.",
           "The top fin. One quick sweep along the back.",
           "The body. Round the edge first. I have plans for this part.",
           "The stripes. Down each one, lightly. This is making me hungry.",
           "The eye. One dot. Now it knows I am here.",
           "The bubbles. Small circles. It is trying to say something.",
           "The finest fish I ever looked at. I have not touched it. Yet."],
    mushroom: ["The grass. Short strokes, up and up, the way it grows.",
               "The stems. Straight down. They have hats to carry.",
               "The big cap. Follow the dome, then fill it from the top.",
               "The small cap. The same dome, less of it. You have the knack.",
               "The spots. Press and lift, press and lift. Paws do this well.",
               "Lovely. For looking at, not for eating. That goes for us both."],
    icecream: ["The cone. Slant your strokes, then cross them, like a wafer.",
               "The lowest scoop. Round and round, from the outside in.",
               "The middle scoop. The same, one floor up. Keep it round.",
               "The top scoop. Slowly. This is how towers fall.",
               "The cherry. One round dab. Keep it away from me, it rolls.",
               "The sprinkles. Quick little touches. Be generous.",
               "Three scoops and not one drip. I will guard it for you."],
    snowman: ["Snowflakes. Light touches all over. Each lands where it likes.",
              "The snow. Wide, soft strokes across. Mind my paws, it is cold.",
              "The arms. Thin as twigs. Pull outwards and lift.",
              "The snowman. Round the edges, then fill him in.",
              "Eyes and buttons. Small dots, top to bottom. Now he looks back.",
              "The nose. Start thick and end in a point.",
              "The scarf. Follow it round his neck. Leave an end hanging, for me.",
              "The hat. Straight sides, flat top. Every gentleman has one.",
              "He has no lap. A whole man of snow, and no lap. Nice hat, though."],
    whale: ["The water spout. Start low and let your hand fly up.",
            "The tail. One slow stroke for each half.",
            "The whale. There is a lot of it. Edge first, then long strokes.",
            "The belly. Follow the curve underneath. Never touch mine like that.",
            "The eye. One small dot for such a large animal.",
            "The sea. Wave after wave, left to right. Mind your cuffs.",
            "The largest fish I know. Not a fish, you say? Still very good."],
    house: ["The meadow. Wide strokes across. Somewhere to lie in the sun.",
            "The trunk. Straight up. I test these with my claws.",
            "The tree. Round and loose, like a cushion of leaves.",
            "The chimney. Up and down, a short one. The house is warm.",
            "The wall. Side to side, one row under the other.",
            "The roof. Down both slopes, then fill the middle. No leaks.",
            "The door. Top to bottom. Leave it open a crack for me.",
            "The windows. Yellow means somebody is home. Careful strokes.",
            "I would move in tomorrow. Which window is mine?"],
    sunrise: ["The sun. Round the rim, then inwards. It has all morning.",
              "The lambda. The long leg first, then the short one. No rush.",
              "The far hills. One soft line across, then fill below it.",
              "The near hill. The same, only bolder. It is closer to you.",
              "The trees. Little strokes upwards. I have been up all of them.",
              "A new day. I was up at four, shouting for it. You are welcome."],
    book: ["The table. Long strokes across. Leave me a corner to sit on.",
           "The bookmark. Straight down. We never fold a corner.",
           "The pages. Fine strokes along the edge, one for every page.",
           "The cover. Edge first, then across. People do judge by it.",
           "The spine. One straight pull. Good posture, for a book.",
           "The lambda. The long leg, then the short one. I manage four.",
           "I would read that, and then I would sleep on it."],
    mug: ["The table. Side to side, and all the way to the ends.",
          "The steam. Let your hand wander upwards. I bat at it. It never helps.",
          "The handle. Follow it round in one go. Room for two fingers.",
          "The mug. Down one side, up the other, then fill it in.",
          "The coffee. A thin stroke along the top. Do not spill.",
          "The lambda. Long leg first, then the short one. In white, like milk.",
          "Still warm. Keep it from the edge. I know what I am like."],
    rocket: ["The planet. Follow the big curve, then fill below it.",
             "The stars. A touch for each. Space is large, so aim well.",
             "The flame. Quick strokes downwards. Stand back a little.",
             "The fins. One on either side. Keep them alike.",
             "The rocket. Long strokes, nose to tail. I like it that way, too.",
             "The nose. Up to the point, and stop there.",
             "The lambda. The long leg, then the short one. Now it is ours.",
             "Ready for launch. I will wave from the window."],
    flag: ["The mountain. Up one side, down the other, then fill it.",
           "The snow. Only the top. Let it run down in little tongues.",
           "The hill. One round stroke, then fill what is under it.",
           "The pole. Straight up. Hold your breath, if it helps.",
           "The flag. Follow the ripple along the top. It moves, so I want it.",
           "The lambda. The long leg first, the short leg second.",
           "Planted. You climbed all that without leaving your chair."] };
