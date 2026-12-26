// Bagira's recorded lines (core/src/recorded_voice.h). Makes no sound. With the path of the voice itself as an argument it reads every line in it, too.
#include "recorded_voice.h"
#include "sound.h"

#include <QTemporaryDir>

#include <cmath>
#include <cstdio>
#include <cstdlib>

#define CHECK(c) do { if (!(c)) { std::fprintf(stderr, "recorded_voice: failed at line %d: %s\n", __LINE__, #c); std::exit(1); } } while (0)

static void w2(QByteArray &b, int v) { b.append(char(v & 255)); b.append(char((v >> 8) & 255)); }
static void w4(QByteArray &b, quint32 v) { w2(b, int(v & 65535)); w2(b, int(v >> 16)); }

// A tone as IMA ADPCM, each time by the nearest step: what the reader is to undo.
static QByteArray tone(int rate, double hz, int count, int block = 256)
{
    static const int moves[8] = { -1, -1, -1, -1, 2, 4, 6, 8 };
    std::vector<int> steps;                                              // (the format's own table, read back from the reader: one full step up from nought)
    for (int i = 0; i < 89; ++i) {
        QByteArray one("RIFF"); w4(one, 0); one += "WAVEfmt "; w4(one, 20); w2(one, 17); w2(one, 1); w4(one, 8000); w4(one, 4000); w2(one, 8); w2(one, 4); w2(one, 2); w2(one, 9);
        one += "data"; w4(one, 5); w2(one, 0); one.append(char(i)); one.append('\0'); one.append(char(4));
        int r = 0; const QByteArray pcm = parallelShelfImaPcm(one, &r);
        CHECK(pcm.size() == 4 || pcm.size() == 6);
        const int d = qint16(quint16(quint8(pcm[2])) | quint16(quint8(pcm[3])) << 8);       // step + step / 8
        int s = d; while (s + (s >> 3) > d) --s;
        steps.push_back(s);
    }
    CHECK(steps[0] == 7 && steps[88] > 29000);
    QByteArray data; int index = 0, k = 0;
    while (k < count) {
        auto x = [&](int j) { return j < count ? int(std::lround(12000.0 * std::sin(6.283185307179586 * hz * j / rate))) : 0; };
        int value = x(k++);
        w2(data, value); data.append(char(index)); data.append('\0');
        for (int b = 4; b < block; ++b) {
            int two = 0;
            for (int half = 0; half < 2; ++half) {
                const int want = x(k++), s = steps[size_t(index)]; int best = 0, to = value; double err = 1e18;
                for (int n = 0; n < 16; ++n) {
                    int d = s >> 3; if (n & 1) d += s >> 2; if (n & 2) d += s >> 1; if (n & 4) d += s;
                    const int v = std::max(-32768, std::min(32767, n & 8 ? value - d : value + d));
                    if (std::fabs(double(v - want)) < err) { err = std::fabs(double(v - want)); best = n; to = v; }
                }
                value = to; index = std::max(0, std::min(88, index + moves[best & 7])); two |= best << (4 * half);
            }
            data.append(char(two));
        }
    }
    QByteArray wav("RIFF"); w4(wav, quint32(52 + data.size())); wav += "WAVEfmt "; w4(wav, 20); w2(wav, 17); w2(wav, 1); w4(wav, quint32(rate)); w4(wav, quint32(rate / 2)); w2(wav, block); w2(wav, 4); w2(wav, 2); w2(wav, (block - 4) * 2 + 1);
    wav += "fact"; w4(wav, 4); w4(wav, quint32(count)); wav += "data"; w4(wav, quint32(data.size())); return wav + data;
}

static QByteArray zipOf(const QList<QPair<QByteArray, QByteArray>> &files)
{
    QByteArray z, list;
    for (const auto &f : files) {
        const quint32 at = quint32(z.size()), crc = quint32(crc32(0L, reinterpret_cast<const Bytef *>(f.second.constData()), uInt(f.second.size())));
        QByteArray h; w2(h, 20); w2(h, 0); w2(h, 0); w4(h, 0x5b992000); w4(h, crc); w4(h, quint32(f.second.size())); w4(h, quint32(f.second.size())); w2(h, int(f.first.size())); w2(h, 0);
        z += "PK\x03\x04" + h + f.first + f.second;
        list += QByteArray("PK\x01\x02"); w2(list, 20); list += h; w2(list, 0); w2(list, 0); w2(list, 0); w4(list, 0); w4(list, at); list += f.first;
    }
    const quint32 from = quint32(z.size()); z += list; z += QByteArray("PK\x05\x06"); w2(z, 0); w2(z, 0); w2(z, int(files.size())); w2(z, int(files.size())); w4(z, quint32(list.size())); w4(z, from); w2(z, 0); return z;
}

static void keep(const QString &path, const QByteArray &b) { QFile f(path); CHECK(f.open(QIODevice::WriteOnly) && f.write(b) == b.size()); }

int main(int argc, char **argv)
{
    // A tone comes back as that tone, as long as it was.
    int rate = 0;
    const QByteArray one = tone(24000, 440.0, 9000), pcm = parallelShelfImaPcm(one, &rate);
    CHECK(rate == 24000 && pcm.size() == 18000);
    double err = 0.0, all = 0.0;
    for (int i = 0; i < 9000; ++i) { const double want = 12000.0 * std::sin(6.283185307179586 * 440.0 * i / 24000.0), got = qint16(quint16(quint8(pcm[2 * i])) | quint16(quint8(pcm[2 * i + 1])) << 8); err += (got - want) * (got - want); all += want * want; }
    CHECK(10.0 * std::log10(all / err) > 25.0);

    // What is no such file, or is cut off anywhere, is refused or read as far as it goes. It never reads past its end.
    CHECK(parallelShelfImaPcm(QByteArray(), &rate).isEmpty());
    CHECK(parallelShelfImaPcm(parallelShelfWav(pcm, 24000), &rate).isEmpty());                    // (plain samples: another format)
    for (int n = 0; n < one.size(); n += 7) CHECK(parallelShelfImaPcm(QByteArray(one.constData(), n), &rate).size() <= 18000);
    QByteArray boast = one; boast[boast.indexOf("fact") + 11] = char(0x7f);                       // (says it has two thousand million samples)
    CHECK(parallelShelfImaPcm(boast, &rate).size() <= one.size() * 4);

    // The voice is taken only when it is the very file, and lines are read from it by name.
    QTemporaryDir tmp; CHECK(tmp.isValid());
    const QByteArray zip = zipOf({ { "sr/A01.wav", one }, { "sr/A02.wav", tone(24000, 300.0, 4000) }, { "sr/bad.wav", "nothing" } });
    const QByteArray sum = QCryptographicHash::hash(zip, QCryptographicHash::Sha256).toHex();
    const ParallelShelfVoiceFile is = { "sr", "voice.zip", sum.constData(), zip.size() };
    const QString from = tmp.filePath("from.zip"), wrong = tmp.filePath("wrong.zip"), folder = tmp.filePath("kept/voice");
    QByteArray other = zip; other[200] = char(other[200] ^ 1);
    keep(from, zip); keep(wrong, other);
    QString why;
    CHECK(parallelShelfRecordedLine("sr/A01", folder, &rate, &why, is).isEmpty() && why == QLatin1String("Her voice is not on this machine."));
    CHECK(!parallelShelfAddVoice({ wrong, tmp.filePath("none.zip") }, folder, &why, is) && why == QLatin1String("The voice was not found."));
    CHECK(!QFileInfo::exists(folder + "/voice.zip"));
    CHECK(parallelShelfAddVoice({ wrong, from }, folder, &why, is));
    CHECK(parallelShelfIsVoice(folder + "/voice.zip", is) && QFileInfo::exists(from) && !QFileInfo::exists(folder + "/voice.zip.part"));
    CHECK(parallelShelfAddVoice({ from }, folder, &why, is));                                     // (again: it takes the place of the first)
    CHECK(parallelShelfRecordedLine("sr/A01", folder, &rate, &why, is) == pcm && rate == 24000);
    CHECK(parallelShelfRecordedLine("sr/A01 A02", folder, &rate, &why, is).size() == 2 * (9000 + 8160 + 4000));      // (a breath between them)
    for (const char *bad : { "", "sr/", "sr/A03", "sr/bad", "en/A01", "sr/../A01", "sr/A01.wav", "sr/A01 ", "sr/A01 A01 A01 A01 A01", "sr/A01\nA02" })
        CHECK(parallelShelfRecordedLine(QString::fromLatin1(bad), folder, &rate, &why, is).isEmpty());

    if (argc > 1) {                                                      // the real one: every line whole, none silent, none clipped
        const QString real = QString::fromLocal8Bit(argv[1]), kept = tmp.filePath("real");
        CHECK(parallelShelfAddVoice({ real }, kept, &why));
        QFile f(real); CHECK(f.open(QIODevice::ReadOnly));
        ParallelShelfZipArchive z; CHECK(parallelShelfZipOpen(f.readAll(), &z));
        int lines = 0; double secs = 0.0;
        for (const ParallelShelfZipEntry &e : z.entries) {
            if (!e.name.endsWith(".wav")) continue;
            const QByteArray p = parallelShelfRecordedLine(e.name.chopped(4), kept, &rate, &why); CHECK(rate == 24000 && p.size() > 24000);
            int top = 0; for (qsizetype i = 0; i + 1 < p.size(); i += 2) top = std::max(top, std::abs(int(qint16(quint16(quint8(p[i])) | quint16(quint8(p[i + 1])) << 8))));
            CHECK(top > 8000 && top < 32000); ++lines; secs += p.size() / 48000.0;
        }
        std::printf("recorded_voice: %d lines, %.0f seconds\n", lines, secs);
    }
    std::printf("recorded_voice: ok\n");
}
