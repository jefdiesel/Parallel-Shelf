#pragma once

#include <QByteArray>
#include <QFile>
#include <QString>

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <utility>
#include <vector>

// Several short sounds at once, and one piece of music under them that goes round and round, added up into one stream. No sound card in here: tests/sound_player.cpp
// reads what comes out.
class ParallelShelfMixer
{
public:
    static constexpr size_t kMost = 12;      // sounding at the same time; what comes on top of that is left out

    // pcm: sixteen bit, one channel, low byte first.
    bool add(const QByteArray &pcm, int rate, double gain)
    {
        if (m_voices.size() >= kMost || pcm.size() < 4 || rate < 8000 || rate > 96000)
            return false;
        m_voices.push_back(Voice{ pcm, double(rate), 0.0, gain });
        return true;
    }

    // The music: what it is, how loud it plays, and how low it goes while somebody talks (or something else loud sounds).
    void setMusic(const QByteArray &pcm, int rate, double loud, double low)
    {
        m_music = Voice{ pcm, double(rate), 0.0, 0.0 };
        m_loud = loud;
        m_low = low;
    }
    bool hasMusic() const { return m_music.pcm.size() >= 4; }
    // It plays on for this long, unless it is asked for again: whoever wanted it may be gone without a word. 0 ends it.
    void music(double seconds) { m_left = seconds; }
    void talking(bool on) { m_talk = on; }

    // A recorded line. One at a time: a new one takes the place of the last. hush() ends it, over a hundredth of a second.
    // more: the rest of it is still being made and comes with sayMore(), the last of it with `last`. Until then it waits where it has got to.
    void say(const QByteArray &pcm, int rate, double gain, bool more = false) { m_line = Voice{ pcm, double(rate), 0.0, gain }; m_hush = false; m_more = more; }
    void sayMore(const QByteArray &pcm, bool last) { if (m_more) { m_line.pcm += pcm; m_more = !last; } }
    void hush() { m_hush = true; m_more = false; }
    bool saying() const { return !m_hush && (m_more || m_line.at < double(m_line.pcm.size() / 2)); }

    bool silent() const { return m_voices.empty() && m_line.pcm.isEmpty() && !m_more && (!hasMusic() || (m_left <= 0.0 && m_music.gain <= 0.0)); }
    void clear() { m_voices.clear(); m_line.pcm.clear(); m_more = false; m_left = 0.0; m_music.gain = 0.0; }

    // The next `frames` of all of them, at `outRate`. Whatever has come to its end is let go.
    void fill(qint16 *out, int frames, int outRate)
    {
        std::vector<double> sum(size_t(frames), 0.0);
        if (hasMusic() && (m_left > 0.0 || m_music.gain > 0.0)) {
            const bool under = m_talk || saying() || std::any_of(m_voices.begin(), m_voices.end(), [](const Voice &v) { return v.gain >= 0.5; });
            const double n = double(m_music.pcm.size() / 2), up = m_loud / outRate, down = m_loud / (0.3 * outRate);    // in over a second, out in a third of one
            for (int i = 0; i < frames; ++i) {
                const double to = m_left <= 0.0 ? 0.0 : under ? m_low : m_loud;
                m_music.gain += std::max(-down, std::min(up, to - m_music.gain));
                m_left -= 1.0 / outRate;
                sum[size_t(i)] += m_music.value(true) * m_music.gain;
                m_music.at += m_music.rate / outRate;
                if (m_music.at >= n) m_music.at -= n;
            }
            if (m_left <= 0.0 && m_music.gain <= 1e-9) { m_music.gain = 0.0; m_music.at = 0.0; }      // (the next party starts at the beginning)
        }
        if (!m_line.pcm.isEmpty()) {
            const double n = double(m_line.pcm.size() / 2) - (m_more ? 2.0 : 0.0), step = m_line.rate / outRate, off = 1.0 / (0.01 * outRate);
            for (int i = 0; i < frames && m_line.at < n && m_line.gain > 0.0; ++i, m_line.at += step) {
                sum[size_t(i)] += m_line.value(false) * m_line.gain;
                if (m_hush) m_line.gain = std::max(0.0, m_line.gain - off);
            }
            if ((m_line.at >= n && !m_more) || m_line.gain <= 0.0) { m_line.pcm.clear(); m_line.at = 0.0; }
        }
        for (Voice &v : m_voices) {
            const qint64 n = v.pcm.size() / 2;
            const double step = v.rate / outRate;
            for (int i = 0; i < frames && v.at < double(n); ++i, v.at += step) {
                sum[size_t(i)] += v.value(false) * v.gain;
            }
        }
        m_voices.erase(std::remove_if(m_voices.begin(), m_voices.end(),
                                      [](const Voice &v) { return v.at >= double(v.pcm.size() / 2); }),
                       m_voices.end());
        for (int i = 0; i < frames; ++i)
            out[i] = qint16(std::lround(std::max(-32767.0, std::min(32767.0, sum[size_t(i)]))));
    }

private:
    struct Voice {
        QByteArray pcm;
        double rate;
        double at;
        double gain;
        // a smooth curve through the four samples around this moment (round: its end runs into its beginning)
        double value(bool round) const
        {
            const qint64 k = qint64(at);
            const double t = at - double(k);
            const double a = sample(k - 1, round), b = sample(k, round), c = sample(k + 1, round), d = sample(k + 2, round);
            return b + 0.5 * t * (c - a + t * (2.0 * a - 5.0 * b + 4.0 * c - d + t * (3.0 * (b - c) + d - a)));
        }
        double sample(qint64 k, bool round) const
        {
            if (round)
                k = (k + pcm.size() / 2) % (pcm.size() / 2);
            if (k < 0 || k >= pcm.size() / 2)
                return 0.0;
            const auto *p = reinterpret_cast<const unsigned char *>(pcm.constData()) + k * 2;
            return double(qint16(quint16(p[0]) | (quint16(p[1]) << 8)));
        }
    };
    std::vector<Voice> m_voices;
    Voice m_line{ QByteArray(), 24000.0, 0.0, 0.0 };
    bool m_hush = false, m_more = false;
    Voice m_music{ QByteArray(), 22050.0, 0.0, 0.0 };        // (its gain is how loud it is at this moment)
    double m_loud = 0.0, m_low = 0.0, m_left = 0.0;
    bool m_talk = false;
};

// Where the sound begins in a WAV file of one channel of sixteen bit, and its rate; 0 when these first bytes do not say (yet).
inline qint64 parallelShelfWavStart(const QByteArray &head, int *rate)
{
    const auto *b = reinterpret_cast<const unsigned char *>(head.constData());
    auto u32 = [b](qint64 i) { return qint64(b[i]) | (qint64(b[i + 1]) << 8) | (qint64(b[i + 2]) << 16) | (qint64(b[i + 3]) << 24); };
    if (head.size() < 12 || !head.startsWith("RIFF") || head.mid(8, 4) != "WAVE")
        return 0;
    bool known = false;
    for (qint64 i = 12; i + 8 <= head.size(); i += 8 + u32(i + 4) + (u32(i + 4) & 1)) {
        const QByteArray name = head.mid(i, 4);
        if (name == "data")
            return known ? i + 8 : 0;
        if (name == "fmt " && i + 24 <= head.size()) {
            *rate = int(u32(i + 12));
            known = u32(i + 8) == 0x00010001 && b[i + 22] == 16 && *rate >= 8000 && *rate <= 96000;
        }
    }
    return 0;
}

#ifdef __APPLE__

#include <AudioToolbox/AudioToolbox.h>

#include <atomic>
#include <chrono>
#include <condition_variable>
#include <mutex>
#include <thread>

#include <csignal>
#include <sys/types.h>

// The room's one way to the speakers on a Mac. A program started for every sound (afplay) is something the
// system's sound service has to set up and clear away each time, twice a second while you walk; when it falls
// behind it keeps them all. This is one stream, opened with the first sound, stopped when it has been quiet for
// a few seconds, and used again after that.
//
// Everything that talks to the sound service happens on a thread of its own: play() only puts the sound in line
// and returns, also when the service does not answer. Then there is no sound, and nothing waits for it.
class ParallelShelfPlayer
{
public:
    static ParallelShelfPlayer &one()
    {
        static ParallelShelfPlayer *const p = new ParallelShelfPlayer;      // (never taken down: its thread lives as long as the program)
        return *p;
    }

    bool play(const QByteArray &pcm, int rate, double gain)
    {
        std::lock_guard<std::mutex> lock(m_mutex);
        if (!m_mixer.add(pcm, rate, gain))
            return false;
        begin();
        return true;
    }

    // A recorded line of the cat's; it takes the place of the one before. hush(): she stops.
    void say(const QByteArray &pcm, int rate, double gain)
    {
        std::lock_guard<std::mutex> lock(m_mutex);
        m_mixer.say(pcm, rate, gain);
        ++m_said;
        begin();
    }
    // A line that another program is still writing to a file, played as it grows. It takes the file away afterwards.
    // `heard` is told whether there was anything in it.
    void sayFile(const QString &path, qint64 pid, double gain, void (*heard)(bool))
    {
        std::lock_guard<std::mutex> lock(m_mutex);
        const quint64 mine = ++m_said;
        m_mixer.say(QByteArray(), 22050, gain, true);
        begin();
        std::thread([=] {
            QFile f(path);
            qint64 at = 0;
            int rate = 0;
            bool any = false;
            for (int tick = 0; ; ++tick) {
                const bool last = ::kill(pid_t(pid), 0) != 0 || tick > 2000;      // (asked before reading: what it wrote last is read then)
                QByteArray pcm;
                if (f.isOpen() || f.open(QIODevice::ReadOnly)) {
                    if (!at) {
                        f.seek(0);
                        at = parallelShelfWavStart(f.read(8192), &rate);
                    }
                    // (the first piece is a third of a second, so that it does not run dry at once)
                    const qint64 there = at ? (f.size() - at) & ~qint64(1) : 0;
                    if (there > 0 && (any || last || there > rate * 2 / 3)) {
                        f.seek(at);
                        pcm = f.read(there);
                        at += pcm.size();
                    }
                }
                {
                    std::lock_guard<std::mutex> lock(m_mutex);
                    if (m_said != mine || !m_mixer.saying())
                        break;
                    if (!any && !pcm.isEmpty())
                        m_mixer.say(QByteArray(), rate, gain, true);
                    m_mixer.sayMore(pcm, last);
                }
                any = any || !pcm.isEmpty();
                if (last) {
                    heard(any);
                    break;
                }
                std::this_thread::sleep_for(std::chrono::milliseconds(20));
            }
            QFile::remove(path);
        }).detach();
    }
    void hush() { std::lock_guard<std::mutex> lock(m_mutex); m_mixer.hush(); }
    bool saying() { std::lock_guard<std::mutex> lock(m_mutex); return m_mixer.saying(); }

    // The music for so many seconds more; 0 ends it. make: works it out, the first time, on a thread of its own.
    void music(double seconds, QByteArray (*make)(), int rate, double loud, double low)
    {
        std::lock_guard<std::mutex> lock(m_mutex);
        m_mixer.music(seconds);
        if (seconds <= 0.0)
            return;
        if (m_mixer.hasMusic()) {
            begin();
        } else if (!m_making) {
            m_making = true;
            std::thread([=] {
                const QByteArray pcm = make();
                std::lock_guard<std::mutex> lock(m_mutex);
                m_mixer.setMusic(pcm, rate, loud, low);
                begin();
            }).detach();
        }
    }

    // A program that talks was started (0: it was stopped): the music stays low until it is gone.
    void talking(qint64 pid)
    {
        std::lock_guard<std::mutex> lock(m_mutex);
        m_talker = pid;
        m_mixer.talking(pid > 1);
    }

private:
    void begin()                                     // (with m_mutex held)
    {
        if (!m_thread) {
            m_thread = true;
            std::thread([this] { run(); }).detach();
        }
        m_wake.notify_one();
    }

    static constexpr int kRate = 48000;
    static constexpr int kFrames = 960;              // 20 ms
    static constexpr int kBuffers = 3;
    static constexpr int kQuiet = kRate * 3;         // so long without a sound, and the speakers are given back

    using Clock = std::chrono::steady_clock;
    static qint64 now() { return std::chrono::duration_cast<std::chrono::milliseconds>(Clock::now().time_since_epoch()).count(); }

    void next(AudioQueueBufferRef b)
    {
        {
            std::lock_guard<std::mutex> lock(m_mutex);
            m_quiet = m_mixer.silent() ? m_quiet + kFrames : 0;
            m_mixer.fill(static_cast<qint16 *>(b->mAudioData), kFrames, kRate);
        }
        b->mAudioDataByteSize = kFrames * 2;
        m_asked = now();
    }

    static void asked(void *self, AudioQueueRef q, AudioQueueBufferRef b)
    {
        auto *p = static_cast<ParallelShelfPlayer *>(self);
        if (!p->m_running)
            return;
        p->next(b);
        AudioQueueEnqueueBuffer(q, b, 0, nullptr);
    }

    bool open()
    {
        if (m_queue)
            return true;
        AudioStreamBasicDescription f;
        std::memset(&f, 0, sizeof f);
        f.mSampleRate = kRate;
        f.mFormatID = kAudioFormatLinearPCM;
        f.mFormatFlags = kLinearPCMFormatFlagIsSignedInteger | kLinearPCMFormatFlagIsPacked;
        f.mBytesPerPacket = f.mBytesPerFrame = 2;
        f.mFramesPerPacket = f.mChannelsPerFrame = 1;
        f.mBitsPerChannel = 16;
        if (AudioQueueNewOutput(&f, &ParallelShelfPlayer::asked, this, nullptr, nullptr, 0, &m_queue) != noErr) {
            m_queue = nullptr;
            return false;
        }
        for (AudioQueueBufferRef &b : m_buffers)
            if (AudioQueueAllocateBuffer(m_queue, kFrames * 2, &b) != noErr) {
                drop();
                return false;
            }
        return true;
    }

    void drop()
    {
        m_running = false;
        if (m_queue)
            AudioQueueDispose(m_queue, true);
        m_queue = nullptr;
    }

    // Plays until it has been quiet for a while. False: the sound service did not take it, or stopped asking.
    bool sound()
    {
        if (!open())
            return false;
        m_quiet = 0;
        m_running = true;
        for (AudioQueueBufferRef b : m_buffers) {
            next(b);
            if (AudioQueueEnqueueBuffer(m_queue, b, 0, nullptr) != noErr)
                return false;
        }
        if (AudioQueueStart(m_queue, nullptr) != noErr)
            return false;
        m_asked = now();
        for (;;) {
            std::this_thread::sleep_for(std::chrono::milliseconds(200));
            if (now() - m_asked > 3000)
                return false;
            std::lock_guard<std::mutex> lock(m_mutex);
            if (m_talker > 1 && ::kill(pid_t(m_talker), 0) != 0) {
                m_talker = 0;
                m_mixer.talking(false);
            }
            if (m_quiet > kQuiet)
                break;
        }
        m_running = false;
        return AudioQueueStop(m_queue, true) == noErr;
    }

    void run()
    {
        for (;;) {
            {
                std::unique_lock<std::mutex> lock(m_mutex);
                m_wake.wait(lock, [this] { return !m_mixer.silent(); });
            }
            if (sound())
                continue;
            drop();                                      // opened anew for a later sound; those in line now are left out
            std::this_thread::sleep_for(std::chrono::seconds(2));
            std::lock_guard<std::mutex> lock(m_mutex);
            m_mixer.clear();
        }
    }

    std::mutex m_mutex;                                  // the mixer, m_quiet, m_thread, m_making, m_talker, m_said
    std::condition_variable m_wake;
    ParallelShelfMixer m_mixer;
    int m_quiet = 0;
    bool m_thread = false;
    bool m_making = false;
    qint64 m_talker = 0;
    quint64 m_said = 0;                                  // counts the lines: a file that is no longer the last one's is left alone
    std::atomic<bool> m_running{ false };
    std::atomic<qint64> m_asked{ 0 };
    AudioQueueRef m_queue = nullptr;                     // only the player's own thread opens and closes it
    AudioQueueBufferRef m_buffers[kBuffers] = {};
};

#endif
