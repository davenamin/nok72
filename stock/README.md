# Nokia's original software

Files from Nokia's Android 9 for this phone (`DDV_sprout`, build 00WW_1_390 of
December 2019). They are for looking things up and for tests, and **nothing here
gets installed**: the phone has its own, newer versions and Nura reads them from
there.

**Do not write these files to a phone.** The versions may not match the rest of
its software. To restore a phone, use [its own backup](../docs/backup.md).

They are unchanged copies from
[TheHardGamer/nokia_daredevil_dump](https://github.com/TheHardGamer/nokia_daredevil_dump),
commit `f2d4d1a19745382301cf495dca4d51045a3793d0`, under the same paths. The
exception is `device-tree/`, which was converted to text from that copy's
`boot.img` and `dtbo.img`. The files belong to HMD, Qualcomm, Pixelworks and
others. Any licence in this repository does not apply to them.

## What is here

| Files | Useful for |
|---|---|
| `device-tree/` | Nokia's hardware description and its two overlays |
| `modem/image/bdwlan.*`, `wlanmdsp.mbn` | Wi-Fi calibration and firmware |
| `modem/image/adsp.*`, `cdsp.*` | Sound and sensor processor firmware |
| `modem/image/venus.*` | Video decoding firmware |
| `modem/image/*.jsn` | Names of the services on each processor |
| `modem/verinfo/` | Versions of all firmware parts |
| `vendor/etc/mixer_paths.xml`, `audio_*`, `acdbdata/` | Sound settings and calibration |
| `vendor/etc/sensors/`, `vendor/etc/camera/` | Sensor and camera settings |
| `vendor/etc/thermal-engine.conf` | What Android does when the phone gets warm |
| `vendor/etc/wifi/` | Settings of Android's Wi-Fi driver |
| `vendor/etc/libnfc-sec-vendor.conf`, `vendor/firmware/sec_s3nrn82*` | NFC |
| `vendor/firmware/iris3*`, `HLT*`, `File_iris3*` | Iris display chip |
| `vendor/firmware/a512_zap.*`, `a530_*` | Graphics |
| `vendor/firmware/Himax_firmware.bin` | Touch on the HLT panel |
| `vendor/firmware/AbovCapSense.BIN` | Sensor that notices a nearby body |

Left out: the modem firmware and its operator settings (about 70 MB), the kernel,
apps, copy protection and fingerprint software. The source has no `bluetooth`,
`dsp` or `persist` partition.

## What it showed

- **Wi-Fi:** the phone's calibration files have the names that our script expects.
  The [emulator test](../docs/hardware.md#wi-fi-and-bluetooth) passes with them.
- **Memory:** Nokia's modem and sound processor firmware fit the areas that the
  kernel reserves for them.
- **Hardware description:** the same as the one in LineageOS, which this port is
  based on. The only differences are in sound software links, a kind of storage
  that this phone does not have, two processor and memory settings for Android's
  own drivers, and the order of the two overlays.
- **Display, graphics and touch:** the Iris, GPU and Himax firmware and the Iris
  parameter files are identical to those in LineageOS.
- **Sound:** `mixer_paths.xml` has the same settings as in LineageOS.
- **Charging:** the temperatures at which Android lowers the
  [charging current](../docs/hardware.md#battery-and-charging). LineageOS has the
  same.
