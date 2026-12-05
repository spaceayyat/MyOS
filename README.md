<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/brand/vylo-logo-dark.svg">
    <img src="assets/brand/vylo-logo.svg" alt="VYLO" width="260">
  </picture>
</p>

<p align="center"><b>Make Space Yours.</b></p>

VYLO is a Linux system built on Fedora, with its own desktop written in Qt and
QML: a clean top bar with a notch, a floating dock, a launcher that also does
sums and changes settings, a themed terminal, and an app store that installs
everything you tick in one go, Steam and Spotify included. Everything that goes
into it is in this repository, so you can read it, change it and build your own
ISO.

**It is early.** It runs in virtual machines. It has not been tried on real
hardware, so don't put it on a computer you rely on yet.

![The VYLO desktop](docs/screenshots/vylo-desktop.png)

The screenshots on this page are taken by an automated run of the desktop on
Fedora 44, in a headless screen with no sound card or network adapter.

## What the desktop does today

- **Top bar** with search, network, volume, battery and clock, plus a **notch**
  at the top centre: click it for volume, brightness, night light, keep awake,
  quiet mode, search and the power buttons (restart and shut down ask twice)
- **Orbit Dock** showing pinned apps and open windows. Click to switch or
  minimise, middle click for a new window, right click to pin or close
- **Constellation**, the app launcher, with search and categories
  (`Super` + `Space`). Type a sum (`12*(3+4)`) or a conversion (`5 km in mi`)
  for the answer, or words such as `dark`, `night light`, `accent rose` or
  `get apps` to change a setting or open the app picker
- **Notifications** with a short history and Do not disturb
- **Widgets** for time, system load and calendar; fold them away with the small
  arrow tab
- **Looks you can choose:** round, soft or sharp corners, three dock sizes, a
  12 or 24-hour clock, and the colour of the clock
- **Themes:** dark or light, five accent colours. The logo and the Orbit hills
  wallpaper change colour with the accent

| Launcher | Open windows and notifications |
| --- | --- |
| ![Launcher](docs/screenshots/vylo-launcher.png) | ![Dock and notification](docs/screenshots/vylo-windows.png) |
| **Settings** | **Lilac accent** |
| ![Settings](docs/screenshots/vylo-settings.png) | ![Lilac theme](docs/screenshots/vylo-lilac.png) |

## Get apps

Settings, the first-start window and the launcher (type `get apps`) open a page
of ticked choices, like Ninite. Pick what you want and one click installs it
all in the VYLO terminal, Fedora packages in one transaction and Flathub apps in
another. It needs internet and your password.

| Group | Apps |
| --- | --- |
| Games | Steam, Lutris, Heroic Games Launcher, Bottles, ProtonUp-Qt, GameMode, MangoHud |
| Music and video | Spotify, VLC, mpv, OBS Studio, Audacity, Kdenlive |
| Chat and internet | Discord, Telegram, Signal, Thunderbird, qBittorrent, FileZilla |
| Work | LibreOffice, Obsidian, Bitwarden, KeePassXC |
| Graphics | GIMP, Inkscape, Krita, Blender |
| Development | Visual Studio Code, Neovim, Git |
| Utilities | btop, Calculator |

Spotify, Steam and Discord are proprietary programs; they come from Flathub only
when you tick them. The list is one file, `image/config/rootfs/usr/share/vylo/apps.catalog`,
and CI checks that every Fedora package and Flathub id in it exists. See
[apps](docs/apps.md).

![Get apps](docs/screenshots/vylo-apps.png)

## First start

The live image opens a welcome window offering **Install VYLO** or **Try it
first**. An installed system asks once for a theme and colour, offers PIP, and
has a **Choose apps** button for the app picker.

In virtual machines VYLO draws the pointer itself and, on adapters known to show
a black screen, draws everything in software. To force that anywhere, add
`vylo.safegraphics` to the kernel command line.

## Installing

The installer carries the VYLO name, mark and colours.

1. Start the live image and choose **Install VYLO** in the welcome window.
2. Follow the installer: language, disk (with optional encryption) and your
   user account.
3. Restart, remove the installation media and sign in.

Each accent colour has its own space wallpaper. See
[assets/wallpapers](assets/wallpapers/README.md) about their licence.

## Quick settings and the desktop

- Click the right end of the top bar: Wi-Fi, Bluetooth, do not disturb, night
  light (warmer colours from 19:30 to 07:00), dark theme, volume, brightness, screenshot, Settings and lock. A switch for
  hardware the computer does not have says "Not found"
- Right-click the desktop to change the wallpaper, open the terminal or files,
  take a screenshot, open Settings or lock
- Volume and brightness keys show the new level on screen
- Settings → Wallpaper also offers the JPEG and PNG files in your Pictures folder
- Settings → Accounts sets how long until the screen locks
- Settings → Shortcuts lists the keyboard shortcuts

## Accounts, locking and everyday use

- **Settings → Accounts:** change your password, lock the screen, see saved
  passwords, or add a person
- **Settings → System:** Wi-Fi, network, sound, Bluetooth, displays, printers,
  software, disks, firewall and system monitor
- An installed system locks after 10 minutes without input (changeable). The live image has
  no password, so it does not lock
- Included apps: LibreOffice Writer, Calc and Impress, video and music players,
  camera and clocks

| Shortcut | Does |
| --- | --- |
| `Super` + `Space` | Launcher |
| `Super` + `Enter` | Terminal |
| `Super` + `E` | Files |
| `Super` + `I` | Settings |
| `Super` + `L` | Lock the screen |
| `Super` + `Left` / `Right` / `Up` | Snap left, snap right, maximise |
| `Super` + `Q` | Close the window |
| `Print` / `Shift` + `Print` | Screenshot of the screen or an area |

| Accounts | System |
| --- | --- |
| ![Accounts](docs/screenshots/vylo-accounts.png) | ![System](docs/screenshots/vylo-system.png) |

## Terminal

`vylo-terminal` opens kitty dressed in the desktop's theme and accent colour
(dark or light palette, JetBrains Mono, padding, a little transparency, round
tabs). It falls back to foot if kitty is missing. The prompt has its own colours
and `fastfetch` shows the VYLO logo. The `vylo` command changes the look without opening Settings:

```bash
vylo info                # about this computer
vylo accent rose         # indigo, lilac, cyan, rose or amber
vylo wallpaper deep-void
vylo theme light
vylo password            # change your password
vylo user add sam        # add a person (--admin lets them use sudo)
vylo user list           # the people on this computer
vylo user remove sam     # remove a person, keeping their files
vylo keyboard fr         # keyboard layout
vylo update              # system packages and Flatpak apps
```

## PIP (optional)

![PIP helping](docs/screenshots/vylo-pip.png)

PIP is a small helper that sits in the corner. He is installed with VYLO and
stays off until you want him: turn him on in the setup window shown after
installing, or later in Settings. While he is off, nothing of him runs.

```bash
sudo dnf remove vylo-pip   # removes him completely
```

Type things like `open files`, `open github.com`, `search moon phases`,
`download https://...`, `install gimp`, `remind me in 10 minutes to stretch`,
`note buy tea`, `12 * 7`, `screenshot` or `open downloads`.
He asks before downloading or shutting down, never runs terminal commands and
never opens what he downloads. He understands set phrases (it is not an AI). He
runs as your user and is not sandboxed. The copy on the ISO is signed with a
one-time key made during the build, so it can be checked while the image is
made; there is no PIP update repository, and packages downloaded from the
Actions tab are signed the same way.

## Not built yet

Joining a Wi-Fi network or pairing a Bluetooth device from the quick panel
(Settings opens the tools for that), night light times you can change, movable
widgets, themes you can export, the connected-star view in the launcher, Spaces,
the Pulse monitor and a first-run guide. Apps are not offered inside the
Anaconda installer itself; the picker runs on first boot. Space Grotesk, the planned heading font, is not packaged by Fedora, so
headings use Inter unless you install it.

## Editions

| Edition | Desktop | Build name |
| --- | --- | --- |
| VYLO | The VYLO desktop | `vylo` |
| GNOME | GNOME | `gnome` |
| Plasma | KDE Plasma | `plasma` |

All three use the [Helium](https://helium.computer) browser (beta software, from
its own package repository). Plasma also includes Firefox.

## Get it

Every push builds the ISOs on GitHub. Open the
[Actions tab](https://github.com/spaceayyat/VYLO-OS/actions), pick a successful
**Build VYLO ISO** run and download `VYLO-ISO-vylo`, `VYLO-ISO-gnome` or
`VYLO-ISO-plasma`. Check the file against `SHA256SUMS`, then boot it in a
virtual machine with 6 GB of memory and a 40 GB empty disk.
The [install guide](docs/install.md) has the steps.

To build one yourself, with Docker or root Podman:

```bash
sudo VYLO_EDITION=vylo scripts/build-in-container.sh    # ISO appears in output/iso/
```

## How it is tested

For each edition, virtual machines boot the ISO (BIOS, UEFI and Secure Boot) and
install it to a blank disk, with and without encryption. Check the latest run
for current results. The graphical installer screens and real hardware are not
covered.

## Security

SELinux stays enforcing, the firewall is on, packages are signature checked, the
root account is locked and the SSH server is off. Automatic login exists only on
the live ISO. See [security](docs/security.md).

## Where things are

| Path | What |
| --- | --- |
| `desktop/`, `shared/` | The desktop and Settings |
| `image/kiwi` | Packages, services and editions |
| `image/config/` | Files copied into the system |
| `image/config/rootfs/usr/share/vylo/apps.catalog` | The apps "Get apps" offers |
| `assets/brand` | Logo files |
| `scripts/`, `tests/` | Building and testing |

## License

[MIT](LICENSE) for the files in this repository, except the
[cosmos wallpapers](assets/wallpapers/README.md).  Software inside the ISOs keeps
its own licences. VYLO is not affiliated with or endorsed by the Fedora Project.
