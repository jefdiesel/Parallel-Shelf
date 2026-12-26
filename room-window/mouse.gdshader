shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Made by catshader.py from the app's own room: change that, not this.
uniform vec4 mus = vec4(0.0, -9.0, 0.0, 0.0);      // where he is, and which way he faces
uniform vec4 musDo;                       // his stride; up on his hind legs; flat under a paw; there at all
uniform vec3 clear = vec3(1.0);
uniform float clock;
uniform sampler2D lightTex : filter_linear_mipmap, repeat_disable;
varying vec3 wpos;
struct Hit { float t; vec3 n; vec3 ln; vec3 lo; float k; };
const float MUS_X = -3.0;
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
#define DIM 1.0
vec3 shown(vec3 c, float t, vec3 air) {
    c += air;
    c = mix(c, vec3(0.004, 0.006, 0.006), 1.0 - exp(-t * 0.05));         // a little haze
    c *= 1.35;                                                             // exposure
    return clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);   // filmic
}
float hash1(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}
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
void addRod(vec3 ro, vec3 rd, vec3 a, vec3 b, float r, float k, inout Hit h) {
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
    if (t > 1e-4 && t < h.t) { h.t = t; h.n = n; h.k = k; }
}
void musEll(vec3 ro, vec3 rd, vec3 c, vec3 r, float k, inout Hit h) {
    vec3 o = (ro - c) / r, d = rd / r; float a = dot(d, d), b = dot(o, d), f = b * b - a * (dot(o, o) - 1.0);
    if (f < 0.0) return;
    float t = (-b - sqrt(f)) / a;
    if (t > 1e-4 && t < h.t) { h.t = t; h.lo = ro + rd * t; h.n = normalize((o + d * t) / r); h.k = k; }
}
void musTrace(vec3 wo, vec3 wd, inout Hit h) {
    vec4 him = mus, does = musDo;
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
        float f = float(i + 1) * 0.25; vec3 b = vec3(-0.040 - 0.094 * f, 0.014 - 0.0105 * min(1.0, f * 1.6), 0.016 * f * sin(f * 5.0 + does.x * 0.5 + 0.6 * sin(clock * 1.7)));
        float t0 = g.t; addRod(ro, rd, a, b, 0.0034 - 0.0021 * f, 3.0, g); if (g.t < t0) g.lo = ro + rd * g.t; a = b;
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
    float sniff = 0.0009 * sin(clock * 31.0);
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

void vertex() { wpos = mus.xyz + vec3(0.0, 0.055, 0.0) + VERTEX * vec3(0.30, 0.13, 0.30); VERTEX = wpos; }
void fragment() {
    vec3 ro = CAMERA_POSITION_WORLD, rd = normalize(wpos - ro);
    Hit h; h.t = 1e9; h.k = -1.0;
    musTrace(ro, rd, h);
    if (h.t > 1e8) discard;
    vec3 p = ro + rd * h.t, n = h.n, alb = vec3(0.5), emit = vec3(0.0); float spec = 0.0, shin = 1.0;
    vec3 q = h.lo; float hair = vnoise(vec2(q.x * 420.0, q.z * 900.0 + q.y * 700.0)), rim = pow(1.0 - max(dot(n, -rd), 0.0), 2.0);
            if (h.k < 1.5) { alb = mix(vec3(0.560, 0.520, 0.470), vec3(0.690, 0.665, 0.620), smoothstep(-0.55, 0.15, n.y)) * (0.80 + 0.28 * hair) * (1.0 + 0.25 * rim); spec = 0.06; shin = 14.0; n = normalize(n + 0.22 * (hair - 0.5)); }
            else if (h.k < 2.5) { alb = mix(vec3(0.600, 0.520, 0.470), vec3(0.480, 0.250, 0.225), smoothstep(0.1, 0.7, dot(n, vec3(cos(mus.w), 0.0, sin(mus.w))))); spec = 0.05; shin = 14.0; emit = alb * rim * 0.03; }
            else if (h.k < 3.5) { alb = vec3(0.430, 0.235, 0.210); spec = 0.10; shin = 20.0; }
            else { alb = vec3(0.004); spec = 0.9; shin = 90.0; emit = vec3(0.10, 0.075, 0.045) * smoothstep(0.80, 0.97, dot(n, normalize(vec3(0.0, 0.7, 0.0) - rd))); }
            alb *= smoothstep(MUS_X - 0.10, MUS_X + 0.02, mus.x);                                    
    vec3 c = alb * catProbe(p, n) * mix(0.55, 1.0, smoothstep(0.0, 0.03, p.y));
    { vec3 L = LP0 - p; float d2 = dot(L, L), dl = sqrt(d2); L /= dl; float ndl = max(dot(n, L), 0.0); c += LC0 * (7.0 / (1.0 + d2) * smoothstep(10.0, 10.0 * 0.4, dl) * clear.x) * (alb * ndl + spec * pow(max(dot(n, normalize(L - rd)), 0.0), shin) * ndl); }
    { vec3 L = LP1 - p; float d2 = dot(L, L), dl = sqrt(d2); L /= dl; float ndl = max(dot(n, L), 0.0); c += LC1 * (4.5 / (1.0 + d2) * smoothstep(6.5, 6.5 * 0.4, dl) * clear.y) * (alb * ndl + spec * pow(max(dot(n, normalize(L - rd)), 0.0), shin) * ndl); }
    { vec3 L = LP2 - p; float d2 = dot(L, L), dl = sqrt(d2); L /= dl; float ndl = max(dot(n, L), 0.0); c += LC2 * (3.0 / (1.0 + d2) * smoothstep(5.5, 5.5 * 0.4, dl) * clear.z) * (alb * ndl + spec * pow(max(dot(n, normalize(L - rd)), 0.0), shin) * ndl); }
    { vec3 L = LP3 - p; float d2 = dot(L, L), dl = sqrt(d2); L /= dl; float ndl = max(dot(n, L), 0.0); c += LC3 * (0.9 / (1.0 + d2) * smoothstep(3.2, 3.2 * 0.4, dl) * 1.0) * (alb * ndl + spec * pow(max(dot(n, normalize(L - rd)), 0.0), shin) * ndl); }
    { vec3 L = LP4 - p; float d2 = dot(L, L), dl = sqrt(d2); L /= dl; float ndl = max(dot(n, L), 0.0); c += LC4 * (1.2 / (1.0 + d2) * smoothstep(4.5, 4.5 * 0.4, dl) * 1.0) * (alb * ndl + spec * pow(max(dot(n, normalize(L - rd)), 0.0), shin) * ndl); }
    ALBEDO = shown(c + emit, h.t, vec3(0.0));
    vec4 cp = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
    DEPTH = cp.z / cp.w;
}
