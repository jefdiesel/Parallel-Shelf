// What the room's sounds add up to (core/src/sound_player.h, core/src/sound.h). Makes no sound: it reads the stream.
#include "sound.h"

#include <QSet>

#include <cstdio>
#include <cstdlib>

#define CHECK(c) do { if (!(c)) { std::fprintf(stderr, "sound_player: failed at line %d: %s\n", __LINE__, #c); std::exit(1); } } while (0)

static QByteArray tone(int rate, double hz, double seconds, double level)
{
    QByteArray pcm;
    for (int i = 0; i < int(rate * seconds); ++i) {
        const qint16 s = qint16(std::lround(32000.0 * level * std::sin(6.283185307179586 * hz * i / rate)));
        pcm.append(char(s & 0xff));
        pcm.append(char((s >> 8) & 0xff));
    }
    return pcm;
}

int main()
{
    std::vector<qint16> out(48000);

    // Nothing in it: silence, and it says so.
    ParallelShelfMixer m;
    CHECK(m.silent());
    m.fill(out.data(), 960, 48000);
    for (int i = 0; i < 960; ++i) CHECK(out[size_t(i)] == 0);

    // A tone comes out as the same tone at the speakers' own rate, as loud as asked, and ends when it ends.
    for (int rate : { 22050, 24000, 48000 }) {
        CHECK(m.add(tone(rate, 1000.0, 0.5, 1.0), rate, 0.5));
        m.fill(out.data(), 48000, 48000);
        CHECK(m.silent());
        double worst = 0.0;
        for (int i = 100; i < 23800; ++i)
            worst = std::max(worst, std::fabs(out[size_t(i)] - 16000.0 * std::sin(6.283185307179586 * 1000.0 * i / 48000.0)));
        CHECK(worst < 160.0);                                    // within one part in a hundred
        for (int i = 24010; i < 48000; ++i) CHECK(out[size_t(i)] == 0);
    }

    // Asked for in small pieces it is the same stream.
    std::vector<qint16> pieces(48000);
    CHECK(m.add(tone(22050, 440.0, 0.3, 0.8), 22050, 0.75));
    m.fill(out.data(), 48000, 48000);
    CHECK(m.add(tone(22050, 440.0, 0.3, 0.8), 22050, 0.75));
    for (int i = 0; i < 48000; i += 960) m.fill(pieces.data() + i, 960, 48000);
    CHECK(out == pieces);

    // Loud ones together are held at the edge and do not wrap round it.
    const QByteArray full(2000, char(0x7f));                     // 0x7f7f, near the top
    for (int i = 0; i < 4; ++i) CHECK(m.add(full, 48000, 1.0));
    m.fill(out.data(), 900, 48000);
    for (int i = 2; i < 900; ++i) CHECK(out[size_t(i)] == 32767);
    m.clear();
    CHECK(m.silent());

    // No more than so many at once, and nothing that is no sound.
    for (size_t i = 0; i < ParallelShelfMixer::kMost; ++i) CHECK(m.add(full, 48000, 0.1));
    CHECK(!m.add(full, 48000, 0.1));
    m.clear();
    CHECK(!m.add(QByteArray(), 48000, 1.0));
    CHECK(!m.add(full, 0, 1.0));

    // Every sound of the room is there, with its rate where the player reads it, and can be heard.
    for (const char *name : { "chime", "hatch", "purr", "meow", "trill", "chirrup", "step1", "step2", "step3", "step4", "step5", "step6", "dart", "squeak1", "squeak2", "squeak3", "notes-up", "notes-down", "party" }) {
        const QByteArray wav = parallelShelfSoundBytes(QString::fromLatin1(name));
        CHECK(wav.size() > 44);
        const auto *head = reinterpret_cast<const unsigned char *>(wav.constData());
        const int rate = int(head[24]) | (int(head[25]) << 8) | (int(head[26]) << 16);
        CHECK(rate == 22050 || rate == 24000 || rate == kParallelShelfSqueakRate);
        CHECK(m.add(wav.mid(44), rate, 1.0));
        int peak = 0;
        while (!m.silent()) {
            m.fill(out.data(), 4800, 48000);
            for (int i = 0; i < 4800; ++i) peak = std::max(peak, std::abs(int(out[size_t(i)])));
        }
        CHECK(peak > 3000 && peak < 32767);
    }
    // The dart is short, and neither it nor the mouse nor the notes nor the music are cut off at the top.
    for (int k = 1; k <= 3; ++k) { CHECK(!parallelShelfSqueak(k).empty()); for (double v : parallelShelfSqueak(k)) CHECK(std::fabs(v) < 1.0); }
    CHECK(parallelShelfSqueak(0).empty() && parallelShelfSoundBytes("squeak4").isEmpty());
    CHECK(parallelShelfSoundBytes("dart").size() < 22050 * 2 / 5);
    for (double v : parallelShelfDart()) CHECK(std::fabs(v) < 1.0);
    for (double v : parallelShelfNotes(true)) CHECK(std::fabs(v) < 1.0);
    for (double v : parallelShelfPartyMusic()) CHECK(std::fabs(v) < 1.0);

    // The party's music: soft, softer while somebody talks or something loud sounds, on for as long as it is asked
    // for and no longer, gone in a third of a second, and round without a gap.
    {
        ParallelShelfMixer p;
        p.setMusic(tone(48000, 500.0, 0.75, 1.0), 48000, 0.08, 0.02);
        const auto peak = [&](double seconds) {                  // how loud the last tenth of the next so many seconds is
            int top = 0;
            for (int i = 0, n = int(seconds * 50); i < n; ++i) {
                p.fill(out.data(), 960, 48000);
                if (i >= n - 5) for (int k = 0; k < 960; ++k) top = std::max(top, std::abs(int(out[size_t(k)])));
            }
            return top;
        };
        CHECK(p.silent());
        CHECK(peak(0.2) == 0);
        p.music(20.0);
        CHECK(!p.silent());
        CHECK(peak(0.2) < 1000);                                 // it comes in slowly
        CHECK(std::abs(peak(1.5) - 2560) < 30);
        p.talking(true);
        CHECK(std::abs(peak(0.5) - 640) < 20);
        p.talking(false);
        CHECK(std::abs(peak(1.5) - 2560) < 30);
        for (int i = 0; i < 50; ++i) {                           // (over where it goes round, too)
            p.fill(out.data(), 960, 48000);
            for (int k = 1; k < 960; ++k) CHECK(std::abs(out[size_t(k)] - out[size_t(k - 1)]) < 200);
        }
        CHECK(p.add(QByteArray(48000 * 2, char(0)), 48000, 0.75));
        CHECK(std::abs(peak(0.5) - 640) < 20);                   // a meow goes over it
        CHECK(peak(2.0) > 2500);
        p.music(0.0);
        CHECK(peak(0.4) == 0 && p.silent());                     // off is off
        p.music(2.0);
        CHECK(peak(1.9) > 2500);
        CHECK(peak(0.5) == 0 && p.silent());                     // nobody asked again
    }
    CHECK(parallelShelfSoundBytes("step0").isEmpty() && parallelShelfSoundBytes("step7").isEmpty());

    // The foot the room asks for, never the same step of it twice running, and each of its three now and then.
    QStringList heard;
    for (int i = 0; i < 400; ++i) {
        const int foot = i % 4 + 1;
        const QString take = parallelShelfNextStep(QStringLiteral("step%1").arg(foot));
        CHECK(take.mid(4).toInt() % 2 == foot % 2);
        CHECK(i < 2 || heard[i - 2] != take);
        heard << take;
    }
    CHECK(QSet<QString>(heard.begin(), heard.end()).size() == 6);
    // A recorded line: one at a time, told while it lasts, the music low under it; hushed, it is gone in a hundredth of a second, without a click.
    {
        ParallelShelfMixer v;
        CHECK(!v.saying());
        v.say(tone(24000, 500.0, 0.5, 0.5), 24000, 1.0);
        CHECK(v.saying() && !v.silent());
        v.fill(out.data(), 12000, 48000);
        CHECK(v.saying());
        v.say(tone(24000, 250.0, 0.5, 0.5), 24000, 1.0);             // (in the place of the first, from its beginning)
        v.fill(out.data(), 23990, 48000);
        CHECK(v.saying());
        for (int i = 100; i < 23000; ++i) CHECK(std::fabs(out[size_t(i)] - 16000.0 * std::sin(6.283185307179586 * 250.0 * i / 48000.0)) < 160.0);
        v.fill(out.data(), 960, 48000);
        CHECK(!v.saying() && v.silent());
        v.say(tone(24000, 250.0, 0.5, 0.5), 24000, 1.0);
        v.fill(out.data(), 960, 48000);
        const int last = out[959];
        v.hush();
        CHECK(!v.saying() && !v.silent());
        v.fill(out.data(), 960, 48000);
        int jump = std::abs(out[0] - last);
        for (int i = 1; i < 960; ++i) jump = std::max(jump, std::abs(out[size_t(i)] - out[size_t(i - 1)]));
        CHECK(jump < 700 && out[600] == 0 && v.silent());
        v.setMusic(tone(22050, 100.0, 1.0, 1.0), 22050, 0.4, 0.1); v.music(10.0);
        v.fill(out.data(), 48000, 48000);
        v.say(QByteArray(48000, '\0'), 24000, 1.0);
        v.fill(out.data(), 40000, 48000);
        int top = 0; for (int i = 30000; i < 40000; ++i) top = std::max(top, std::abs(int(out[size_t(i)])));
        CHECK(top > 2500 && top < 3600);
    }

    // A line that is still being made: played as it comes, it waits where it runs dry and goes on; whole, it is the same as at once.
    {
        ParallelShelfMixer v;
        const QByteArray all = tone(22050, 500.0, 0.6, 0.5);
        v.say(QByteArray(), 22050, 0.7, true);
        CHECK(v.saying() && !v.silent());
        v.fill(out.data(), 960, 48000);
        for (int i = 0; i < 960; ++i) CHECK(out[size_t(i)] == 0);
        v.sayMore(all.left(10000), false);
        v.sayMore(all.mid(10000), true);
        v.fill(out.data(), 24000, 48000);
        v.say(all, 22050, 0.7);
        v.fill(pieces.data(), 24000, 48000);
        CHECK(std::equal(out.begin(), out.begin() + 24000, pieces.begin()));
        v.say(all.left(4410), 22050, 0.7, true);                 // a tenth of a second, and then nothing for a while
        v.fill(out.data(), 9600, 48000);
        CHECK(v.saying() && out[9000] == 0);
        v.sayMore(all.mid(4410), true);
        v.fill(out.data(), 24000, 48000);
        CHECK(v.saying());
        v.fill(out.data(), 960, 48000);
        CHECK(!v.saying() && v.silent());
        v.say(QByteArray(), 22050, 0.7, true);
        v.hush();
        v.sayMore(all, false);                                   // (too late: she was hushed)
        CHECK(!v.saying() && v.silent());
    }
    // Where the sound begins in a file: behind whatever else is in front of it, and not known before that has been written.
    {
        int rate = 0;
        const QByteArray plain = parallelShelfWav(tone(24000, 500.0, 0.1, 0.5), 24000);
        CHECK(parallelShelfWavStart(plain, &rate) == 44 && rate == 24000);
        const QByteArray filled = plain.left(36) + QByteArray("FLLR\x0a\0\0\0", 8) + QByteArray(10, '\0') + plain.mid(36);
        CHECK(parallelShelfWavStart(filled, &rate) == 62);
        CHECK(parallelShelfWavStart(filled.left(60), &rate) == 0 && parallelShelfWavStart(QByteArray(), &rate) == 0);
        QByteArray two = plain; two[22] = 2;
        CHECK(parallelShelfWavStart(two, &rate) == 0);
    }
    // The hatch: the lid first and the same two notes after it, and nothing cut off at the top. The cat's own sounds can be made quieter.
    {
        const QByteArray chime = parallelShelfSoundBytes("chime").mid(44), hatch = parallelShelfSoundBytes("hatch").mid(44);
        CHECK(hatch.size() > chime.size() + 12000);
        const auto top = [](const QByteArray &pcm) { int t = 0; for (qsizetype i = 0; i + 1 < pcm.size(); i += 2) t = std::max(t, std::abs(int(qint16(quint16(uchar(pcm[i])) | quint16(uchar(pcm[i + 1]) << 8))))); return t; };
        CHECK(top(hatch.left(8000)) > 8000 && top(hatch) < 32000);
        for (const char *name : { "chime", "hatch", "squeak1", "dart", "step1", "notes-up", "party" })
            CHECK(std::abs(top(parallelShelfSoundBytes(name, 0.5).mid(44)) * 2 - top(parallelShelfSoundBytes(name).mid(44))) < 4);
        CHECK(std::abs(top(parallelShelfSoundBytes("meow", 0.5).mid(44)) * 2 - top(parallelShelfSoundBytes("meow").mid(44))) < 4);
    }
    std::puts("sound_player: ok");
    return 0;
}
