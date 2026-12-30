# Plan for the port

Researched on 29 December 2026. Nothing has run on a Nokia 7.2 yet, so every
"likely" below is a judgement from other phones and from the source code.

## What to aim for

| Goal | What works | How realistic |
|---|---|---|
| **A. Pocket computer** | Screen, touch, graphics, battery and charging, Wi-Fi, Bluetooth, sound, vibration | Realistic. Other phones with this chip and kernel do most of it. The one big unknown is this phone's display chip. |
| **B. Data and messages** | SMS, mobile data, sensors, USB accessories | Possible. The code exists but is new and not all in Nura. |
| **C. Main phone** | Calls, a full day of battery, cameras | Not something to count on. No phone with this chip has working calls in Nura yet. |

The plan goes for A first. A is useful by itself, and B and C need it anyway.

## The phones to copy from

The [sdm660-mainline](https://github.com/sdm660-mainline/linux) kernel, which we
already use, covers about 20 phones. Closest to ours are the Redmi Note 7
(`lavender`, best supported), the Mi A2 (`jasmine`, also Android One with A/B
slots) and the Nokia 6.1 (`pl2`).

| Feature | [Redmi Note 7](https://wiki.nura.eco/index.php?title=Xiaomi_Redmi_Note_7_(xiaomi-lavender)) | [Mi A2](https://wiki.nura.eco/index.php?title=Xiaomi_Mi_A2_(xiaomi-jasmine_sprout)) |
|---|---|---|
| Screen, touch, 3D graphics | yes | yes |
| Battery, Wi-Fi, Bluetooth, vibration | yes | yes |
| Sound | partly | no |
| Accelerometer | yes | no |
| SMS, mobile data, calls, GPS, cameras | no | no |

This is what their wiki pages say. Newer work outside Nura is noted below.

## Stage 0: before changing anything (phone needed)

1. [Back up the partitions](backup.md). `persist`, `modemst1`, `modemst2`, `fsg`
   and `pwinfo` are unique to the phone. `persist` also holds the sensor
   settings that stage 4 needs.
2. Note the model number, the panel (Tianma or HLT) and the current slot.
3. In LineageOS, run the [bypass test](hardware.md#testing-the-bypass-from-lineageos)
   and the [short start-up test](hardware.md#testing-the-short-start-up-from-lineageos).
   They decide how stage 2 goes.
4. Check that `modem`, `bluetooth`, `dsp` and `vendor` hold data in **both**
   slots. Nura reads Wi-Fi, modem and graphics firmware from these partitions in
   the slot it started from. If the second slot is empty, those parts will fail
   there for no visible reason.
5. Look at the names of the Wi-Fi calibration files, with "Rooted debugging" on
   in LineageOS's developer options. 25 files, starting with
   `bdwlan.102`, are expected ([why](hardware.md#wi-fi-and-bluetooth)):

   ```sh
   adb root
   adb shell ls /vendor/firmware_mnt/image/ | grep -i bdwlan
   ```
6. In LineageOS, check whether calls show as VoLTE. If the operator has no 2G or
   3G left, calls in Nura would need VoLTE too.

## Stage 1: first boot (phone needed)

Boot the `safe` debug image, then the full one, as described in the
[README](../README.md#first-test). Success is a picture or a shell over USB.

- **Ready:** images are built and start in an emulator.
- **Likely** to reach at least a shell. The memory layout, storage and USB are
  the same as on phones that work.
- **Keep Android:** put the Nura system on a microSD card
  (`pmbootstrap install --sdcard=...`) and its boot image in the unused slot.
  LineageOS stays in the other slot. This is untested here, and depends on the
  card slot working, so card detection has to be checked in this stage.
- **If it fails:** switch back to the LineageOS slot and send the debug output.

## Stage 2: real screen control and touch (phone needed)

This is the largest unknown. Without it the screen cannot be switched off
properly, which rules out normal use.

1. Bypass the Iris chip. **Built**, untested.
2. If the bypass fails, use Nokia's [short start-up list](iris.md#the-backup-mode).
   **Built** into the same driver, untested. It is switched on with one command.
3. If that fails too, use the full list, which is much more work.
4. If nothing works, stay on `safe`: slow drawing and a screen that stays on.

Touch is built for the Tianma panel. The HLT panel needs a new driver for its
Himax chip, which is only worth writing if this phone has that panel.

## Stage 3: goal A (prepare now, test with the phone)

All of this can be written and checked without the phone. Each item is added
separately, so a fault in one does not hide behind another.

| Item | What is there | What is missing | Likely? |
|---|---|---|---|
| **Graphics (GPU)** | Kernel and Mesa support, used by all sister phones. Firmware is on the phone's `vendor` partition and in a Nura package. | **Built**, untested on the phone ([details](hardware.md#graphics)) | very |
| **Battery level** | Driver for the PM660 gauge | **Built**, untested on the phone ([details](hardware.md#battery-and-charging)) | very |
| **Charging** | Driver for the PM660 charger. No second charger chip to handle. | **Built**, untested on the phone. Nokia's temperature limits and charging steps needed small driver changes. | likely |
| **Wi-Fi** | Driver and services. Firmware is on the phone. | **Built**, untested on the phone. The calibration file is made on the phone from its own data ([details](hardware.md#wi-fi-and-bluetooth)). | likely |
| **Bluetooth** | Driver. Firmware is on the phone. | **Built**, untested on the phone | likely |
| **Vibration, status LED, flashlight** | Drivers | **Built**, untested on the phone ([details](hardware.md#vibration-lights-and-flashlight)). Vibration needed a small driver change. | very |
| **Headphones, earpiece, microphones** | Driver for the same sound chip | **Built**, untested on the phone ([details](hardware.md#sound)) | likely |
| **Loudspeaker** | A simple amplifier switched on by gpio64, fed from the headphone output | **Built**, untested on the phone. There are two versions of the amplifier, which needed a small driver change. | likely |
| **Video decoding** | Driver. Firmware is on the phone's `modem` partition, and Nura's firmware loader puts it where the driver looks. | **Built**, untested on the phone ([details](hardware.md#video)) | fair |

**Charging is a safety matter.** The limits must be Nokia's, and the first charge
must be watched as described in the [README](../README.md#battery-and-charging).
Until then, charge in LineageOS.

Order: graphics, battery level, charging, Wi-Fi and Bluetooth, sound, the rest.

After this stage the port is worth proposing to Nura. Its "testing" category
only asks that the packages build with a recent kernel and that the phone boots.

## Stage 4: goal B

| Item | State | Likely? |
|---|---|---|
| **SMS and network** | The modem starts on sister phones. SMS is [reported working](https://github.com/cherniy-exe/sdm660-modem) on a Redmi Note 7 with this kernel version. | fair |
| **Mobile data** | Needs the IPA v2 driver, which is not in Nura's kernel. The newest version is dated 28 December 2026 and targets kernel 7.4. The same report has data working after extra fixes. | fair, improving |
| **Sensors** | They sit behind the audio processor. Rotation, light and proximity are built and [tested with a stand-in](hardware.md#sensors) for that processor. The Redmi Note 7 has a working accelerometer. The compass gives raw values only. | fair |
| **USB-C accessories (OTG)** | Work in progress on a branch for PM660. Until then the phone only acts as a device. | fair |
| **NFC** | Mainline has a driver for a close relative (`s3fwrn5`). Ours is an S3NRN82, with its own firmware file. | uncertain |

Wait for the mobile data and USB-C work to settle rather than carry copies of it.

## Stage 5: goal C

- **Calls.** The kernel has no path for call audio (`q6voice`) on this chip. It
  would have to be ported from phones like the OnePlus 6. Nura is
  [paying for a proper version](https://nura.eco/blog/2026/05/08/q6voice-project/)
  that should make this easier, so waiting is sensible. VoLTE comes on top;
  Nura's `81voltd` helper exists but is untested on this chip.
- **Battery life.** The kernel cannot change the processor's speed on this chip,
  and sleep saves less power than it should. Both affect all sister phones.
  Expect clearly shorter battery life than with Android.
- **Cameras.** Main, front and wide are built, with Nokia's own settings, and
  [tested with stand-ins](hardware.md#cameras) for the camera chips. A developer
  published camera support for the Mi A2 in November 2026, and we use those fixes to
  the shared code. There is no autofocus, and picture quality will be well below
  Android's. Some phones have a wide camera (GC8034) without a driver.
- **GPS.** Not working on any phone with this chip.
- **Fingerprint reader.** Not planned. It depends on closed software in the
  phone's secure area.

## What happens next

Without the phone, in this order:

1. Graphics (built)
2. Battery level and charging (built)
3. Wi-Fi and Bluetooth (built)
4. Sound (built)
5. Vibration, LED, flashlight (built)
6. The short start-up list as a backup for the display (built)
7. Sensors: rotation, light, proximity (built)
8. Cameras: main, front and wide (built)
9. Slower charging when warm (built)
10. Video decoding (built)

These go into the separate `tianma-full` and `hlt-full` builds, so `safe` stays
as simple as possible for the first boot.

With the phone, stages 0 and 1 come first. They need a computer with a USB cable
and, for keeping Android, a microSD card. The bypass test result matters most.

## Sources

- Kernel branches at `sdm660-mainline/linux`, read on 29 December 2026:
  `sdm660-7.4.0`, `setotau/sdm660-7.4-ipa2` (mobile data),
  `alexeymin/7.2-pm660-typec-usbpd` (USB-C) and
  `m0rf30/qcom-sdm660-7.2.y-camera` (Mi A2 cameras).
- Nura wiki: [the chip](https://wiki.nura.eco/index.php?title=Qualcomm_Snapdragon_660/630/636_(SDM660/SDM630/SDM636)),
  [the sensor processor](https://wiki.nura.eco/index.php?title=Qualcomm_Snapdragon_Sensor_Core)
  and the phone pages linked above.
- Nura's packages at the commit given in the README, including
  `docs/packaging/device-categorization.md` and `msm-firmware-loader`.
- This phone's own values: the device tree and `vendor` partition described in
  the [hardware notes](hardware.md).
