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
| `kernel/sdm660-nokia-daredevil*.dts*` | Device trees: one for first bring-up, one for each panel |
| `kernel/0001-*.patch` | The first one as a patch for `sdm660-mainline/linux` v7.2.15 |
| `kernel/0002-*.patch` | The SPI bus that the touch controller uses |
| `kernel/0003-*.patch` | Driver for the FocalTech touch controller |
| `kernel/0004-*.patch` | Driver for both display panels |
| `kernel/0005-*.patch` | The device trees with native display |
| `kernel/0006-*.patch` | The `-full` device trees, which add graphics acceleration, charging, sound, vibration, lights, cameras, video decoding, Wi-Fi and Bluetooth |
| `kernel/0007-*.patch` | Makes the battery gauge driver set the temperature limits for charging |
| `kernel/0008-*.patch` | Lets the speaker amplifier driver handle both amplifiers that Nokia used |
| `kernel/0009-*.patch` | Makes the vibration driver work with this phone's power chip, within Nokia's limits |
| `kernel/0010-*.patch` | Hands the phone's complete sensor settings to the sensor processor |
| `kernel/0011-*.patch` | Adds the light sensor, and lets Nura read light and proximity |
| `kernel/0012-*` to `0018-*.patch` | Fixes to the shared camera code, from the work on the Mi A2 cameras |
| `kernel/0019-*.patch` | Lets each camera work even if another one is missing, and lets two share a connection |
| `kernel/0020-*.patch` | Repairs the driver for the wide camera and adds its full resolution |
| `kernel/0021-*.patch` | Driver for the main and front cameras |
| `kernel/0022-*.patch` | Support for the motor that focuses the main camera |
| `kernel/0023-*.patch` | Charges slower in steps when the phone gets warm |
| `tools/get-touch-firmware.py` | Extracts the touch firmware from HMD's source again |
| `pmaports/device-nokia-daredevil/` | Nura device package |
| `pmaports/firmware-nokia-daredevil/` | Touch firmware package |
| `pmaports/firmware-nokia-daredevil-wifi/` | Prepares the phone's own Wi-Fi calibration data for the driver |
| `pmaports/alsa-ucm-conf-nokia-daredevil/` | Sound settings: volumes, and what to switch on for each output |
| `stock/` | Files from Nokia's original software, for reference and tests ([more](stock/README.md)) |
| `tools/install-overlay.sh` | Adds the patches and packages to a pmaports checkout |
| `tools/build-dtb.sh` | Compiles the device tree on its own (the kernel tree needs patch 0002) |
| `tools/backup-partitions.py` | Copies the phone's partitions to a computer |
| `tools/make-debug-image.py` | Makes a boot image that stops at a shell |
| `docs/plan.md` | The plan: stages, what is likely to work, what comes next |
| `docs/backup.md` | How to back up the phone |
| `docs/hardware.md` | What the phone contains, and where each fact came from |
| `docs/iris.md` | Register map of the display chip between processor and panel |

## What the first draft covers

Screen, internal storage, microSD, buttons, USB networking to a computer, and
touch on one of the two panel versions.

Graphics acceleration, battery level, charging, sound, sensors, cameras, Wi-Fi
and Bluetooth are in the separate `-full` choices. Left off for now: calls and
mobile data, NFC and fingerprint.

**Without `-full`, Linux does not manage charging.** Charge in LineageOS then.

## Which kernel to choose

`pmbootstrap init` asks which kernel to use. The kernel is the same each time,
only the display setup differs.

| Choice | Display | Touch |
|---|---|---|
| `safe` | Keeps the picture the bootloader set up. Works with either panel. The screen will probably not come back after being turned off. | Tianma panel only |
| `tianma` | Native, for the Tianma panel | yes |
| `hlt` | Native, for the HLT panel | no |
| `tianma-full`, `hlt-full` | Same as above, plus graphics acceleration, battery level, charging, sound, vibration, lights, cameras, Wi-Fi and Bluetooth | same |

**Start with `safe`.** The others rely on a mode of the display chip that
Nokia does not use, so they may give a black screen. The
[bypass test](docs/hardware.md#testing-the-bypass-from-lineageos) in LineageOS
shows whether that mode works, and also which panel the phone has.

## Building

Needs a Linux computer with `pmbootstrap`.

```sh
pmbootstrap init                      # any device for now; this fetches pmaports
tools/install-overlay.sh "$(pmbootstrap config aports)"
pmbootstrap checksum linux-postmarketos-qcom-sdm660
pmbootstrap init                      # now choose nokia / daredevil / safe
pmbootstrap install
pmbootstrap export
```

Last built with pmaports commit `ab4399185192676919fafa55a2e2a30a4833ddf9` and
pmbootstrap commit `1766d7e3661764f159cc9d9dc01f9ea8747582e0`. If newer versions
fail, for example because the kernel moved on from 7.2.15, check out those. The
kernel source and Nura's own packages are downloaded during the build.

## First test

1. [Back up the phone](docs/backup.md). Some partitions hold radio and display
   calibration that cannot be downloaded again.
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
stops at a root shell instead of looking for a system:

```sh
tools/make-debug-image.py boot.img debug-boot.img
```

If USB works, the computer gets a network device and `telnet 172.16.42.1` opens
the shell.

Do not run `pmbootstrap flasher` until one of these has worked. It overwrites
Android, including everything in internal storage.

## Native display

Try this only after `safe` has booted. Choose `tianma` or `hlt` in
`pmbootstrap init`, build with `pmbootstrap install --zap` so that nothing of
the earlier choice is left, and start the image the same way. If the screen
stays black, USB networking may still work, and `dmesg` there shows what went
wrong. There is also a [backup mode](docs/iris.md#the-backup-mode) to try then, which
uses the display chip the way Nokia does. It needs one command and no new image. To go back, hold the power button to restart, then return to the other
slot as above. How it works and what has been checked is in the
[hardware notes](docs/hardware.md#the-display-bridge).

## Graphics acceleration

Try this only after `tianma` or `hlt` shows a picture. Choose the matching
`-full` variant and build with `--zap` again. New features will be added to these
two, so the plain ones stay available for finding faults.

One firmware file comes from the phone's `vendor` partition in the slot that is
running, so that partition must not be empty. If the file is missing, the screen
still works but drawing is slow. To check:

```sh
dmesg | grep -iE 'adreno|zap|gpu'
```

`Unable to load a512_zap.mdt` means the file was not found. One such message
early in the start-up is normal. More in the
[hardware notes](docs/hardware.md#graphics).

## Battery and charging

The `-full` variants show the battery level and charge the phone, with Nokia's
limits for voltage and temperature and slightly less current. This has only been
tested against a simulated charger chip, so **stay with the phone for the first
charge.** Any USB cable charges it, also the one to the computer.

1. In LineageOS, charge to somewhere between 40 and 70 %. Let the phone cool.
2. Start Nura without a charger, connect it to the computer and look at the
   values:

   ```sh
   cd /sys/class/power_supply
   grep . pm660-charger/online pm660-charger/status pm660-charger/health
   grep . qcom-battery/capacity qcom-battery/voltage_now qcom-battery/temp*
   ```

   | Value | Should be |
   |---|---|
   | `capacity` | About what LineageOS showed |
   | `voltage_now` | 3500000 to 4400000 (3.5 to 4.4 V) |
   | `temp` | The room's temperature or a bit more, times ten: 250 is 25 °C |
   | `temp_min`, `temp_max` | 0 and 520 |
   | `temp_alert_min`, `temp_alert_max` | 100 and 450 |

   **If one of them is wrong, unplug the phone** and charge in LineageOS.
3. Leave it on the computer for half an hour. A normal port gives 0.5 A.
   The phone should stay cool.
4. Then try a normal wall charger, with this running to keep a record:

   ```sh
   cd /sys/class/power_supply
   while sleep 30; do
     echo $(date +%T) $(cat pm660-charger/status qcom-battery/capacity \
       qcom-battery/voltage_now qcom-battery/current_now qcom-battery/temp)
   done | tee ~/charge.log
   ```

   The charging current goes down in steps when the phone gets warm, and charging
   pauses from 50 °C. To see that, compare the temperature, in thousandths of a
   degree, with the step (0 is full speed, 5 is off):

   ```sh
   for d in /sys/class/thermal/*; do
     case "$(cat $d/type)" in
       xo-thermal) echo "temperature $(cat $d/temp)" ;;
       pm660-charger) echo "step $(cat $d/cur_state)" ;;
     esac
   done
   ```

   Feel the phone every few minutes. Unplug it if it gets hot rather than warm,
   if `temp` passes 450 or if `voltage_now` passes 4420000. At the end `status`
   should turn to `Full` and the current should drop to almost nothing.

Until a full charge has gone well, do not leave the phone charging in Nura
unattended. More in the [hardware notes](docs/hardware.md#battery-and-charging).

## Sound

Loudspeaker, earpiece, headphones, the microphone and the one on a headset are in
the `-full` variants and have not run on a phone yet. The audio processor's
firmware is read from the phone's own `modem` partition. Calls do not work, so the
earpiece only plays what other programs play.

Check first that the sound card is there:

```sh
cat /proc/asound/cards
sudo dmesg | grep -iE 'adsp|q6|aw8738|snd'
```

The first command should show `Nokia 7.2`. `using mode 3` or `using mode 8` in the
second says which of two speaker amplifiers the phone has.

**Start quietly.** The volumes and the amplifier's power setting are Nokia's, but
the part of Android that protects the speaker is missing. So turn the volume down
to about a quarter, play a voice recording, and go up slowly. Stop if it crackles.
For the same reason do not have headphones on when you try them for the first time.

On a system without a desktop, this plays a quiet tone on the speaker:

```sh
sudo apk add alsa-utils sox
sox -n -r 48000 -b 16 -c 1 /tmp/tone.wav synth 3 sine 440 vol 0.05
sudo alsaucm -c hw:0 set _verb HiFi set _enadev Speaker
sudo aplay -D hw:0,0 /tmp/tone.wav
```

The other names for `Speaker` are `Earpiece` and `Headphones`. The last needs a
file with two channels (`-c 2`). To record five seconds with the microphone:

```sh
sudo alsaucm -c hw:0 set _verb HiFi set _enadev Mic
sudo arecord -D hw:0,1 -f S16_LE -r 48000 -c 1 -d 5 /tmp/voice.wav
```

| What you see | What it means |
|---|---|
| No sound card, and the `adsp` in `/sys/class/remoteproc/*/name` is not `running` | The audio processor's firmware was not found |
| Headphones work, the speaker is silent | The amplifier. Please note which `mode` it said. |

More in the [hardware notes](docs/hardware.md#sound).

## Vibration, lights and flashlight

These are in the `-full` variants and have not run on a phone yet.

```sh
# flashlight: dim, brighter, off. Do not look into it.
cd /sys/class/leds/white:flash
echo 20 | sudo tee brightness; sleep 2; echo 100 | sudo tee brightness; sleep 2
echo 0 | sudo tee brightness

# the three status lights, two seconds each
for i in red green orange; do
  echo $i; echo 255 | sudo tee /sys/class/leds/$i:status/brightness; sleep 2
  echo 0 | sudo tee /sys/class/leds/$i:status/brightness
done

# vibration: enter 4 or 5 at the prompt, -1 to stop
sudo apk add linuxconsoletools
grep -A4 -i haptics /proc/bus/input/devices     # shows the event number
sudo fftest /dev/input/eventN
```

Please note which of the status lights really light up, and where. Stop the
vibration if it rattles or gets loud. More in the
[hardware notes](docs/hardware.md#vibration-lights-and-flashlight).

## Sensors

Rotation, light and proximity (near the ear) are in the `-full` variants, and have
not run on a phone yet. Nura's own sensor program uses them, so the screen should
turn and dim by itself where the interface supports it. To look at the values:

```sh
monitor-sensor     # turn the phone, cover the top edge, shine a light at it
```

If it lists no sensors, these show how far it got:

```sh
ls -lL /run/msm-firmware-loader/target/qcom/sensors/sns.reg   # settings from the phone
cat /sys/bus/iio/devices/*/name                               # sensors the kernel found
sudo dmesg | grep -iE 'sns|smgr'
```

The compass and gyroscope only show up in the second command. Nura's program does
not turn the raw compass values into a direction. More in the
[hardware notes](docs/hardware.md#sensors).

## Video

The `-full` variants use the phone's video chip, so that playing videos needs less
power. Not tested on a phone yet. To check it with any H.264 video file:

```sh
sudo apk add ffmpeg
sudo dmesg | grep -i venus                       # should show no errors
ffmpeg -c:v h264_v4l2m2m -i video.mp4 -f null -  # should reach the end
```

## Cameras

The main, front and wide cameras are in the `-full` variants. They have not taken
a picture yet. To see which ones the phone finds:

```sh
sudo apk add libcamera-tools
cam -l                                   # should list two back cameras and a front one
sudo dmesg | grep -iE 'hi846|s5k|gt9767|camss'
```

If one of the back cameras is missing, the phone probably has the other wide camera
that Nokia used, which has no driver. The rest should still work. Details, and what
to expect of the pictures, are in the [hardware notes](docs/hardware.md#cameras).

## Wi-Fi and Bluetooth

Both are in the `-full` variants and have not run on a phone yet. Their firmware
and calibration data are read from the phone's own `modem` and `bluetooth`
partitions in the slot that is running, so neither may be empty. The Wi-Fi
firmware runs on the modem processor, so the modem now starts too. Nura is set
to only read its storage, never to write it. **Still, make the
[backup](docs/backup.md) before the first start of a `-full` variant.**

Give the phone a minute after starting, then check:

```sh
cat /sys/class/remoteproc/*/name /sys/class/remoteproc/*/state
sudo ls -l /run/msm-firmware-loader/target/ath10k/WCN3990/hw1.0/
sudo dmesg | grep -iE 'ath10k|remoteproc|q6v5|bluetooth|qca'
ip link show wlan0
sudo btmgmt info
```

| What you see | What it means |
|---|---|
| The modem's state is not `running` | Wi-Fi cannot work yet, start with this |
| No `board-2.bin` in the folder | The calibration files were not found, see `sudo /usr/bin/msm-wifi-board-file.sh` |
| `failed to fetch board data for ...` | None of the files is for the board number in that message |
| `Direct firmware load for qca/... failed` | The `bluetooth` partition is empty or has other files |

The phone gets other Wi-Fi and Bluetooth addresses than in Android. More in the
[hardware notes](docs/hardware.md#wi-fi-and-bluetooth).

## Touch

The touch driver has not run on a phone yet. It needs the full system installed
and only supports the Tianma panel ([details](docs/hardware.md#touch)). Its
firmware is installed along with the device package.

## Firmware

`pmaports/firmware-nokia-daredevil/ft8719-nokia-daredevil.bin` belongs to
FocalTech or HMD and is not covered by an open licence that we know of. HMD
published it inside its [kernel source][hmd]. `tools/get-touch-firmware.py`
extracts the identical file from there.

The graphics, Wi-Fi, Bluetooth and modem firmware is read from the phone, except
for one graphics part that is a Nura package. `stock/` holds older copies of
some of it for reference. Nothing there gets installed. Those files belong to HMD,
Qualcomm, Pixelworks and others and are not covered by an open licence that we
know of, unless a file says so itself.

[hmd]: https://github.com/HMD-OSS-Archive/android_kernel_nokia_7.2
