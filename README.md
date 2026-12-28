# Nura on the Nokia 7.2

Work towards running [Nura](https://nura.eco) (formerly postmarketOS) on the
HMD Global Nokia 7.2, codename `DDV_sprout` / "Daredevil".

**Status: nothing here has been run on a phone yet.** The full image builds,
and its kernel and startup system run in an emulator with a framebuffer like the
phone's. That does not test any of the phone's own hardware, so whether it boots
there is unknown.

## Contents

| Path | What it is |
|---|---|
| `kernel/sdm660-nokia-daredevil.dts` | Device tree for first bring-up |
| `kernel/0001-*.patch` | The same file as a patch for `sdm660-mainline/linux` v7.2.15 |
| `kernel/0002-*.patch` | The SPI bus that the touch controller uses |
| `kernel/0003-*.patch` | Driver for the FocalTech touch controller |
| `tools/get-touch-firmware.py` | Fetches the firmware that driver needs |
| `pmaports/device-nokia-daredevil/` | Nura device package |
| `tools/install-overlay.sh` | Adds the patches and package to a pmaports checkout |
| `tools/build-dtb.sh` | Compiles the device tree on its own (the kernel tree needs patch 0002) |
| `docs/hardware.md` | What the phone contains, and where each fact came from |

## What the first draft covers

Screen (through the picture the bootloader leaves on), internal storage,
microSD, buttons, USB networking to a computer, and touch on one of the two
panel versions.

Left off on purpose until that boots: native display, GPU, modem, Wi-Fi,
Bluetooth, audio, charging, cameras, sensors, NFC and fingerprint.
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
2. Try loading the image without writing anything: `fastboot boot boot.img`.
   Forum reports disagree on whether the Nokia 7.2 supports this.
3. If it is refused, write only the unused slot's boot partition. Find the
   current slot with `fastboot getvar current-slot`. If it is `a`:

   ```sh
   fastboot flash boot_b boot.img
   fastboot set_active b
   fastboot reboot
   ```

   To return to LineageOS, enter fastboot again and run
   `fastboot set_active a`. Swap the letters if the current slot is `b`. This
   leaves LineageOS and its data alone, but replaces whatever was in the other
   slot's boot partition, so back that up in step 1 too. Not yet tried on this
   phone.
4. Good signs: the Nura splash or text on screen, or a new USB network device
   on the computer. This image alone has no system to start, so stopping at an
   error message still counts as success.

For the first test, a debug image is more useful. It shows kernel messages and
stops at a root shell instead of looking for a system. To make one, remove
`quiet splash` from the boot image's command line and add
`ignore_loglevel pmos.debug-shell`. If USB works, the computer gets a network
device and `telnet 172.16.42.1` opens the shell.

Do not run `pmbootstrap flasher` until one of these has worked. It overwrites
Android, including everything in internal storage.

## Touch

The touch driver has not run on a phone yet. It needs the full system installed
and only supports the Tianma panel ([details](docs/hardware.md#touch)). It needs firmware that cannot
be shipped here. On the computer, run
`tools/get-touch-firmware.py ft8719-nokia-daredevil.bin`. Copy the file to
`/lib/firmware/focaltech/` on the phone and restart.
