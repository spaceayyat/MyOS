#pragma once

#include <QObject>
#include <QString>

// State shared between the shell's windows. The launcher and the quick panel
// are never open at the same time.
class ShellState : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool launcherOpen READ launcherOpen WRITE setLauncherOpen NOTIFY launcherOpenChanged)
    Q_PROPERTY(bool welcomeOpen READ welcomeOpen WRITE setWelcomeOpen NOTIFY welcomeOpenChanged)
    // The welcome window shows its "Choose your apps" page.
    Q_PROPERTY(bool appsPage READ appsPage WRITE setAppsPage NOTIFY appsPageChanged)
    Q_PROPERTY(bool flyoutOpen READ flyoutOpen WRITE setFlyoutOpen NOTIFY flyoutOpenChanged)
    // The desktop's right-click menu.
    Q_PROPERTY(bool menuOpen READ menuOpen WRITE setMenuOpen NOTIFY menuOpenChanged)
    // The menu under the notch: volume, switches and power.
    Q_PROPERTY(bool notchOpen READ notchOpen WRITE setNotchOpen NOTIFY notchOpenChanged)

    // Text the launcher starts with. Only the screenshots taken in CI set it.
    Q_PROPERTY(QString previewQuery READ previewQuery CONSTANT)

public:
    using QObject::QObject;

    QString previewQuery() const { return qEnvironmentVariable("VYLO_PREVIEW_QUERY"); }

    bool launcherOpen() const { return m_launcher; }
    bool flyoutOpen() const { return m_flyout; }
    bool welcomeOpen() const { return m_welcome; }
    void setWelcomeOpen(bool open)
    {
        if (open == m_welcome)
            return;
        m_welcome = open;
        emit welcomeOpenChanged();
    }

    void setLauncherOpen(bool open)
    {
        if (open == m_launcher)
            return;
        m_launcher = open;
        emit launcherOpenChanged();
        if (open) {
            setNotchOpen(false);
            setFlyoutOpen(false);
            setMenuOpen(false);
        }
    }
    void setFlyoutOpen(bool open)
    {
        if (open == m_flyout)
            return;
        m_flyout = open;
        emit flyoutOpenChanged();
        if (open) {
            setNotchOpen(false);
            setLauncherOpen(false);
            setMenuOpen(false);
        }
    }
    bool appsPage() const { return m_appsPage; }
    void setAppsPage(bool on)
    {
        if (on == m_appsPage)
            return;
        m_appsPage = on;
        emit appsPageChanged();
    }
    bool notchOpen() const { return m_notch; }
    void setNotchOpen(bool open)
    {
        if (open == m_notch)
            return;
        m_notch = open;
        emit notchOpenChanged();
        if (open) {
            setLauncherOpen(false);
            setFlyoutOpen(false);
            setMenuOpen(false);
        }
    }
    bool menuOpen() const { return m_menu; }
    void setMenuOpen(bool open)
    {
        if (open == m_menu)
            return;
        m_menu = open;
        emit menuOpenChanged();
        if (open) {
            setNotchOpen(false);
            setLauncherOpen(false);
            setFlyoutOpen(false);
        }
    }
    Q_INVOKABLE void closeAll()
    {
        setLauncherOpen(false);
        setFlyoutOpen(false);
        setMenuOpen(false);
        setNotchOpen(false);
    }

signals:
    void appsPageChanged();
    void notchOpenChanged();
    void menuOpenChanged();
    // A media key changed the "volume" or the "brightness".
    void osdRequested(const QString &kind);
    void launcherOpenChanged();
    void welcomeOpenChanged();
    void flyoutOpenChanged();

private:
    bool m_launcher = false;
    bool m_flyout = false;
    bool m_welcome = false;
    bool m_menu = false;
    bool m_notch = false;
    bool m_appsPage = false;
public:
    // Opens the welcome window on its apps page.
    Q_INVOKABLE void openApps()
    {
        closeAll();
        setAppsPage(true);
        setWelcomeOpen(true);
    }

};
