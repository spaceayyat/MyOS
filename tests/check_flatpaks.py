#!/usr/bin/env python3
"""Fail if a Flatpak id in the apps catalogue is not on Flathub.
Needs flatpak and network access. Usage: python3 -I tests/check_flatpaks.py apps.catalog
"""
import subprocess
import sys


def main(catalog: str) -> int:
    ids = []
    with open(catalog, encoding="utf-8") as handle:
        for line in handle:
            line = line.strip()
            if line and not line.startswith("#"):
                fields = line.split("|")
                if fields[3] == "flatpak":
                    ids.append(fields[4])
    subprocess.run(["flatpak", "remote-add", "--if-not-exists", "flathub",
                    "https://dl.flathub.org/repo/flathub.flatpakrepo"], check=True)
    missing = []
    for app in ids:
        result = subprocess.run(["flatpak", "remote-info", "flathub", app],
                                capture_output=True, text=True)
        print(("ok      " if result.returncode == 0 else "MISSING ") + app)
        if result.returncode != 0:
            missing.append(app)
    print(f"checked {len(ids)} Flatpak ids; missing: {len(missing)}")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
