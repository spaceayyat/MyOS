#!/bin/bash
# Runs INSIDE the installed system, on the first boot and again after a reboot
# (injected by tests/vm/install_test.py).
#
# shellcheck disable=SC2016
exec >/dev/ttyS0 2>&1
set -u

disk_mode="$(cat "${CREDENTIALS_DIRECTORY}/vylo.disk")"
marker=/var/lib/vylo-install-test.rebooted
check() {
  local n="$1" out; shift
  if out="$("$@" 2>&1)"; then echo "VYLOTEST-CHECK ${n} PASS $(tail -n1 <<<"${out}")"
  else echo "VYLOTEST-CHECK ${n} FAIL $(tail -n3 <<<"${out}" | tr '\n' ' ')"; fi
}
wait_for() {
  local end=$((SECONDS + $1)); shift
  until "$@" >/dev/null 2>&1; do (( SECONDS < end )) || return 1; sleep 5; done
}
active() { wait_for 120 systemctl is-active --quiet "$1" && echo "$1 active"; }
online() { wait_for 90 curl -fsS --max-time 20 -o /dev/null https://fedoraproject.org/static/hotspot.txt; }

if command -v gnome-shell >/dev/null; then
  edition=gnome shell=gnome-shell dm=gdm.service
elif command -v plasmashell >/dev/null; then
  edition=plasma shell=plasmashell dm=plasmalogin.service
else
  edition=vylo shell=vylo-shell dm=sddm.service
fi

if [[ -e "${marker}" ]]; then
  echo "VYLOTEST-REBOOTED"
  check reboot-selinux bash -c '[[ $(getenforce) == Enforcing ]]'
  check reboot-display-manager active "${dm}"
  check reboot-network online
  check reboot-persistence grep -qx persisted "${marker}"
  sleep 10
  echo "VYLOTEST-DONE"
  systemctl poweroff
  exit 0
fi

echo "VYLOTEST-BEGIN installed system $(. /etc/os-release; echo "${PRETTY_NAME}")"
[[ -d /sys/firmware/efi ]] && echo "VYLOTEST-FACT firmware uefi" || echo "VYLOTEST-FACT firmware bios"
echo "VYLOTEST-FACT edition ${edition}"
echo "VYLOTEST-FACT default-target $(systemctl get-default)"

check not-live bash -c '! grep -q rd.live.image /proc/cmdline'
check no-live-user bash -c '! id liveuser'
check user-created bash -c 'id -nG tester | grep -wq wheel && id -nG tester'
check root-locked bash -c '[[ $(getent shadow root | cut -d: -f2) == [!*]* ]]'
check no-empty-passwords bash -c '[[ -z $(awk -F: "\$2 == \"\"" /etc/shadow) ]]'
check root-btrfs bash -c '[[ $(findmnt -no FSTYPE /) == btrfs ]]'
echo "VYLOTEST-FACT disk $(lsblk -nro NAME,TYPE,FSTYPE /dev/vda | tr '\n' ';')"
if [[ "${disk_mode}" == luks ]]; then
  check disk-encryption bash -c '[[ $(findmnt -no SOURCE /) == /dev/mapper/luks-* ]] && lsblk -nro FSTYPE /dev/vda | grep -x crypto_LUKS'
else
  check disk-encryption bash -c '! lsblk -nro FSTYPE /dev/vda | grep -x crypto_LUKS'
fi
check selinux-enforcing bash -c '[[ $(getenforce) == Enforcing ]]'
check firewalld active firewalld.service
check ssh-server-off bash -c '! systemctl is-active --quiet sshd.service sshd.socket'
check update-timer active dnf5-automatic.timer
check display-manager active "${dm}"
check network online
if [[ "${edition}" == gnome ]]; then
  check applications bash -c 'command -v helium nautilus ptyxis gnome-software gnome-tweaks'
elif [[ "${edition}" == vylo ]]; then
  check applications bash -c 'command -v helium nautilus gnome-software foot vylo-settings'
else
  check applications bash -c 'command -v helium firefox dolphin konsole plasma-discover'
fi
check snapper-config wait_for 180 test -f /etc/snapper/configs/root
check snapper-recovery bash -c 'set -e
  f=/etc/vylo-snapshot-test; echo original > $f
  n=$(snapper -c root create --print-number --description test)
  echo changed > $f
  snapper -c root undochange $n..0 $f
  grep -x original $f'
check system-update timeout 900 dnf -y upgrade --refresh curl ca-certificates helium-bin

# Real login: the host types the password into the login screen.
sleep 20
if [[ "${edition}" == vylo ]]; then
  # The login screen types with the layout chosen at installation.
  check greeter-keyboard wait_for 60 pgrep -af 'weston.*--config=.*vylo-greeter.ini'
fi
echo "VYLOTEST-REQUEST login"
check login wait_for 180 pgrep -u tester -x "${shell}"
echo "VYLOTEST-FACT avc-denials $(journalctl -b --no-pager -q _AUDIT_TYPE_NAME=AVC 2>/dev/null | grep -c denied)"
echo "VYLOTEST-FACT failed-units $(systemctl --failed --plain --no-legend | awk '{print $1}' | tr '\n' ' ')"
sleep 40
echo "VYLOTEST-SHOT"
sleep 15
if [[ "${edition}" == vylo ]]; then
  compositor="$(pgrep -u tester -x labwc | head -1)"
  session_env() { tr '\0' '\n' <"/proc/$(pgrep -u tester -x vylo-shell | head -1)/environ" | grep -m1 "^$1="; }
  check session-keyboard bash -c "tr '\0' '\n' </proc/${compositor}/environ | grep -x XKB_DEFAULT_LAYOUT=us"
  # Lock the screen, then unlock it by typing the account's password.
  runuser -u tester -- env "$(session_env WAYLAND_DISPLAY)" "$(session_env XDG_RUNTIME_DIR)" vylo-lock
  check idle-lock bash -c 'pgrep -u tester -af swayidle | grep -q "timeout 600 vylo-lock"'
  check screen-locks wait_for 30 pgrep -u tester -x swaylock
  sleep 5
  echo "VYLOTEST-REQUEST unlock"
  # The host types the password through the virtual keyboard, which can drop a
  # key under load. One retry is allowed and always reported.
  if ! wait_for 25 bash -c '! pgrep -u tester -x swaylock'; then
    echo "VYLOTEST-FACT unlock-retry the first attempt did not unlock; typing again"
    echo "VYLOTEST-REQUEST unlock"
  fi
  check screen-unlocks wait_for 60 bash -c '! pgrep -u tester -x swaylock'
  if pgrep -u tester -x swaylock >/dev/null; then
    # Still locked: say what the lock screen and the password check logged.
    echo "VYLOTEST-FACT unlock-context $(ps -o pid=,label=,stat=,cmd= -C swaylock | cut -c1-160 | tr '\n' ';')"
    journalctl -b --no-pager -q -o cat 2>/dev/null |
      grep -iE 'swaylock|unix_chkpwd|pam_unix|pam_faillock|avc:' | tail -n 15 |
      sed 's/^/VYLOTEST-FACT unlock-log /'
  fi
  # A new account made the way `vylo user add` makes it can be given a password.
  check account-create bash -c 'useradd --create-home friend && echo "friend:friend0pass1" | chpasswd && [[ $(getent shadow friend | cut -d: -f2) == \$* ]] && userdel -r friend && echo created-and-removed'
  # The real command, end to end: make an administrator, check the password
  # really is the one given, see them listed, then remove them.
  user_flow() {
    echo "friend0pass1" | vylo user add friend2 --admin --password-stdin || return 1
    local hash
    hash="$(getent shadow friend2 | cut -d: -f2)"
    # Hash the password the way the system does (libcrypt, any scheme) and compare.
    python3 -c 'import ctypes, sys
lib = ctypes.CDLL("libcrypt.so.2")
lib.crypt.restype = ctypes.c_char_p
sys.exit(0 if lib.crypt(b"friend0pass1", sys.argv[1].encode()) == sys.argv[1].encode() else 1)' "${hash}" \
      || { echo "password does not match (${hash:0:4})"; return 1; }
    [[ -d /home/friend2 ]] || { echo "no home folder"; return 1; }
    id -nG friend2 | grep -qw wheel || { echo "not an administrator"; return 1; }
    vylo user list | grep -qx friend2 || { echo "not listed"; return 1; }
    vylo user remove friend2 || return 1
    ! getent passwd friend2 >/dev/null && echo "added, verified and removed"
  }
  check user-add-flow user_flow
  check flatpak-apps-ready bash -c 'command -v flatpak && vylo-apps list | grep -q "^steam|Steam|Games|flatpak$" && vylo-apps list | grep -q "^spotify|Spotify|"'
  # PIP: part of the installation, off until switched on, and removable.
  as_tester() {
    runuser -u tester -- env "$(session_env WAYLAND_DISPLAY)" "$(session_env XDG_RUNTIME_DIR)" \
      QT_QPA_PLATFORM=wayland "$@"
  }
  # Saves the switch the way Settings does: by replacing the config file.
  pref_set() { # pref_set <key> <value>
    as_tester python3 -c 'import configparser, fcntl, os, pathlib, sys, tempfile
path = pathlib.Path.home() / ".config/vylo/vylo.conf"
path.parent.mkdir(parents=True, exist_ok=True)
with open(f"{path}.lock", "w") as lock:
    fcntl.flock(lock, fcntl.LOCK_EX)  # one writer at a time, like QSettings does
    conf = configparser.ConfigParser(interpolation=None)
    conf.optionxform = str
    conf.read(path)
    if not conf.has_section("prefs"):
        conf.add_section("prefs")
    conf.set("prefs", sys.argv[1], sys.argv[2])
    fd, tmp = tempfile.mkstemp(dir=path.parent, prefix="vylo.conf.")
    with os.fdopen(fd, "w") as out:
        conf.write(out, space_around_delimiters=False)
    os.replace(tmp, path)' "$1" "$2"
  }
  check pip-installed rpm -q vylo-pip
  check pip-off bash -c '! pgrep -x vylo-pip && echo "not running"'
  pref_set pipEnabled true
  as_tester vylo-pip --autostart >/dev/null 2>&1 &
  sleep 10
  check pip-on pgrep -u tester -x vylo-pip
  pref_set pipEnabled false
  check pip-quits wait_for 30 bash -c '! pgrep -x vylo-pip'
  check pip-removable bash -c 'dnf -y remove vylo-pip && ! command -v vylo-pip && rpm -q layer-shell-qt grim libnotify xdg-utils'
  # Night light: the helper starts the colour filter when switched on, and
  # stops it again. (The VM's virtual display may not accept colour changes;
  # the check says what happened rather than guessing.)
  check night-light-packaged rpm -q wlsunset
  pref_set nightLight true
  as_tester vylo-nightlight >/dev/null 2>&1 &
  sleep 8
  check night-light-on pgrep -u tester -x wlsunset
  pref_set nightLight false
  as_tester vylo-nightlight >/dev/null 2>&1
  check night-light-off bash -c '! pgrep -u tester -x wlsunset'
  check terminal-and-apps-packaged bash -c 'command -v kitty vylo-terminal vylo-apps'
  check terminal-themed as_tester sh -c 'vylo-terminal --print-config | grep -q "^cursor #"'
  check apps-catalogue-listed as_tester sh -c 'vylo-apps list | grep -q "^gimp|GIMP"'
  # Stress: hammer the switches and helpers, then confirm nothing leaked,
  # the config file is still valid and the desktop shell never died.
  shell_pid="$(pgrep -u tester -x vylo-shell | head -n1)"
  echo "VYLOTEST-FACT stress-shell-pid ${shell_pid:-none}"
  stress_toggle() {
    for _ in $(seq 1 30); do
      pref_set nightLight true
      as_tester vylo-nightlight >/dev/null 2>&1 &
      sleep 0.3
      pref_set nightLight false
      as_tester vylo-nightlight >/dev/null 2>&1
    done
    sleep 2
    [[ $(pgrep -cu tester -x wlsunset) == 0 ]] && echo "no colour filter left over"
  }
  check stress-toggle-night-light stress_toggle
  stress_idle() {
    for _ in $(seq 1 30); do
      as_tester vylo-idle >/dev/null 2>&1 &
      sleep 0.4
    done
    sleep 2
    local n; n="$(pgrep -cu tester -x swayidle)"
    [[ ${n} -le 1 ]] && echo "${n} idle watcher after 30 restarts"
  }
  check stress-idle-restarts stress_idle
  stress_prefs() {
    local i
    for i in $(seq 1 120); do pref_set "stress${i}" "${i}" & done
    wait
    pref_set stressDone true
    as_tester python3 -c 'import configparser, pathlib
c = configparser.ConfigParser(interpolation=None); c.optionxform = str
c.read(pathlib.Path.home() / ".config/vylo/vylo.conf")
assert c.get("prefs", "stressDone") == "true"
n = sum(1 for o in c.options("prefs") if o.startswith("stress") and o != "stressDone")
assert n == 120, f"{n} of 120 settings survived"
print(n, "of 120 settings survived, file valid")'
  }
  check stress-pref-storm stress_prefs
  stress_procs() { # many short processes at once, as a busy session would
    for _ in $(seq 1 300); do (sleep 0.1; true) & done
    wait
    timeout 60 bash -c 'for _ in $(seq 1 200000); do :; done' && echo "cpu burst done"
  }
  check stress-process-churn stress_procs
  check stress-shell-alive bash -c '[[ -n "'"${shell_pid}"'" ]] && kill -0 "'"${shell_pid}"'" && pgrep -u tester -x vylo-shell | grep -qx "'"${shell_pid}"'" && echo "same shell process still running"'
  check stress-shell-memory bash -c 'kb=$(awk "/VmRSS/{print \$2}" /proc/'"${shell_pid}"'/status); echo "${kb} kB"; [[ ${kb} -lt 800000 ]]'
  check stress-no-crash bash -c '! journalctl -b --no-pager | grep -Ei "dumped core|segfault at|vylo-shell.*(abort|fatal)"'
fi
echo persisted > "${marker}"; sync
echo "VYLOTEST-REBOOT"
systemctl reboot
