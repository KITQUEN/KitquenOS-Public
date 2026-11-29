#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 3 ]]; then
    echo 'Usage: stage-update-repo.sh SIGNING_FINGERPRINT PACKAGE NEW_DIRECTORY' >&2
    exit 2
fi

fingerprint=$1
package=$(realpath "$2")
destination=$3
[[ $fingerprint =~ ^[A-Fa-f0-9]{40}$ ]]
[[ -f $package && ${package##*/} == kitos-release-*.pkg.tar.zst ]]
gpg --batch --list-secret-keys "$fingerprint" >/dev/null

# A fresh directory keeps a failed signing run away from the live repository.
mkdir -- "$destination"
cp -- "$package" "$destination/"
cd "$destination"
name=${package##*/}
gpg --batch --local-user "$fingerprint" --detach-sign "$name"
repo-add --sign --key "$fingerprint" kitquenos.db.tar.gz "$name"
# Static hosts need actual files at the paths pacman requests.
for file in kitquenos.db kitquenos.db.sig; do
    cp --dereference -- "$file" "$file.upload"
    mv -f -- "$file.upload" "$file"
done
gpg --batch --armor --export "$fingerprint" > kitquenos-release-key.asc
