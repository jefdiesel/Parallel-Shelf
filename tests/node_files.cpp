#include "node_files.h"

#include <QCoreApplication>
#include <QTemporaryDir>
#include <cstdio>

static int g_failures = 0;
static void check(bool cond, const char *label)
{
    if (!cond) { std::fprintf(stderr, "FAIL: %s\n", label); ++g_failures; }
}
static void put(const QString &path, const QByteArray &data)
{
    QDir().mkpath(QFileInfo(path).absolutePath());
    QFile f(path);
    if (f.open(QIODevice::WriteOnly | QIODevice::Truncate))
        f.write(data);
}
static void choose(const QString &user, const QString &config, const QString &deployment)
{
    QSettings saved(user + QStringLiteral("/BlockchainUI/settings.ini"), QSettings::IniFormat);
    saved.setValue(QStringLiteral("userConfigPath"), config);
    saved.setValue(QStringLiteral("deploymentConfigPath"), deployment);
    saved.sync();
}

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    QTemporaryDir tmp;
    const QString user = tmp.path() + QStringLiteral("/user"), home = tmp.path() + QStringLiteral("/node");
    QDir().mkpath(user);
    qputenv("LOGOS_USER_DIR", user.toLocal8Bit());
    qunsetenv("LB_CONFIG_PATH");

    check(parallelShelfNodeFiles().config.isEmpty(), "nothing chosen: no settings file");
    const QString config = home + QStringLiteral("/user_config.yaml");
    choose(user, config, QString());
    check(parallelShelfNodeFiles().config.isEmpty(), "a settings file that is gone is not given");
    put(config, "a: 1\n");
    check(parallelShelfNodeFiles().config == config, "the settings file the Blockchain app saved");
    check(parallelShelfNodeFiles().deployment.isEmpty() && !parallelShelfNodeFiles().deploymentGone, "no network file chosen");
    choose(user, QStringLiteral("file://") + config, QString());
    check(parallelShelfNodeFiles().config == config, "also saved as a file address");
    choose(user, home, QString());
    check(parallelShelfNodeFiles().config.isEmpty(), "a folder is no settings file");
    choose(user, config, home + QStringLiteral("/net.yaml"));
    check(parallelShelfNodeFiles().deploymentGone, "a network file that is gone is said, not passed over");
    put(home + QStringLiteral("/net.yaml"), "b: 2\n");
    check(parallelShelfNodeFiles().deployment == home + QStringLiteral("/net.yaml"), "the network file");
    const QString other = tmp.path() + QStringLiteral("/other.yaml");
    put(other, "c: 3\n");
    qputenv("LB_CONFIG_PATH", other.toLocal8Bit());
    check(parallelShelfNodeFiles().config == other, "the one named for this run comes first");
    qunsetenv("LB_CONFIG_PATH");

    check(parallelShelfNodeLogPath(config).isEmpty(), "no log yet");
    check(parallelShelfNodeLog(QString(), 10).isEmpty(), "and none read");
    put(tmp.path() + QStringLiteral("/logs/far"), "above\n");
    check(parallelShelfNodeLogPath(home + QStringLiteral("/a/b/user_config.yaml")).isEmpty(), "a log further up is not the node's");
    const QString log = home + QStringLiteral("/logs/1.2026-12-19-21");
    put(log, "one\n\x1b[32mtwo\x1b[0m\tthree\n\n" + QByteArray(2000, 'x') + "\nlast");
    QFile::link(other, home + QStringLiteral("/logs/1.latest"));
    check(parallelShelfNodeLogPath(config) == log, "the newest file in logs, never a link out of it");
    const QStringList lines = parallelShelfNodeLog(log, 10);
    check(lines.size() == 4 && lines.first() == QLatin1String("one") && lines.last() == QLatin1String("last"), "its lines, the newest last");
    check(lines.value(1) == QLatin1String("two three"), "without colours and control signs");
    check(lines.value(2).size() == kParallelShelfNodeLogWidth, "a very long line is cut");
    check(parallelShelfNodeLog(log, 1) == QStringList{QStringLiteral("last")}, "as many as asked for");
    QByteArray big;
    for (int i = 0; i < 40000; ++i)
        big += "line " + QByteArray::number(i) + "\n";
    put(log, big);
    const QStringList tail = parallelShelfNodeLog(log, 99999);
    check(tail.size() == kParallelShelfNodeLogLines && tail.last() == QLatin1String("line 39999"), "a long log: its end only");

    if (g_failures)
        return 1;
    std::printf("node_files: ok\n");
    return 0;
}
