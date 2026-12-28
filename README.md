# Nura on the Nokia 7.2

Work towards running [Nura](https://nura.eco) (formerly postmarketOS) on the
HMD Global Nokia 7.2, codename `DDV_sprout` / "Daredevil".

**Status: nothing here has been run on a phone yet.** The device tree compiles
and passes the kernel's schema checks. Whether it boots is unknown.

## Contents

| Path | What it is |
|---|---|
| `kernel/sdm660-nokia-daredevil.dts` | Device tree for first bring-up |
| `kernel/0001-*.patch` | The same file as a patch for `sdm660-mainline/linux` v7.2.15 |
| `pmaports/device-nokia-daredevil/` | Nura device package |
| `tools/install-overlay.sh` | Adds both to a pmaports checkout |
| `tools/build-dtb.sh` | Compiles the device tree on its own |
| `docs/hardware.md` | What the phone contains, and where each fact came from |

## What the first draft covers

Screen (through the picture the bootloader leaves on), internal storage,
microSD, buttons, and USB networking to a computer.

Left off on purpose until that boots: native display, touch, GPU, modem,
Wi-Fi, Bluetooth, audio, charging, cameras, sensors, NFC and fingerprint.
**The phone will not manage charging from Linux at this stage.**

## Building

Needs a Linux computer with `pmbootstrap`.

```sh
pmbootstrap init                      # any device for now; this fetches pmaports
tools/install-overlay.sh "$(pmbootstrap config aports)"
pmbootstrap checksum linux-postmarketos-qcom-sdm660
pmbootstrap init                      # now choose nokia / daredevil
pmbootstrap install
pmbootstrap export
```

## First test

1. Back up the phone, including the `boot`, `dtbo`, `persist`, `modemst1`,
   `modemst2`, `fsg`, `fsc`, `pwinfo` and `elableinfo` partitions. All but
   `boot` and `dtbo` hold data specific to the phone, such as radio and display
   calibration, that cannot be downloaded again.
2. Load the image without writing anything: `fastboot boot boot.img`. It is not
   yet known whether this bootloader allows that.
3. Good signs: the Nura splash or text on screen, or a new USB network device
   on the computer.

Do not run `pmbootstrap flasher` until step 2 has been tried. It overwrites
Android, including everything in internal storage.
