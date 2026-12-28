#!/bin/sh
# Add the Nokia 7.2 to a pmaports checkout. Run it again to update.
# Usage: install-overlay.sh PMAPORTS_DIR
# Afterwards run: pmbootstrap checksum linux-postmarketos-qcom-sdm660
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
dev=$1/device/testing
linux=$dev/linux-postmarketos-qcom-sdm660
config=$linux/config-postmarketos-qcom-sdm660.aarch64
option=CONFIG_TOUCHSCREEN_FOCALTECH_FT8719_SPI
changed=

[ -f "$linux/APKBUILD" ] || { echo "no SDM660 kernel package in $1" >&2; exit 1; }
[ -f "$config" ] || { echo "no kernel config at $config" >&2; exit 1; }

for pkg in device-nokia-daredevil firmware-nokia-daredevil; do
	mkdir -p "$dev/$pkg"
	cp "$here/pmaports/$pkg"/* "$dev/$pkg/"
done

last='config-\$_flavor.aarch64'
for file in "$here"/kernel/*.patch; do
	patch=${file##*/}
	cmp -s "$file" "$linux/$patch" || { cp "$file" "$linux/"; changed=1; }
	if ! grep -q "$patch" "$linux/APKBUILD"; then
		sed -i "s|^\t$last\$|&\n\t$patch|" "$linux/APKBUILD"
		grep -q "$patch" "$linux/APKBUILD" || { echo "could not edit $linux/APKBUILD" >&2; exit 1; }
		changed=1
	fi
	last=$patch
done

if ! grep -q "^$option=m" "$config"; then
	sed -i "s/^.*CONFIG_TOUCHSCREEN_HIMAX_HX83112B[ =].*\$/$option=m\n&/" "$config"
	grep -q "^$option=m" "$config" || { echo "could not edit $config" >&2; exit 1; }
	changed=1
fi

# A higher release makes pmbootstrap build this instead of downloading
if [ "$changed" ]; then
	rel=$(sed -n 's/^pkgrel=//p' "$linux/APKBUILD")
	sed -i "s/^pkgrel=.*/pkgrel=$((rel + 1))/" "$linux/APKBUILD"
fi
echo "Installed. Now run: pmbootstrap checksum linux-postmarketos-qcom-sdm660"
