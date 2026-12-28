#!/bin/sh
# Add the Nokia 7.2 to a pmaports checkout.
# Usage: install-overlay.sh PMAPORTS_DIR
# Afterwards run: pmbootstrap checksum linux-postmarketos-qcom-sdm660
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
dev=$1/device/testing
linux=$dev/linux-postmarketos-qcom-sdm660
patch=0001-arm64-dts-qcom-add-nokia-daredevil.patch

[ -f "$linux/APKBUILD" ] || { echo "no SDM660 kernel package in $1" >&2; exit 1; }

mkdir -p "$dev/device-nokia-daredevil"
cp "$here"/pmaports/device-nokia-daredevil/* "$dev/device-nokia-daredevil/"
cp "$here/kernel/$patch" "$linux/"
if ! grep -q "$patch" "$linux/APKBUILD"; then
	sed -i "s|^\tconfig-\$_flavor.aarch64\$|&\n\t$patch|" "$linux/APKBUILD"
	# A higher release makes pmbootstrap build this instead of downloading
	rel=$(sed -n 's/^pkgrel=//p' "$linux/APKBUILD")
	sed -i "s/^pkgrel=.*/pkgrel=$((rel + 1))/" "$linux/APKBUILD"
	grep -q "$patch" "$linux/APKBUILD" || { echo "could not edit $linux/APKBUILD" >&2; exit 1; }
fi
echo "Installed. Now run: pmbootstrap checksum linux-postmarketos-qcom-sdm660"
