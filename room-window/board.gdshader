shader_type spatial;
render_mode unshaded, shadows_disabled;
// Made by catshader.py from the app's own room: change that, not this.
uniform sampler2D page : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D lightTex : filter_linear_mipmap, repeat_disable;
uniform int kind;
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
const vec3 BOARD_LAMP = vec3(-1.85, 2.56, 2.10);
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
vec3 asPainted(vec3 c, float t) {
    vec3 y = min(pow(clamp(c, 0.0, 1.0), vec3(2.2)), 0.995);
    vec3 a = 2.51 - 2.43 * y, b = 0.03 - 0.59 * y;
    vec3 x = (sqrt(b * b + 0.56 * a * y) - b) / (2.0 * a) / 1.35;         // back through the film curve and the exposure
    float k = exp(-t * 0.05);
    return max((x - vec3(0.004, 0.006, 0.006) * (1.0 - k)) / k, 0.0);     // and the haze
}
vec3 lamp(vec3 p, vec3 n, vec3 lp, vec3 lc, float power, float range) {
    vec3 L = lp - p; float d2 = dot(L, L), d = sqrt(d2);
    return lc * power / (1.0 + d2) * smoothstep(range, range * 0.4, d) * max(dot(n, L / d), 0.0);
}
vec3 lightOn(vec3 p, vec3 n) {
    return mix(vec3(0.05, 0.04, 0.03), vec3(0.09, 0.11, 0.12), n.y * 0.5 + 0.5)
         + (lamp(p, n, LP0, LC0, 7.0, 10.0) + lamp(p, n, LP1, LC1, 4.5, 6.5) + lamp(p, n, LP2, LC2, 3.0, 5.5)) * DIM
         + lamp(p, n, LP3, LC3, 0.9, 3.2) + lamp(p, n, LP4, LC4, 1.2, 4.5);
}

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
vec3 shine(vec3 p, vec3 n, vec3 rd, vec3 lp, vec3 lc, float power) {
    vec3 L = lp - p; float d2 = dot(L, L); L /= sqrt(d2);
    return lc * power / (1.0 + d2) * 1.25 * pow(max(dot(n, normalize(L - rd)), 0.0), 42.0) * max(dot(n, L), 0.0);
}
void fragment() {
    vec4 t = texture(page, UV); vec3 rd = normalize(wpos - CAMERA_POSITION_WORLD), c; float a = t.a;
    if (kind == 2) {
        vec2 sz = vec2(0.376, 0.296), f = UV - 0.5, qd = abs(f) * vec2(0.340, 0.260) - (sz * 0.5 - 0.018 - 0.022); float d = length(max(qd, 0.0)) - 0.022;
        if (d > 0.0) discard;
        float lines = 1.0 - 0.22 * clamp(1.0 - length(vec2(dFdx(UV.y), dFdy(UV.y))) * 140.0, 0.0, 1.0) * (0.5 + 0.5 * cos(UV.y * 240.0 * 6.2832));
        float roll = 0.10 * exp(-pow((fract(UV.y - TIME * 0.11) - 0.5) * 9.0, 2.0));
        c = (srgb(t.rgb) * (1.45 + roll) * lines + vec3(0.004, 0.006, 0.006)) * (1.0 - 1.5 * dot(f * f, vec2(1.0))) * smoothstep(0.0, 0.010, -d)
          + vec3(0.020, 0.026, 0.030) * smoothstep(0.42, 0.0, length((f - vec2(-0.22, -0.26)) * vec2(1.0, 1.7)));
        a = 1.0;
    } else {
        vec3 fall = baked(wpos, wn, 0.0);
        if (kind == 1) {
            a = max(t.r, t.g) * t.a;
            c = vec3(0.60, 0.40, 0.09) * fall + vec3(0.60, 0.42, 0.14) * (shine(wpos, wn, rd, LP0, LC0, 7.0) + shine(wpos, wn, rd, LP1, LC1, 4.5) + shine(wpos, wn, rd, LP2, LC2, 3.0) + shine(wpos, wn, rd, BOARD_LAMP, vec3(1.0, 0.74, 0.42), 1.25));
        } else if (kind == 3) {                                                   // as painted: no lamp tints it (paperLit, asPainted)
            fall = lightOn(wpos + wn * 0.01, wn); float l = dot(fall, vec3(0.3, 0.5, 0.2));
            c = asPainted(t.rgb * mix(0.46, 0.84, smoothstep(0.02, 1.3, l)) * mix(vec3(1.0), clamp(fall / max(l, 1e-3), 0.7, 1.3), 0.16), length(wpos - CAMERA_POSITION_WORLD));
            a = 1.0;
        } else c = srgb(t.rgb) * fall;
    }
    if (a < 0.004) discard;
    ALBEDO = shown(c, length(wpos - CAMERA_POSITION_WORLD), vec3(0.0)); ALPHA = a;
}
