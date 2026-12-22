// RAM the core holds for memory: paths and pending Share keys: capped per
// buffer and in count, refused with a clear error past either cap, and freed
// by discardPending on cancel or error. Also: newSeed gives 32 fresh bytes.
#include "file_read.h"
#include "seed.h"

#include <QByteArray>
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSet>
#include <QString>
#include <QTemporaryDir>
#include <cstdio>

static int fails = 0;
static void check(bool ok, const char *what)
{
    if (!ok) {
        std::printf("HELD_MEMORY FAIL %s\n", what);
        ++fails;
    }
}

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("parallel-shelf-tests"));
    app.setApplicationName(QStringLiteral("parallel-shelf-tests"));
    QTemporaryDir tmpHome;
    if (!tmpHome.isValid()) {
        std::printf("HELD_MEMORY could not create temporary HOME\n");
        return 1;
    }
    qputenv("HOME", tmpHome.path().toLocal8Bit());
    qunsetenv("XDG_CACHE_HOME");
    qunsetenv("XDG_DATA_HOME");
    const QString home = QFileInfo(tmpHome.path()).canonicalFilePath();
    QDir().mkpath(home + QStringLiteral("/Downloads"));

    // 1. One write far past the cap is refused before anything is allocated.
    QString why;
    const QString piece = QStringLiteral("%PDF-1.7 piece");
    check(!parallelShelfWritePiece(QStringLiteral("memory:zBig"),
                                   qint64(1900) * 1024 * 1024, piece, &why),
          "write at 1.9 GB offset refused");
    check(why.contains(QStringLiteral("300 MB")), "too-big error names the limit");
    check(parallelShelfFileSize(QStringLiteral("memory:zBig")) < 0, "refused write leaves no buffer");

    // A write just under the cap is fine; one byte past it is not, and the
    // half-held buffer is freed.
    why.clear();
    check(parallelShelfWritePiece(QStringLiteral("memory:zEdge"), 0, piece, &why), "small write ok");
    check(!parallelShelfWritePiece(QStringLiteral("memory:zEdge"),
                                   kParallelShelfMaxHeldBytes - 4, piece, &why),
          "write ending past 300 MB refused");
    check(parallelShelfFileSize(QStringLiteral("memory:zEdge")) < 0, "buffer freed after overflow");

    // 2. At most kParallelShelfMaxHeldKeys memory buffers at once.
    for (int i = 0; i < kParallelShelfMaxHeldKeys; ++i) {
        const QString path = QStringLiteral("memory:zKey%1").arg(i);
        check(parallelShelfWritePiece(path, 0, piece), "write within key cap");
    }
    why.clear();
    check(!parallelShelfWritePiece(QStringLiteral("memory:zOneTooMany"), 0, piece, &why),
          "key past the cap refused");
    check(why.contains(QStringLiteral("Too many")), "too-many error is clear");
    check(parallelShelfWritePiece(QStringLiteral("memory:zKey0"), piece.size(), piece),
          "an existing key still grows");

    // 3. discardPending frees a memory buffer and makes room again.
    check(parallelShelfDiscardPending(QStringLiteral("zKey0")) > 0, "discard frees memory:zKey0");
    check(parallelShelfFileSize(QStringLiteral("memory:zKey0")) < 0, "memory:zKey0 gone");
    check(parallelShelfDiscardPending(QStringLiteral("memory:zKey1")) > 0, "discard takes memory: prefix");
    check(parallelShelfDiscardPending(QStringLiteral("zNeverHeld")) == 0, "discard of nothing is 0");
    check(parallelShelfWritePiece(QStringLiteral("memory:zOneTooMany"), 0, piece), "room after discard");
    for (int i = 0; i < kParallelShelfMaxHeldKeys; ++i)
        parallelShelfDiscardPending(QStringLiteral("zKey%1").arg(i));
    parallelShelfDiscardPending(QStringLiteral("zOneTooMany"));
    check(parallelShelfHeldCount() == 0, "everything freed");

    // 4. A Share's pending buffer (holdRead) is freed by discardPending, so a
    // cancelled share no longer keeps the whole file in RAM until keepHold.
    const QString src = home + QStringLiteral("/Downloads/held-book.pdf");
    {
        QFile f(src);
        if (!f.open(QIODevice::WriteOnly)) {
            std::printf("HELD_MEMORY could not write %s\n", qPrintable(src));
            return 1;
        }
        f.write(QByteArray(4096, 'x').prepend("%PDF-1.7\n"));
    }
    const QString got = parallelShelfHoldRead(src, 0, 2048, QStringLiteral("share-key"));
    check(got.size() == 2048, "holdRead returns the piece");
    check(parallelShelfHeldCount() == 1, "share key held");
    check(parallelShelfDiscardPending(QStringLiteral("share-key")) == 2048, "discard frees the share key");
    check(parallelShelfHeldCount() == 0, "nothing held after cancel");
    check(parallelShelfKeepHold(QStringLiteral("share-key"), QStringLiteral("zCid")).isEmpty(),
          "keepHold after discard has nothing to keep");

    // 5. newSeed: 32 bytes, different every call.
    QSet<QString> seen;
    for (int i = 0; i < 64; ++i) {
        const QString s = parallelShelfNewSeed();
        const QByteArray raw = QByteArray::fromBase64(s.toLatin1());
        check(raw.size() == 32, "seed is 32 bytes");
        check(s.size() == 44 && s.endsWith(QLatin1Char('=')), "seed is base64 of 32 bytes");
        check(raw != QByteArray(32, '\0'), "seed is not all zero");
        seen.insert(s);
    }
    check(seen.size() == 64, "64 seeds all differ");

    if (fails) {
        std::printf("HELD_MEMORY %d failures\n", fails);
        return 1;
    }
    std::printf("HELD_MEMORY OK\n");
    return 0;
}
