// The files the reader may add (core/src/extras.h). Without arguments it needs no network. With an address that ends in
// "/", a name, a fingerprint and a size it downloads that file from GitHub, too.
#include "extras.h"

#include <QCoreApplication>
#include <QTemporaryDir>

#include <cstdio>
#include <cstdlib>

#define CHECK(c) do { if (!(c)) { std::fprintf(stderr, "extras: failed at line %d: %s\n", __LINE__, #c); std::exit(1); } } while (0)

static void keep(const QString &path, const QByteArray &b, bool runs = false)
{
    CHECK(QDir().mkpath(QFileInfo(path).path()));
    QFile f(path); CHECK(f.open(QIODevice::WriteOnly) && f.write(b) == b.size()); f.close();
    if (runs) CHECK(f.setPermissions(f.permissions() | QFileDevice::ExeOwner | QFileDevice::ExeUser));
}
static void pack(const QString &from, const QString &to)
{
    CHECK(QProcess::execute(QStringLiteral("/usr/bin/tar"), { QStringLiteral("-cf"), to, QStringLiteral("-C"), from, QStringLiteral(".") }) == 0);
}

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);

    // What is pinned is a file: a name without a path, a whole fingerprint, a size.
    const ParallelShelfExtra &room = parallelShelfRoomExtra();
    const ParallelShelfVoiceFile &voice = parallelShelfVoiceFile();
    for (const ParallelShelfExtra &e : { room, ParallelShelfExtra { voice.name, voice.sha256, voice.size } }) {
        CHECK(!QString::fromLatin1(e.name).contains(QLatin1Char('/')));
        CHECK(QRegularExpression(QStringLiteral("^[0-9a-f]{64}$")).match(QString::fromLatin1(e.sha256)).hasMatch());
        CHECK(e.size > 1000000 && uint64_t(e.size) < kParallelShelfFreeBooksMaxFileBytes);
    }

    // GitHub, and where it keeps a release's files: nowhere else, on no hop.
    const auto goes = [](const char *url) { return parallelShelfFreeBooksValidateUrlHost(QUrl(QString::fromLatin1(url)), ParallelShelfFreeBooksHostPolicy::GitHubReleases); };
    CHECK(goes(kParallelShelfExtrasUrl) && goes("https://release-assets.githubusercontent.com/x") && goes("https://objects.githubusercontent.com/x"));
    for (const char *bad : { "http://github.com/x", "https://github.com.example.org/x", "https://raw.githubusercontent.com/x", "https://gist.github.com/x", "https://a@github.com/x", "https://example.org/x" })
        CHECK(!goes(bad));

    QTemporaryDir tmp; CHECK(tmp.isValid());
    const QString root = tmp.filePath("kept/room-window"), id = QStringLiteral("0123456789ab"), older = QStringLiteral("ffffffffffff");
    QString why;
    CHECK(QDir().mkpath(root + "/mine"));                                                         // (not one of ours)
    keep(root + "/" + older + "/room/project.godot", "old");

    // It is put in its place whole, and an earlier one goes.
    const QString good = tmp.filePath("good"), archive = tmp.filePath("good.tar");
    keep(good + "/Godot.app/Contents/MacOS/Godot", "#!/bin/sh\n", true);
    keep(good + "/room/project.godot", "new");
    pack(good, archive);
    CHECK(parallelShelfUnpackRoom(archive, root, id, &why) && why.isEmpty());
    CHECK(parallelShelfIsRoomWindow(root + "/" + id) && !QFileInfo::exists(root + "/" + older) && QFileInfo::exists(root + "/mine"));
    CHECK(!QFileInfo::exists(root + "/" + id + ".new"));
    CHECK(parallelShelfUnpackRoom(archive, root, id, &why));                                      // (again: it takes the place of the first)

    // One that is not whole changes nothing.
    keep(tmp.filePath("bad.tar"), "nothing");
    CHECK(!parallelShelfUnpackRoom(tmp.filePath("bad.tar"), root, older, &why) && why.contains(QLatin1String("could not be unpacked")));
    const QString half = tmp.filePath("half"); keep(half + "/room/project.godot", "x"); pack(half, tmp.filePath("half.tar"));
    CHECK(!parallelShelfUnpackRoom(tmp.filePath("half.tar"), root, older, &why));
    CHECK(parallelShelfIsRoomWindow(root + "/" + id) && QDir(root).entryList(QDir::Dirs | QDir::NoDotAndDotDot).size() == 2);

    // One at a time.
    {
        const ParallelShelfExtraTurn one(parallelShelfRoomState()), two(parallelShelfRoomState());
        CHECK(one.mine && !two.mine);
        parallelShelfRoomState().got = 5;
    }
    CHECK(parallelShelfRoomState().got == 0 && !parallelShelfRoomState().busy);
    CHECK(!parallelShelfFetchVoice(QString(), &why) && !parallelShelfFetchRoom(QString(), &why));

    if (argc > 4) {
        const QByteArray sum = argv[3];
        const ParallelShelfExtra is = { argv[2], sum.constData(), QByteArray(argv[4]).toLongLong() };
        std::atomic<qint64> got{0};
        const QString part = tmp.filePath("part");
        const bool ok = parallelShelfFetchExtra(is, part, &got, &why, argv[1]);
        if (!ok) std::fprintf(stderr, "extras: %s\n", qPrintable(why));
        CHECK(ok && got == is.size && QFileInfo(part).size() == is.size);
        const QByteArray other = QByteArray(64, 'a');
        CHECK(!parallelShelfFetchExtra({ is.name, other.constData(), is.size }, part, &got, &why, argv[1]) && !QFileInfo::exists(part));
        CHECK(!parallelShelfFetchExtra({ is.name, is.sha256, is.size - 1 }, part, &got, &why, argv[1]) && !QFileInfo::exists(part));
        CHECK(!parallelShelfFetchExtra({ "no-such-file", is.sha256, is.size }, part, &got, &why, argv[1]) && why.startsWith(QLatin1String("It is not there")));
        std::printf("extras: downloaded %lld bytes\n", static_cast<long long>(is.size));
    }
    std::printf("extras: ok\n");
}
