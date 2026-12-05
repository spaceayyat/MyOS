#!/usr/bin/env bash
# vylo-apps only installs catalogue entries; vylo-terminal follows the desktop's
# theme and accent. Package names in the catalogue are checked by CI against Fedora.
# Usage: tests/unit/test_apps_terminal.sh
# shellcheck disable=SC2016,SC2317  # bash -c strings expand in the child shell
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
apps="${PWD}/image/config/rootfs/usr/bin/vylo-apps"
term="${PWD}/image/config/rootfs/usr/bin/vylo-terminal"
catalog="${PWD}/image/config/rootfs/usr/share/vylo/apps.catalog"
work="$(mktemp -d)"; trap 'rm -rf "${work}"' EXIT
mkdir -p "${work}/bin" "${work}/cfg/vylo" "${work}/cache"
fails=0
check() { if "${@:2}" >/dev/null 2>&1; then echo "  PASS  $1"; else echo "  FAIL  $1"; fails=1; fi; }
nocheck() { if "${@:2}" >/dev/null 2>&1; then echo "  FAIL  $1"; fails=1; else echo "  PASS  $1"; fi; }

# Stand-ins: dnf records what it was asked, rpm says only gimp's package is there, id says "root".
printf '#!/bin/sh\necho "dnf $*" >>%s/log\n' "${work}" >"${work}/bin/dnf"
printf '#!/bin/sh\n[ "$2" = gimp ]\n' >"${work}/bin/rpm"
printf '#!/bin/sh\necho "flatpak $*" >>%s/log\n[ "$1" = info ] && [ "$2" = com.spotify.Client ]\nexit 0\n' "${work}" >"${work}/bin/flatpak"
printf '#!/bin/sh\necho 0\n' >"${work}/bin/id"
chmod +x "${work}/bin/"*
run_apps() { PATH="${work}/bin:${PATH}" VYLO_APPS_CATALOG="${catalog}" sh "${apps}" "$@"; }

run_apps list >"${work}/list" 2>&1
check "list shows the catalogue" grep -qx 'gimp|GIMP|Graphics|rpm' "${work}/list"
check "list shows Flathub apps" grep -qx 'steam|Steam|Games|flatpak' "${work}/list"
run_apps install gimp mpv >"${work}/out" 2>&1
check "one dnf transaction for the chosen apps" grep -qx 'dnf install -y --skip-unavailable gimp mpv' "${work}/log"
check "reports what was installed" grep -q '\[ok\].*GIMP' "${work}/out"
check "reports what was not" grep -q '\[fail\].*mpv' "${work}/out"
: >"${work}/log"
run_apps install spotify gimp >"${work}/out2" 2>&1
check "Flathub apps go through one flatpak install" grep -qx 'flatpak install --system --noninteractive -y flathub com.spotify.Client' "${work}/log"
check "Flathub is added if missing" grep -q 'flatpak remote-add --if-not-exists flathub' "${work}/log"
check "Flathub app reported ok" grep -q '\[ok\].*Spotify' "${work}/out2"
: >"${work}/log"
nocheck "unknown id refused" run_apps install 'gimp;reboot'
nocheck "option-looking id refused" run_apps install '--installroot=/x'
nocheck "no apps refused" run_apps install
check "refusal never reaches dnf" test ! -s "${work}/log"

# Catalogue shape and uniqueness.
bad="$(grep -v -e '^#' -e '^[[:space:]]*$' "${catalog}" | awk -F'|' 'NF != 5 || $1 !~ /^[a-z0-9]+$/ || ($4 != "rpm" && $4 != "flatpak") || $5 !~ /^[A-Za-z0-9.+_ -]+$/ || ($4 == "flatpak" && $5 ~ / /)')"
check "every catalogue line is well formed" test -z "${bad}"
dups="$(grep -v -e '^#' -e '^[[:space:]]*$' "${catalog}" | cut -d'|' -f1 | sort | uniq -d)"
check "catalogue ids are unique" test -z "${dups}"

# Terminal settings.
run_term() { XDG_CONFIG_HOME="${work}/cfg" XDG_CACHE_HOME="${work}/cache" sh "${term}" --print-config; }
printf '[appearance]\ntheme=dark\n\n[prefs]\naccent=rose\n' >"${work}/cfg/vylo/vylo.conf"
check "rose accent colours the cursor" bash -c "'${term}' >/dev/null 2>&1; XDG_CONFIG_HOME='${work}/cfg' XDG_CACHE_HOME='${work}/cache' sh '${term}' --print-config | grep -qx 'cursor #FF4FA8'"
check "dark background" bash -c "XDG_CONFIG_HOME='${work}/cfg' XDG_CACHE_HOME='${work}/cache' sh '${term}' --print-config | grep -qx 'background #0b1028'"
printf '[appearance]\ntheme=light\n\n[prefs]\naccent=cyan\n' >"${work}/cfg/vylo/vylo.conf"
check "light background" bash -c "XDG_CONFIG_HOME='${work}/cfg' XDG_CACHE_HOME='${work}/cache' sh '${term}' --print-config | grep -qx 'background #f6f7ff'"
printf '[prefs]\naccent=$(touch %s/pwned)\n' "${work}" >"${work}/cfg/vylo/vylo.conf"
check "odd accent falls back to blue" bash -c "XDG_CONFIG_HOME='${work}/cfg' XDG_CACHE_HOME='${work}/cache' sh '${term}' --print-config | grep -qx 'cursor #4A47FF'"
check "odd accent ran nothing" test ! -e "${work}/pwned"
exit "${fails}"
