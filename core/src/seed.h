#pragma once

#include <QByteArray>
#include <QRandomGenerator>
#include <QString>

// 32 bytes from the operating system's random source (QRandomGenerator::system
// reads getrandom / arc4random / BCryptGenRandom), base64: the seed of a new
// Ed25519 signing key. The view never makes key material itself.
inline QString parallelShelfNewSeed()
{
    QByteArray seed(32, Qt::Uninitialized);
    QRandomGenerator::system()->fillRange(reinterpret_cast<quint32 *>(seed.data()), 8);
    const QString b64 = QString::fromLatin1(seed.toBase64());
    seed.fill('\0');
    return b64;
}
