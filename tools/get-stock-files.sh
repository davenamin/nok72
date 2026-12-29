#!/bin/sh
# Download the useful parts of Nokia's original software for the Nokia 7.2:
# firmware, calibration data, settings and the hardware description.
# Usage: get-stock-files.sh [DIR]     (about 150 MB, default: ./stock)
#
# Only for looking things up and for tests. The port does not need these files,
# it reads the phone's own. They belong to HMD, Qualcomm and others, so do not
# commit them. See docs/stock.md.
set -eu

url=https://github.com/TheHardGamer/nokia_daredevil_dump
# Android 9, build 00WW_1_390 of December 2019
commit=f2d4d1a19745382301cf495dca4d51045a3793d0

dir=${1:-stock}
[ ! -e "$dir" ] || { echo "$dir exists already" >&2; exit 1; }

# The commit id is a checksum of all files, so they cannot have been changed
git init -q "$dir"
cd "$dir"
git remote add origin "$url"
git config remote.origin.promisor true
git config remote.origin.partialclonefilter blob:none
git config core.sparseCheckout true
cat > .git/info/sparse-checkout <<-'EOF'
	/modem/
	/vendor/build.prop
	/vendor/etc/
	/vendor/firmware/
	/boot.img
	/dtbo.img
EOF
git fetch -q --depth 1 --filter=blob:none origin "$commit"
git checkout -q --detach "$commit"
echo "Downloaded to $dir"
