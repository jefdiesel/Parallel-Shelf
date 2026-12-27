#pragma once

#include <QByteArray>
#include <QDir>
#include <QElapsedTimer>
#include <QFile>
#include <QFileInfo>
#include <QHash>
#include <QProcess>
#include <QRandomGenerator>
#include <QString>
#include <QStringList>
#include <QVector>

#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdlib>
#include <cstdint>

#ifndef Q_OS_WIN
#include <csignal>
#include <sys/types.h>
#endif

#include "cat_voice.h"
#include "party_music.h"
#include "sound_player.h"

// Sound for the room: a chime when a book comes down the hatch, a dart in the dartboard, a mouse, two notes for the privacy switch, music for the party, the cat's purr,
// trill and meow, and a voice for what she says after the fifth rakija. QML inside Basecamp has no sound of its own, so the core
// plays it: on a Mac through one stream of its own (sound_player.h), elsewhere by
// handing the job to the system's own player. It does not wait for either: every
// call here returns at once, whether or not anything is heard.
//
// What can be played is fixed. The chime and the footsteps are made here, from
// arithmetic, and so are the dart, the mouse, the notes and the music; the cat's voice is four short recordings kept inside this core
// (cat_voice.h). Where a player program needs a file, each is
// written into this core's own folder first; no file from anywhere else is ever played. What can be spoken is plain text,
// cut to a few sentences, handed to the system's speech program as one argument
// (never through a shell). On a system with no player or no speech the answer
// is "not on this system" and the room stays silent.

inline QString parallelShelfSoundTool(const QStringList &candidates)
{
    for (const QString &c : candidates) {
        const QFileInfo fi(c);
        if (fi.isFile() && fi.isExecutable())
            return fi.absoluteFilePath();
    }
    return QString();
}

// Sixteen bit, one channel sound as a WAV file's bytes.
inline QByteArray parallelShelfWav(const QByteArray &pcm, int rate)
{
    QByteArray wav;
    auto u32 = [&wav](quint32 v) { for (int k = 0; k < 4; ++k) wav.append(char((v >> (8 * k)) & 0xff)); };
    auto u16 = [&wav](quint16 v) { for (int k = 0; k < 2; ++k) wav.append(char((v >> (8 * k)) & 0xff)); };
    wav.append("RIFF"); u32(quint32(36 + pcm.size())); wav.append("WAVE");
    wav.append("fmt "); u32(16); u16(1); u16(1); u32(quint32(rate)); u32(quint32(rate * 2)); u16(2); u16(16);
    wav.append("data"); u32(quint32(pcm.size()));
    wav.append(pcm);
    return wav;
}

// One footstep: a shoe with a soft heel on a boarded floor, indoors, as loud to the ear as every other.
// The heel is some thirty small pushes and not one blow, the ball of the foot follows after 60 to 76 ms,
// the boards answer with many short tones that overlap (none stands out: it must not sound like a drum),
// the sole rubs a little, and the room is quiet again after a third of a second.
inline std::vector<double> parallelShelfFootstep(quint32 take, bool left)
{
    const int rate = 22050, n = int(rate * 0.44);
    const double tau = 6.283185307179586;
    using Sound = std::vector<double>;
    quint32 seed = 0x9E3779B9u * take;
    auto rnd = [&seed] { seed = seed * 1664525u + 1013904223u; return double((seed >> 8) & 0xffff) / 65536.0; };
    // (how strong it is to the ear, which hears little of what is low)
    auto ear = [](const Sound &v) {
        double a = 0.0, b = 0.0, e = 0.0;
        for (double x : v) { a += (x - a) * 0.0302; b += (x - a - b) * 0.1897; e += (x - a - b) * (x - a - b); }
        return std::sqrt(e) + 1e-9;
    };
    auto tread = [&](double at, double rise, double spread, double bend, int count, double soft, double low) {
        Sound push(size_t(n), 0.0), out(size_t(n), 0.0);
        double f = 125.0 + 30.0 * rnd(), sign = 1.0;
        for (int k = 0; k < count; ++k) {
            const double u = std::pow(rnd(), bend);
            const int m = int(soft * (0.25 + rnd()) * rate) + 3, from = int((at + spread * u) * rate);
            for (int i = 0; i < m; ++i)
                push[size_t(from + i)] += std::min(1.0, spread * u / rise) * (1.0 - 0.9 * u) / m
                    * (1.0 - std::cos(tau * (i + 0.5) / m)) * (1.0 + 1.5 * (2.0 * rnd() - 1.0));
        }
        while (f < 4500.0) {                                   // the boards
            const double r = std::exp(-tau / 2 * f / ((1.2 + 1.9 * f / (f + 500.0)) * rate)), c = 2.0 * r * std::cos(tau * f / rate);
            const double g = sign * (1.0 - r) * f / (f + low) * f / (f + 260.0) / (1.0 + f * f / 640000.0) * (0.7 + 0.6 * rnd());
            double x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0;
            for (size_t i = 0; i < out.size(); ++i) {
                const double y = g * (push[i] - x2) + c * y1 - r * r * y2;
                x2 = x1; x1 = push[i]; y2 = y1; y1 = y; out[i] += y;
            }
            f *= 1.08 + 0.06 * rnd();
            sign = -sign;
        }
        return out;
    };
    const double ball = 0.060 + (left ? 0.006 : 0.0) + 0.010 * rnd();
    const Sound heel = tread(0.001, 0.005, 0.036, 2.0, 31, left ? 0.00437 : 0.0038, 500.0);
    const Sound fore = tread(ball - 0.018, 0.018, 0.054, 1.0, 33, 0.00285, 1500.0);
    Sound sole(size_t(n), 0.0), dull(size_t(n), 0.0), wet(size_t(n), 0.0), out(size_t(n), 0.0);
    double a = 0.0, b = 0.0, c = 0.0, s = 0.0, l = 0.0;
    for (int i = 0; i < n; ++i) {
        const double t = double(i) / rate;
        double x = 2.0 * rnd() - 1.0;
        x *= std::exp(-t / 0.006) * std::min(1.0, t / 0.002) + 0.45 * std::exp(-std::fabs(t - ball) / (t < ball ? 0.022 : 0.030));
        if (rnd() < 0.10) x *= 6.0;                            // a few grains stand out
        a += (x - a) * 0.55; b += (a - b) * 0.55; c += (b - c) * 0.22;
        sole[size_t(i)] = b - c;
    }
    const double heels = 1.0 / ear(heel), balls = 0.46 * (0.85 + 0.3 * rnd()) / ear(fore), soles = 0.13 * (0.85 + 0.3 * rnd()) / ear(sole);
    for (size_t i = 0; i < out.size(); ++i) {
        out[i] = heels * heel[i] + balls * fore[i] + soles * sole[i];
        s += (out[i] - s) * 0.50; l += (s - l) * 0.05;
        dull[i] = s - l;                                       // what the walls give back: no top, no boom
    }
    for (double t = 0.0035; t < 0.40; t += 0.0002 + 0.0010 * rnd()) {
        const double g = 0.10 * std::exp(-6.9 * t / 0.36) * std::min(1.0, t / 0.012) * (rnd() < 0.5 ? -1.0 : 1.0);
        for (size_t k = size_t(t * rate), i = k; i < wet.size(); ++i) wet[i] += g * dull[i - k];
    }
    s = 0.0;
    for (int i = 0; i < n; ++i) {
        s += (wet[size_t(i)] - s) * (0.28 + 0.35 * std::exp(-double(i) / rate / 0.10));
        out[size_t(i)] = (out[size_t(i)] + s) * std::min(1.0, (n - i) / (0.09 * rate));
    }
    const double g = 1.661 / ear(out);
    for (double &x : out) x *= g;
    return out;
}

// A short sound made as loud to the ear as a footstep, and never so loud at one point that it is cut off.
inline void parallelShelfAsLoudAsAStep(std::vector<double> &out)
{
    double a = 0.0, b = 0.0, e = 0.0, top = 0.0;
    for (double x : out) {
        a += (x - a) * 0.0302; b += (x - a - b) * 0.1897; e += (x - a - b) * (x - a - b);
        top = std::max(top, std::fabs(x));
    }
    const double g = std::min(1.661 / (std::sqrt(e) + 1e-9), 0.95 / (top + 1e-9));
    for (double &x : out) x *= g;
}

// A dart going into the board: a short dull push into packed fibre and the small tick of the point, over in a
// tenth of a second, and as loud to the ear as a footstep.
inline std::vector<double> parallelShelfDart()
{
    const int rate = 22050, n = int(rate * 0.16);
    const double tau = 6.283185307179586;
    quint32 seed = 0x2F6E2B1u;
    auto rnd = [&seed] { seed = seed * 1664525u + 1013904223u; return 2.0 * double((seed >> 8) & 0xffff) / 65536.0 - 1.0; };
    static const double tones[][3] = { { 172.0, 0.017, 0.50 }, { 263.0, 0.014, 0.62 }, { 407.0, 0.011, 0.52 }, { 688.0, 0.008, 0.36 }, { 1130.0, 0.005, 0.20 } };
    std::vector<double> out(size_t(n), 0.0);
    double a = 0.0, b = 0.0;
    for (int i = 0; i < n; ++i) {
        const double t = double(i) / rate, x = rnd();
        a += (x - a) * 0.30; b += (a - b) * 0.30;                                        // the fibres give: noise without a top
        double v = 0.9 * b * std::exp(-t / 0.012) + 0.10 * (x - a) * std::exp(-t / 0.0016);
        for (const auto &k : tones) v += 0.30 * k[2] * std::sin(tau * k[0] * t) * std::exp(-t / k[1]);
        out[size_t(i)] = v * (1.0 - std::exp(-t / 0.0011)) * std::min(1.0, (n - i) / (0.03 * rate));
    }
    parallelShelfAsLoudAsAStep(out);
    return out;
}

// The privacy switch: two soft notes, up a fifth when it goes on, down again when it goes off.
inline std::vector<double> parallelShelfNotes(bool up)
{
    const int rate = 22050, n = int(rate * 0.75);
    const double tau = 6.283185307179586, hz[2] = { up ? 440.0 : 659.26, up ? 659.26 : 440.0 };
    std::vector<double> out(size_t(n), 0.0);
    for (int i = 0; i < n; ++i) {
        for (int k = 0; k < 2; ++k) {
            const double t = double(i) / rate - 0.13 * k;
            if (t > 0.0)
                out[size_t(i)] += (1.0 - std::exp(-t / 0.005)) * (std::sin(tau * hz[k] * t) * std::exp(-t / 0.16)
                    + 0.30 * std::sin(tau * hz[k] * 2.0 * t) * std::exp(-t / 0.09) + 0.10 * std::sin(tau * hz[k] * 3.0 * t) * std::exp(-t / 0.05));
        }
        out[size_t(i)] *= 0.55 * std::min(1.0, (n - i) / (0.05 * rate));
    }
    return out;
}

// The mouse, who has no words: 1 a few quick peeps (who is there?), 2 more of them, faster and falling (caught), 3 two
// small ones (thank you). Each peep is a short bend up and down with its overtones, a little rasp and breath in it, and
// breaks towards its end, as so small a throat does; no two are alike. The room answers quietly.
constexpr int kParallelShelfSqueakRate = 44100;
inline std::vector<double> parallelShelfSqueak(int which)
{
    struct Peep { double at, secs, from, top, to, bend, loud; };
    static const std::vector<Peep> says[] = {
        { { 0.000, 0.042, 3405, 4817, 3891, 0.34, 0.88 }, { 0.104, 0.036, 3384, 4787, 3661, 0.41, 0.77 }, { 0.188, 0.034, 3514, 4971, 3848, 0.26, 1.00 },
          { 0.302, 0.047, 3429, 4851, 3374, 0.25, 0.88 } },
        { { 0.000, 0.039, 4123, 6034, 4080, 0.37, 0.83 }, { 0.061, 0.057, 3478, 5090, 3579, 0.41, 0.83 }, { 0.154, 0.039, 3546, 5189, 3812, 0.35, 0.93 },
          { 0.234, 0.055, 3213, 4701, 3669, 0.41, 0.96 }, { 0.327, 0.058, 2966, 4341, 3407, 0.33, 0.75 }, { 0.404, 0.041, 2727, 3991, 2686, 0.31, 0.79 } },
        { { 0.000, 0.048, 3297, 4583, 3753, 0.42, 0.91 }, { 0.122, 0.033, 3420, 4755, 3940, 0.41, 1.00 } },
    };
    if (which < 1 || which > 3)
        return {};
    static const double overtones[] = { 1.0, 0.45, 0.22, 0.10 }, rasps[] = { 0.25, 0.45, 0.18 }, breaths[] = { 0.10, 0.12, 0.10 };
    const std::vector<Peep> &peeps = says[which - 1];
    const int rate = kParallelShelfSqueakRate, n = int((peeps.back().at + peeps.back().secs + 0.10) * rate);
    const double tau = 6.283185307179586, rasp = rasps[which - 1], breath = breaths[which - 1];
    quint32 seed = 0x51ED27u + quint32(which);
    auto rnd = [&seed] { seed = seed * 1664525u + 1013904223u; return double((seed >> 8) & 0xffff) / 65536.0; };
    auto bell = [&rnd] { double v = -6.0; for (int k = 0; k < 12; ++k) v += rnd(); return v; };          // (mostly near nought, now and then further off)
    std::vector<double> dry(size_t(n), 0.0);
    for (const Peep &p : peeps) {
        const int from = int(p.at * rate), m = int(p.secs * rate);
        const double flutter = 70.0 + 40.0 * rnd(), breaks = 0.55 + 0.25 * rnd();
        double turn = 0.0, waver = 0.0, shake = 0.0, a = 0.0, b = 0.0;
        for (int i = 0; i < m && from + i < n; ++i) {
            const double u = double(i) / m, t = double(i) / rate, trem = std::sin(tau * flutter * t);
            double hz = u < p.bend ? p.from + (p.top - p.from) * std::sin(u / p.bend * tau / 4) : p.top + (p.to - p.top) * std::pow((u - p.bend) / (1.0 - p.bend), 1.6);
            waver += (bell() - waver) * 0.05;
            shake += (bell() - shake) * 0.03;
            hz *= 1.0 + 0.05 * rasp * waver + 0.006 * trem;
            turn += tau * hz / rate;
            double v = 0.0;
            for (int k = 0; k < 4; ++k)
                if ((k + 1) * hz < 19000.0) v += overtones[k] * std::sin((k + 1) * turn + 0.7 * k);
            if (u > breaks) v += 0.55 * rasp * std::sin(0.5 * turn) + 0.35 * rasp * std::sin(1.5 * turn);
            v *= 1.0 + rasp * (0.9 * shake + 0.30 * trem);
            a += (bell() - a) * 0.75; b += (a - b) * 0.35;
            v += breath * (a - b);
            const double swell = std::min(1.0, t / 0.004) * std::pow(std::min(1.0, (p.secs - t) / (0.30 * p.secs)), 1.3) * (0.75 + 0.25 * std::sin(tau / 2 * u));
            dry[size_t(from + i)] += p.loud * std::tanh(1.5 * v * swell);
        }
    }
    std::vector<double> out = dry;
    static const double walls[][2] = { { 0.007, 0.16 }, { 0.013, 0.12 }, { 0.023, 0.09 }, { 0.037, 0.06 }, { 0.053, 0.04 } };
    for (const auto &w : walls) {
        double dull = 0.0;
        for (int k = int(w[0] * rate), i = k; i < n; ++i) { dull += (dry[size_t(i - k)] - dull) * 0.45; out[size_t(i)] += w[1] * dull; }
    }
    double top = 1e-9;                                         // as high as it goes without being cut off: so short a sound is heard as less than it is
    for (double x : out) top = std::max(top, std::fabs(x));
    for (double &x : out) x *= 0.92 / top;
    return out;
}

// The same sound, so much quieter.
inline QByteArray parallelShelfQuieter(QByteArray pcm, double level)
{
    for (qsizetype i = 0; i + 1 < pcm.size(); i += 2) {
        const qint16 s = qint16(std::lround(level * qint16(quint16(uchar(pcm[i])) | quint16(uchar(pcm[i + 1]) << 8))));
        pcm[i] = char(s & 0xff);
        pcm[i + 1] = char((s >> 8) & 0xff);
    }
    return pcm;
}

// How loud the cat is: her lines, whichever voice says them, and her purr, meow, trill and chirrup.
constexpr double kParallelShelfCatTalk = 0.7, kParallelShelfCat = 0.5;
// How loud everything else is: a share of what each sound has by itself, so that they keep their balance.
constexpr double kParallelShelfRoom = 0.7;

// One of the room's sounds as a WAV file's bytes. level: for the footsteps, the dart, the mouse, the bell and the cat, where the player cannot turn them down.
inline QByteArray parallelShelfSoundBytes(const QString &name, double level = 1.0)
{
    int recorded = 0;
    const QByteArray voice = parallelShelfCatVoice(name, &recorded);       // her voice is a recording
    if (!voice.isEmpty())
        return parallelShelfWav(level < 1.0 ? parallelShelfQuieter(voice, level) : voice, recorded);
    const int rate = 22050;
    QByteArray pcm;
    auto put = [&pcm](double v) {
        if (v > 1.0) v = 1.0;
        if (v < -1.0) v = -1.0;
        const qint16 s = qint16(std::lround(v * 32000.0));
        pcm.append(char(s & 0xff));
        pcm.append(char((s >> 8) & 0xff));
    };
    const double tau = 6.283185307179586;
    if (name == QLatin1String("chime") || name == QLatin1String("hatch")) {
        // Two notes of a small bell, the second a fourth above the first. At the hatch its wooden lid falls to before them:
        // two dull knocks, the second the lid settling.
        const bool lid = name == QLatin1String("hatch");
        const double ring = lid ? 0.30 : 0.0;
        const int n = int(rate * (1.25 + ring));
        auto knock = [tau](double u, double hz) {
            if (u < 0.0) return 0.0;
            const double rise = 1.0 - std::exp(-u * 700.0);
            return rise * (0.55 * std::sin(tau * hz * u) * std::exp(-u * 34.0) + 0.30 * std::sin(tau * hz * 2.31 * u) * std::exp(-u * 48.0)
                           + 0.22 * std::sin(tau * hz * 4.07 * u) * std::exp(-u * 75.0) + 0.12 * std::sin(tau * hz * 7.3 * u) * std::exp(-u * 130.0));
        };
        for (int i = 0; i < n; ++i) {
            const double t = double(i) / rate;
            double v = 0.0;
            auto bell = [&](double at, double hz) {
                if (t < at) return 0.0;
                const double u = t - at;
                const double env = std::exp(-u * 4.6) * (1.0 - std::exp(-u * 900.0));
                return env * (0.60 * std::sin(tau * hz * u) + 0.26 * std::sin(tau * hz * 2.76 * u) * std::exp(-u * 9.0)
                              + 0.14 * std::sin(tau * hz * 5.40 * u) * std::exp(-u * 16.0));
            };
            v += 0.50 * bell(ring, 1318.5);
            v += 0.50 * bell(ring + 0.18, 1760.0);
            if (lid) v += 0.62 * knock(t, 236.0) + 0.30 * knock(t - 0.105, 268.0);
            put(v * 1.25 * level);
        }
    } else if (name.startsWith(QLatin1String("step"))) {
        // Six of them, three of each foot (left first), picked for being alike and yet not the same.
        static const quint32 takes[] = { 42, 103, 56, 95, 122, 207 };
        const int which = name.mid(4).toInt();
        if (which < 1 || which > 6)
            return QByteArray();
        for (double v : parallelShelfFootstep(takes[which - 1], which % 2 == 1))
            put(v * level);
    } else if (name == QLatin1String("dart")) {
        for (double v : parallelShelfDart())
            put(v * level);
    } else if (name.startsWith(QLatin1String("squeak"))) {
        const std::vector<double> squeak = parallelShelfSqueak(name.mid(6).toInt());
        if (squeak.empty())
            return QByteArray();
        for (double v : squeak)
            put(v * level);
        return parallelShelfWav(pcm, kParallelShelfSqueakRate);
    } else if (name == QLatin1String("notes-up") || name == QLatin1String("notes-down")) {
        for (double v : parallelShelfNotes(name == QLatin1String("notes-up")))
            put(v * level);
    } else if (name == QLatin1String("party")) {
        for (double v : parallelShelfPartyMusic(rate))
            put(v * level);
    } else {
        return QByteArray();
    }
    return parallelShelfWav(pcm, rate);
}

// The room says which foot: "step1" and "step3" the left one, "step2" and "step4" the right. Which of the
// three of that foot is played changes every time.
inline QString parallelShelfNextStep(const QString &name)
{
    static int before[2] = { -1, -1 };
    const int foot = (name.mid(4).toInt() + 1) % 2;
    int one = QRandomGenerator::global()->bounded(3);
    if (one == before[foot])
        one = (one + 1 + QRandomGenerator::global()->bounded(2)) % 3;
    before[foot] = one;
    return QStringLiteral("step%1").arg(1 + 2 * one + foot);
}

// Not more often than this: the room asks once per event.
inline bool parallelShelfSoundTooSoon(QElapsedTimer &last, qint64 ms)
{
    if (last.isValid() && last.elapsed() < ms)
        return true;
    last.start();
    return false;
}

// The party's music, on or off. The room asks for it again every few seconds for as long as the party lasts, and
// without that it ends by itself. It is soft, and a quarter of that while Bagira talks. (Elsewhere than on a Mac a
// program plays it from a file, and cannot be turned down in between: there it is as soft all the time.)
constexpr double kParallelShelfMusic = 0.083 * kParallelShelfRoom, kParallelShelfMusicLow = 0.021 * kParallelShelfRoom, kParallelShelfMusicSeconds = 20.0;
#ifndef __APPLE__
inline bool parallelShelfPartyFile(bool on, const QString &tool, const QString &path, QString *errOut)
{
    static qint64 pid = 0;
    static QElapsedTimer at;
#ifndef Q_OS_WIN
    const bool playing = pid > 1 && at.isValid() && at.elapsed() < 40000 && ::kill(pid_t(pid), 0) == 0;
    if (!on) {
        if (playing)
            ::kill(pid_t(pid), SIGTERM);
        pid = 0;
        return true;
    }
    if (playing)
        return true;
#endif
    if (!on)
        return true;
    if (!QFileInfo::exists(path)) {
        const QByteArray once = parallelShelfSoundBytes(QStringLiteral("party"), 1.6 * kParallelShelfMusicLow).mid(44);
        QFile f(path);
        const QByteArray wav = parallelShelfWav(once + once, 22050);
        if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate) || f.write(wav) != wav.size()) {
            if (errOut) *errOut = QStringLiteral("The sound could not be written.");
            return false;
        }
    }
    QProcess proc;
    proc.setProgram(tool);
    proc.setArguments({ path });
    proc.setStandardOutputFile(QProcess::nullDevice());
    proc.setStandardErrorFile(QProcess::nullDevice());
    if (!proc.startDetached(&pid)) {
        if (errOut) *errOut = QStringLiteral("The player did not start.");
        return false;
    }
    at.start();
    return true;
}
#endif

// Plays one of the room's own sounds: "chime", "hatch" (a book has come), "dart", "squeak1" to "squeak3" (the mouse), "notes-up" and "notes-down" (the privacy switch), "party" and "party-off" (its music), "purr", "meow", "trill", "chirrup", and "step1" to "step4" (your own footsteps). dir: this core's own folder, where the sound's file is kept.
inline bool parallelShelfPlaySound(const QString &name, const QString &dir, QString *errOut = nullptr)
{
    auto fail = [errOut](const QString &why) { if (errOut) *errOut = why; return false; };
    static const QStringList known = { QStringLiteral("chime"), QStringLiteral("purr"), QStringLiteral("meow"),
                                       QStringLiteral("trill"), QStringLiteral("chirrup"), QStringLiteral("step1"),
                                       QStringLiteral("step2"), QStringLiteral("step3"), QStringLiteral("step4"),
                                       QStringLiteral("dart"), QStringLiteral("notes-up"), QStringLiteral("notes-down"),
                                       QStringLiteral("squeak1"), QStringLiteral("squeak2"), QStringLiteral("squeak3"),
                                       QStringLiteral("party"), QStringLiteral("party-off"), QStringLiteral("hatch") };
    if (!known.contains(name))
        return fail(QStringLiteral("There is no such sound."));
    // (Footsteps keep their own time: two a second at a walk, and they must not push her voice or the chime out.)
    const bool step = name.startsWith(QLatin1String("step"));
    const bool dart = name == QLatin1String("dart"), notes = name.startsWith(QLatin1String("notes")), party = name.startsWith(QLatin1String("party")), mouse = name.startsWith(QLatin1String("squeak"));
    const bool hatch = name == QLatin1String("hatch"), cat = !step && !dart && !notes && !party && !mouse && !hatch && name != QLatin1String("chime");
    static QElapsedTimer last, lastStep, lastDart, lastNotes, lastMouse, lastHatch;
    if (!party && parallelShelfSoundTooSoon(step ? lastStep : dart ? lastDart : notes ? lastNotes : mouse ? lastMouse : hatch ? lastHatch : last, step ? 170 : 250))
        return fail(QStringLiteral("Asked too soon after the last time."));
    const QString take = step ? parallelShelfNextStep(name) : name;
#ifdef __APPLE__
    Q_UNUSED(dir);
    if (party) {
        ParallelShelfPlayer::one().music(name == QLatin1String("party") ? kParallelShelfMusicSeconds : 0.0,
                                         [] { return parallelShelfSoundBytes(QStringLiteral("party")).mid(44); }, 22050,
                                         kParallelShelfMusic, kParallelShelfMusicLow);
        return true;
    }
    // (made once per run, like the files below)
    static QHash<QString, QByteArray> kept;
    auto it = kept.constFind(take);
    if (it == kept.constEnd())
        it = kept.insert(take, parallelShelfSoundBytes(take));
    const QByteArray &wav = it.value();
    if (wav.size() <= 44)
        return fail(QStringLiteral("There is no such sound."));
    const auto *head = reinterpret_cast<const unsigned char *>(wav.constData());
    const int rate = int(head[24]) | (int(head[25]) << 8) | (int(head[26]) << 16);
    // (no two steps, no two darts and no two squeaks quite alike: a little quicker or slower, a little lighter or heavier)
    const double pace = step || dart || mouse ? 0.97 + 0.07 * QRandomGenerator::global()->generateDouble() : 1.0;
    const double loud = cat ? kParallelShelfCat : kParallelShelfRoom * (step || dart ? 0.031 + 0.010 * QRandomGenerator::global()->generateDouble() : notes ? 0.05 : 0.75);
    if (!ParallelShelfPlayer::one().play(wav.mid(44), int(rate * pace), loud))
        return fail(QStringLiteral("The sound could not be played."));
    return true;
#else
    if (dir.isEmpty())
        return fail(QStringLiteral("There is nowhere to keep the sound."));
    const QString tool = parallelShelfSoundTool({ QStringLiteral("/usr/bin/paplay"), QStringLiteral("/usr/bin/pw-play"),
                                                  QStringLiteral("/usr/bin/aplay") });
    if (tool.isEmpty())
        return fail(QStringLiteral("Sound cannot be played on this machine."));
    QDir().mkpath(dir);
    if (party)
        return parallelShelfPartyFile(name == QLatin1String("party"), tool, QDir(dir).filePath(QStringLiteral("room-party-2.wav")), errOut);
    // (the file's name carries the making's version: a sound remade to the same length must still be written anew)
    const QString path = QDir(dir).filePath(QStringLiteral("room-") + take + QStringLiteral("-6.wav"));
    // (made once per run: a footstep comes twice a second, and working one out again each time holds up the core)
    static QStringList made;
    const QFileInfo have(path);
    if (!have.isFile() || !made.contains(path)) {
        const QByteArray bytes = parallelShelfSoundBytes(take, cat ? kParallelShelfCat / 0.75 : kParallelShelfRoom * (notes ? 0.067 : step || dart ? 0.048 : 1.0));            // (as far below the chime as on a Mac)
        if (have.size() != bytes.size()) {
            QFile f(path);
            if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate) || f.write(bytes) != bytes.size())
                return fail(QStringLiteral("The sound could not be written."));
        }
        if (!made.contains(path))
            made.append(path);
    }
    QStringList args;
    if (tool.endsWith(QLatin1String("aplay")) && !tool.endsWith(QLatin1String("paplay")))
        args << QStringLiteral("-q");
    args << path;
    QProcess proc;
    proc.setProgram(tool);
    proc.setArguments(args);
    proc.setStandardOutputFile(QProcess::nullDevice());
    proc.setStandardErrorFile(QProcess::nullDevice());
    if (!proc.startDetached())
        return fail(QStringLiteral("The player did not start."));
    return true;
#endif
}

// The voice this core started last, and when (a line takes a quarter of a minute at most: after that the
// number may be some other program's, and is let be).
struct ParallelShelfVoice { qint64 pid = 0; QElapsedTimer at; };
inline ParallelShelfVoice &parallelShelfVoice() { static ParallelShelfVoice v; return v; }

// Whether that voice is still talking. Asks the system about the process and returns at once: the room
// keeps a written line up until its voice has finished, whatever voice and speed the system has.
inline bool parallelShelfSpeaking()
{
#ifdef __APPLE__
    if (ParallelShelfPlayer::one().saying())
        return true;                                                     // (a recorded line)
#endif
#ifndef Q_OS_WIN
    ParallelShelfVoice &v = parallelShelfVoice();
    if (v.pid > 1 && v.at.isValid() && v.at.elapsed() < 40000 && ::kill(pid_t(v.pid), 0) == 0)
        return true;
    v.pid = 0;
#endif
    return false;
}

// What the voice is given: words and their marks, never anything it could take for an option.
inline QString parallelShelfSpokenWords(const QString &text)
{
    QString words;
    words.reserve(text.size());
    for (const QChar c : text) {
        if (c.isLetterOrNumber() || c == QLatin1Char(' ') || QStringLiteral(".,;:!?'-").contains(c))
            words.append(c);
        else if (c.isSpace())
            words.append(QLatin1Char(' '));
    }
    words = words.simplified().left(360).trimmed();
    while (words.startsWith(QLatin1Char('-')))
        words = words.mid(1).trimmed();
    return words;
}

// Whatever is being said, in either way, stops.
inline void parallelShelfHush()
{
    ParallelShelfVoice &voice = parallelShelfVoice();
#ifndef Q_OS_WIN
    if (voice.pid > 1 && voice.at.isValid() && voice.at.elapsed() < 40000)
        ::kill(pid_t(voice.pid), SIGTERM);
#endif
    voice.pid = 0;
#ifdef __APPLE__
    ParallelShelfPlayer::one().talking(0);
    ParallelShelfPlayer::one().hush();
#endif
}

// Says a recorded line (recorded_voice.h): on a Mac through the core's own player, elsewhere through the system's, from a
// file in `dir`. As with speak(), it takes the place of whatever was being said.
inline bool parallelShelfSayRecorded(const QByteArray &pcm, int rate, const QString &dir, QString *errOut = nullptr)
{
    auto fail = [errOut](const QString &why) { if (errOut) *errOut = why; return false; };
    static QElapsedTimer last;
    if (parallelShelfSoundTooSoon(last, 150))
        return fail(QStringLiteral("Asked too soon after the last time."));
    parallelShelfHush();
#ifdef __APPLE__
    Q_UNUSED(dir);
    ParallelShelfPlayer::one().say(pcm, rate, kParallelShelfCatTalk);
    return true;
#else
    const QString tool = parallelShelfSoundTool({ QStringLiteral("/usr/bin/paplay"), QStringLiteral("/usr/bin/pw-play"),
                                                  QStringLiteral("/usr/bin/aplay") });
    if (tool.isEmpty())
        return fail(QStringLiteral("Sound cannot be played on this machine."));
    if (dir.isEmpty() || !QDir().mkpath(dir))
        return fail(QStringLiteral("There is nowhere to keep the sound."));
    const QString path = QDir(dir).filePath(QStringLiteral("room-line.wav"));
    QFile::remove(path);                                                 // (one that is still being read keeps its own)
    QFile f(path);
    const QByteArray wav = parallelShelfWav(parallelShelfQuieter(pcm, kParallelShelfCatTalk), rate);
    if (!f.open(QIODevice::WriteOnly) || f.write(wav) != wav.size())
        return fail(QStringLiteral("The sound could not be written."));
    f.close();
    QProcess proc;
    proc.setProgram(tool);
    proc.setArguments({ path });
    proc.setStandardOutputFile(QProcess::nullDevice());
    proc.setStandardErrorFile(QProcess::nullDevice());
    qint64 pid = 0;
    if (!proc.startDetached(&pid))
        return fail(QStringLiteral("The player did not start."));
    parallelShelfVoice().pid = pid;
    parallelShelfVoice().at.start();
    return true;
#endif
}

// Says a few sentences aloud in the system's own voice. Only one voice at a time: whatever was still
// being said is cut off first, so two lines never talk over each other. Empty text only stops it.
// The Mac's voice has no volume of its own: it writes the line to a file in `dir`, and the core's player plays that while
// it is being written. Where nothing comes out of that, the next lines are said straight away, as loud as the system has it.
inline bool parallelShelfSpeak(const QString &text, const QString &dir, QString *errOut = nullptr)
{
    auto fail = [errOut](const QString &why) { if (errOut) *errOut = why; return false; };
    const QString words = parallelShelfSpokenWords(text);
    ParallelShelfVoice &voice = parallelShelfVoice();
    if (words.isEmpty()) {
        if (text.trimmed().isEmpty()) { parallelShelfHush(); return true; }
        return fail(QStringLiteral("There is nothing to say."));
    }
    static QElapsedTimer last;
    if (parallelShelfSoundTooSoon(last, 150))
        return fail(QStringLiteral("Asked too soon after the last time."));
    QStringList args;
#ifdef __APPLE__
    const QString tool = parallelShelfSoundTool({ QStringLiteral("/usr/bin/say") });
    static std::atomic<bool> toFile{ true };
    static int turn = 0;
    const bool file = toFile && !dir.isEmpty() && QDir().mkpath(dir);
    const QString path = QDir(dir).filePath(QStringLiteral("room-said-%1.wav").arg(++turn));
    args << QStringLiteral("-r") << QStringLiteral("190");
    if (file) {
        QFile::remove(path);
        args << QStringLiteral("-o") << path << QStringLiteral("--file-format=WAVE") << QStringLiteral("--data-format=LEI16@22050");
    }
    args << words;
#else
    Q_UNUSED(dir);
    const QString tool = parallelShelfSoundTool({ QStringLiteral("/usr/bin/spd-say"), QStringLiteral("/usr/bin/espeak-ng"),
                                                  QStringLiteral("/usr/bin/espeak") });
    if (tool.endsWith(QLatin1String("spd-say")))
        args << QStringLiteral("--wait") << QStringLiteral("-i") << QStringLiteral("-20");     // until it is said, as the others do
    else
        args << QStringLiteral("-a") << QString::number(int(100 * kParallelShelfCatTalk));
    args << words;
#endif
    if (tool.isEmpty())
        return fail(QStringLiteral("Nothing on this machine can speak."));
    parallelShelfHush();
    QProcess proc;
    proc.setProgram(tool);
    proc.setArguments(args);
    proc.setStandardOutputFile(QProcess::nullDevice());
    proc.setStandardErrorFile(QProcess::nullDevice());
    qint64 pid = 0;
    if (!proc.startDetached(&pid))
        return fail(QStringLiteral("The voice did not start."));
    voice.pid = pid;
    voice.at.start();
#ifdef __APPLE__
    if (file)
        ParallelShelfPlayer::one().sayFile(path, pid, kParallelShelfCatTalk, [](bool any) { if (!any) toFile = false; });
    else
        ParallelShelfPlayer::one().talking(pid);                        // (the party's music goes down for her)
#endif
    return true;
}
