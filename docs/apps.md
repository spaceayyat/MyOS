# Apps

VYLO ships a small set of everyday apps and a picker for the rest.

## The picker

"Get apps" is a page of ticked choices. Open it from the first-start window
(**Choose apps**), from the launcher (type `get apps`) or with
`vylo-shell --apps`. **Install N apps** runs `vylo-apps install ...` in the VYLO
terminal, which asks for your password once.

## What `vylo-apps` does

- Accepts only ids from the catalogue. Anything else is refused before a package
  manager is started.
- Installs all Fedora packages in one `dnf` transaction and all Flathub apps in
  one `flatpak` transaction (system-wide, adding the Flathub remote if needed).
- Afterwards checks each app (`rpm -q` or `flatpak info`) and prints `[ok]` or
  `[fail]` for it.

```bash
vylo-apps list                    # id|name|group|source
vylo-apps install steam gimp      # one go
```

Flatpak apps appear in the launcher because the session adds Flatpak's export
folders to `XDG_DATA_DIRS`.

## The catalogue

`image/config/rootfs/usr/share/vylo/apps.catalog`, one app per line:

```
id|Name|Group|source|what to install
steam|Steam|Games|flatpak|com.valvesoftware.Steam
gimp|GIMP|Graphics|rpm|gimp
```

`rpm` entries list Fedora package names; `flatpak` entries one Flathub id.
CI (`tests/validate-image.sh`) looks every Fedora package up in the Fedora 44
repositories and every Flathub id on Flathub, so a wrong name fails the build.
To add an app, add a line and run `tests/unit/test_apps_terminal.sh`.

## Licences

Steam, Spotify, Discord and a few others are proprietary. They are not part of
the ISO; they are downloaded from Flathub only when someone ticks them.
