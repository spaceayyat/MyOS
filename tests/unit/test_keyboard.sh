#!/usr/bin/env bash
# The keyboard layout handed to the desktop and the login screen.
# Usage: tests/unit/test_keyboard.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
helper=image/config/rootfs/usr/libexec/vylo/keyboard-env
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
mkdir -p "${work}/X11/xorg.conf.d"
fails=0
expect() { # expect <description> <expected output>
  local got
  got="$(VYLO_ETC="${work}" sh "${helper}")"
  if [[ "${got}" == "$2" ]]; then echo "  PASS  $1"; else echo "  FAIL  $1: ${got}"; fails=1; fi
}

expect "nothing is set without a configuration" ""
printf 'KEYMAP="fr"\nXKBLAYOUT="fr"\nXKBVARIANT=oss\n' >"${work}/vconsole.conf"
expect "layout and variant from vconsole.conf" "export XKB_DEFAULT_LAYOUT='fr'
export XKB_DEFAULT_VARIANT='oss'"
printf 'XKBLAYOUT=us,ara\n' >"${work}/vconsole.conf"
expect "two layouts get a switching key" "export XKB_DEFAULT_LAYOUT='us,ara'
export XKB_DEFAULT_OPTIONS='grp:alt_shift_toggle'"
rm "${work}/vconsole.conf"
printf 'Section "InputClass"\n        Option "XkbLayout" "de"\nEndSection\n' >"${work}/X11/xorg.conf.d/00-keyboard.conf"
expect "layout from the X11 file" "export XKB_DEFAULT_LAYOUT='de'"
printf "XKBLAYOUT=us';touch \$HOME/x;'\n" >"${work}/vconsole.conf"
rm "${work}/X11/xorg.conf.d/00-keyboard.conf"
expect "a value with other characters is ignored" ""

[[ ${fails} -eq 0 ]] && echo "keyboard: all passed"
exit "${fails}"
