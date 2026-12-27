#pragma once

#include "free_books.h"
#include "recorded_voice.h"

#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <QProcess>
#include <QRegularExpression>
#include <QString>

#include <atomic>

// What the app comes without and the reader may add: Bagira's recorded Serbian voice, and the 3D view (a program, so for a
// Mac with Apple Silicon only). Each is one file in this repository's own releases. Only the very file named here is
// taken, by its size and its fingerprint, and it is kept in this core's own data folder.
// A slow line gets its time: nearly an hour, as long as something keeps coming.
inline constexpr int kParallelShelfExtrasWholeMs = 55 * 60 * 1000;
inline constexpr char kParallelShelfExtrasUrl[] = "https://github.com/uNexpectedR/Parallel-Shelf/releases/download/extras-1/";

struct ParallelShelfExtra { const char *name, *sha256; qint64 size; };

// The 3D view: Godot.app and the room it draws, packed by scripts/pack-room-window.sh.
inline const ParallelShelfExtra &parallelShelfRoomExtra()
{
    static const ParallelShelfExtra f = { "room-window-macos-arm64-2.tar.xz", "5b12568a1f9e79924cf99a3bcc4430f3730ce1988d7e67e37122a2bca2fd1e1d", 141019048 };
    return f;
}

inline bool parallelShelfRoomExtraFits()
{
#if defined(__APPLE__) && defined(__aarch64__)
    return true;
#else
    return false;
#endif
}

// How far each download is, for the view to show: bytes so far, all of them while it is being checked and unpacked. And
// whether one is going on: a view that was opened anew must not start a second one into the same file.
struct ParallelShelfExtraState { std::atomic<qint64> got{0}; std::atomic<bool> busy{false}; };
inline ParallelShelfExtraState &parallelShelfVoiceState() { static ParallelShelfExtraState s; return s; }
inline ParallelShelfExtraState &parallelShelfRoomState() { static ParallelShelfExtraState s; return s; }
struct ParallelShelfExtraTurn {
    ParallelShelfExtraState &s;
    const bool mine;
    explicit ParallelShelfExtraTurn(ParallelShelfExtraState &of) : s(of), mine(!of.busy.exchange(true)) {}
    ~ParallelShelfExtraTurn() { if (mine) { s.got = 0; s.busy = false; } }
};

// Brings the file to `part`. False, and nothing stays behind, when it is not the one that is named.
inline bool parallelShelfFetchExtra(const ParallelShelfExtra &is, const QString &part, std::atomic<qint64> *got, QString *why,
                                    const char *place = kParallelShelfExtrasUrl)
{
    const auto res = parallelShelfFreeBooksHttpGet(QUrl(QLatin1String(place) + QLatin1String(is.name)),
        ParallelShelfFreeBooksHostPolicy::GitHubReleases, uint64_t(is.size), kParallelShelfFreeBooksDownloadTimeoutMs,
        part, false, QByteArray(), true, QDeadlineTimer(kParallelShelfExtrasWholeMs), got);
    if (!res.ok) {
        *why = res.httpStatus == 404 ? QStringLiteral("It is not there to download at the moment.") : res.error;
        return false;
    }
    if (res.bytesWritten != is.size || res.sha256Hex.toLatin1() != is.sha256) {
        QFile::remove(part);
        *why = QStringLiteral("What came is not the right file, so it was thrown away.");
        return false;
    }
    return true;
}

inline bool parallelShelfFetchVoice(const QString &folder, QString *why)
{
    const ParallelShelfVoiceFile &v = parallelShelfVoiceFile();
    if (folder.isEmpty() || !QDir().mkpath(folder)) { *why = QStringLiteral("There is nowhere to keep the voice."); return false; }
    const ParallelShelfExtraTurn turn(parallelShelfVoiceState());
    if (!turn.mine) { *why = QStringLiteral("It is already on its way."); return false; }
    const QString to = QDir(folder).filePath(QLatin1String(v.name)), part = to + QStringLiteral(".download");
    if (!parallelShelfFetchExtra({ v.name, v.sha256, v.size }, part, &turn.s.got, why))
        return false;
    QFile::remove(to);
    if (QFile::rename(part, to))
        return true;
    QFile::remove(part);
    *why = QStringLiteral("The voice could not be written.");
    return false;
}

// Each 3D view has a folder of its own, named by its fingerprint: a new version of the app never starts an old one.
inline QString parallelShelfRoomExtraId(const ParallelShelfExtra &is = parallelShelfRoomExtra())
{
    return QString::fromLatin1(is.sha256).left(12);
}

inline bool parallelShelfIsRoomWindow(const QString &folder)
{
    return QFileInfo(folder + QStringLiteral("/Godot.app/Contents/MacOS/Godot")).isExecutable()
        && QFileInfo::exists(folder + QStringLiteral("/room/project.godot"));
}

// Unpacks a 3D view that has been checked into its folder under `root`, and takes away the ones of earlier versions.
inline bool parallelShelfUnpackRoom(const QString &archive, const QString &root, const QString &id, QString *why)
{
    const QDir home(root);
    const QString to = home.filePath(id), fresh = to + QStringLiteral(".new");
    QDir(fresh).removeRecursively();
    *why = QStringLiteral("The 3D view could not be unpacked. Is there room on the disk?");
    if (!QDir().mkpath(fresh))
        return false;
    QProcess tar;
    tar.setProcessChannelMode(QProcess::ForwardedErrorChannel);
    tar.start(QStringLiteral("/usr/bin/tar"), { QStringLiteral("-xf"), archive, QStringLiteral("-C"), fresh });
    const ParallelShelfUnwanted unwanted = parallelShelfErrandHere();
    for (int i = 0; i < 900 && !(unwanted && *unwanted) && tar.state() != QProcess::NotRunning; ++i)
        tar.waitForFinished(200);
    const bool done = tar.state() == QProcess::NotRunning && tar.error() != QProcess::FailedToStart && tar.exitStatus() == QProcess::NormalExit && tar.exitCode() == 0;
    if (!done && tar.state() != QProcess::NotRunning) { tar.kill(); tar.waitForFinished(2000); }
    if (!done || !parallelShelfIsRoomWindow(fresh)) { QDir(fresh).removeRecursively(); return false; }
    QDir(to).removeRecursively();
    if (!QDir().rename(fresh, to)) { QDir(fresh).removeRecursively(); return false; }
    static const QRegularExpression ours(QStringLiteral("^[0-9a-f]{12}(\\.new)?$"));
    for (const QString &name : home.entryList(QDir::Dirs | QDir::NoDotAndDotDot | QDir::NoSymLinks))
        if (name != id && ours.match(name).hasMatch())
            QDir(home.filePath(name)).removeRecursively();
    why->clear();
    return true;
}

inline bool parallelShelfFetchRoom(const QString &root, QString *why)
{
    if (!parallelShelfRoomExtraFits()) { *why = QStringLiteral("The 3D view needs a Mac with Apple Silicon."); return false; }
    if (root.isEmpty() || !QDir().mkpath(root)) { *why = QStringLiteral("There is nowhere to keep the 3D view."); return false; }
    const ParallelShelfExtraTurn turn(parallelShelfRoomState());
    if (!turn.mine) { *why = QStringLiteral("It is already on its way."); return false; }
    const QString part = QDir(root).filePath(QLatin1String(parallelShelfRoomExtra().name) + QStringLiteral(".download"));
    if (!parallelShelfFetchExtra(parallelShelfRoomExtra(), part, &turn.s.got, why))
        return false;
    const bool ok = parallelShelfUnpackRoom(part, root, parallelShelfRoomExtraId(), why);
    QFile::remove(part);
    return ok;
}
