#version 440
// The light round words on the doorway's menu: an outer glow. `words` is a picture of the letters with some room
// about them. Every place takes its light from the nearest letter. Along the letter's edge runs one line of it, full,
// `line` points wide; past the line it is `tail` strong and falls off as the light round a chosen book does,
// (1 - t)^2, t the distance over `reach`; signal yellow at the letter, lamplight gold further out. Only the light is
// drawn: the letters themselves lie over it, as they are.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 point;        // one point of the page, in the picture's own measure
    float reach;       // how far the light goes from a letter's edge, in points
    float line;        // how wide the full line along the edge is, in points
    float tail;        // how strong the light is just past that line
};
layout(binding = 1) uniform sampler2D words;
const vec3 NEAR = vec3(1.0, 0.827, 0.157), FAR = vec3(1.0, 0.698, 0.282);
void main() {
    float lit = texture(words, qt_TexCoord0).a;
    for (int ring = 1; ring < 64; ring++) {                    // rings about this place, a quarter of a point apart, the nearest first
        float r = 0.25 * float(ring), k = max(1.0 - r / reach, 0.0);
        k = max(tail * k * k, 1.0 - smoothstep(line - 0.15, line + 0.30, r));
        if (k <= lit) break;                                   // (nothing further out can give more than is here already)
        int n = r <= 2.0 ? 8 : (r <= 4.0 ? 12 : 16);
        float turn = 0.5 * mod(float(ring), 2.0);
        for (int i = 0; i < n; i++) {
            float a = 6.2831853 * (float(i) + turn) / float(n);
            lit = max(lit, k * texture(words, qt_TexCoord0 + point * r * vec2(cos(a), sin(a))).a);
        }
    }
    float m = min(1.0, (1.0 - sqrt(min(lit / max(tail, 0.01), 1.0))) * 1.6);
    fragColor = vec4(mix(NEAR, FAR, m), 1.0) * (lit * qt_Opacity);
}
