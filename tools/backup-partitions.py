#!/usr/bin/env python3
"""Copy a Nokia 7.2's partitions to this computer over USB and verify each copy.

Usage: backup-partitions.py OUTPUT_DIR

The phone must be running LineageOS with USB debugging and Rooted debugging on.
Nothing on the phone is changed. The result holds the phone's IMEI and
calibration data, so keep it private.

Skipped: internal storage (encrypted, so a raw copy is useless), system and
vendor (part of the LineageOS download), and scratch space.
"""
import hashlib
import pathlib
import re
import subprocess
import sys

BY_NAME = "/dev/block/by-name"
SKIP = re.compile(r"(userdata|cache|rawdump|ramdump|logdump|(system|vendor)(_[ab])?|mmcblk.*)$")
# Cannot be downloaded again, or needed to return to LineageOS
IMPORTANT = ["boot_a", "boot_b", "dtbo_a", "dtbo_b", "persist", "modemst1",
             "modemst2", "fsg", "fsc", "pwinfo", "elableinfo"]
TRIES = 3
# Covers the main partition table
GPT_BYTES = 34 * 512


def adb(*args):
    r = subprocess.run(["adb", *args], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    return r.returncode, r.stdout.decode(errors="replace").strip()


def shell(command):
    code, out = adb("shell", command)
    if code:
        raise RuntimeError(f"'{command}' failed on the phone: {out}")
    return out


def get_root():
    code, out = adb("get-state")
    if code or out.splitlines()[-1] != "device":
        sys.exit(f"No usable phone: {out}\nConnect one phone and accept the prompt on its screen.")
    _, out = adb("root")
    adb("wait-for-device")
    if shell("id -u") != "0":
        sys.exit(f"No root access: {out}\nTurn on Rooted debugging in Developer options.")


def fetch(read_command, path):
    """Stream a command's output from the phone to a file, return size and hash."""
    digest, size = hashlib.sha256(), 0
    with open(path, "wb") as f, subprocess.Popen(
            ["adb", "exec-out", read_command], stdout=subprocess.PIPE) as p:
        while block := p.stdout.read(1 << 20):
            f.write(block)
            digest.update(block)
            size += len(block)
    return size, digest.hexdigest()


def backup(name, size, out_dir):
    """Return the hash of a verified copy, or None."""
    device, part = f"{BY_NAME}/{name}", out_dir / f"{name}.partial"
    for _ in range(TRIES):
        got, digest = fetch(f"cat {device}", part)
        # Read again on the phone: this also catches data that changed meanwhile
        if got == size and shell(f"sha256sum {device}").split()[0] == digest:
            part.rename(out_dir / f"{name}.img")
            return digest
    part.unlink()
    return None


def main():
    if len(sys.argv) != 2 or sys.argv[1].startswith("-"):
        sys.exit(__doc__)
    out_dir = pathlib.Path(sys.argv[1]).resolve()
    repo = pathlib.Path(__file__).resolve().parent.parent
    if out_dir == repo or repo in out_dir.parents:
        sys.exit("Choose a folder outside this repository: the backup is private.")
    if out_dir.exists():
        sys.exit(f"{out_dir} already exists. Choose a new folder.")

    try:
        get_root()
    except FileNotFoundError:
        sys.exit("adb was not found. Install Android's platform-tools.")

    names = shell(f"ls {BY_NAME}").split()
    wanted = [n for n in names if not SKIP.match(n)]
    if not wanted:
        sys.exit(f"Found no partitions in {BY_NAME}")
    out_dir.mkdir(parents=True)
    shell("sync")

    info = [f"{p}: {shell('getprop ' + p)}" for p in
            ("ro.product.device", "ro.lineage.version", "ro.boot.slot_suffix")]
    info.append("skipped: " + " ".join(n for n in names if n not in wanted))
    sums, failed = [], []
    for i, name in enumerate(wanted, 1):
        size = int(shell(f"blockdev --getsize64 {BY_NAME}/{name}"))
        info.append(f"{name}: {size} bytes, {shell(f'readlink {BY_NAME}/{name}')}")
        print(f"[{i}/{len(wanted)}] {name}, {size / 2**20:.1f} MiB", end=" ", flush=True)
        digest = backup(name, size, out_dir)
        print("ok" if digest else "FAILED", flush=True)
        if digest:
            sums.append(f"{digest}  {name}.img\n")
        else:
            failed.append(name)

    size, digest = fetch(f"head -c {GPT_BYTES} /dev/block/mmcblk0", out_dir / "partition-table.bin")
    with open(out_dir / "partition-table.bin", "rb") as f:
        table = f.read()
    if size == GPT_BYTES and table[512:520] == b"EFI PART":
        sums.append(f"{digest}  partition-table.bin\n")
    else:
        failed.append("partition table")

    (out_dir / "info.txt").write_text("\n".join(info) + "\n", encoding="utf-8")
    with open(out_dir / "SHA256SUMS", "w", encoding="ascii", newline="\n") as f:
        f.writelines(sums)

    missing = [n for n in IMPORTANT if n not in names]
    if missing:
        print(f"Not found on this phone: {' '.join(missing)}")
    if failed:
        print(f"NOT backed up: {' '.join(failed)}")
    if failed or missing:
        sys.exit("The backup is incomplete.")
    print(f"All {len(wanted)} partitions copied and verified in {out_dir}")


if __name__ == "__main__":
    try:
        main()
    except RuntimeError as e:
        sys.exit(f"\n{e}\nStopped early. The backup is incomplete: start again with a new folder.")
