#pragma once

#include <QElapsedTimer>
#include <QString>

#ifdef __APPLE__
#include <dlfcn.h>
#endif

// Pointer lock for the room. While a reader looks around in the room, the
// view asks for the pointer to be put back in the middle of it, so it never
// wanders out over the rest of the screen. Only the operating system can
// place the pointer and QML has no call for it, so the core does it.
// Nothing is read here: not where the pointer is, not what is under it, and
// no click or key is ever made. macOS only for now; elsewhere the answer is
// "not on this system" and the room goes on as it did before.
inline bool parallelShelfMovePointer(qint64 x, qint64 y, QString *errOut = nullptr)
{
    if (x < -100000 || x > 100000 || y < -100000 || y > 100000) {
        if (errOut) *errOut = QStringLiteral("That is not a place on the screen.");
        return false;
    }
    // The room asks a few times a second at most. Anything faster is not the room.
    static QElapsedTimer last;
    if (last.isValid() && last.elapsed() < 15) {
        if (errOut) *errOut = QStringLiteral("Asked too soon after the last time.");
        return false;
    }
    last.start();
#ifdef __APPLE__
    struct Point { double x; double y; };             // CGPoint
    typedef int (*MoveFn)(Point);                     // CGWarpMouseCursorPosition
    typedef int (*JoinFn)(int);                       // CGAssociateMouseAndMouseCursorPosition
    static void *lib = dlopen("/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices",
                              RTLD_LAZY | RTLD_LOCAL);
    static MoveFn move = lib ? reinterpret_cast<MoveFn>(dlsym(lib, "CGWarpMouseCursorPosition")) : nullptr;
    static JoinFn join = lib ? reinterpret_cast<JoinFn>(dlsym(lib, "CGAssociateMouseAndMouseCursorPosition")) : nullptr;
    if (!move) {
        if (errOut) *errOut = QStringLiteral("The pointer cannot be held on this machine.");
        return false;
    }
    if (move(Point{ double(x), double(y) }) != 0) {
        if (errOut) *errOut = QStringLiteral("The system did not move the pointer.");
        return false;
    }
    // After a move the system holds mouse movement back for a quarter of a
    // second; joining mouse and pointer again takes it up at once.
    if (join) join(1);
    return true;
#else
    if (errOut) *errOut = QStringLiteral("The pointer cannot be held on this machine.");
    return false;
#endif
}
