# Roadmap

Ordered by dependency, not by date. An item is done only when a test or a
recorded manual check shows it.

## Done in 0.3.0 preview

- GNOME and KDE Plasma live ISOs built with KIWI on GitHub Actions.
- Boot tests: BIOS, UEFI, UEFI Secure Boot (QEMU).
- Scripted installation tests, plain and LUKS, with login and reboot.

## Done in 0.4.0 preview (vylo branch)

- VYLO desktop, themed installer, accounts and lock screen, quick settings,
  wallpapers, terminal tools, PIP shipped with the image (off by default).
- Notch with a controls menu, clock colour, foldable widgets, corner and dock
  looks, quick answers in the launcher, themed kitty terminal, Get apps with
  Fedora and Flathub apps, stress checks in the install tests.

## Next

0. Find the rare lock-screen unlock failure; join Wi-Fi and pair Bluetooth from
   the quick panel; night light; first-run guide; Spaces; Pulse; Playground.

1. Test the graphical installer, then real hardware.
2. Branding: boot splash, GRUB theme, login screen, welcome app, and a review of
   Fedora's trademark guidelines.
3. A VYLO customization app.
4. Snapshot recovery from the boot menu.
5. A bootc image as an additional output.

## Stable release criteria

Build, tests, checksums and security checks pass for the tagged commit, and the
graphical installer has been tested.
