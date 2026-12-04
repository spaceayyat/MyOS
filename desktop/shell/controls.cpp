#include "controls.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QProcess>
#include <QTimer>

namespace {
int readNumber(const QString &path)
{
    QFile f(path);
    bool ok = false;
    const int value = f.open(QIODevice::ReadOnly) ? f.readAll().trimmed().toInt(&ok) : 0;
    return ok ? value : -1;
}
} // namespace

Controls::Controls(QObject *parent)
    : QObject(parent)
    , m_sys(qEnvironmentVariable("VYLO_SYSFS", QStringLiteral("/sys"))) // set by tests
{
    refresh();
}

// Starts a program without blocking the desktop. done(output) runs once it has
// finished; output is empty if it failed. A program that hangs (bluetoothctl
// without its service) is stopped after a few seconds.
template<typename Done>
void Controls::run(const QString &program, const QStringList &args, Done done)
{
    auto *process = new QProcess(this);
    connect(process, &QProcess::errorOccurred, this, [process, done](QProcess::ProcessError error) {
        if (error != QProcess::FailedToStart)
            return; // finished() follows
        process->deleteLater();
        done(QString());
    });
    connect(process, &QProcess::finished, this, [process, done](int code, QProcess::ExitStatus status) {
        process->deleteLater();
        done(code == 0 && status == QProcess::NormalExit
                 ? QString::fromUtf8(process->readAllStandardOutput()) : QString());
    });
    QTimer::singleShot(4000, process, &QProcess::kill);
    process->start(program, args);
}

void Controls::refresh()
{
    const QDir net(m_sys + QStringLiteral("/class/net"));
    m_wifiThere = false;
    const QStringList links = net.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    for (const QString &name : links) {
        if (QFileInfo::exists(net.filePath(name) + QStringLiteral("/wireless")))
            m_wifiThere = true;
    }
    m_btThere = !QDir(m_sys + QStringLiteral("/class/bluetooth"))
                     .entryList(QDir::Dirs | QDir::NoDotAndDotDot).isEmpty();
    readBrightness();
    if (m_wifiThere)
        readWifi();
    if (m_btThere)
        readBluetooth();
    emit changed();
}

void Controls::readBrightness()
{
    m_brightness = -1;
    const QDir dir(m_sys + QStringLiteral("/class/backlight"));
    const QStringList screens = dir.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    if (screens.isEmpty())
        return;
    const QString base = dir.filePath(screens.first());
    const int now = readNumber(base + QStringLiteral("/brightness"));
    const int max = readNumber(base + QStringLiteral("/max_brightness"));
    if (now >= 0 && max > 0)
        m_brightness = qBound(0, qRound(100.0 * now / max), 100);
}

void Controls::readWifi()
{
    run(QStringLiteral("nmcli"), {QStringLiteral("radio"), QStringLiteral("wifi")},
        [this](const QString &out) {
            m_wifiOn = out.trimmed() == QLatin1String("enabled");
            emit changed();
        });
}

void Controls::readBluetooth()
{
    run(QStringLiteral("bluetoothctl"), {QStringLiteral("show")}, [this](const QString &out) {
        m_btOn = out.contains(QLatin1String("Powered: yes"));
        emit changed();
    });
}

void Controls::setWifi(bool on)
{
    if (!m_wifiThere)
        return;
    run(QStringLiteral("nmcli"),
        {QStringLiteral("radio"), QStringLiteral("wifi"), on ? QStringLiteral("on") : QStringLiteral("off")},
        [this](const QString &) { readWifi(); });
}

void Controls::setBluetooth(bool on)
{
    if (!m_btThere)
        return;
    run(QStringLiteral("bluetoothctl"),
        {QStringLiteral("power"), on ? QStringLiteral("on") : QStringLiteral("off")},
        [this](const QString &) { readBluetooth(); });
}

void Controls::setBrightness(int percent)
{
    if (m_brightness < 0)
        return;
    // Never all the way to black.
    run(QStringLiteral("brightnessctl"),
        {QStringLiteral("-q"), QStringLiteral("set"), QString::number(qBound(1, percent, 100)) + QLatin1Char('%')},
        [this](const QString &) {
            readBrightness();
            emit changed();
        });
}
