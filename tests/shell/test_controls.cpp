// The quick panel's switches against stand-in tools and a stand-in /sys.
#include <QCoreApplication>
#include <QDir>
#include <QElapsedTimer>
#include <QFile>
#include <QTemporaryDir>
#include <cstdio>
#include <functional>

#include "controls.h"

namespace {
int failures = 0;

void check(const char *what, bool ok)
{
    std::printf("  %s  %s\n", ok ? "PASS" : "FAIL", what);
    failures += !ok;
}

bool waitFor(const std::function<bool()> &condition)
{
    QElapsedTimer timer;
    timer.start();
    while (!condition() && timer.elapsed() < 3000)
        QCoreApplication::processEvents(QEventLoop::AllEvents, 50);
    return condition();
}

void write(const QString &path, const QByteArray &text, bool executable = false)
{
    QFile f(path);
    if (!f.open(QIODevice::WriteOnly))
        qFatal("cannot write %s", qPrintable(path));
    f.write(text);
    if (executable)
        f.setPermissions(QFile::ReadOwner | QFile::WriteOwner | QFile::ExeOwner);
}
} // namespace

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);
    QTemporaryDir dir;
    const QString root = dir.path(), sys = root + "/sys", bin = root + "/bin";
    qputenv("VYLO_SYSFS", sys.toUtf8());
    qputenv("PATH", (bin + ":/usr/bin:/bin").toUtf8());
    qputenv("STUB", root.toUtf8());
    QDir().mkpath(bin);

    {
        Controls none;
        check("no hardware: nothing is offered",
              !none.wifiAvailable() && !none.bluetoothAvailable() && none.brightness() == -1);
    }

    QDir().mkpath(sys + "/class/net/wlan0/wireless");
    QDir().mkpath(sys + "/class/bluetooth/hci0");
    QDir().mkpath(sys + "/class/backlight/panel");
    write(sys + "/class/backlight/panel/brightness", "120\n");
    write(sys + "/class/backlight/panel/max_brightness", "240\n");
    write(root + "/wifi", "disabled\n");
    write(root + "/bt", "no\n");
    write(bin + "/nmcli",
          "#!/bin/sh\n"
          "case \"$3\" in on) echo enabled >\"$STUB/wifi\";; off) echo disabled >\"$STUB/wifi\";;\n"
          "*) cat \"$STUB/wifi\";; esac\n", true);
    write(bin + "/bluetoothctl",
          "#!/bin/sh\n"
          "case \"$1 $2\" in 'power on') echo yes >\"$STUB/bt\";; 'power off') echo no >\"$STUB/bt\";;\n"
          "*) printf '\\tPowered: %s\\n' \"$(cat \"$STUB/bt\")\";; esac\n", true);
    write(bin + "/brightnessctl",
          "#!/bin/sh\n"
          "p=${3%\\%}; echo $((p * 240 / 100)) >\"$VYLO_SYSFS/class/backlight/panel/brightness\"\n", true);

    Controls c;
    check("hardware is found", c.wifiAvailable() && c.bluetoothAvailable() && c.brightness() == 50);
    check("starts off", !c.wifiOn() && !c.bluetoothOn());
    c.setWifi(true);
    check("Wi-Fi turns on", waitFor([&] { return c.wifiOn(); }));
    c.setWifi(false);
    check("Wi-Fi turns off", waitFor([&] { return !c.wifiOn(); }));
    c.setBluetooth(true);
    check("Bluetooth turns on", waitFor([&] { return c.bluetoothOn(); }));
    c.setBrightness(75);
    check("brightness is set", waitFor([&] { return c.brightness() == 75; }));
    c.setBrightness(0);
    check("brightness never reaches zero", waitFor([&] { return c.brightness() == 1; }));

    // A tool that fails must not leave the switch looking flipped.
    write(bin + "/nmcli", "#!/bin/sh\n[ -n \"$3\" ] && exit 1\necho disabled\n", true);
    c.setWifi(true);
    check("a refused change stays off", !waitFor([&] { return c.wifiOn(); }));
    return failures ? 1 : 0;
}
