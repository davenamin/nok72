# Nokia's original software

A copy of Nokia's Android 9 for this phone (`DDV_sprout`, build 00WW_1_390 of
December 2019) is public at
[TheHardGamer/nokia_daredevil_dump](https://github.com/TheHardGamer/nokia_daredevil_dump).
Unlike LineageOS it includes the `modem` partition. To download the useful parts:

```sh
tools/get-stock-files.sh        # about 150 MB, into stock/
```

**The port does not need these files.** The phone has its own, newer versions and
Nura reads them from there. They belong to HMD, Qualcomm and others, so they are
not in this repository, and git ignores the `stock/` folder. **Do not write them
to a phone either:** the versions may not match the rest of its software. To
restore a phone, use [its own backup](backup.md).

## What is in it

| Files | Useful for |
|---|---|
| `modem/image/bdwlan.*`, `wlanmdsp.mbn` | Wi-Fi calibration and firmware |
| `modem/image/modem.*`, `mba.mbn` | Modem firmware |
| `modem/image/adsp.*`, `cdsp.*` | Sound and sensor processor firmware |
| `modem/image/venus.*` | Video decoding firmware |
| `vendor/etc/mixer_paths.xml`, `audio_platform_info.xml`, `acdbdata/` | Sound settings |
| `vendor/etc/sensors/`, `vendor/etc/camera/` | Sensor and camera settings |
| `vendor/etc/thermal-engine.conf` | What Android does when the phone gets warm |
| `vendor/firmware/` | GPU, Iris, touch and NFC firmware |
| `boot.img`, `dtbo.img` | Nokia's kernel and hardware description |

Not included: the `bluetooth`, `dsp` and `persist` partitions.

## What it showed

- **Wi-Fi:** the phone's calibration files have the names that our script expects.
  The [emulator test](hardware.md#wi-fi-and-bluetooth) passes with them.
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
  [charging current](hardware.md#battery-and-charging). LineageOS has the same.
