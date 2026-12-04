#!/usr/bin/env bash
# The night light helper follows the setting and never runs anything else.
# Usage: tests/unit/test_nightlight.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
helper="${PWD}/image/config/rootfs/usr/bin/vylo-nightlight"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
mkdir -p "${work}/bin" "${work}/vylo"
printf '#!/bin/sh\necho "wlsunset $*"\n' >"${work}/bin/wlsunset"
printf '#!/bin/sh\necho "stopped"\n' >"${work}/bin/pkill"
chmod +x "${work}/bin/"*
fails=0
expect() { # expect <description> <setting line or empty> <expected output>
  local got
  printf '[prefs]\n%s\n' "$2" >"${work}/vylo/vylo.conf"
  got="$(PATH="${work}/bin:${PATH}" XDG_CONFIG_HOME="${work}" sh "${helper}" || true)"
  if [[ "${got}" == "$3" ]]; then echo "  PASS  $1"; else echo "  FAIL  $1: ${got}"; fails=1; fi
}
expect "off by default" "" "stopped"
expect "switched off" "nightLight=false" "stopped"
expect "an odd value is off" "nightLight=1;reboot" "stopped"
expect "switched on" "nightLight=true" $'stopped\nwlsunset -t 3800 -T 6500 -S 07:00 -s 19:30 -d 3600'
exit "${fails}"
