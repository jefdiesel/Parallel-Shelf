shader_type spatial;
// Bagira's ball: rubber, orange, with its dark seams, as the app's own room paints it (room.body.glsl, M_HOOP).
// It is lit by the room's lamps, as the books are. The seams are fixed to the ball, so they turn with it.
varying vec3 q;
float hash1(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { q = normalize(VERTEX); }
void fragment() {
	vec3 n = normalize(q);
	float w = (length(dFdx(n)) + length(dFdy(n))) * 0.5 + 1e-4;                       // how much of the ball one dot of the picture covers
	float d = min(min(abs(n.x), abs(n.y)), abs(length(vec2(abs(n.x) - 1.02, n.y * 0.86)) - 0.60));
	float seam = smoothstep(0.030 + w, 0.030 - w * 0.5, d);
	float grain = mix(vnoise(vec2(atan(n.z, n.x) * 26.0, n.y * 34.0)), 0.5, smoothstep(0.02, 0.08, w));
	ALBEDO = mix(vec3(0.600, 0.175, 0.030) * (0.80 + 0.40 * grain), vec3(0.018, 0.012, 0.010), seam);
	ROUGHNESS = 0.78;
	SPECULAR = 0.22;
}
