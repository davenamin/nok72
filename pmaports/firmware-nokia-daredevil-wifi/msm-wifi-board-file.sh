#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Build the ath10k driver's board-2.bin from the calibration files that Android
# phones with WCN3990 Wi-Fi keep in their modem partition. Runs after
# msm-firmware-loader, which links these files into one directory, and before
# the modem starts, because that makes the driver ask for the file.
#
# Android's cnss-daemon picks the file by the board number that the Wi-Fi
# firmware reports:
#   0xff             bdwlan.bin
#   less than 0x100  bdwlan.bXX   (hexadecimal, two digits)
#   others           bdwlan.XXX   (hexadecimal, three digits)
# The driver looks for the same number by name in board-2.bin.
#
# Usage: msm-wifi-board-file.sh [FIRMWARE_DIR]
set -eu

fw=${1:-/run/msm-firmware-loader/target}
out=$fw/ath10k/WCN3990/hw1.0/board-2.bin

if [ -e "$out" ]; then
	echo "$out exists already, leaving it alone"
	exit 0
fi

# 32-bit little-endian number
le32() {
	# shellcheck disable=SC2059
	printf "$(printf '\\%03o\\%03o\\%03o\\%03o' $(($1 & 255)) \
		$(($1 >> 8 & 255)) $(($1 >> 16 & 255)) $(($1 >> 24 & 255)))"
}

# Fill up to a multiple of four bytes, given the length so far
pad() {
	case $(($1 % 4)) in
	1) printf mmm ;;
	2) printf mm ;;
	3) printf m ;;
	esac
}

# Rounded up to a multiple of four bytes
padded() {
	echo $((($1 + 3) / 4 * 4))
}

# One entry: header (type 0), then name (type 0) and data (type 1) inside it
entry() {
	name="bus=snoc,qmi-board-id=$1"
	size=$(wc -c < "$2")
	le32 0
	le32 $((8 + $(padded ${#name}) + 8 + $(padded "$size")))
	le32 0
	le32 ${#name}
	printf %s "$name"
	pad ${#name}
	le32 1
	le32 "$size"
	cat "$2"
	pad "$size"
}

mkdir -p "${out%/*}"
tmp=$out.tmp
trap 'rm -f "$tmp"' EXIT

printf 'QCA-ATH10K-BOARD\0mmm' > "$tmp"
boards=
for file in "$fw"/bdwlan.*; do
	[ -s "$file" ] || continue
	case ${file##*/} in
	bdwlan.bin)
		id=ff ;;
	bdwlan.bff)
		continue ;; # not used by Android either
	bdwlan.b[0-9a-f][0-9a-f] | bdwlan.[1-9a-f][0-9a-f][0-9a-f])
		id=${file##*.}
		[ ${#id} -eq 3 ] && [ "${id#b}" != "$id" ] && id=${id#b}
		# The driver writes numbers without leading zeros
		id=$(printf %x "0x$id") ;;
	*)
		continue ;;
	esac
	entry "$id" "$file" >> "$tmp"
	boards="$boards $id"
done

if [ -z "$boards" ]; then
	echo "no bdwlan files in $fw, Wi-Fi will not work" >&2
	echo "is the modem partition of this slot empty?" >&2
	exit 1
fi

mv "$tmp" "$out"
echo "wrote $out for board numbers:$boards"
