#!/usr/bin/env python3
"""Fetch the Nokia 7.2's FocalTech touch firmware from HMD's kernel source.

Usage: get-touch-firmware.py OUTPUT.bin [LOCAL_COPY.i]

The firmware is proprietary, so it is not kept in this repository. This takes
version 0x09, the one LineageOS 21 uses, and checks that it is intact. Copy the
result to /lib/firmware/focaltech/ft8719-nokia-daredevil.bin on the phone.
"""
import hashlib
import re
import sys
import urllib.request

COMMIT = "af00272ec2fd7b3578b5488ffe081e21b01ee32f"
URL = ("https://raw.githubusercontent.com/HMD-OSS-Archive/android_kernel_nokia_7.2/"
       f"{COMMIT}/drivers/input/touchscreen/focaltech_touch/include/firmware/"
       "FT8719_FDK_TM6P3_NOKIA_VER0x09_SPI_20190905_app.i")
SHA256 = "7570c4188409556f6317ec380e88d24607c4b1433fc8ae3e45dacf3cf9ffc816"


def main():
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    if len(sys.argv) == 3:
        with open(sys.argv[2], encoding="ascii") as f:
            text = f.read()
    else:
        with urllib.request.urlopen(URL, timeout=60) as f:
            text = f.read().decode("ascii")

    data = bytes(int(x, 16) for x in re.findall(r"\b0[xX]([0-9a-fA-F]{1,2})\b", text))
    if hashlib.sha256(data).hexdigest() != SHA256:
        sys.exit("checksum mismatch, not writing anything")

    # The second 64 KiB is a factory test image that the driver does not use
    with open(sys.argv[1], "wb") as f:
        f.write(data[:0x10000])
    print(f"wrote {sys.argv[1]}")


if __name__ == "__main__":
    main()
