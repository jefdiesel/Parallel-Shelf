shader_type spatial;
render_mode unshaded, cull_front, depth_draw_always, shadows_disabled;
// Made by catshader.py from the app's own room: change that, not this.
uniform vec4 bones[48];                // her joints (catBones)
uniform vec4 cat = vec4(0.0, -9.0, 0.0, 0.0);                       // where she is, and which way she faces
uniform vec3 clear = vec3(1.0);        // how much of each of the three lamps reaches her
uniform sampler2D catTex : filter_linear_mipmap, repeat_disable;
uniform sampler2D lightTex : filter_linear_mipmap, repeat_disable;
varying vec3 wpos;
struct Hit { float t; vec3 n; vec3 ln; vec3 lp; vec3 lo; vec3 hi; };
const float X0 = -3.0;
const float X1 = 2.3;
const float Z0 = -2.3;
const float Z1 = 2.3;
const float RH = 3.1;
const float LM_S = 92.0;
const float LM_N = 1152.0;
const vec2 LM_FLOOR = vec2(2.0, 2.0);
const vec2 LM_CEIL = vec2(496.0, 2.0);
const vec2 LM_BACK = vec2(2.0, 431.0);
const vec2 LM_FRONT = vec2(496.0, 431.0);
const vec2 LM_LEFT = vec2(2.0, 722.0);
const vec2 LM_RIGHT = vec2(496.0, 722.0);
const vec3 LP0 = vec3(0.0, 2.78, 0.45);
const vec3 LC0 = vec3(1.00, 0.70, 0.45);
const vec3 LP1 = vec3(-2.50, 1.90, -0.20);
const vec3 LC1 = vec3(1.00, 0.55, 0.20);
const vec3 LP2 = vec3(1.95, 1.45, -1.95);
const vec3 LC2 = vec3(1.00, 0.62, 0.30);
const vec3 LP3 = vec3(-0.52, 1.05, -1.35);
const vec3 LC3 = vec3(0.40, 0.85, 1.00);
const vec3 LP4 = vec3(-0.675, 2.05, -1.85);
const vec3 LC4 = vec3(0.35, 0.55, 1.00);
const float FUR_OUT = 0.0055;
#define kC bones[0]
#define kB bones[1]
#define kH bones[2]
#define kCh bones[3]
#define kNa bones[4]
#define kNb bones[5]
#define kHd bones[6]
#define kHX bones[7]
#define kHY bones[8]
#define kHZ bones[9]
#define kTb bones[36]
#define kBoxLo bones[41]
#define kBoxHi bones[42]
#define kTrig bones[43]
#define kBall bones[44]
#define kShH bones[45]
#define kShC bones[46]
#define kShD bones[47]
#define kHappy bones[41].w
#define kWide bones[42].w
#define kShut bones[45].w
#define kMouth bones[46].w
#define kPet bones[47].w
vec4 kT(int i) { return bones[28 + i]; }
#define DIM 1.0
vec3 shown(vec3 c, float t, vec3 air) {
    c += air;
    c = mix(c, vec3(0.004, 0.006, 0.006), 1.0 - exp(-t * 0.05));         // a little haze
    c *= 1.35;                                                             // exposure
    return clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);   // filmic
}
vec3 srgb(vec3 c) { return pow(c, vec3(2.2)); }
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
vec3 catProbe(vec3 p, vec3 n) {
    vec3 w = max(n * n - 0.02, 0.0), q = clamp(p + n * 0.9, vec3(X0, 0.0, Z0) + 0.22, vec3(X1, RH, Z1) - 0.22), sum = vec3(0.0);
    w /= w.x + w.y + w.z;
    if (w.y > 0.0) sum += w.y * baked(vec3(q.x, n.y > 0.0 ? RH : 0.0, q.z), vec3(0.0, -sign(n.y), 0.0), 4.0);
    if (w.x > 0.0) sum += w.x * baked(vec3(n.x > 0.0 ? X1 : X0, q.y, q.z), vec3(-sign(n.x), 0.0, 0.0), 4.0);
    if (w.z > 0.0) sum += w.z * baked(vec3(q.x, q.y, n.z > 0.0 ? Z1 : Z0), vec3(0.0, 0.0, -sign(n.z)), 4.0);
    return sum * vec3(0.20, 0.135, 0.095) + vec3(0.010, 0.011, 0.013);
}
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
#define kPom vec3(bones[11].w, bones[12].w, bones[13].w)
float catHat(vec3 q, out float part) {
    const vec3 UP = vec3(-0.1483, 0.9640, -0.2207), AT = vec3(-0.0030, 0.0395, -0.0020), BEND = vec3(-0.0130, 0.0870, -0.0190);
    vec3 v = q - AT; float up = dot(v, UP), off = length(v - UP * up);
    float roll = length(vec2(off - 0.0215, up - 0.0015)) - 0.0072;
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
float catSkin(vec3 p, out vec3 part, out float face) {
    // her trunk: deeper than it is wide
    vec3 pb = vec3(p.xy, p.z * 1.14);
    float d = sdTaper(pb, kC.xyz, kB.xyz, kC.w, kB.w);
    d = smin(d, sdTaper(pb, kB.xyz, kH.xyz, kB.w, kH.w), 0.034);
    d = smin(d, length(pb - kCh.xyz) - kCh.w, 0.034);                                           // her chest, fuller when she sits up
    d = smin(d, sdTaper(p, kNa.xyz, kNb.xyz, kNa.w, kNb.w), 0.036);                              // a short, thick neck
    d *= 0.9;
    if (length(p - bones[37].xyz) - bones[37].w < d + 0.030) d = smin(d, catFore(p, bones[10].xyz, bones[11].xyz, bones[12].xyz, bones[13].xyz), bones[10].w);
    if (length(p - bones[38].xyz) - bones[38].w < d + 0.030) d = smin(d, catFore(p, bones[19].xyz, bones[20].xyz, bones[21].xyz, bones[22].xyz), bones[19].w);
    // (catHind squeezes the thigh by 1.45 across and gives its distance up to that much short: the ball round the leg, which
    // is in true distance, has to be asked as generously, or the blend of 0.040 is cut where it is still 0.029 away: a line in her coat)
    if (length(p - bones[39].xyz) - bones[39].w < 1.45 * d + 0.064) d = smin(d, catHind(p, bones[14], bones[15], bones[16].xyz, bones[17].xyz, bones[18].xyz), 0.040);
    if (length(p - bones[40].xyz) - bones[40].w < 1.45 * d + 0.064) d = smin(d, catHind(p, bones[23], bones[24], bones[25].xyz, bones[26].xyz, bones[27].xyz), 0.040);
    part.x = 0.0;
    if (length(p - kTb.xyz) - kTb.w < d + 0.022) {
        float tail = 1.0; vec4 a = bones[28];
        for (int i = 1; i < 8; i++) { vec4 b = kT(i); tail = min(tail, sdTaper(p, a.xyz, b.xyz, a.w, b.w)); a = b; }
        part.x = step(tail, d + 0.003);
        d = smin(d, tail, 0.020);
    }
    // her head, in its own frame
    vec3 q = p - kHd.xyz;
    float away = length(q);
    part.y = smoothstep(kB.y - 0.050, kB.y - 0.100, p.y) * kHZ.w;
    part.z = mix(1.0, 0.55, part.y);
    face = 0.0;
    if (away - 0.125 - 0.025 * kHd.w > d) return d;                                      // nowhere near it
    q = headDir(q);
    part.z = mix(part.z, 0.34, smoothstep(0.105, 0.070, away)) * smoothstep(0.070, 0.048, q.y - 0.4 * abs(q.z) + 0.012);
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
    face = smoothstep(-0.007, -0.001, d - hd);                       // (her paw at her mouth while she washes is not her face, near as it is)
    d = smin(d, hd, 0.014);
    if (kHd.w > 0.5) {
        float bit, hat = catHat(q, bit) + 0.0025;                      // (catSD takes that much off for her coat)
        if (hat < d) { d = hat; part.x = bit; part.y = 0.0; face = 0.0; part.z = bit < -1.5 ? 0.62 : 0.14; }
    }
    return d;
}
float catSD(vec3 p, out vec3 part, out float face) { return catSkin(p, part, face) - 0.0025; }
float catSD(vec3 p) { vec3 a; float b; return catSkin(p, a, b) - 0.0025; }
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
float catShade(vec3 p, bool her) {
    vec3 q = p - cat.xyz; float r2 = dot(q.xz, q.xz);
    if (r2 > 0.36 || q.y > 0.25 || q.y < -1.0 || cat.y < -5.0) return 1.0;
    float open = 1.0;
    if (abs(q.y) < 0.05 && r2 < 0.16) {
        vec3 l = vec3(kTrig.x * q.x + kTrig.y * q.z, q.y, -kTrig.y * q.x + kTrig.x * q.z);
        float dd = length(l.xz - vec2(clamp(l.x, -0.13, 0.11), 0.0));                    // under her belly: darker, the lower it hangs
        open = 1.0 - 0.62 * clamp(1.42 - 4.6 * kB.y, 0.0, 1.0) * smoothstep(0.140, 0.015, dd) * smoothstep(0.05, 0.0, abs(q.y));
        vec3 d0 = l - bones[12].xyz, d1 = l - bones[21].xyz, d2 = l - bones[17].xyz, d3 = l - bones[26].xyz;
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
float whisker(vec3 qo, vec3 qd, vec3 a, vec3 b, float px, out float tw) {
    vec3 ab = b - a, w0 = qo - a;
    float bq = dot(qd, ab), cq = dot(ab, ab), dq = dot(qd, w0), eq = dot(ab, w0);
    float den = cq - bq * bq, sgm = den > 1e-9 ? clamp((eq - bq * dq) / den, 0.0, 1.0) : 0.0;
    tw = max(sgm * bq - dq, 0.0);
    float dist = length(w0 + qd * tw - ab * sgm), wide = 0.00042 * (1.0 - 0.75 * sgm), foot = max(px * tw, 1e-5);
    return clamp((wide * 0.5 + foot * 0.5 - dist) / foot, 0.0, 1.0) * min(1.0, wide / foot + 0.25);
}
vec3 catColour(Hit h, vec3 rd, vec3 p, float pix, out vec3 catCoat) {
    vec3 n = h.n; vec3 alb = vec3(0.1);
        // Her coat is short black hair, and black hair gives back almost nothing: what you see of it is the
        // light that glances off the hairs themselves. So she is near black all over, and the lamps lay a dull
        // sheen on her that is never one smooth patch, because her coat lies in locks, and every lock leans
        // its own way and takes the light or misses it by itself. The locks, the hairs in them (a photograph
        // of real black fur) and the dark down between them come from her coat's picture, laid along her the
        // way hair lies: back from her nose along her body, down her legs, along her tail. Her face is a
        // photograph too, laid on the front of her head.
        vec3 lp = h.lp, q = toHead(lp), nl = h.ln;
        vec3 ns = fromCatDir(nl);
        float ndv = max(dot(ns, -rd), 0.0);
        float lod = log2(max(h.t * pix * 8300.0, 1.0));                                 // (a point of her coat's picture is 0.12 mm across her hairs)
        const vec2 LAY = vec2(0.115, 0.230);                                            // how much of her one square of the picture covers: across the hairs, along them
        const vec3 EVEN = vec3(0.25, 0.5, 0.88);                                        // what the picture holds on the whole
        float leg = h.lo.y, tailF = h.lo.x;                                             // on her legs (when she is on them); on her tail
        vec3 g = normalize(mix(vec3(-1.0, -0.30, 0.0), vec3(-0.15, -1.0, 0.0), leg));   // the way her hair runs here
        vec3 coat;
        if (tailF > 0.5) {                                                              // round her tail, along its length
            float best = 1.0, run = 0.0, sofar = 0.0; vec3 from = bones[28].xyz;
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
            float notHer = clamp(raw.b - max(raw.r, raw.g), 0.0, 1.0);                   // the photograph's own background was painted pure blue
            onFace *= 1.0 - smoothstep(0.06, 0.45, notHer);
            vec3 ph = srgb(clamp((raw - vec3(0.0, 0.0, notHer)) / max(1.0 - notHer, 0.25), 0.0, 1.0));
            float eye = smoothstep(0.10, 0.30, ph.r - ph.b) * smoothstep(0.012, 0.004, abs(q.y - 0.005) - 0.004);   // the yellow of her eyes
            vec3 face = ph * mix(0.34, 1.0, eye);
            // Her eyes: over the photograph, a pupil as wide as the light and her mood make it, with the lamp in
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
        vec3 irr = catProbe(p, n);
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
            if (i < 3) att *= clear[i];
            // each lamp's sheen: a broad soft band across the lie of the hairs, and every lock has moved it its own way
            float th = dot(hairT, normalize(L - rd)), s2 = max(1.0 - th * th, 0.0), band = s2 * s2; band *= band; band *= band;
            c += att * wrap * (lcol * alb * pile + mix(vec3(dot(lcol, vec3(0.333))), lcol, 0.45) * SHEEN * (gloss * band));
        }
        return c + glow;
}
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
    hc.t = t; hc.ln = away; hc.n = fromCatDir(away); hc.lo = part;
    hc.lp = at - away * by - g * (by * 2.2);                                            // (her hair lies back: what stands this far out grew from further up her)
    return true;
}
float catEdgeCover(float by, vec3 part, vec3 catCoat) {
    float far = by / (FUR_OUT * part.z * (1.0 + 0.6 * max(part.x, 0.0)));
    float stands = catCoat.z * clamp(0.50 + 1.7 * (catCoat.y - 0.5), 0.0, 1.0) * (0.70 + 0.30 * min(catCoat.x * 4.0, 2.0));
    return max(1.0 - smoothstep(0.0, 0.16, far), smoothstep(far - 0.15, far + 0.15, stands) * (1.0 - far * far));
}

void vertex() {                        // the box she just fills, as she is now
    vec3 l = mix(kBoxLo.xyz, kBoxHi.xyz, VERTEX + 0.5) - vec3(0.0, 0.17, 0.0);
    VERTEX = cat.xyz + vec3(0.0, 0.17, 0.0) + fromCatDir(l); wpos = VERTEX;
}
void fragment() {
    vec3 ro = CAMERA_POSITION_WORLD, rd = normalize(wpos - ro);
    float pix = 0.5 * (length(dFdx(rd)) + length(dFdy(rd)));
    vec3 o = toCat(ro, true), d = toCat(rd, false), inv = 1.0 / mix(d, vec3(1e-6), lessThan(abs(d), vec3(1e-6)));
    vec3 t0 = (kBoxLo.xyz - o) * inv, t1 = (kBoxHi.xyz - o) * inv, ta = min(t0, t1), tb = max(t0, t1);
    float t = max(max(ta.x, ta.y), max(ta.z, 0.0)), tf = min(min(tb.x, tb.y), tb.z), near = 1.0, nearT = t, face, end = 1e9;
    vec3 part, nearF = vec3(0.0), nearP = o, coat = vec3(0.25, 0.5, 0.88), col = vec3(0.0); float cover = 0.0; bool met = false;
    Hit h;
    for (int i = 0; i < 64; i++) {
        if (t > tf) break;
        vec3 p = o + d * t; float e = catSD(p, part, face);
        if (e < 0.0004 + 0.0005 * t) {
            vec2 k = vec2(1.0, -1.0) * 0.0016;
            h.ln = normalize(k.xyy * catSD(p + k.xyy) + k.yyx * catSD(p + k.yyx) + k.yxy * catSD(p + k.yxy) + k.xxx * catSD(p + k.xxx));
            h.t = t; h.n = fromCatDir(h.ln); h.lp = p; h.lo = part; h.hi = vec3(face, 0.0, 0.0); met = true; break;
        }
        if (e < near) { near = e; nearT = t; nearP = p; nearF = part; }
        t += e * 0.92;
    }
    if (!met && catEdge(rd, nearT, near, nearP, nearF, h)) { h.hi = vec3(0.0); cover = 1.0; }
    if (met || cover > 0.0) {
        vec3 p = ro + rd * h.t; vec3 c = catColour(h, rd, p, pix, coat) * catShade(p, true);
        col = shown(c, h.t, vec3(0.0)); end = h.t; cover = met ? 1.0 : catEdgeCover(near, nearF, coat);
    }
    vec3 qo = toHead(o), qd = headDir(d); float hair = 0.0, tw, first = 1e9;                      // her whiskers
    if (dot(qo, qo) - dot(qo, qd) * dot(qo, qd) < 0.0130) for (int i = 0; i < 8; i++) {
        float z = i < 4 ? 1.0 : -1.0, k = float(i < 4 ? i : i - 4);
        vec3 a = vec3(0.0465 - 0.0030 * k, -0.0170 - 0.0032 * k, 0.0150 * z);
        vec3 b = a + vec3(0.004 - 0.010 * k + (mod(k, 2.0) < 0.5 ? 0.012 : -0.012), 0.012 - 0.013 * k, 0.074 * z);
        float wc = whisker(qo, qd, a, b, pix, tw);
        if (wc > hair && tw < (met ? h.t + 0.002 : 1e9)) { hair = wc; first = tw; }
    }
    hair *= 0.80;
    float all = hair + cover * (1.0 - hair);
    if (all < 0.004) discard;
    ALBEDO = (vec3(0.36, 0.34, 0.31) * hair + col * cover * (1.0 - hair)) / all;
    ALPHA = all;
    vec4 cp = PROJECTION_MATRIX * VIEW_MATRIX * vec4(ro + rd * min(end, first), 1.0);
    DEPTH = cp.z / cp.w;
}
