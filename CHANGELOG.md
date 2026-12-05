# Changelog

## 0.4.0 (preview, unreleased)

VYLO edition with its own Qt 6 / QML desktop, on the `vylo` branch.

- Desktop: top bar, Orbit Dock, launcher, widgets, notifications, quick settings
  (Wi-Fi, Bluetooth, do not disturb, theme, volume, brightness), desktop
  right-click menu, volume and brightness popup, Settings (Appearance,
  Wallpaper, Widgets, PIP, Accounts, System, Shortcuts, About).
- Blue by default; the accent colour changes the logo, wallpaper and terminal.
- Five wallpapers at 2560x1440, enlarged with Real-ESRGAN (originals ~735 px).
- Accounts: login screen with show-password and user switching, keyboard layout
  carried into the greeter and session, screen lock (10 minutes by default,
  changeable), `vylo password`, `vylo user`, `vylo keyboard`.
- Installer themed in VYLO colours.
- Terminal: VYLO colours, prompt, `fastfetch` logo, `vylo` command.
- PIP is installed with VYLO (signed package, off by default, removable) and
  offered in the first-start window.
- Everyday apps: LibreOffice, media players, camera, clocks, printer, firewall
  and disk tools.
- Night light in the quick settings (wlsunset, 19:30 to 07:00).
- vylo-terminal: a kitty terminal that follows the desktop theme and accent colour (foot stays as a fallback). "Get apps" (first-start window, or type "get apps" in search) installs a ticked list of Fedora apps in one go.
- Click the notch for volume, brightness, night light, keep awake, quiet mode, search and power buttons (restart, shut down and log out ask twice).
- A notch at the top of the screen shows the time and opens search (switch it off in Settings); the clock colour is yours to choose; the widget column folds away to a small tab.
- App ecosystem: "Get apps" with 33 apps from Fedora and Flathub, including Steam,
  Lutris, Heroic, Bottles, ProtonUp-Qt, GameMode, MangoHud, Spotify, VLC, Discord,
  Telegram, Signal, Obsidian, Bitwarden and Visual Studio Code. `vylo-apps` installs only
  catalogue entries; Flatpak apps show in the launcher. CI checks every package
  and Flathub id.
- Fixed: two `vylo` commands at once could crash or lose a setting (they shared one temporary file). They now take a lock and use their own temporary file; a unit test runs 40 at once and fails on the old code.
- `vylo user add --password-stdin` for scripts; the VM test now makes, checks and
  removes an administrator with the real command.
- Constellation answers sums and unit conversions ("12*(3+4)", "5 km in mi") and changes settings by name ("dark", "night light", "accent rose").
- Looks: choose round, soft or sharp corners, a small, medium or large dock, and a 12- or 24-hour clock in Settings. The top bar and dock are flatter and quieter.
- Keep awake in the quick settings: stops the automatic screen lock until you switch it off (manual lock and lock before sleep still work).
- Tests: VM checks for keyboard, lock and unlock, account creation, PIP.
- Known: the lock screen failed to unlock in 1 of 10 VM runs (cause unknown);
  the graphical installer and real hardware are untested.

## 0.3.0 (preview)

First preview release: `v0.3.0-preview.1`.

- Both editions install to disk (plain and LUKS-encrypted) in automated tests.
- Fixed: the installer could not partition disks (missing components).
- Fixed: GNOME could not set or open default applications (missing
  `xdg-utils`).

- New main edition: GNOME with Helium Browser (no Firefox). KDE Plasma remains
  as a second edition, now with Helium as its default browser (Firefox
  stays installed).
- CI builds, boot-tests and install-tests both editions.
- The myos-shell session is optional and never the default.
- Anaconda live installer included.
- No built-in user accounts; the live user exists only on live media.
- SELinux enforcing, firewalld, security-only automatic updates.
- CI: shellcheck, unit tests, KIWI and package validation, ISO build,
  QEMU boot tests (BIOS, UEFI, UEFI Secure Boot).
- Fixed: the live system left root without a password.
- Fixed: the boot test misread results; it now judges them strictly.
- ISOs are named by version (development builds include the commit) and ship
  with `BUILD-INFO.txt`.

## 0.1.0

- Initial labwc-based live image description (never built successfully).
