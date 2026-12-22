// RAM the core holds: one buffer never past 300 MB; book mirrors never
// refused, kept under a 600 MB budget by dropping the least recently used;
// partial downloads and pending Share keys capped in count; all freed by
// discardPending on cancel or error. Also: newSeed gives 32 fresh bytes.
#include "file_read.h"
#include "seed.h"

#include <QByteArray>
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSet>
#include <QStringList>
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

    // 2. Mirrors (memory:<cid>, a whole book kept for opening again) are
    // never refused for count: 12 books of 55 MB all write, and the oldest
    // are dropped to keep the total under the 600 MB budget.
    parallelShelfTakeHeldNotes();
    {
        const qint64 bookBytes = qint64(55) * 1024 * 1024;
        const QString book = QString(int(bookBytes), QChar(u'b'));
        for (int i = 0; i < 12; ++i) {
            why.clear();
            const QString path = QStringLiteral("memory:zBook%1").arg(i);
            check(parallelShelfWritePiece(path, 0, book, &why), "every book's mirror is written");
            check(parallelShelfFileSize(path) == bookBytes, "the book just written is held whole");
            check(parallelShelfHeldMirrorBytes() <= kParallelShelfMirrorBudgetBytes,
                  "mirrors stay under the 600 MB budget");
            // Opening book 0 again keeps it recent, so it is not the next to go.
            if (i >= 1)
                check(parallelShelfFileSize(QStringLiteral("memory:zBook0")) == bookBytes,
                      "a book read again stays held");
        }
        check(parallelShelfFileSize(QStringLiteral("memory:zBook11")) == bookBytes, "the 12th book is held");
        check(parallelShelfFileSize(QStringLiteral("memory:zBook0")) == bookBytes,
              "the most recently read book survives eviction");
        check(parallelShelfFileSize(QStringLiteral("memory:zBook1")) < 0, "the least recently used book went first");
        const QStringList notes = parallelShelfTakeHeldNotes();
        check(!notes.isEmpty() && notes.first().startsWith(QStringLiteral("Freed the memory copy of zBook1")),
              "evictions are noted for the Dashboard log");
        check(parallelShelfTakeHeldNotes().isEmpty(), "notes are handed over once");
        for (int i = 0; i < 12; ++i)
            parallelShelfDiscardPending(QStringLiteral("zBook%1").arg(i));
        check(parallelShelfHeldMirrorBytes() == 0, "all mirrors freed");
    }

    // 3. In flight (partial downloads with no disk path, pending Share keys)
    // has its own small cap; mirrors do not count toward it.
    check(parallelShelfWritePiece(QStringLiteral("memory:zMirror"), 0, piece), "a mirror alongside");
    for (int i = 0; i < kParallelShelfMaxInFlightKeys; ++i) {
        const QString path = QStringLiteral("memory:partial:zDl%1").arg(i);
        check(parallelShelfWritePiece(path, 0, piece), "partial download within the in-flight cap");
    }
    why.clear();
    check(!parallelShelfWritePiece(QStringLiteral("memory:partial:zOneTooMany"), 0, piece, &why),
          "one more partial download refused");
    check(why.contains(QStringLiteral("Too many")), "too-many error is clear");
    check(parallelShelfTakeHeldNotes().join(QLatin1Char('\n')).contains(QStringLiteral("Refused to hold zOneTooMany")),
          "the refusal is noted for the Dashboard log");
    check(parallelShelfWritePiece(QStringLiteral("memory:partial:zDl0"), piece.size(), piece),
          "a download already in flight still grows");
    check(parallelShelfWritePiece(QStringLiteral("memory:zAnotherMirror"), 0, piece),
          "a mirror is still accepted while in flight is full");

    // 4. discardPending frees a partial download and its mirror, and makes room again.
    check(parallelShelfDiscardPending(QStringLiteral("zDl0")) > 0, "discard frees memory:partial:zDl0");
    check(parallelShelfFileSize(QStringLiteral("memory:partial:zDl0")) < 0, "memory:partial:zDl0 gone");
    check(parallelShelfDiscardPending(QStringLiteral("memory:zMirror")) > 0, "discard takes memory: prefix");
    check(parallelShelfDiscardPending(QStringLiteral("zNeverHeld")) == 0, "discard of nothing is 0");
    check(parallelShelfWritePiece(QStringLiteral("memory:partial:zOneTooMany"), 0, piece), "room after discard");
    for (int i = 0; i < kParallelShelfMaxInFlightKeys; ++i)
        parallelShelfDiscardPending(QStringLiteral("zDl%1").arg(i));
    parallelShelfDiscardPending(QStringLiteral("zOneTooMany"));
    parallelShelfDiscardPending(QStringLiteral("zAnotherMirror"));
    parallelShelfDiscardPending(QStringLiteral("zEdge"));
    check(parallelShelfHeldCount() == 0, "everything freed");

    // 5. A Share's pending buffer (holdRead) is freed by discardPending, so a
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

    // 6. newSeed: 32 bytes, different every call.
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
