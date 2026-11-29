#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
payload="$root/build/profile/airootfs"
package="$root/build/release-package"
repo="$root/build/local-repo"
mkdir -p "$package/payload" "$repo"
shopt -s nullglob
# Only move files owned by KitquenOS. Installer-only files and the Hyprland
# plugin (which needs a matching compositor ABI) stay outside this package.
for path in \
    "$payload"/usr/local/bin/kitos-* "$payload"/usr/local/bin/kitfetch \
    "$payload"/usr/local/bin/kitos_i18n.py "$payload"/usr/local/lib/kitos/shell-* \
    "$payload"/usr/lib/kitos/os-release "$payload"/usr/share/kitos \
    "$payload"/usr/share/backgrounds/kitos "$payload"/usr/share/sddm/themes/kitos \
    "$payload"/usr/share/applications/kitos-task-manager.desktop \
    "$payload"/usr/lib/systemd/user/kitos-shell.service \
    "$payload"/etc/pacman.d/hooks/zz-kitos-release.hook; do
    case "${path##*/}" in kitos-installer|kitos-live-setup|kitos-user-init) continue ;; esac
    [[ -e "$path" ]] || continue
    relative=${path#"$payload"/}
    mkdir -p "$package/payload/$(dirname "$relative")"
    mv -- "$path" "$package/payload/$relative"
done
tar -C "$package" --owner=0 --group=0 -czf "$package/desktop.tar.gz" payload
cp LICENSE "$package/LICENSE"
cat > "$package/PKGBUILD" <<'EOF'
pkgname=kitos-release
pkgver=1.7alpha
pkgrel=6
pkgdesc='kitquenOS desktop, settings and release identity'
arch=('any')
license=('GPL-3.0-or-later')
depends=('filesystem' 'pacman-contrib' 'fakeroot')
source=('desktop.tar.gz' 'LICENSE')
package() {
    cp -a payload/. "$pkgdir/"
    install -Dm644 LICENSE "$pkgdir/usr/share/licenses/kitos-release/LICENSE"
}
EOF
(
    cd "$package"
    printf 'sha256sums=(' >> PKGBUILD
    for file in desktop.tar.gz LICENSE; do
        printf "'%s' " "$(sha256sum "$file" | cut -d' ' -f1)" >> PKGBUILD
    done
    printf ')\n' >> PKGBUILD
)
chown -R nobody:nobody "$package" "$repo"
# This package only copies files. Pacstrap resolves its runtime dependencies
# against the target image, independently of the builder's installed packages.
runuser -u nobody -- env PKGDEST="$repo" bash -c 'cd "$1"; makepkg --noconfirm --nodeps' bash "$package"
if [[ -n "${KITOS_DESKTOP_SEED:-}" ]]; then
    for pkg in "$KITOS_DESKTOP_SEED"/packages/*.pkg.tar.zst; do
        [[ "$pkg" == *-debug-* ]] || cp "$pkg" "$repo/"
    done
    printf '\nhyprquery-git\nwlogout\n' >> build/profile/packages.x86_64
fi
repo-add "$repo/kitos-local.db.tar.gz" "$repo"/*.pkg.tar.zst
printf '\nkitos-release\n' >> build/profile/packages.x86_64
printf '\n[kitos-local]\nSigLevel = Optional TrustAll\nServer = file://%s\n' "$repo" >> build/profile/pacman.conf
