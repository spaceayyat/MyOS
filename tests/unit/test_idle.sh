#!/usr/bin/env bash
# The idle lock follows the chosen time and stays off on the live system.
# Usage: tests/unit/test_idle.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
helper="${PWD}/image/config/rootfs/usr/bin/vylo-idle"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
mkdir -p "${work}/bin" "${work}/vylo"
printf '#!/bin/sh\necho "$*"\n' >"${work}/bin/swayidle"
printf '#!/bin/sh\nexit 0\n' >"${work}/bin/pkill"
chmod +x "${work}/bin/"*
echo "quiet" >"${work}/installed"
echo "quiet rd.live.image" >"${work}/live"
fails=0
base="-w before-sleep vylo-lock lock vylo-lock"
expect() { # expect <description> <cmdline file> <setting or empty> <expected>
  local got
  printf '[prefs]\n%s\n%s\n' "${3:+lockMinutes=$3}" "${5:-}" >"${work}/vylo/vylo.conf"
  got="$(PATH="${work}/bin:${PATH}" XDG_CONFIG_HOME="${work}" VYLO_CMDLINE="${work}/$2" sh "${helper}" || true)"
  if [[ "${got}" == "$4" ]]; then echo "  PASS  $1"; else echo "  FAIL  $1: ${got}"; fails=1; fi
}
expect "ten minutes by default" installed "" "${base} timeout 600 vylo-lock"
expect "the chosen time" installed 5 "${base} timeout 300 vylo-lock"
expect "never still locks before sleep" installed 0 "${base}"
expect "an odd value falls back" installed '1;reboot' "${base} timeout 600 vylo-lock"
expect "the live system never locks" live 5 ""
expect "keep awake stops the timer" installed 5 "${base}" keepAwake=true
expect "keep awake off keeps it" installed 5 "${base} timeout 300 vylo-lock" keepAwake=false
exit "${fails}"
