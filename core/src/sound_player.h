#pragma once

#include <QByteArray>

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
    void say(const QByteArray &pcm, int rate, double gain) { m_line = Voice{ pcm, double(rate), 0.0, gain }; m_hush = false; }
    void hush() { m_hush = true; }
    bool saying() const { return !m_hush && m_line.at < double(m_line.pcm.size() / 2); }

    bool silent() const { return m_voices.empty() && m_line.pcm.isEmpty() && (!hasMusic() || (m_left <= 0.0 && m_music.gain <= 0.0)); }
    void clear() { m_voices.clear(); m_line.pcm.clear(); m_left = 0.0; m_music.gain = 0.0; }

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
            const double n = double(m_line.pcm.size() / 2), step = m_line.rate / outRate, off = 1.0 / (0.01 * outRate);
            for (int i = 0; i < frames && m_line.at < n && m_line.gain > 0.0; ++i, m_line.at += step) {
                sum[size_t(i)] += m_line.value(false) * m_line.gain;
                if (m_hush) m_line.gain = std::max(0.0, m_line.gain - off);
            }
            if (m_line.at >= n || m_line.gain <= 0.0) { m_line.pcm.clear(); m_line.at = 0.0; }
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
    bool m_hush = false;
    Voice m_music{ QByteArray(), 22050.0, 0.0, 0.0 };        // (its gain is how loud it is at this moment)
    double m_loud = 0.0, m_low = 0.0, m_left = 0.0;
    bool m_talk = false;
};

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
        begin();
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

    std::mutex m_mutex;                                  // the mixer, m_quiet, m_thread, m_making, m_talker
    std::condition_variable m_wake;
    ParallelShelfMixer m_mixer;
    int m_quiet = 0;
    bool m_thread = false;
    bool m_making = false;
    qint64 m_talker = 0;
    std::atomic<bool> m_running{ false };
    std::atomic<qint64> m_asked{ 0 };
    AudioQueueRef m_queue = nullptr;                     // only the player's own thread opens and closes it
    AudioQueueBufferRef m_buffers[kBuffers] = {};
};

#endif
