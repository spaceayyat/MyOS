#pragma once

#include <QObject>
#include <QStringList>

// The switches in the quick panel: Wi-Fi, Bluetooth and screen brightness.
// State is read from the system (and re-read after every change), so the panel
// never shows a switch as flipped when it was not. Hardware that is not there
// is reported as unavailable.
class Controls : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool wifiAvailable READ wifiAvailable NOTIFY changed)
    Q_PROPERTY(bool wifiOn READ wifiOn NOTIFY changed)
    Q_PROPERTY(bool bluetoothAvailable READ bluetoothAvailable NOTIFY changed)
    Q_PROPERTY(bool bluetoothOn READ bluetoothOn NOTIFY changed)
    Q_PROPERTY(int brightness READ brightness NOTIFY changed) // percent, -1: no backlight

public:
    explicit Controls(QObject *parent = nullptr);

    bool wifiAvailable() const { return m_wifiThere; }
    bool wifiOn() const { return m_wifiOn; }
    bool bluetoothAvailable() const { return m_btThere; }
    bool bluetoothOn() const { return m_btOn; }
    int brightness() const { return m_brightness; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setWifi(bool on);
    Q_INVOKABLE void setBluetooth(bool on);
    Q_INVOKABLE void setBrightness(int percent);

signals:
    void changed();

private:
    template<typename Done>
    void run(const QString &program, const QStringList &args, Done done);
    void readBrightness();
    void readWifi();
    void readBluetooth();

    QString m_sys;
    bool m_wifiThere = false, m_wifiOn = false;
    bool m_btThere = false, m_btOn = false;
    int m_brightness = -1;
};
