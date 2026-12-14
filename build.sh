#!/usr/bin/env bash
# build.sh — Build AcreetionOS-32 ISO
# NOTE: deliberately no 'set -e' — mkarchiso can exit non-zero after a valid ISO.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_DIR="${OUTPUT_DIR:-${SCRIPT_DIR}/ISO}"
cd "$SCRIPT_DIR" || exit 1
echo "  :: AcreetionOS-32 — Building ISO"
echo "  :: Output: ${OUTPUT_DIR}"
# pacstrap verifies packages against the HOST keyring and copies that
# keyring into the target, so an x86_64 host without the Arch Linux 32
# keys populated fails mid-build with signature errors. Fail fast here.
# The keyring package is arch=any, so it installs fine on an x86_64 host.
if [ ! -f /usr/share/pacman/keyrings/archlinux32.gpg ]; then
  echo "  ! Arch Linux 32 keyring is not installed on this host." >&2
  echo "    Download the current archlinux32-keyring-*-any.pkg.tar.zst from" >&2
  echo "    https://mirror.archlinux32.org/i686/core/ , then run:" >&2
  echo "      sudo pacman-key --init   # skip if the keyring was already initialised" >&2
  echo "      sudo pacman -U ./archlinux32-keyring-*-any.pkg.tar.zst" >&2
  echo "      sudo pacman-key --populate archlinux32" >&2
  exit 1
fi
if [ -f ./generate-build-info.sh ]; then ./generate-build-info.sh; fi
echo "  :: Cleaning workspace..."
./refresh.sh -j 2>/dev/null || true
echo "  :: Running mkarchiso..."
mkdir -p "${OUTPUT_DIR}"
./mkarchiso.sh || true
FOUND_ISO=$(find "${OUTPUT_DIR}" -name "AcreetionOS-32*.iso" -type f 2>/dev/null | head -1 || true)
if [ -n "$FOUND_ISO" ]; then
  echo "  ✓ ISO: $FOUND_ISO"
  ls -lh "$FOUND_ISO" 2>/dev/null || true
else
  echo "  ! No ISO found in ${OUTPUT_DIR} — checking out/"
  ls -lh out/ 2>/dev/null || true
fi
echo "  :: Done!"
