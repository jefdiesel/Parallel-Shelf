#pragma once

#include "extras.h"

#include <QByteArray>
#include <QDir>
#include <QFileInfo>
#include <QHostAddress>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QProcessEnvironment>
#include <QRandomGenerator>
#include <QTcpServer>
#include <QTcpSocket>

#include <dlfcn.h>
#ifdef __APPLE__
#include <unistd.h>
#endif

// The 3D view: the room in a window and a program of its own. This core starts it, tells it which books there are, and
// hears from it which one was taken. The two talk over this machine's own loopback, one JSON object a line. The port
// is picked by the system, and whoever connects must first say the word this core gave the program in its environment
// (not on its command line, where every program could read it). When the line breaks the window closes itself, so it
// never outlives Basecamp.
class ParallelShelfRoomWindow {
public:
    static ParallelShelfRoomWindow &one() { static ParallelShelfRoomWindow w; return w; }
    ~ParallelShelfRoomWindow() { close(); }

    // Where it was downloaded to (extras.h), or next to this core: Godot.app and room.
    static QString home()
    {
        const QString data = parallelShelfModuleDataRoot(), got = QDir(data).filePath(QStringLiteral("room-window/") + parallelShelfRoomExtraId());
        if (!data.isEmpty() && parallelShelfIsRoomWindow(got))
            return got;
        Dl_info info;
        if (!dladdr(reinterpret_cast<const void *>(&ParallelShelfRoomWindow::home), &info) || !info.dli_fname)
            return QString();
        return QFileInfo(QString::fromLocal8Bit(info.dli_fname)).absoluteDir().filePath(QStringLiteral("room-window"));
    }
    bool open(const QByteArray &books, QString *err)
    {
        m_books = books;
        if (running()) { send(QByteArray("{\"do\":\"front\"}")); return true; }
        const QString at = home(), exe = at + QStringLiteral("/Godot.app/Contents/MacOS/Godot"), room = at + QStringLiteral("/room");
        if (!parallelShelfIsRoomWindow(at)) { *err = QStringLiteral("The room's window is not part of this install."); return false; }
        close();
        if (!m_server.listen(QHostAddress::LocalHost, 0)) { *err = QStringLiteral("The room's window could not be reached."); return false; }
        m_word.clear();
        for (int k = 0; k < 4; ++k) m_word += QByteArray::number(QRandomGenerator::system()->generate64(), 16);
        QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
        for (const QString &k : env.keys())                                     // (Basecamp's own Qt is none of its business)
            if (k.startsWith(QLatin1String("QT_")) || k.startsWith(QLatin1String("QML")) || k.startsWith(QLatin1String("DYLD_"))) env.remove(k);
        env.insert(QStringLiteral("SHELF_ROOM_PORT"), QString::number(m_server.serverPort()));
        env.insert(QStringLiteral("SHELF_ROOM_WORD"), QString::fromLatin1(m_word));
        m_program.setProcessEnvironment(env);
        m_program.setProgram(exe);
        m_program.setArguments({ QStringLiteral("--path"), room });
        m_program.setStandardOutputFile(QDir(QDir::tempPath()).filePath(QStringLiteral("parallel-shelf-room.log")));
        m_program.setProcessChannelMode(QProcess::MergedChannels);
        m_program.start();
        if (!m_program.waitForStarted(3000)) { *err = QStringLiteral("The room's window did not start."); m_server.close(); return false; }
        return true;
    }
    // Something has changed while it is open: said in the same form, and the window stays where it is. False: it does not listen yet.
    bool tell(const QByteArray &books)
    {
        if (!m_line || !m_known) return false;
        send(QByteArray("{\"do\":\"books\",\"books\":") + books + "}");
        return true;
    }
    bool running() { m_program.waitForFinished(0); return m_program.state() != QProcess::NotRunning; }
    // What it has said since the last time.
    QJsonArray news()
    {
        QJsonArray out;
        if (!m_line && m_server.isListening() && (m_server.hasPendingConnections() || m_server.waitForNewConnection(0))) {
            m_line = m_server.nextPendingConnection();
            m_known = false;
            m_in.clear();
        }
        if (!m_line) return out;
        while (m_line->bytesAvailable() || m_line->waitForReadyRead(0)) {
            m_in += m_line->readAll();
            if (m_in.size() > 65536) { drop(); return out; }
        }
        for (int at; m_line && (at = int(m_in.indexOf('\n'))) >= 0;) {
            const QByteArray line = m_in.left(at);
            m_in.remove(0, at + 1);
            const QJsonObject o = QJsonDocument::fromJson(line).object();
            if (!m_known) {
                if (o.value(QStringLiteral("word")).toString().toLatin1() != m_word) { drop(); return out; }
                m_known = true;
                m_server.close();                                               // (nobody else)
                send(QByteArray("{\"do\":\"books\",\"books\":") + (m_books.isEmpty() ? QByteArray("[]") : m_books) + "}");
            } else if (out.size() < 50) {
                out.append(o);
            }
        }
        if (m_line && m_line->state() == QAbstractSocket::UnconnectedState) drop();
        return out;
    }
    void close()
    {
        drop();
        m_server.close();
        if (m_program.state() != QProcess::NotRunning) { m_program.terminate(); if (!m_program.waitForFinished(1500)) { m_program.kill(); m_program.waitForFinished(500); } }
    }
    // Basecamp to the front: this core runs in a process Basecamp started.
    static void basecampForward()
    {
#ifdef __APPLE__
        dlopen("/System/Library/Frameworks/AppKit.framework/AppKit", RTLD_LAZY);
        const auto cls = reinterpret_cast<void *(*)(const char *)>(dlsym(RTLD_DEFAULT, "objc_getClass"));
        const auto sel = reinterpret_cast<void *(*)(const char *)>(dlsym(RTLD_DEFAULT, "sel_registerName"));
        void *tell = dlsym(RTLD_DEFAULT, "objc_msgSend");
        void *apps = cls && sel && tell ? cls("NSRunningApplication") : nullptr;
        if (!apps) return;
        void *app = reinterpret_cast<void *(*)(void *, void *, pid_t)>(tell)(apps, sel("runningApplicationWithProcessIdentifier:"), getppid());
        if (app) reinterpret_cast<bool (*)(void *, void *, unsigned long)>(tell)(app, sel("activateWithOptions:"), 3ul);
#endif
    }

private:
    void send(const QByteArray &line) { if (m_line && m_known) { m_line->write(line + '\n'); m_line->flush(); } }
    void drop() { if (m_line) { m_line->abort(); delete m_line; m_line = nullptr; } m_known = false; m_in.clear(); }
    QProcess m_program;
    QTcpServer m_server;
    QTcpSocket *m_line = nullptr;
    QByteArray m_word, m_in, m_books;
    bool m_known = false;
};
