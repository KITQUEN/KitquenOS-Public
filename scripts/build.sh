#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(id -u) == 0 ]] || { echo 'Run as root in dedicated Arch Linux builder.'; exit 1; }
command -v mkarchiso >/dev/null
export QT_QPA_PLATFORM=offscreen
python scripts/make-wallpaper.py
python scripts/prepare-profile.py
if [[ -n "${KITOS_DESKTOP_SEED:-}" ]]; then
    python scripts/integrate-desktop.py
    python scripts/replace-seed-wallpapers.py build/profile/airootfs
fi
python scripts/live-boot.py build/profile
bash scripts/build-release-package.sh
mkdir -p dist
pacman -Q > dist/builder-packages.txt
mkarchiso -v -w "$PWD/build/work" -o "$PWD/dist" "$PWD/build/profile" 2>&1 | tee dist/build.log
sha256sum dist/kitquenOS-1.7-alpha-x86_64.iso > dist/SHA256SUMS
echo 'ISO_BUILD_OK'
