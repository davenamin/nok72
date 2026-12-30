# Iris 3 register map

What the Pixelworks Iris 3 display chip needs in order to pass a picture to the
panel, and what each number means. Pixelworks has not published a manual. This
was worked out from published kernel sources only. Nothing here has been tried
on a phone.

The [display driver](hardware.md#the-display-driver) in this repo uses only the
[bypass](#bypass). Its
[backup mode](#the-backup-mode) uses the short list. The rest is for the other way:
Nokia's, where the picture goes through the chip.

## Summary

Nokia's setup table has 2,869 register writes per panel, but most are for
picture enhancement. The table also has a short start-up list that leaves
enhancement out; normally Nokia's driver sends [a longer one](#the-full-list).
With the link setup sent before it, the short list is 168 writes:

| Group | Writes | Meaning |
|---|---|---|
| Calculated | 29 | Follow from the panel's size, timings and link speed |
| Link timing | 2 | Within the limits of the MIPI D-PHY standard |
| Mode flags | 4 | Video or command mode |
| Named | 17 | Purpose known from a driver, a comment or a sister chip |
| Compression off | 54 | All zero in every table without compression |
| Same in all nine tables | 45 | Purpose partly known, value never changes |
| Same in all video-mode tables | 5 | Purpose unknown |
| Not explained | 12 | Vary between panels for reasons not found |

So 106 writes are explained, 50 are fixed values that can be copied, and
[12 writes to 10 registers](#not-explained) are still only copied numbers.

Nokia's two panels need almost the same table. Of all the writes, only 11
differ: the picture timings, and three values that depend on them.

The short list is probably what already lights the panel at every start:

- Comments in the table mark the entries that only this list uses with "lk", the
  name of the bootloader.
- Nokia's code calls the result "minimum light up". It gives the same state to a
  screen that the bootloader left on.

This can be [tried from LineageOS](hardware.md#testing-the-short-start-up-from-lineageos).

## How this was checked

Nine published Iris 3 setup tables were compared. They cover seven panels, on
phones from three makers. "9 of 9" below means that a formula gives the right
value in all nine tables.

| Panel | Phone maker | Mode | Size | Link, per lane |
|---|---|---|---|---|
| Tianma FT8719 | Nokia 7.2 | video | 1080x2340 | 998.4 Mbit/s |
| HLT HX83112A | Nokia 7.2 | video | 1080x2340 | 998.4 Mbit/s |
| CTC JD9522Z | Nokia | video | 1080x2280 | 1075.2 Mbit/s |
| CTC OTM1911A | Nokia | video | 1080x2280 | 998.4 Mbit/s |
| R66455 | ASUS | video | 1080x2160 | 921.6 Mbit/s |
| R66455 | ASUS | command, 90 Hz | 1080x2160 | 576 Mbit/s |
| R66455 | ASUS | command, compressed | 1080x2160 | 345.6 Mbit/s |
| FT8917 | TCL | video | 1080x2340 | 998.4 Mbit/s |
| T1 Pro | TCL | command | 1080x2340 | 1036.8 Mbit/s |

Two limits to keep in mind:

- The tables probably come from one Pixelworks template. A value that never
  changes is safe to copy, but that does not prove it is right for every chip.
- Names marked "Iris 2" come from the older chip's driver. The blocks sit at
  other addresses there, but the offsets inside them line up and several values
  are the same (`00ffff17`, `0a8c078x`).

In the tables below, "Source" is one of:

- **code**: stated in Nokia's driver
- **comment**: stated in a comment in Nokia's table
- **formula**: calculated, and checked against the panels
- **Iris 2**: name of the same offset in the OnePlus 5 or ASUS driver
- **pattern**: guessed from how the value changes between panels

## Talking to the chip

Registers are written over DSI with generic long writes (type `0x29`). The
payload is a list of little-endian 32-bit words. The low four bits of the first
word give the kind of access:

| First word | Payload after it |
|---|---|
| `fffffff4` | address, value, address, value, … |
| `fffffff0` | address, then values for the addresses that follow |
| `slot<<16 \| c` | "direct bus": offset, then values; used for tables |
| `00000008` | address to read; the value comes back on a generic read (`0x14`) |

A write that sets only some bits exists too (`5`), but Nokia's start-up does not
use it.

### Panel commands

Once the picture goes through the Iris, the panel no longer sees DSI commands
directly. They have to be wrapped in register writes:

| Register | Use |
|---|---|
| `f0c1c010` | Header of the packet to send to the panel |
| `f0c1c014` | Payload, four bytes at a time; repeated for longer packets |
| `f0c1c018` | Answer, after a header that asks for a read |

The header has the DSI type in the lowest byte. The next two bytes are the
length of a long packet, or the two parameters of a short one. The highest byte
holds flags: 1 = write, 2 = low-power mode, 4 = long packet. For example, "leave
sleep" (`05 11 00`) is sent as `fffffff4 f0c1c010 01001105`.

Nokia's driver puts 120 bytes of payload in the first DSI packet and up to 124
in each one after that. Before reading panel data it sets both `f0040a00` and
`f0d00200` to `960`, and puts them back afterwards. A note in the code says this
is for read stability.

## Start-up order

1. Reset the chip.
2. Receiver link setup (`f0040008` … `f0040a28`), in low-power mode. Nokia reads
   the chip revision after this, from the low byte of `f0000010`.
3. Clocks, seven steps with pauses. The table has a set for chip revision A0 and
   one for A1. Nokia's driver always sends the A1 set, whatever revision it read.
4. The rest: system, receiver, transmitter, timing, display port, input,
   compression, then a few writes to the enhancement blocks.
5. The panel's own commands, [wrapped](#panel-commands).

At switch-off Nokia first stops the display port at the next frame
(`f0220004`=`21000802`, `f0220064`=`1`), waits 16 ms, and then sends the panel's
commands. Then the chip loses its power, so nothing else has to be undone.

## The backup mode

The display driver has the short list built in, for the case that the bypass
shows no picture. It is off unless asked for. To try it, over USB networking or
from a terminal:

```sh
echo Y | sudo tee /sys/module/panel_nokia_daredevil/parameters/iris_pass_through
# turn the screen off and on with the power button, then look at the picture
```

`N` goes back to the bypass, also from the next time the screen turns on. To have
it from the start, add `panel_nokia_daredevil.iris_pass_through=1` to
`kernel-cmdline.conf` in the device package.

In this mode the driver sends the 168 writes in the order above, and the chip
passes the commands on to the panel. The driver does not read the chip revision,
as Nokia's driver does not use it either.

In an emulator, the driver's packets were compared with the table in Nokia's
device tree, and with what Nokia's own code makes of the panel commands. For both
panels they are the same, in the same order and link mode, with pauses at least
as long. The one difference is that some two-byte panel commands go out as short
packets instead of long ones, as in the bypass mode. Switching modes and errors on
the link were tested too. Only the phone can show whether a picture appears.

## Registers

Values are hexadecimal, for the Tianma panel. The HLT value follows a slash
where it differs. W and H are the width and height of the picture (`438`, `924`).

### System, `f0000000`

| Offset | Value | Meaning | Source |
|---|---|---|---|
| `10` | read | Low byte: chip revision. The driver calls it `sys_pll_ro_status` | code |
| `28` | `8` | Bit 0: switch blocks off automatically. Bit 7: do not do that for LCE, a contrast block | code |
| `44` | `27` | Power domains. Bit 2: core. Bit 5: LCE | code |
| `68` | not sent | [Bypass](#bypass) | comment |
| `48`, `4c`, `74` | `8180`, `d400`, `5c00000d` | Low-power timing, "TE delay" set | comment |

Clock steps, revision A1:

| Step | Writes | Pause after |
|---|---|---|
| 0 | `04`=`2820f`, `00`=`f9` | 1 µs |
| 1 | `00`=`f0` | 30 µs |
| 2 | `00`=`0`, `34`=`a1582d`, `64`=`60b`, `18`=`a9019`, `14`=`f1`, `14`=`f8` | 2 µs |
| 3 | `14`=`f0` | 30 µs |
| 4 | `14`=`20000` | |
| 5 | `34`=`a15c2d`, `1c`=`1e0f013`, `14`=`20001`, `14`=`20000`, `1c`=`1e0f813`, `1c`=`1e0f013` | |
| 6 | `34`=`a3781d`, `64`=`0`, `00`=`200fc` | |

`18` sets the main clock. With n = its low seven bits:

```
clock = (n + 1) x 38.4 MHz     if bit 7 is 0
clock = (n + 1) x 19.2 MHz     if bit 7 is 1
```

For both Nokia 7.2 panels n is 25, which gives 998.4 MHz. This gives the right
link speed in all nine tables. (The two ASUS command-mode panels run the link at
half the clock. The upper bits differ there, so they probably hold the divider.)

The speed is not free to choose. In video mode it has to match the picture:
line length x frame height x frame rate x 6. That is 998.3 for Tianma and 998.1
for HLT.

### Receiver, `f0040000`

This side faces the phone's processor.

| Offset | Value | Meaning | Source |
|---|---|---|---|
| `300` | `04370000` | (W-1) << 16 | formula, 9 of 9 |
| `304` | `09230000` | (H-1) << 16 | formula, 9 of 9 |
| `1804` | `924` | H | formula, 6 of 6 in video mode |
| `144` | `0010021c` | `10` << 16, W/2 | formula, 8 of 9 |
| `148` | `21c` | W/2 | formula, 8 of 9 |
| `a00` | `60` | Link control, `DPHYRX_COM_CTRL` | code |
| `808` | `0f020200` | Not explained. The top byte follows the link speed | pattern |
| `08`, `910`, `a04`, `a10`, `a18`, `a20`, `a28`, `238` | `5c0280`, `c`, `2004e` (four times), `16004e`, `770000` | Same in all nine tables | |
| `80`, `104` | `0`, `0` | Zero in video mode | |

### Transmitter, `f0c00000`

This side faces the panel. The link circuit itself is at `f0d00000`.

| Offset | Value | Meaning | Source |
|---|---|---|---|
| `00` | `0201c039` | `DSI_TX_CTRL`. Bit 0: on. Bit 8: command mode | Iris 2; bit 8 in 9 of 9 |
| `04` | `201` | `DPHY_CTRL`. Bit 0: link on | Iris 2 |
| `08` | `11` | `MANUAL_BYPASS_CTRL` | Iris 2 |
| `0c` | `1f0438` | Not explained. Low half is W; not set in five tables | pattern |
| `10`, `14` | `0010021c`, `21c` | As receiver `144` and `148` | formula, 8 of 9 |
| `18` | `034e0102` | `TE_FLOW_CTRL` | Iris 2 |
| `24` | `7ef400` | `HS_TX_TIMER`: link speed / 2 / frame rate, one frame | formula, 9 of 9 |
| `28` | `00ffff17` | `BTA_LP_TIMER` | Iris 2 |
| `2c` | `0a8c0780` | `INITIALIZATION_RESET_TIMER` | Iris 2 |
| `30` | `160c6` | `TX_RESERVED_0`. `160c4` on command-mode panels | Iris 2 |
| `44` | `c018` | Not explained | |
| `50` | `3d030007` | `DPHY_LP_TIMING_PARA`. Fields not explained | Iris 2 |
| `54` | `250a2409` | Data lane timing, see below | Iris 2 |
| `58` | `25092109` | Clock lane timing, see below | Iris 2 |
| `f0d00200` | `60` | `DPHY_TX_PHY_COMMON_CTRL` | code |
| `f0d00004`, `f0d0001c` | `410304`, `c` | Same in all nine tables | |

In `54` and `58` the second byte from the top is the "prepare" time and the next
is the "zero" time, counted in bytes on the link (8.01 ns here). The names are a
guess, but the times fit the MIPI limits in all nine tables, except the data
"prepare" time on the slowest one, which is slightly too long:

| Time | Tianma and HLT | Limit |
|---|---|---|
| Clock prepare | 72 ns | 38 to 95 ns |
| Clock prepare + zero | 336 ns | at least 300 ns |
| Data prepare | 80 ns | 44 to 91 ns |
| Data prepare + zero | 368 ns | at least 155 ns |

### Timing generator, `f0200000`

| Offset | Value | Meaning | Source |
|---|---|---|---|
| `00` | `c` / `10` | Horizontal sync | formula |
| `04` | `4` / `8` | Horizontal back porch | formula |
| `08` | `438` | W | formula |
| `0c` | `18` / `38` | Horizontal front porch | formula |
| `10` | `4` / `2` | Vertical sync | formula |
| `14` | `c` / `10` | Vertical back porch | formula |
| `18` | `924` | H | formula |
| `1c` | `78` / `20` | Vertical front porch | formula |
| `20` | `23` | `DTG_CTRL`. Bit 3: command mode | Iris 2; bit 3 in 9 of 9 |
| `24` | `12b7` / `1211` | 32.25 ms, counted in lines; probably a time limit | formula, 7 of 9 |
| `28` | `0` | Delay used by the other low-power set ("EVS delay") | comment |
| `2c` | `8` | `EVS_DLY`. Not explained; `a` on one panel | Iris 2 |
| `30` | `b` / `a` | "TE delay" set, in lines. Not explained | comment |
| `10000` | `1` | Make the new values active | Iris 2 |

In seven tables these are the timings in the phone's panel description. The
other two run the panel side with slightly different timings. The seven of
nine for `24` are all but the two ASUS command-mode panels.

### Display port, `f0220000`

| Offset | Value | Meaning | Source |
|---|---|---|---|
| `00` | `e0004007` | `4` in the fourth digit from the right: video. `8`: command | 9 of 9 |
| `08` | `49240438` | `40000000` + (H << 16) + W | formula, 7 of 9 |
| `10` | `06081804` / `06081802` | Low byte: vertical sync | formula, 9 of 9 |
| `64` | `1` | Make the new values active | comment |
| `04`, `0c`, `28` | `21000803`, `06000800`, `0` | Same in all nine tables | |
| `14` | `40100` | Same in all video-mode tables | |

### Input, `f0240000`

Nokia's driver calls this block PWIL.

| Offset | Value | Meaning | Source |
|---|---|---|---|
| `00` | `00a00284` | Bit 4: command mode | 9 of 9 |
| `04` | `40001c` | Not explained | |
| `08`, `14`, `24`, `28`, `2c` | `09240438` | (H << 16) + W | formula, 9 of 9 |
| `0c`, `10` | `021c021c` | W/2, twice | formula, 8 of 9 |
| `84` | `ffffffff` | Time limit: the longest possible | comment |
| `144` | `09230000` | (H-1) << 16 | formula, 9 of 9 |
| `148` | `04370000` | (W-1) << 16 | formula, 9 of 9 |
| `14c` | `1` | Make the new values active | comment |
| `18`, `20` | `e4100010`, `0` | Same in all nine tables | |
| `1c`, `140` | `aaa`, `0` | Same in all video-mode tables | |

### Compression and enhancement

| Register | Value | Meaning | Source |
|---|---|---|---|
| `f0680000` … `f0680060` | `0` | Decoder: off. Holds the DSC picture settings when on | comment |
| `f069ff00` | `1` | Make the new values active | comment |
| `f0600000`, `f0600004` | `3`, `2` | Encoder. Same in all nine tables | |
| `f0600008` … `f06000b8` | `0` | Encoder: off, as above | comment |
| `f0600114` | `4` | Make the new values active | comment |
| `f0a0005c`, `f0a00070`, `f0a00090` | `f0`, `8`, `1` | Sharpening block. Same in all nine tables | |
| `f05600f8`, `f0560140` | `ffffffff`, `1` | Colour block. Same in all nine tables | |

## Bypass

This is what the driver in this repo uses. The comments in Nokia's table confirm
what the two packets are for:

| Packet | Comment in the table | Meaning |
|---|---|---|
| `f0c00004`=`1`, `f0c00000`=`0201c039` | "mipi_tx: pre init" | Panel link on, transmitter on in video mode |
| `f0000068`=`2`, then `0` | "sys: abyp: enter" | Go into analog bypass |
| `f0000068`=`1`, then `0` | "sys: abyp: exit" | Leave analog bypass |

So the bypass numbers are no longer unexplained. Whether the bypass works on
this phone can still only be seen on the phone.

## The full list

In normal use Nokia's driver sends a list of 94 steps instead of the short one.
With the link setup that is 1,430 writes. The rest of the table holds
alternatives: other sharpness and contrast levels, HDR modes, and so on.

| Part | Writes | Compared with the short list |
|---|---|---|
| System, receiver, transmitter, timing | 82 | Same, plus two writes for power domains |
| Display port, compression | 68 | Same settings, plus one switch in each compression block |
| Input | 44 | Same basic settings, except one bit in `f0240004` (`1e`, not `1c`); adds colour conversion |
| Enhancement, backlight signal | 1,068 | Not in the short list, apart from five writes |
| Copying (DMA) | 168 | Not in the short list |

- Between the two panels only nine of these writes differ, all in the timing.
- Most writes do not go to the registers themselves but to memory in the chip,
  at `f003xxxx`. The DMA block then copies them into place.
- Eleven steps load colour and contrast tables that are not in the kernel
  source. Nokia's driver reads them from a file, `iris3.fw`, or
  `HLT-iris3.fw` for the HLT panel.
- Most enhancement values are named only by step ("lce: level 0",
  "peaking2d: init"). The single registers have not been worked out.

So the full list could be replayed without understanding all of it, but it needs
that extra file, and it mainly adds picture enhancement.

## Not explained

Both Nokia 7.2 panels use the same value for all of these except the last, and
Nokia's table has the right one for each panel. Copying them is therefore safe
for this phone. The gap only matters for other panels or link speeds.

| Register | Value | Seen on other panels |
|---|---|---|
| `f000001c` | `1e0f013` (3 writes) | Low byte `9` to `18`; probably a second clock |
| `f0000034` | `a3781d` | Five other values; probably selects clocks |
| `f0000074` | `5c00000d` | Low digit `c` to `f` |
| `f0040808` | `0f020200` | Top byte `6` to `10`, larger for faster links |
| `f0c0000c` | `1f0438` | Not set in five tables |
| `f0c00044` | `c018` | `c030`, `840`, `18` |
| `f0c00050` | `3d030007` | Two families of values |
| `f020002c` | `8` | `a` on one |
| `f0240004` | `40001c` | `40001e`, `40003e` |
| `f0200030` | `b` / `a` | `2` to `d` |

What a running phone can add: Nokia's driver, which LineageOS includes, can read
any register. That would show whether the chip holds the values listed here.

## Sources

| Source | Used for |
|---|---|
| [Nokia 7.2 kernel](https://github.com/HMD-OSS-Archive/android_kernel_nokia_7.2): `mdss_dsi_iris3*`, `pxlw-iris3-cfg-lc-m690-*` | Nokia's driver and tables |
| [nokia-msm8998/android_kernel_nokia_sdm660](https://github.com/nokia-msm8998/android_kernel_nokia_sdm660) at `192f8b2` | Two more Nokia panels |
| [AndroidBlobs/kernel_asus_Z01QD](https://github.com/AndroidBlobs/kernel_asus_Z01QD) at `3592795` | ASUS ROG Phone, three modes |
| [Mashopy/android_kernel_tcl_sm6150](https://github.com/Mashopy/android_kernel_tcl_sm6150) at `7162ba4` | Two TCL panels |
| [OnePlusOSS/android_kernel_oneplus_msm8998](https://github.com/OnePlusOSS/android_kernel_oneplus_msm8998) at `e34b770`: `mdss_dsi_iris2p_lightup_priv.h` | Register names, Iris 2+ |
| [shakalaca/android_kernel_asus_zu680kl](https://github.com/shakalaca/android_kernel_asus_zu680kl) at `25d88f8` | Register use, Iris 2 |
