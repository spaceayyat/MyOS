#!/usr/bin/env bash
# The `vylo` command, run against a throwaway settings directory, and its
# colour and wallpaper names compared with the desktop's.
# Usage: tests/unit/test_vylo_cli.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
vylo=image/config/rootfs-vylo/usr/bin/vylo
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
export XDG_CONFIG_HOME="${work}"
conf="${work}/vylo/vylo.conf"
fails=0
check() { # check <description> <command...>
  if "${@:2}" >/dev/null 2>&1; then echo "  PASS  $1"; else echo "  FAIL  $1"; fails=1; fi
}
# shellcheck disable=SC2317  # called through check
refuses() { ! "$@"; }

check "help is printed" bash -c "${vylo} help | grep -q 'vylo accent'"
check "accent defaults to indigo" bash -c "[[ \$(${vylo} accent) == indigo ]]"
check "an unknown accent is refused" refuses "${vylo}" accent beige
check "nothing was written for it" test ! -e "${conf}"

mkdir -p "${work}/vylo"
printf '[appearance]\ntheme=light\n\n[prefs]\nwelcomeDone=true\npinned=helium, foot\n' >"${conf}"
check "accent can be changed" "${vylo}" accent rose
check "wallpaper can be changed" "${vylo}" wallpaper deep-void
check "theme can be changed" "${vylo}" theme dark
check "new values are saved" bash -c "grep -qx accent=rose '${conf}' && grep -qx wallpaper=deep-void '${conf}' && grep -qx theme=dark '${conf}'"
check "other settings are kept" bash -c "grep -qx welcomeDone=true '${conf}' && grep -qx 'pinned=helium, foot' '${conf}'"
check "people can be listed" "${vylo}" user list
check "a bad user name is refused" refuses "${vylo}" user add 'Bad Name'
check "an option cannot pose as a name" refuses "${vylo}" user add --help
check "your own account is not removed" refuses "${vylo}" user remove "$(id -un)"
# Many commands at once must neither tear the file nor lose other settings.
printf '[appearance]\ntheme=dark\n\n[prefs]\nkeepAwake=true\n' >"${conf}"
for i in $(seq 1 40); do
  if [ $((i % 2)) -eq 0 ]; then "${vylo}" accent rose >/dev/null & else "${vylo}" accent cyan >/dev/null & fi
done
wait
check "the file still parses after 40 parallel writes" python3 -I -c "import configparser,sys; c=configparser.RawConfigParser(); c.read(sys.argv[1]); assert c.get('prefs','accent') in ('rose','cyan')" "${conf}"
check "other settings survive parallel writes" grep -qx keepAwake=true "${conf}"
check "no stray temporary files are left" bash -c "[ -z \"\$(ls '${work}/vylo' | grep -v -e '^vylo.conf\$' -e '^vylo.conf.lock\$')\" ]"
# Making a person: a stand-in sudo records what would run and keeps the password line.
mkdir -p "${work}/fakebin"
# shellcheck disable=SC2016  # the fake sudo is a script; its $ must stay literal
printf '#!/bin/sh\necho "$*" >>%s/sudo.log\n[ "$1" = chpasswd ] && cat >%s/chpasswd.in\nexit 0\n' "${work}" "${work}" >"${work}/fakebin/sudo"
chmod +x "${work}/fakebin/sudo"
printf 'secret1\n' | PATH="${work}/fakebin:${PATH}" "${vylo}" user add friend --admin --password-stdin >/dev/null 2>&1
check "add makes the account with a home" grep -qx 'useradd --create-home --groups wheel friend' "${work}/sudo.log"
check "the password reaches chpasswd" grep -qx 'friend:secret1' "${work}/chpasswd.in"
: >"${work}/sudo.log"
check "an empty password leaves it locked" bash -c "printf '\n' | PATH='${work}/fakebin:${PATH}' '${vylo}' user add pal --password-stdin; [ \$? -eq 1 ]"
check "stdin password only works with add" refuses "${vylo}" user remove friend --password-stdin
check "a hostile name never reaches sudo" bash -c "printf 'x\n' | PATH='${work}/fakebin:${PATH}' '${vylo}' user add 'a;reboot' --password-stdin; ! grep -q reboot '${work}/sudo.log'"
check "a bad keyboard layout is refused" refuses "${vylo}" keyboard '../fr'
check "an unknown command fails" refuses "${vylo}" explode

check "colours match the desktop" python3 -I - <<'PY'
import re, runpy
cli = runpy.run_path("image/config/rootfs-vylo/usr/bin/vylo", run_name="cli")
theme = open("shared/theme/Theme.qml").read()
shell = dict(re.findall(r'(\w+):\s+\{ d: "(#\w{6})"', theme))
assert {k: v.lower() for k, v in cli["ACCENTS"].items()} == {k: v.lower() for k, v in shell.items()}
api = open("shared/system-api/systemapi.cpp").read()
body = api.split("SystemApi::wallpaperNames()")[1].split("}\n")[0]
assert list(cli["WALLPAPERS"]) == re.findall(r'QStringLiteral\("([\w-]+)"\)', body)
PY

[[ ${fails} -eq 0 ]] && echo "vylo command: all passed"
exit "${fails}"
