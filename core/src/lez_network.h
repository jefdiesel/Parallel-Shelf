#pragma once

#include <QString>
#include <QStringList>

// Official LEZ network settings for Parallel Shelf.
// A LEZ version or network change requires editing only this block.
struct ParallelShelfLezNetwork {
    QString rpcUrl;
    QStringList lezChunkPrograms;
};

inline ParallelShelfLezNetwork parallelShelfLezNetwork()
{
    return ParallelShelfLezNetwork{
        QStringLiteral("https://testnet.lez.logos.co/"),
        QStringList{
            QStringLiteral("G6P3usoP91WiTi8ZnvtMLfPgayK5z8wCtoXqC4uJmCHE"),
            QStringLiteral("Gh1qTEPBjXcSTrWFuyG5vH3WqtKYesMCHoALGCjKCRVb")
        }
    };
}
