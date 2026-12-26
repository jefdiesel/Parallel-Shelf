shader_type spatial;
render_mode unshaded;
// Made by catshader.py from the app's own room: change that, not this.
uniform vec4 bones[48];                // her joints (catBones)
uniform vec4 cat = vec4(0.0, -9.0, 0.0, 0.0);                       // where she is, and which way she faces
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 wpos;
uniform vec4 mus = vec4(0.0, -9.0, 0.0, 0.0);
uniform vec4 musDo;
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
#define DIM 1.0
vec3 shown(vec3 c, float t, vec3 air) {
    c += air;
    c = mix(c, vec3(0.004, 0.006, 0.006), 1.0 - exp(-t * 0.05));         // a little haze
    c *= 1.35;                                                             // exposure
    return clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);   // filmic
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

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    vec3 c = texture(sheet, UV).rgb;
    float dark = catShade(wpos, false);
    if (musDo.w > 0.5 && wpos.y < 0.006) {
        vec2 dm = wpos.xz - mus.xz; dm = vec2(cos(mus.w) * dm.x + sin(mus.w) * dm.y, cos(mus.w) * dm.y - sin(mus.w) * dm.x);
        dark *= 1.0 - 0.62 * smoothstep(1.25, 0.45, length((dm + vec2(0.004 + 0.012 * musDo.y, 0.0)) / vec2(0.056 - 0.018 * musDo.y, 0.030)));
    }
    if (dark < 0.999) {
        vec3 a = 2.51 - 2.43 * c, b = 0.03 - 0.59 * c;
        vec3 l = (-b + sqrt(max(b * b + 0.56 * c * a, 0.0))) / (2.0 * max(a, vec3(1e-3)));
        l *= dark; c = (l * (2.51 * l + 0.03)) / (l * (2.43 * l + 0.59) + 0.14);
    }
    ALBEDO = c;
}
