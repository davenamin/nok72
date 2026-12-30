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
| Display bridge | Pixelworks Iris 3, "px8418"; reset gpio25; 1.8 V from L13A | none of its own; `kernel/0004-*.patch` puts it in bypass |
| Panel, variant 1 (default) | Tianma, FT8719, 1080x2340, video mode | added by `kernel/0004-*.patch`, untested on a phone |
| Panel, variant 2 | HLT, HX83112A, 1080x2340, video mode | same |
| Panel control | reset gpio53, TE gpio59, PM660L WLED backlight, strings 0-2 | yes |
| Touch, variant 1 | FocalTech on SPI `c178000`, CS0, 5 MHz | added by `kernel/0003-*.patch`, untested on a phone |
| Touch, variant 2 | Himax on the same SPI bus, 10 MHz. The device tree says CS1, but the driver uses CS0 | `himax_hx83112b` supports HX83112A, but only over I2C |
| Touch control | IRQ gpio67, reset gpio66, 1.8 V from L11A | |
| Vibration | motor (LRA) on the PM660 | yes, [in the `-full` variants](#vibration-lights-and-flashlight) |
| Lights | flashlight and status LED on the PM660L | yes, same |
| Rotation, light, proximity, compass | behind the audio processor, which hides the chip names | yes, [in the `-full` variants](#sensors) |
| NFC | `sec-nfc` on I2C `c1b6000`, address 0x27 | `s3fwrn5` likely |
| SAR sensor | `abov_sar` on I2C `c1b7000`, address 0x20 | not checked |
| Fingerprint | Sunwave, Silead or CDFinger; IRQ gpio72, reset gpio20 | no |
| Cameras | S5KGM1SP main, S5K3T1SP front, HI846 or GC8034 wide, HI556 depth | yes, [in the `-full` variants](#cameras), except GC8034 and HI556 |
| Sound | PM660L sound chip, speaker amplifier on gpio64 | yes, [in the `-full` variants](#sound) |
| Wi-Fi, Bluetooth | WCN3990 | yes, [in the `-full` variants](#wi-fi-and-bluetooth) |
| microSD | card detect gpio54 | yes |
| Keys | power; volume down on PMIC reset line; volume up on PM660L gpio7; gpio75 and gpio113 also set up as keys | yes |

The Nura wiki lists the screen as 1080x2280. The vendor tree says 1080x2340 for
both panels, and that is used here.

## The display bridge

All picture data passes through the Iris chip, which mainline does not know.
The `safe` device tree avoids it by drawing into the memory the bootloader
already shows on screen (0x9d400000). Consequences: no GPU acceleration through
the normal display path, and the screen will probably not come back after being
turned off. The `tianma` and `hlt` device trees use a real display driver, which
puts the Iris in bypass.

The facts for that come from HMD's
[kernel source for the Nokia 7.2](https://github.com/HMD-OSS-Archive/android_kernel_nokia_7.2)
(Linux 4.4.153, Android 9 release 1.400). It includes the full Iris 3 driver in
`drivers/video/fbdev/msm/mdss_dsi_iris3*`. Its setup tables for both panels are
word-for-word the same as those in the TWRP and LineageOS device tree.

The driver has an "analog bypass" mode that lights the panel without the image
processing (`iris_abyp_lightup()` in `mdss_dsi_iris3_lp.c`). It sends the
`IRIS_IP_TX` option 4 commands, then writes 2 and 0 to Iris register
`0xf0000068`, both over DSI. Writing 1 and 0 leaves the mode. The driver's other
method, pulses on a dedicated GPIO, is out: this phone's tree has no such GPIO.
Comments in Nokia's table confirm the meaning of both register writes ("enter"
and "exit"); see the [register map](iris.md#bypass).
Nokia ships with the bypass start-up turned off, so it is untested here. It can
be tried from LineageOS; see [the test below](#testing-the-bypass-from-lineageos).

### The display driver

`kernel/0004-*.patch` adds `panel-nokia-daredevil`. It powers and resets both
chips in Nokia's order, sends the two bypass commands, and then talks to the
panel as if the Iris was not there. The rest is mainline code: the MSM display
driver and the PM660L backlight. Not yet run on a phone. What has been checked:

- In an emulated kernel with memory and lock checking on, it was compared with
  the tables in Nokia's device tree, for both panels. The commands, their link
  mode, the picture timings and the reset pulses are the same. All pauses are at
  least as long.
- Nothing is sent to the panel before the bypass, and errors on the link or the
  reset lines always end with the power off.
- Touch starts and stops with the panel. That is needed because resetting the
  FT8719 wipes its touch firmware.
- Mainline calculates the same DSI signal timings that Nokia's tree has, for
  both panels.

What only the phone can show:

- Whether the bypass works at all. If it does not, the driver has a
  [backup mode](iris.md#the-backup-mode) that sends the picture through the Iris,
  like Nokia does. It can be switched on without building a new image.
- Whether the bypassed link carries about 1 Gbit/s per lane cleanly.
- Whether the panel's bias supply (LCDB in PM660L) stays on. Mainline has no
  driver for it, so it is left as the bootloader set it.
- Backlight behaviour. Current, voltage limit and strings are Nokia's values.

The Tianma sequence has some two-byte packets that Nokia sends as "long" writes
and mainline as "short" ones. The content is the same and panels treat them
alike.

### The LineageOS kernel source

[Nokia-SDM660/android_kernel_nokia_LC-SDM660](https://github.com/Nokia-SDM660/android_kernel_nokia_LC-SDM660)
is the source family of the kernel in LineageOS 21. Both are 4.4.205-black_caps,
and the config inside the 1 September 2024 boot image matches `DDV_defconfig` on
the `android-14.0-GCC` branch except for one networking option. The Iris code
checked there is identical to HMD's release. Use HMD's tree for Nokia's original
code, and this one for what actually runs on the phone. The board file is
`arch/arm/boot/dts/qcom/sdm660-mtp.dtsi`.

### Testing the bypass from LineageOS

Not yet tried. It needs root shell access (Developer options, "Rooted
debugging", then `adb root`), and changes nothing permanent: a reboot restores
the normal mode.

```sh
adb root
adb shell
tr ' ' '\n' < /proc/cmdline | grep -i panel     # which panel is fitted
ls /sys/kernel/debug/iris || mount -t debugfs none /sys/kernel/debug
echo 1 > /sys/kernel/debug/iris/on_abyp
# turn the screen off and on with the power button, then look at the picture
dmesg | grep -i iris_abyp_lightup               # shows that the bypass ran
echo 0 > /sys/kernel/debug/iris/on_abyp         # then screen off and on again
```

Use only the value 1. Do not write 2 to `on_abyp`, or 1 or 11-18 to the `abyp`
file beside it. Those pulse a GPIO whose number is never set in this kernel, so
they would drive GPIO 0 instead. If the screen stays black, hold power to
restart.

### Testing the short start-up from LineageOS

Not yet tried. This tests the [short list](iris.md) that sends the picture
through the Iris without enhancement. Root access and `debugfs` are as in the
test above. A reboot restores the normal mode.

```sh
echo 1 > /sys/kernel/debug/iris/iris_cont_splash
# turn the screen off and on with the power button, then look at the picture
dmesg | grep -i 'cont splash'                   # "enter" and "exit cont splash"
echo 3 > /sys/kernel/debug/iris/iris_cont_splash   # then screen off and on again
```

## Differences from the Nokia 6.1 (`nokia-pl2`)

The 6.1 is already in Nura and is the closest template, but these differ:

| | Nokia 6.1 | Nokia 7.2 |
|---|---|---|
| PM660 L18 | 1.8 V | **2.85 V**, always on |
| Volume up / down | PMIC reset line / gpio7 | gpio7 / PMIC reset line |
| Touch bus | I2C | SPI |
| Display bridge | none | Iris |

## Touch

Both chips use SPI and have no flash, so the driver loads their firmware at
every start. They sit on the same bus, chip select, interrupt and reset line.
Nokia's kernel picks one by panel ID: 101 is Tianma with FocalTech, 110 is HLT
with Himax.

**FocalTech FT8719 (Tianma panel):** `kernel/0003-*.patch` adds a driver,
written for mainline from the protocol in HMD's `focaltech_touch`. Not yet run
on a phone. What has been checked:

- Against the same simulated chip, it sends the same bytes as HMD's code for
  firmware loading, touch reports, recovery and sleep. The one difference is an
  extra ID check that HMD's code does after recovery. HMD's optional fast
  download mode is not used. Timing was not compared.
- In an emulated kernel with memory and lock checking on, touches, damaged
  reports, display resets, suspend and unloading behave as expected, both on its
  own and when it follows the display driver. So do bad
  or missing firmware and a missing chip.

The simulated chip is based on HMD's code, so it cannot show where the real chip
behaves differently.

The driver needs `focaltech/ft8719-nokia-daredevil.bin`, which
`pmaports/firmware-nokia-daredevil` installs. It is version 0x09, identical to
the one inside the LineageOS 21 kernel.

**Himax HX83112A (HLT panel):** no driver yet. Mainline's `himax_hx83112b`
supports this chip, but only over I2C and without loading firmware.

## Graphics

The GPU is an Adreno 512. The `-full` device trees switch it on, with the same
settings as the Redmi Note 7. Not yet run on a phone, and no emulator has this
GPU, so the GPU itself has not been tested at all. What has been checked:

- The driver handles the special cases that Nokia's tree lists for this chip,
  and reads the speed grade from the same place.
- `a512_zap`, a small program that the phone's secure area checks before the GPU
  may start, loads from a copy of the phone's `vendor` partition in an emulator.
  Nura's `msm-firmware-loader` finds it, and it arrives unchanged. With an empty
  `vendor` partition in the running slot it is not found.
- The images with it still start in an emulator.

Things to know:

- The kernel limits the GPU to 588 MHz. Nokia allows up to 750 MHz, depending on
  the chip's grade. The kernel cannot control the voltage that needs yet.
- The `safe` variant cannot use it. Mesa does not connect this GPU to the simple
  screen driver that `safe` uses.
- Nura's `soc-qcom-sdm660` package sets `FD_MESA_DEBUG=noblit`, which avoids
  drawing errors on these GPUs.
- To rule the GPU out when looking for a fault, use the variant without `-full`.

### Video

The chip has a separate part for video ("Venus"). The driver is in Nura's kernel and
knows this chip, so the `-full` device trees only switch it on. It offers H.264,
H.265, VP8, VP9 and some older formats, depending on what the firmware reports.

The firmware has to be the one signed for this phone, from its `modem` partition.
With Nokia's files in `stock/`, Nura's `msm-firmware-loader` puts it where the driver
looks. It needs 5 MB of the 8 MB set aside. Whether the phone's secure area accepts
it, and whether videos play, needs the phone.

## Battery and charging

The PM660 power chip holds both the charger and the battery gauge. Nokia's device
tree lists two batteries, by ATL and Veken, with the same limits. There is no
second charger chip. The `-full` device trees switch on the kernel's drivers for
both parts.

| | Nokia | Here |
|---|---|---|
| Full battery voltage | 4.40 V, which the chip rounds to 4.395 V | same |
| Current into the battery | 2.0 A | 1.95 A, fixed in the driver |
| Current from a wall charger | 2.0 A | 1.5 A |
| Current from a computer | 0.5 A | 0.5 A, or 1.5 A from a marked charging port |
| No charging below / above | 0 °C / 52 °C | same |
| Reduced charging below / above | 10 °C / 45 °C | same |
| Quick Charge (above 5 V) | allowed | off |

- **Temperature limits.** Nokia's driver writes them to the chip at every start.
  The mainline driver only read them, so without Android they would have been
  whatever the chip or bootloader left there. Patch 0007 writes them. The chip
  is built to act on them by itself, without Linux. How much it reduces charging
  between the two limits is left as the chip has it, as in Nokia's driver.
- **When the phone gets warm.** The current goes down in Nokia's steps, measured at
  the `xo_therm` sensor on the main board:

  | From | Until below | Current into the battery |
  |---|---|---|
  | 42 °C | 40 °C | 1.4 A |
  | 45 °C | 43 °C | 1.1 A |
  | 48 °C | 45 °C | 0.8 A |
  | 50 °C | 48 °C | none, but the charger still runs the phone |

  In Android a program does this. Here it is the kernel, with patch 0023 and the
  rules in the `-full` device tree. It looks every 10 seconds, and every 2 seconds
  while warm. The kernel converts the sensor's values with the same table as
  Nokia's. If the sensor cannot be read, the last step stays. While the phone
  sleeps nothing changes the step, and only the charger chip's own battery
  temperature limits act.
- **Wall chargers.** The lower 1.5 A stays until the steps above have worked on a
  phone. A full charge will take longer than in Android.
- **Battery level.** The gauge needs a description of the battery, which Android
  and possibly the bootloader load into it. It stays there as long as the battery
  has some charge. If the percentage is wrong after the battery was completely
  empty, starting LineageOS once should fix it. The charging limits do not depend
  on this.
- **When charging ends** (150 mA in Nokia's settings) is also kept in the gauge
  and not written by the mainline driver.

Tested in an emulator with both real drivers and a simulated PM660 that records
every write. Starting from registers that were all 0x00 and all 0xff, the drivers
wrote the values above. A wall charger, a computer port, a full battery, a hot
battery and too high a voltage were reported correctly. Nonsense temperature
limits are refused, and phones without limits in their device tree are not
affected.

The steps for a warm phone were tested the same way, with the rules from the real
device tree and a simulated sensor. Every step came and went at the temperatures in
the table, and charging stopped and started again. It also held when the
temperature jumped, the sensor failed, the driver was reloaded while hot, or the
user had switched charging off. The simulation cannot show how the real chip reacts.

Sources: the `qcom,qpnp-smb2`, `qpnp,fg` and `qcom,battery-data` nodes in the
phone's device tree, `thermal-engine.conf` in `stock/vendor/etc`, and `qpnp-smb2.c` and `qpnp-fg-gen3.c` in [HMD's kernel
source](https://github.com/HMD-OSS-Archive/android_kernel_nokia_7.2).

## Sound

The audio processor (ADSP) mixes the sound, and a small sound chip inside the
PM660L drives everything but the loudspeaker. The loudspeaker has an amplifier of
its own, whose input is the headphone output.

| Part | Connected to |
|---|---|
| Earpiece | earpiece output |
| Headphones | headphone output, left and right |
| Loudspeaker | headphone output, through the amplifier. One pin, gpio64, switches it on. |
| Main microphone | input 1, supply 1 |
| Headset microphone | input 2, supply 2 |
| Second microphone | input 3, supply 1. Not used here yet. |
| Ground and microphone swap for headsets | gpio63 |

- **Two amplifiers.** Phones have either an Awinic AW87318 or one that Nokia's
  source calls "will", probably for Will Semiconductor. gpio74 tells which. Pulses on gpio64 set the power limit: Nokia
  sends three to the Awinic and eight to the other. The kernel has a driver for
  such amplifiers. Patch 0008 lets it read gpio74, and sends the pulses without
  interruption, as a gap could make the amplifier count wrong.
- **A mistake in Nokia's kernel.** Its driver stops with an error if it *gets*
  gpio74, instead of if it does not. So it only reads the pin if it is started a
  second time, and otherwise takes every amplifier for the "will" one. The
  compiled kernel does the same as the source. Here the pin is always read, so if
  the phone has the Awinic one, the speaker may sound different from Android.
- **Headphones and loudspeaker together.** What the loudspeaker plays is also on
  the headphone output. The sound settings only use one at a time.
- **Volumes** are the ones in Nokia's `mixer_paths.xml`: -2 dB for the
  loudspeaker, -11 dB for headphones, 0 dB for the earpiece, and the same
  microphone gains. Nokia also uses a volume compressor and a special mode for the headphone
  output that the mainline driver does not have, so it may sound different.
- **Start-up values of the sound chip.** The description shared by all phones with
  this chip uses those for the older PM8916. Nokia's driver uses the same as the
  mainline driver has for the PM8953, so this phone's description asks for these.
- **Microphone supply.** PM660L L7 is set to 3.088 V, as Nokia does. The chip makes
  the microphones' 2.7 V from it.
- **Headsets** that have the ground and microphone contacts the other way round
  (some old ones) will not work well. Nokia switches gpio63 for them, the mainline
  driver cannot.
- **Speaker calibration.** Nokia's files for the audio processor (`acdbdata`) are in
  [`stock`](../stock/README.md), but nothing in Nura can load them. The sound will
  be plainer than in Android.

The settings that programs use are in the package `alsa-ucm-conf-nokia-daredevil`.

Tested in an emulator with this phone's sound description, the real kernel drivers
and ALSA's own tools. Only the audio processor and the PM660L were imitated:

- The sound card starts, and ALSA finds the settings by its name.
- For each output and both microphones, exactly the parts that belong to it are
  switched on while it is used, and off again afterwards.
- gpio64 got eight or three pulses, depending on gpio74, and none when headphones
  or the earpiece were used.
- Plugging in headphones and a headset is noticed, and told apart.

This showed one mistake, now fixed: the amplifier was also on when headphones were
used. The emulator says nothing about how it sounds.

Sources: the `sound` and `analog-codec` nodes in the phone's device tree,
`mixer_paths.xml`, and `sdm660-internal.c` and `msm-analog-cdc.c` in [HMD's kernel
source](https://github.com/HMD-OSS-Archive/android_kernel_nokia_7.2).

## Vibration, lights and flashlight

All three are parts of the power chips. Values are Nokia's unless noted.

- **Vibration.** The motor runs at 235 Hz (4255 µs per swing) with at most 3.2 V and
  0.8 A, and is braked at the end. The mainline driver was made for a newer power
  chip. Without patch 0009 it would have used 3.6 V, and changed two registers that
  mean something else on the PM660. Nokia also corrects the 235 Hz for each chip's
  clock, by up to 10 %. That is not done here, so vibration may feel weaker than in
  Android. `qcom,wave-play-rate-us` in the device tree changes it.
- **Status lights.** Nokia's device tree lists red, green and orange outputs, and
  its light software only uses red and green. Which ones really have an LED is not
  known, so there are three separate lights.
- **Flashlight.** Both LEDs beside the camera are used together, with 0.3 A for the
  flashlight and 1 A for the flash. Nokia allows 1 A and 3 A. The lower values are
  on purpose, for the first tests. Nokia's tree lists a third flash output, which
  is left out, as nothing shows what it is connected to.

Tested in an emulator with the real drivers and a stand-in for the power chips that
records every write: voltage, current, speed and brake are as above, each light
switches its own output, and everything is off again afterwards.

Sources: the `qcom,haptics`, `qcom,leds` and `qcom,pwms` nodes in the phone's device
tree, and `qpnp-haptic.c` in [HMD's kernel
source](https://github.com/HMD-OSS-Archive/android_kernel_nokia_7.2).

## Sensors

The sensors are wired to the audio processor (ADSP), not to Linux. Its firmware has
drivers for many chips and finds out itself which ones are there. Linux only has to
do two things:

- **Hand over the settings.** The firmware asks for them in numbered groups. They
  come from `sensors/sns.reg` on the phone's `persist` partition, which includes the
  factory calibration, so [back that up](backup.md). Nokia's program `sensors.qti`
  knows 99 groups. The kernel lacked two (3330 and 3331), and cut two others (20 and
  2980) short at 58 instead of 126 bytes. Patch 0010 fixes this for this phone.
- **Ask for values.** The kernel supported rotation, gyroscope, compass and pressure,
  but ignored the light sensor, and Nura's sensor program could not read proximity.
  Patch 0011 adds both.

| Value | Format |
|---|---|
| Light | lux × 65536 |
| Proximity | 65536 if something is near, 0 if not |
| Rotation | m/s² × 65536 on each axis |

The first two come from Nokia's own `sensors.ssc.so`. While nothing reads them, the
sensors are off.

Tested in an emulator with a stand-in for the audio processor and Nura's real
`iio-sensor-proxy`: all 99 groups arrive complete, turning, light and near/far reach
the program, the sensors switch off afterwards, and they return if the audio
processor restarts.

Not known without the phone: which chips it has, whether its axes match the screen
(if the picture turns the wrong way, that is a small setting), and whether the
firmware wants to write settings back, which the kernel does not support.

## Cameras

| Camera | Chip | Picture sizes | Wiring |
|---|---|---|---|
| Main | Samsung S5KGM1SP, 48 MP | 4000x3000 at 30 per second, 2000x1500 at up to 60 | CSIPHY 0, I2C bus 0 address 0x10, clock 0, reset gpio47 |
| Main, focus motor | Giantec GT9767 | | same bus, address 0x0c |
| Front | Samsung S5K3T1SP, 20 MP | 2592x1940 at 30 | CSIPHY 2, bus 1 address 0x2d, clock 1, reset gpio46 |
| Wide | Hynix HI846, 8 MP | 3264x2448 and 1632x1224 at 30 | CSIPHY 2, bus 1 address 0x22, clock 3, reset gpio52 |
| Wide, on some phones | GalaxyCore GC8034 | no driver | same, address 0x37 |
| Depth | Hynix HI556 | left off | CSIPHY 1, bus 1 address 0x20, clock 2, reset gpio40 |

All use four data lanes and a 24 MHz clock. The two Samsung chips have groups of
four pixels under one color, so they give a quarter of the advertised pixels. That is
also what Nokia's software reads from them.

The front and wide cameras share one connection. A switch on gpio31 selects the wide
one while it has power. The depth camera only helps to blur backgrounds, which
Nura's camera software does not do.

**Where the numbers come from.** Nokia's camera libraries in `stock/vendor/lib` hold
the list of register writes for each chip and picture size, the order of switching
power on, and the timing. The new driver (patch 0021) contains these lists
unchanged. They are the same for both makers of the modules.

**Changes to existing code:**

- One missing camera used to block all of them. That matters here, as phones can have
  a wide camera without a driver (patch 0019).
- The wide camera's driver could never start a picture, because it took a "device is
  on" result for an error. Its setup for four data lanes was also wrong (patch 0020).

**Tested** in an emulator with stand-ins for the camera chips that record what they
are told. In all five picture sizes, the writes were identical to Nokia's lists, and
power, reset and clock came in Nokia's order. Switching between front and wide works,
and with the wide camera removed the others stay available. Nura's own camera
software (libcamera 0.8) finds all three and offers color pictures.

**Not tested:** the path from the camera to memory. It is part of the processor and
cannot be emulated. It is the code that the Mi A2 cameras were developed with.

**What needs the phone:**

- **Whether pictures arrive at all.**
- **Which way is up.** The values follow from Nokia's settings. If a picture is
  upside down, `rotation` in the device tree must change by 180.
- **Colors and brightness.** Nokia's color correction was not found in its tuning
  files, whose format is not public. Expect dull colors until someone photographs a color chart and adds
  a settings file for libcamera. Pictures will also be noisier than Android's.
- **Focus.** The motor can be moved by hand (`focus_absolute`, 0 to 1023), but Nura
  has no autofocus for this kind of phone. The right value for distant objects is
  stored in each camera and has to be tried out.

## Wi-Fi and Bluetooth

One chip, the WCN3990, does both. Bluetooth is connected to a serial port. The
Wi-Fi firmware runs on the modem processor, so Wi-Fi needs the modem to start.
Power supplies, serial port and memory areas in Nokia's device tree are the same
as in the sister phones that have working device trees. The lowest voltages here
are the ones that Nokia's drivers ask for.

| Supply | Used for | Voltage |
|---|---|---|
| PM660 L5 | Wi-Fi | 0.848 V |
| PM660 L6 | Wi-Fi and Bluetooth radio | 1.304 to 1.37 V |
| PM660 L9 | clock | 1.8 to 1.9 V |
| PM660 L19 | amplifier | 3.312 to 3.4 V |

**Calibration data.** The Wi-Fi firmware reports a board number, and the driver
has to answer with the matching data. Android keeps one `bdwlan` file per board
number in the `modem` partition. The mainline driver wants all of them in one
file, `board-2.bin`. For the sister phones someone made that file and put it
online. Here `msm-wifi-board-file.sh` makes it on the phone at every start:

- It takes the files from the partition that is already mounted by
  `msm-firmware-loader`, so none of Nokia's files are in this repository and they
  always belong to this phone.
- It uses the same rule as Android's `cnss-daemon`: `bdwlan.bXX` or `bdwlan.XXX`
  for a board number, `bdwlan.bin` for 0xff.
- Unlike Android it writes the numbers without leading zeros, because the driver
  does.

Tested with the 25 calibration files of the Redmi Note 7 and of the Mi A2: the
result holds the same names and data as the published `board-2.bin`. In an
emulator with a made-up `modem` partition, Nura's firmware loader and the search
code of the kernel driver, all 25 were found unchanged. With an empty partition
the script says so and the start-up goes on.

The same emulator test passed with the 25 calibration files from
[Nokia's own software](../stock/README.md). They have the expected names and differ from
those of the sister phones, so it was right not to borrow a finished file. Which
one of the 25 this phone uses is only known once its Wi-Fi firmware has started.
Nokia's modem firmware fits the memory reserved for it, and names the Wi-Fi
service in the way the kernel expects.

**Modem storage.** The modem asks Linux to read and write its partitions
(`modemst1`, `modemst2`, `fsg`, `fsc`). Nura's `rmtfs` runs with `-r`, which
keeps changes in memory and leaves the partitions alone.

**Addresses.** Nura's `bootmac` makes the Wi-Fi and Bluetooth addresses from the
phone's serial number, so they stay the same but differ from Android's. If the
bootloader does not pass on the serial number, they change with every new
installation. A router that only lets in known addresses needs the new one.

## Modem

[cherniy-exe/sdm660-modem](https://github.com/cherniy-exe/sdm660-modem) (Russian)
reports SIM, SMS, LTE and mobile data working on a Redmi Note 7 with the same
7.2.15-sdm660 kernel. Data needs out-of-tree IPA v2.6L patches. Its author warns
against the `ipa2-lite` variant, which locks up the CPU.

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
| Modem, Wi-Fi and its calibration data | the phone's own `modem` partition, not in LineageOS |
| Bluetooth | the phone's own `bluetooth` partition, not in LineageOS |
| DSP libraries | the phone's own `dsp` partition, not in LineageOS |

These are proprietary files. Nura takes them from the phone or from its own
packages. Older copies of most are in [`stock/`](../stock/README.md) for reference,
but not the Bluetooth and DSP library files. The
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
