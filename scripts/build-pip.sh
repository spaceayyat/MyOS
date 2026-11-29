#!/usr/bin/env bash
# Package PIP and sign the package, so the image can install it with signature
# checking on. Meant for a throwaway Fedora 44 container (CI or
# build-in-container.sh), as it installs packages.
#
# The signing key is made for this one build and deleted before the script ends:
# it proves the package that is installed is the one built here, nothing more.
# Usage: scripts/build-pip.sh OUTPUT-DIR
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
[[ $# -eq 1 ]] || die "usage: $0 OUTPUT-DIR"
out="$(mkdir -p "$1" && cd "$1" && pwd)"

dnf install -y rpm-build rpm-sign gnupg2 cmake gcc-c++ make qt6-qtbase-devel \
  qt6-qtdeclarative-devel layer-shell-qt-devel

spec="${VYLO_ROOT}/packaging/vylo-pip.spec"
version="$(awk '$1 == "Version:" { print $2 }' "${spec}")"
work="$(mktemp -d)"
GNUPGHOME="$(mktemp -d)"
export GNUPGHOME
trap 'gpgconf --kill all || true; rm -r -- "${work}" "${GNUPGHOME}"' EXIT

mkdir -p "${work}/SOURCES"
tar -czf "${work}/SOURCES/vylo-${version}.tar.gz" -C "${VYLO_ROOT}" \
  --transform "s,^\.,vylo-${version}," \
  --exclude=./.git --exclude=./build --exclude=./output .
rpmbuild --define "_topdir ${work}" -bb "${spec}"
packages=("${work}"/RPMS/*/vylo-pip-*.rpm)
[[ ${#packages[@]} -eq 1 && -f "${packages[0]}" ]] || die "expected exactly one vylo-pip package"
# A tie to one Qt release would hold back Fedora's Qt updates.
if rpm -qp --requires "${packages[0]}" | grep PRIVATE_API; then
  die "vylo-pip depends on a private Qt interface"
fi

signer="VYLO image build (single use)"
gpg --batch --pinentry-mode loopback --passphrase '' \
  --quick-generate-key "${signer}" rsa3072 sign never
rpmsign --define "_gpg_name ${signer}" --define "_openpgp_sign_id ${signer}" \
  --addsign "${packages[0]}"

rm -f -- "${out}"/vylo-pip-*.rpm "${out}/pip-signing.pub"
cp -- "${packages[0]}" "${out}/"
gpg --batch --armor --export "${signer}" >"${out}/pip-signing.pub"
info "Signed package: $(basename "${packages[0]}")"
