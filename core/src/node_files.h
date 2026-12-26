#pragma once

#include "path_guard.h"

#include <QByteArray>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSettings>
#include <QString>
#include <QStringList>

// Where this machine's blockchain node has its settings file, and its log. The Blockchain app saved the first
// (QSettings "Logos"/"BlockchainUI", or settings.ini under LOGOS_USER_DIR); the log stands in "logs" beside that
// file or one folder up, as that app looks for it. Nothing here opens the settings file or the keystore, and
// nothing is written.

inline constexpr qint64 kParallelShelfNodeLogBytes = qint64(128) * 1024;
inline constexpr int kParallelShelfNodeLogLines = 400;
inline constexpr int kParallelShelfNodeLogWidth = 600;

struct ParallelShelfNodeFiles {
    QString config;
    QString deployment;      // empty: the network the node was built for
    bool deploymentGone = false;
};

inline ParallelShelfNodeFiles parallelShelfNodeFiles()
{
    const auto file = [](const QString &raw) {
        const QString path = parallelShelfPath(raw);
        const QFileInfo info(path);
        return !path.isEmpty() && info.isAbsolute() && info.isFile() ? info.absoluteFilePath() : QString();
    };
    QString config, deployment;
    const auto read = [&](QSettings &saved) {
        config = saved.value(QStringLiteral("userConfigPath")).toString();
        deployment = saved.value(QStringLiteral("deploymentConfigPath")).toString();
    };
    const QString userDir = qEnvironmentVariable("LOGOS_USER_DIR");
    if (userDir.isEmpty()) {
        QSettings saved(QStringLiteral("Logos"), QStringLiteral("BlockchainUI"));
        read(saved);
    } else {
        QSettings saved(QDir(userDir).filePath(QStringLiteral("BlockchainUI/settings.ini")), QSettings::IniFormat);
        read(saved);
    }
    const QString named = qEnvironmentVariable("LB_CONFIG_PATH");
    if (!named.isEmpty())
        config = named;
    ParallelShelfNodeFiles out;
    out.config = file(config);
    out.deployment = file(deployment);
    out.deploymentGone = !deployment.trimmed().isEmpty() && out.deployment.isEmpty();
    return out;
}

inline QString parallelShelfNodeLogPath(const QString &config)
{
    if (config.isEmpty())
        return QString();
    QDir dir = QFileInfo(config).absoluteDir();
    QFileInfo newest;
    for (int level = 0; level < 2; ++level) {
        const QFileInfoList files = QDir(dir.filePath(QStringLiteral("logs")))
                                        .entryInfoList(QDir::Files | QDir::NoSymLinks, QDir::Time);
        if (!files.isEmpty() && (!newest.exists() || files.first().lastModified() > newest.lastModified()))
            newest = files.first();
        if (!dir.cdUp())
            break;
    }
    return newest.exists() ? newest.absoluteFilePath() : QString();
}

// Its last lines, the newest last: only the end of the file is read, however long it is.
inline QStringList parallelShelfNodeLog(const QString &path, int wanted)
{
    QStringList lines;
    QFile f(path);
    if (path.isEmpty() || !f.open(QIODevice::ReadOnly))
        return lines;
    const qint64 from = qMax<qint64>(0, f.size() - kParallelShelfNodeLogBytes);
    if (!f.seek(from))
        return lines;
    const QList<QByteArray> raw = f.read(kParallelShelfNodeLogBytes).split('\n');
    const int most = qBound(1, wanted, kParallelShelfNodeLogLines);
    for (int i = raw.size() - 1; i >= (from > 0 ? 1 : 0) && lines.size() < most; --i) {      // (cut into the file: the first is half a line)
        const QString text = QString::fromUtf8(raw.at(i));
        QString plain;
        for (int k = 0; k < text.size() && plain.size() < kParallelShelfNodeLogWidth; ++k) {
            if (text.at(k) == QChar(0x1b) && k + 1 < text.size() && text.at(k + 1) == QLatin1Char('[')) {      // a colour: skipped
                for (k += 2; k < text.size() && !text.at(k).isLetter(); ++k) { }
                continue;
            }
            plain += text.at(k).category() == QChar::Other_Control ? QLatin1Char(' ') : text.at(k);
        }
        plain = plain.trimmed();
        if (!plain.isEmpty())
            lines.prepend(plain);
    }
    return lines;
}
