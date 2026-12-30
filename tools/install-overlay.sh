#!/bin/sh
# Add the Nokia 7.2 to a pmaports checkout. Run it again to update.
# Usage: install-overlay.sh PMAPORTS_DIR
# Afterwards run: pmbootstrap checksum linux-postmarketos-qcom-sdm660
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
dev=$1/device/testing
linux=$dev/linux-postmarketos-qcom-sdm660
config=$linux/config-postmarketos-qcom-sdm660.aarch64
changed=

[ -f "$linux/APKBUILD" ] || { echo "no SDM660 kernel package in $1" >&2; exit 1; }
[ -f "$config" ] || { echo "no kernel config at $config" >&2; exit 1; }

for pkg in alsa-ucm-conf-nokia-daredevil device-nokia-daredevil \
	firmware-nokia-daredevil firmware-nokia-daredevil-wifi; do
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

# Enable a driver, listing it before the given neighbour in the config
enable() {
	grep -q "^$1=m" "$config" && return
	sed -i -e "/^# $1 is not set\$/d" -e "s/^.*$2[ =].*\$/$1=m\n&/" "$config"
	grep -q "^$1=m" "$config" || { echo "could not edit $config" >&2; exit 1; }
	changed=1
}
enable CONFIG_TOUCHSCREEN_FOCALTECH_FT8719_SPI CONFIG_TOUCHSCREEN_HIMAX_HX83112B
enable CONFIG_DRM_PANEL_NOKIA_DAREDEVIL CONFIG_DRM_PANEL_NOVATEK_NT35510
enable CONFIG_SND_SOC_AW8738 CONFIG_SND_SOC_AW88395
enable CONFIG_IIO_QCOM_SMGR_LIGHT CONFIG_PA12203001
enable CONFIG_I2C_QCOM_CCI CONFIG_I2C_QCOM_GENI
enable CONFIG_VIDEO_HI846 CONFIG_VIDEO_HI847
enable CONFIG_VIDEO_S5KGM1SP CONFIG_VIDEO_S5KJN1
enable CONFIG_VIDEO_DW9719 CONFIG_VIDEO_DW9768

# A higher release makes pmbootstrap build this instead of downloading
if [ "$changed" ]; then
	rel=$(sed -n 's/^pkgrel=//p' "$linux/APKBUILD")
	sed -i "s/^pkgrel=.*/pkgrel=$((rel + 1))/" "$linux/APKBUILD"
fi
echo "Installed. Now run: pmbootstrap checksum linux-postmarketos-qcom-sdm660"
