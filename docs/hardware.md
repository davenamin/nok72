# Nokia 7.2 hardware notes

Unless marked otherwise, facts come from the vendor device tree inside
`twrp-3.7.0_12-0-DDV_sprout-20231016-1650.img`
([source](https://sourceforge.net/projects/ddv-sprout/files/TWRP/),
MD5 `2c670fa0a3571f32450504a3f81c7c56`). The tree in
`lineage-21.0-20240901-UNOFFICIAL-Daredevil.zip` is identical, property for
property. Nothing has been checked on a phone yet.

The image holds two trees, SDM660 and SDM636. The SDM660 one applies here.

## Parts

| Part | Details | Mainline driver (v7.2.15-sdm660) |
|---|---|---|
| SoC | SDM660, PM660 + PM660L | yes |
| Display bridge | Pixelworks Iris 3, "px8418"; reset gpio25; 1.8 V from L13A | **none found** |
| Panel, variant 1 (default) | Tianma, FT8719, 1080x2340, video mode | `panel-ebbg-ft8719` is a different panel using the same chip |
| Panel, variant 2 | HLT, HX83112A, 1080x2340, video mode | `panel-himax-hx83112a` is written for another phone |
| Panel control | reset gpio53, TE gpio59, PM660L WLED backlight, strings 0-2 | yes |
| Touch, variant 1 | FocalTech on SPI `c178000`, CS0, 5 MHz | the `edt-ft5x06` driver is I2C |
| Touch, variant 2 | Himax on the same SPI bus, CS1, 10 MHz | `himax_hx83112b` needs checking for SPI |
| Touch control | IRQ gpio67, reset gpio66, 1.8 V from L11A | |
| NFC | `sec-nfc` on I2C `c1b6000`, address 0x27 | `s3fwrn5` likely |
| SAR sensor | `abov_sar` on I2C `c1b7000`, address 0x20 | not checked |
| Fingerprint | Sunwave, Silead or CDFinger; IRQ gpio72, reset gpio20 | no |
| Cameras | S5KGM1SP rear, S5K3T1SP front, HI846 or GC8034 wide, HI556 | not checked |
| Wi-Fi, Bluetooth | WCN3990 | yes, needs firmware from the phone |
| microSD | card detect gpio54 | yes |
| Keys | power; volume down on PMIC reset line; volume up on PM660L gpio7; gpio75 and gpio113 also set up as keys | yes |

The Nura wiki lists the screen as 1080x2280. The vendor tree says 1080x2340 for
both panels, and that is used here.

## The display bridge

All picture data passes through the Iris chip, which has no mainline driver.
The first draft avoids it by drawing into the memory the bootloader already
shows on screen (0x9d400000). Consequences: no GPU acceleration through the
normal display path, and the screen will probably not come back after being
turned off. A native display needs the chip put into pass-through mode. The
vendor tree includes its start-up sequences.

## Differences from the Nokia 6.1 (`nokia-pl2`)

The 6.1 is already in Nura and is the closest template, but these differ:

| | Nokia 6.1 | Nokia 7.2 |
|---|---|---|
| PM660 L18 | 1.8 V | **2.85 V**, always on |
| Volume up / down | PMIC reset line / gpio7 | gpio7 / PMIC reset line |
| Touch bus | I2C | SPI |
| Display bridge | none | Iris |

## Boot image

Header version 0, page size 4096, kernel 0x8000, ramdisk 0x1000000, tags 0x100,
device tree appended to the kernel. A/B slots: `boot`, `dtbo`, `system`,
`vendor`, `vbmeta`. There is no separate recovery partition.

These values match `BoardConfig.mk` in
[TWRP's device files](https://github.com/TeamWin/android_device_nokia_DDV_sprout),
which also give the second-stage address (0xf00000) and the `boot` partition
size: 64 MiB, so a Nura boot image has to be smaller than that.

[TWRP's page for this phone](https://twrp.me/nokia/nokia7.2.html) says to use
`fastboot flash recovery`. That is generic text and cannot work here, because
the phone has no recovery partition.

Boot IDs: msm-id `0x13d 0`, board-id `8 0`. LineageOS 21 uses the same header
layout as TWRP.

### The `dtbo` partition

LineageOS ships two overlays: one for SDM636 that patches the node labelled
`tavil_snd`, and an empty one for SDM660 that targets `slim_aud`. An overlay
whose target is missing cannot be applied, and that may stop the boot. Our tree
therefore has a placeholder node with both labels, and is built with symbols.
Both overlays apply to it with `fdtoverlay`, so `dtbo` should not need erasing.

## Firmware

| Firmware | Where it is |
|---|---|
| GPU (`a512_zap`, `a530_*`) | LineageOS `vendor` partition, `/firmware` |
| Iris 3 bridge (`iris3.fw`, `HLT-iris3.fw`) | same |
| Himax touch (`Himax_firmware.bin`) | same |
| NFC (`sec_s3nrn82_firmware.bin`) | same |
| Modem and Wi-Fi | the phone's own `modem` partition, not in LineageOS |
| Bluetooth | the phone's own `bluetooth` partition, not in LineageOS |
| DSP libraries | the phone's own `dsp` partition, not in LineageOS |

These are proprietary files and are not stored in this repository. The
September 2024 LineageOS build uses Nokia's own vendor partition from stock
Android 10 build 2.340 (June 2020).

The `pwinfo` partition holds Pixelworks display calibration for the individual
phone. It cannot be downloaded again, so back it up.

## Open questions

- Does `fastboot boot` work? One XDA user says no for this phone. The TWRP
  thread installs with `fastboot flash boot` instead.
- Is the bootloader framebuffer really 32-bit at 0x9d400000? The address comes
  from the vendor tree. The pixel format is assumed from the Redmi Note 7 and
  Nokia 6.1. A wrong format gives garbled colours or skewed text, not damage.
- Which panel and touch variant does this phone have?
- microSD card detect polarity.
