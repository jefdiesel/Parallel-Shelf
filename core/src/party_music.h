#pragma once

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>

// The music of the room's party: eight bars at 112 beats a minute that run into themselves without a seam. A soft
// kick, a bass between the beats, warm chords, a small tune with an echo in the second half, a little brush. All
// of it is worked out here, once, when the party is first switched on; nothing is recorded or taken from anywhere.
inline std::vector<double> parallelShelfPartyMusic(int rate = 22050)
{
    const int sixteenth = int(rate * 60.0 / 112.0 / 4.0), bar = sixteenth * 16, n = bar * 8;
    const double tau = 6.283185307179586;
    std::vector<double> warm(size_t(n), 0.0), out(size_t(n), 0.0);
    uint32_t seed = 0x51F15E5Du;
    auto noise = [&seed] { seed = seed * 1664525u + 1013904223u; return 2.0 * double((seed >> 8) & 0xffff) / 65536.0 - 1.0; };
    auto hz = [](int note) { return 440.0 * std::pow(2.0, (note - 69) / 12.0); };

    // One note with its first few overtones, each fading sooner than the one below it. What rings past the end
    // goes on at the beginning.
    auto pluck = [&](std::vector<double> &to, int from, int note, double level, double ring, double bright) {
        const int len = std::min(n, int(ring * 5.0 * rate));
        for (int k = 1; k <= 4; ++k) {
            const double w = tau * hz(note) * k * (k == 1 ? 1.0 : 1.0008) / rate, c = 2.0 * std::cos(w);
            if (w > 2.6) break;
            const double fall = std::exp(-double(k) / (ring * rate)), g = level * std::pow(bright, k - 1) / k;
            double y1 = -std::sin(w), y2 = -std::sin(2.0 * w), env = g;                 // (a turning wheel, not a sine asked for each time)
            for (int i = 0; i < len; ++i) {
                const double y = c * y1 - y2;
                y2 = y1; y1 = y;
                to[size_t((from + i) % n)] += y * env * std::min(1.0, i / (0.004 * rate));
                env *= fall;
            }
        }
    };

    static const int chords[4][5] = { { 45, 60, 64, 67, 71 },         // A minor 9: the bass, then the hand
                                      { 41, 60, 64, 65, 69 },         // F major 7
                                      { 38, 60, 64, 65, 69 },         // D minor 9
                                      { 40, 59, 62, 67, 71 } };       // E minor 7
    static const int hand[] = { 0, 3, 6, 10, 13 };                    // when the chord is struck, in sixteenths
    static const int low[] = { 2, 6, 10, 14, 15 };                    // and the bass
    static const int tune[][2] = { { 64, 76 }, { 67, 79 }, { 70, 81 }, { 74, 79 }, { 80, 76 }, { 83, 74 }, { 86, 72 }, { 90, 74 },
                                   { 96, 74 }, { 99, 76 }, { 102, 79 }, { 106, 76 }, { 112, 74 }, { 115, 71 }, { 118, 74 }, { 122, 71 } };
    for (int b = 0; b < 8; ++b) {
        const int *chord = chords[b / 2];
        for (int h : hand)
            for (int k = 1; k < 5; ++k)
                pluck(warm, b * bar + h * sixteenth + k * rate / 500, chord[k], h == 0 ? 0.19 : 0.14, 0.17, 0.62);
        for (int l : low)
            pluck(warm, b * bar + l * sixteenth, chord[0] + (l == 15 ? 12 : 0), l == 15 ? 0.14 : 0.24, 0.11, 0.70);
    }
    for (const auto &t : tune)
        for (int echo = 0; echo < 4; ++echo)                          // (three sixteenths apart, each half as loud)
            pluck(warm, (t[0] + 3 * echo) * sixteenth, t[1], 0.20 * std::pow(0.48, echo), 0.14, 0.60);

    // Everything warm makes way for the kick and swells back after it: that is what makes it move.
    const int beat = sixteenth * 4;
    for (int i = 0; i < n; ++i)
        out[size_t(i)] = warm[size_t(i)] * (0.35 + 0.65 * std::max(std::min(1.0, (i % beat) / (0.55 * beat)),
                                                                   0.5 + 0.5 * std::cos(tau / 2 * std::min(1.0, (i % beat) / (0.012 * rate)))));
    for (int q = 0; q < 32; ++q) {
        const int kick = q * beat, len = int(0.24 * rate);
        double turn = 0.0;
        for (int i = 0; i < len; ++i) {
            const double t = double(i) / rate;
            turn += tau * (49.0 + 85.0 * std::exp(-t / 0.022)) / rate;
            out[size_t(kick + i)] += 0.34 * std::sin(turn) * std::exp(-t / 0.085) * std::min(1.0, i / (0.002 * rate)) * std::min(1.0, (len - i) / (0.02 * rate));
        }
        // the brush: short between the beats, longer and softer on every second one
        auto brush = [&](int at, double level, double fall) {
            double a = 0.0, b = 0.0;
            for (int i = 0, m = int(fall * 6.0 * rate); i < m; ++i) {
                const double x = noise();
                a += (x - a) * 0.75; b += (a - b) * 0.42;
                out[size_t((at + i) % n)] += level * (a - b) * std::exp(-i / (fall * rate)) * std::min(1.0, i / (0.002 * rate));
            }
        };
        brush(kick + 2 * sixteenth, 0.22, 0.020);
        if (q % 2) brush(kick, 0.32, 0.050);
    }
    double top = 1e-9;
    for (double &x : out) { x = std::tanh(x); top = std::max(top, std::fabs(x)); }
    for (double &x : out) x *= 0.95 / top;
    return out;
}
