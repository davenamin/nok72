# Backing up the phone

Do this before writing anything to the phone. Some partitions hold data that
belongs to your phone alone, such as the IMEI and the radio and display
calibration. If those are lost, they cannot be downloaded again.

**Keep the backup private and never add it to this repository.**

## 1. Save your own files

Copy photos and other files off the phone first. The steps below do not include
them. With USB debugging on (next step), this copies the shared storage:

```sh
adb pull /sdcard phone-files
```

App data is not included. Use LineageOS's own backup, under Settings > System >
Backup, for that.

## 2. Prepare

On the computer, install Python 3.8 or newer and Android's
[platform-tools](https://developer.android.com/tools/releases/platform-tools),
and make sure `adb` runs in a terminal.

On the phone, in LineageOS:

1. Open Settings > About phone and tap **Build number** seven times.
2. Open Settings > System > Developer options. Turn on **USB debugging** and
   **Rooted debugging**.
3. Turn on airplane mode, so the radio data does not change during the copy.
4. Connect the phone by USB, unlock it, and accept the debugging prompt.

## 3. Copy the partitions

From this repository, naming a new folder outside it:

```sh
python3 tools/backup-partitions.py ../nokia-7.2-backup
```

On Windows, use `py` instead of `python3`. The phone is only read, not changed.
Every copy is compared with the phone, and the last line must say that all
partitions were copied and verified. If it says the backup is incomplete, run it
again with another new folder.

It copies every partition except internal storage, `system`, `vendor` and
scratch space. `info.txt` records the sizes and the active slot.

### Without the script

For one partition at a time, here `persist`:

```sh
adb root
adb pull /dev/block/by-name/persist persist.img
adb shell sha256sum /dev/block/by-name/persist
sha256sum persist.img
```

The two checksums must match. Repeat for `boot_a`, `boot_b`, `dtbo_a`, `dtbo_b`,
`modemst1`, `modemst2`, `fsg`, `fsc`, `pwinfo` and `elableinfo`. On Windows, use
`certutil -hashfile persist.img SHA256` for the last command.

## 4. Keep it safe

- Store two copies, at least one of them off this computer.
- Check a copy at any time by running `sha256sum -c SHA256SUMS` in its folder.
- Keep the LineageOS zip you installed. It holds `system` and `vendor`.
- Turn Rooted debugging off again.

## Restoring

Only restore what is actually broken, and only to the same phone. For the boot
image, use fastboot:

```sh
fastboot flash boot_a boot_a.img
```

For a calibration partition, from LineageOS with Rooted debugging on:

```sh
adb root
adb push persist.img /data/local/tmp/
adb shell dd if=/data/local/tmp/persist.img of=/dev/block/by-name/persist
adb shell sync
adb reboot
```

Check the partition name twice: `dd` overwrites without asking. Leave `xbl`,
`abl`, `tz`, `rpm`, `hyp` and `pmic` alone. A bad write there can stop the phone
from starting at all, even in fastboot. Restoring has not been tried on this
phone.
