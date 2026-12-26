shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Made by catshader.py from the app's own room: change that, not this.
uniform sampler2D page : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D lightTex : filter_linear_mipmap, repeat_disable;
uniform int what;
uniform bool theirs;                    // Bagira's dart
uniform bool food;                      // the bowl with the food
uniform float bowl = 0.4;               // how full it is
uniform vec3 mid;                       // where the bowl stands
uniform vec4 dart0;
uniform vec4 dart1;
uniform vec4 dart2;
varying vec3 wpos;
varying vec3 wn;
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
const vec3 DART = vec3(X0 + 0.055, 1.73, 1.575);
const vec3 DART_LAMP = vec3(X0 + 0.24, 2.115, DART.z);
const float DART_R = 0.2255;
const float DART_H = 0.31;
const float DART_W = 0.28;
const float DART_D = 0.080;
const float DOOR_W = 0.275;
const float BOWL_R0 = 0.050;
const float BOWL_R1 = 0.073;
const float BOWL_H = 0.048;
const float BOWL_T = 0.008;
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
vec3 pointLight(vec3 p, vec3 n, vec3 rd, vec3 alb, float spec, float shin, vec3 lp, vec3 lc, float power, float range) {
    vec3 L = lp - p; float d2 = dot(L, L), d = sqrt(d2); L /= d;
    float ndl = dot(n, L);
    if (ndl <= 0.0 || d > range) return vec3(0.0);
    float att = power / (1.0 + d2) * smoothstep(range, range * 0.4, d);
    vec3 hv = normalize(L - rd);
    return lc * att * (alb * ndl + spec * pow(max(dot(n, hv), 0.0), shin) * ndl);
}

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
    vec3 p = wpos, rd = normalize(p - CAMERA_POSITION_WORLD), n = normalize(wn), px = dFdx(p), py = dFdy(p), alb = vec3(0.5), emit = vec3(0.0);
    if (dot(n, rd) > 0.0) n = -n;
    float spec = 0.0, shin = 1.0, k = floor(UV.y + 0.5), a = 1.0;               // (UV.y: which part of it)
    if (what == 0) {                                                   // the dartboard: sisal in its twenty beds, wires between them, numbers on a dark ring
        vec2 q = vec2(DART.z - p.z, p.y - DART.y); float w = (length(px) + length(py)) * 0.5 + 1e-5, r = length(q);      // to the right and up, as you face it
        alb = vec3(0.0105, 0.0100, 0.0092); spec = 0.10; shin = 22.0;
        if (k < 0.5) {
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
            if (r > 0.172 && r < 0.222) { 
                float v = texture(page, nq).a; wire = max(wire, 0.92 * v); }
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
    else if (what == 1) {
        float w = (length(px) + length(py)) * 0.5 + 1e-5;
        a = texture(page, UV).a * mix(1.0, 0.45 + 0.85 * smoothstep(0.25, 0.70, vnoise(p.zy * 900.0)), 1.0 - smoothstep(0.0008, 0.0030, w));      // chalk skips on the grain of the slate
        a = clamp(a, 0.0, 1.0) * 0.92; alb = vec3(0.62, 0.60, 0.54);
    }
    else if (what == 2) {                                                   // a dart: steel point, knurled brass barrel, black shaft, flights
        
        if (k < 0.5) { alb = vec3(0.32); spec = 1.4; shin = 90.0; }
        else if (k < 1.5) { float w = length(px) + length(py); alb = vec3(0.34, 0.225, 0.080) * (UV.x > 0.048 && UV.x < 0.076 ? mix(0.55 + 0.45 * step(0.35, fract(UV.x * 700.0)), 0.84, smoothstep(0.0003, 0.0012, w)) : 1.0); spec = 1.3; shin = 60.0; }
        else if (k < 2.5) { alb = vec3(0.012); spec = 0.5; shin = 60.0; }
        else {
            alb = theirs ? vec3(0.225, 0.035, 0.135) : vec3(0.950, 0.720, 0.045); spec = 0.35; shin = 50.0;       // yours yellow, hers plum
            emit = alb * 0.030; alb *= 0.80 + 0.20 * smoothstep(0.0, 0.004, min(0.157 - UV.x, UV.x - 0.112));
        }
}
    else {                                                                      // her bowls: enamel on steel. Dark green outside, cream inside; the rim grey on the water one, yellow on the food one
        
        const vec3 INK = vec3(0.0075, 0.0185, 0.0152), CREAM = vec3(0.83, 0.83, 0.76);
        float r = length(p.xz - mid.xz), hy = (p.y - mid.y) / BOWL_H;
        spec = 1.1; shin = 140.0;
        if (k < 0.5) { alb = INK * 2.6 * (0.9 + 0.2 * vnoise(vec2(atan(p.z - mid.z, p.x - mid.x) * 9.0, hy * 5.0))); alb = mix(alb, vec3(0.012), smoothstep(0.10, 0.0, hy) * 0.6); }   // (and where it stands, a worn foot)
        else if (k > 2.5) alb = food ? vec3(0.86, 0.50, 0.020) : vec3(0.50, 0.53, 0.51);
        else if (k > 1.5) alb = CREAM * (0.50 + 0.40 * smoothstep(0.0, 1.0, hy));                     // down the inside it is in its own shade
        else {
            float rr = r / (BOWL_R0 - BOWL_T + 0.02);
            if (!food) { alb = CREAM * vec3(0.30, 0.36, 0.34) * (1.0 - 0.30 * rr * rr); spec = 1.9; shin = 260.0; }      // water: the cream bottom seen through it, and the lamp on its top
            else if (bowl > 0.02) {                                                                    // dry food: small brown pellets
                vec2 c = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * p.xz * 135.0; c.x += 0.5 * floor(c.y) + 0.3 * hash1(vec2(floor(c.y), 3.0));
                vec2 f = fract(c) - 0.5; float id = hash1(floor(c));
                alb = vec3(0.30, 0.160, 0.070) * (0.50 + 0.80 * id) * (1.0 - 1.9 * dot(f, f)); spec = 0.12; shin = 12.0;
            }
            else alb = CREAM * (0.52 + 0.14 * rr);                                                     // empty: the bottom of the bowl, licked clean
        }
}
    if (a < 0.004) discard;
    vec3 col = alb * catProbe(p, n);
    col += pointLight(p, n, rd, alb, spec, shin, LP0, LC0, 7.0, 10.0) + pointLight(p, n, rd, alb, spec, shin, LP1, LC1, 4.5, 6.5) + pointLight(p, n, rd, alb, spec, shin, LP2, LC2, 3.0, 5.5);
    col += pointLight(p, n, rd, alb, spec, shin, LP3, LC3, 0.9, 3.2) + pointLight(p, n, rd, alb, spec, shin, LP4, LC4, 1.2, 4.5);
    if (what < 3) col += pointLight(p, n, rd, alb, spec, shin, DART_LAMP, vec3(1.0, 0.76, 0.46), 0.95, 1.8);
    ALBEDO = shown(col + emit, length(p - CAMERA_POSITION_WORLD), vec3(0.0)); ALPHA = a;
}
