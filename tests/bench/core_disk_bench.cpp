// Core disk bench (not part of run-ui.sh): what the core's file helpers
// cost when the shelf asks the same things again and again.
//
//   tests/bench/core_disk_bench <farewell.pdf>
//
// Prints one CORE_DISK line: cached cover/page requests (PNG copies made),
// remembering the same source again (index writes), and looking up CIDs
// that are not in the holds/sources indexes (index reads).
#include "cover_draw.h"
#include "file_read.h"
#include "page_render.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QElapsedTimer>
#include <QFile>
#include <QFileInfo>
#include <QTemporaryDir>
#include <QThread>
#include <cstdio>
#include <sys/stat.h>

static qint64 mtimeMs(const QString &path)
{
    const QFileInfo fi(path);
    return fi.exists() ? fi.lastModified().toMSecsSinceEpoch() : -1;
}

// A file written again is a new inode (a copy keeps the modification time).
static qint64 inodeOf(const QString &path)
{
    struct stat st;
    if (::stat(QFile::encodeName(path).constData(), &st) != 0)
        return -1;
    return qint64(st.st_ino);
}

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("parallel-shelf-tests-bench"));
    app.setApplicationName(QStringLiteral("parallel-shelf-tests-bench"));
    if (argc < 2) {
        std::printf("usage: core_disk_bench <pdf>\n");
        return 1;
    }
    QTemporaryDir tmpHome;
    qputenv("HOME", tmpHome.path().toLocal8Bit());
    qunsetenv("XDG_CACHE_HOME");
    qunsetenv("XDG_DATA_HOME");
    const QString home = QFileInfo(tmpHome.path()).canonicalFilePath();
    QDir().mkpath(home + QStringLiteral("/Documents"));
    const QString pdf = home + QStringLiteral("/Documents/bench.pdf");
    if (!QFile::copy(QString::fromLocal8Bit(argv[1]), pdf)) {
        std::printf("CORE_DISK could not copy the PDF\n");
        return 1;
    }
    const QString cid = QStringLiteral("zDvCoreDiskBench");
    if (!parallelShelfRememberSource(cid, pdf)) {
        std::printf("CORE_DISK rememberSource failed\n");
        return 1;
    }

    // 1. A page drawn into a file the view reads (renderPage with a dest),
    //    then the same request 50 more times: the page is cached each time.
    const QString pageDest = QDir(parallelShelfWorkDir()).filePath(QStringLiteral("bench-page-dest.png"));
    QElapsedTimer t;
    t.start();
    const QString first = parallelShelfRenderPage(cid, 0, 640, pageDest);
    const qint64 firstMs = t.elapsed();
    const QString live = parallelShelfPagePngPath(cid, 0);
    const QString r150 = parallelShelfPagePngPathDpi(cid, 0, 150);
    const QString sized = parallelShelfPagePngPathWidth(cid, 0, 640);
    t.restart();
    int copiesSeen = 0;
    for (int i = 0; i < 50; ++i) {
        const qint64 b0 = inodeOf(pageDest), b1 = inodeOf(live), b2 = inodeOf(r150), b3 = inodeOf(sized);
        parallelShelfRenderPage(cid, 0, 640, pageDest);
        copiesSeen += (inodeOf(pageDest) != b0) + (inodeOf(live) != b1) + (inodeOf(r150) != b2)
                      + (inodeOf(sized) != b3);
    }
    const qint64 cachedMs = t.elapsed();

    // 2. The same source remembered 200 times (the view does this per open).
    const QString sourcesIdx = parallelShelfWorkIndex(QStringLiteral("parallel-shelf-sources.json"));
    int indexWrites = 0;
    t.restart();
    for (int i = 0; i < 200; ++i) {
        const qint64 before = mtimeMs(sourcesIdx);
        parallelShelfRememberSource(cid, pdf);
        if (mtimeMs(sourcesIdx) != before) ++indexWrites;
        QThread::msleep(1);
    }
    const qint64 rememberMs = t.elapsed();

    // 3. 2,000 lookups of CIDs that are in no index (a big Parallel Shelf).
    t.restart();
    int found = 0;
    for (int i = 0; i < 2000; ++i) {
        const QString other = QStringLiteral("zDvNotHere") + QString::number(i);
        if (!parallelShelfReadSource(other).isEmpty()) ++found;
        if (!parallelShelfReadHold(other).isEmpty()) ++found;
    }
    const qint64 missMs = t.elapsed();

    std::printf("CORE_DISK firstRenderMs=%lld renderOk=%d cachedRequests=50 cachedMs=%lld "
                "pngCopiesRewritten=%d sameSourceRemembered=200 indexWrites=%d rememberMs=%lld "
                "missLookups=4000 missMs=%lld found=%d\n",
                (long long)firstMs, first.isEmpty() ? 0 : 1, (long long)cachedMs, copiesSeen,
                indexWrites, (long long)rememberMs, (long long)missMs, found);
    return 0;
}
