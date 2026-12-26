shader_type spatial;
// Bagira's ball of wool, as the app's own room winds it (woolYarn in room.body.glsl), lit by the room's lamps as her other ball is.
varying vec3 on_ball;
const int SKEINS = 13;
float hash1(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float hash3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float noise3(vec3 x) {
    vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash3(i), hash3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(hash3(i + vec3(0.0, 1.0, 0.0)), hash3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
               mix(mix(hash3(i + vec3(0.0, 0.0, 1.0)), hash3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(hash3(i + vec3(0.0, 1.0, 1.0)), hash3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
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
void vertex() { on_ball = normalize(VERTEX); }
void fragment() {
	vec3 n = normalize(on_ball), dn;
	float rim = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	float pix = (length(dFdx(n)) + length(dFdy(n))) * 0.5 + 1e-4;
	float down = 0.45 * noise3(n * 29.0) + 0.55 * noise3(n * 83.0 + 3.0);
	ALBEDO = vec3(0.80, 0.43, 0.026) * mix(woolYarn(n, pix, dn), 0.52 + 0.55 * down, 0.22 + 0.38 * down) * (1.0 + 0.75 * rim * rim);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(dn, 0.0)).xyz * 0.75);
	ROUGHNESS = 0.95;
	SPECULAR = 0.10;
}
