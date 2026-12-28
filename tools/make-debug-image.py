#!/usr/bin/env python3
"""Turn a Nura boot image into one that shows kernel messages and stops at a shell.

Usage: make-debug-image.py boot.img OUTPUT.img
"""
import sys

if len(sys.argv) != 3:
    sys.exit(__doc__)
with open(sys.argv[1], "rb") as f:
    image = bytearray(f.read())
# Version 0 header: the command line is 512 bytes at offset 64
if image[:8] != b"ANDROID!" or image[40:44] != bytes(4):
    sys.exit("not a version 0 Android boot image")
words = image[64:576].split(b"\0")[0].decode("ascii").split()
words = [w for w in words if w not in ("quiet", "splash")]
for w in ("ignore_loglevel", "pmos.debug-shell"):
    if w not in words:
        words.append(w)
line = " ".join(words).encode("ascii")
if len(line) > 511:
    sys.exit("the command line is too long")
image[64:576] = line.ljust(512, b"\0")
with open(sys.argv[2], "wb") as f:
    f.write(image)
print(f"wrote {sys.argv[2]}")
