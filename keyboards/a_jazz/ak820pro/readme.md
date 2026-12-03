# AJAZZ AK820 Pro

![AK820 Pro](https://i.postimg.cc/T3XwwLTN/PXL-20260630-155003679.jpg)

75% hot-swap tri-mode keyboard (USB, Bluetooth, 2.4 GHz) with per-key RGB, a rotary knob and a
small colour LCD. USB VID/PID `0x0C45`/`0x8009`.

* Keyboard Maintainer: [fpb](https://github.com/fpb)
* Hardware Supported: AK820 Pro, PCB `SG8975-RGB-HFD BT2.4G` rev 01 (2023/07/08); MCU HFD80CP100
  (rebranded Sonix SN32F299); CH582F wireless module; GC9107 128x128 LCD; PCF8563 RTC
* Hardware Availability: [AJAZZ store](https://ajazzstore.com/products/ajazz-ak820-pro)
* Hardware research: [fpb/ajazz-ak820-pro](https://github.com/fpb/ajazz-ak820-pro)

This port needs the SonixQMK tree (SN32 support) and six patches to `lib/chibios-contrib`.
Mainline QMK does not support SN32 MCUs.

## Features

- Key matrix, knob (encoder map), Mac/Windows layouts
- Bluetooth (`Fn`+`Q`/`W`/`E`, hold to pair) and 2.4 GHz dongle (`Fn`+`R`), with the last
  Bluetooth slot remembered across mode switches and power cycles
- Per-key RGB Matrix with hardware PWM across three timers
- Caps Lock, Windows Lock and charging indicators
- LCD dashboard: layout, connection type and slot, date, time, battery level, animations played
  from external flash, and an optional now-playing view fed by the host
- Idle sleep: LCD and RGB blank after `DISPLAY_SLEEP_TIMEOUT_MS` (default 3 minutes) without
  input, or on USB suspend; any input wakes them
- Hardware watchdog that recovers from a wedged main loop
- VIA support

## Building

Set up the [QMK build environment](https://docs.qmk.fm/newbs_getting_started) against this
repository, then apply the ChibiOS-Contrib patches once:

    qmk git-submodule
    keyboards/a_jazz/ak820pro/patches/apply.sh

`apply.sh` skips patches that are already applied. Run it again after any
`git submodule update` or `qmk git-submodule`, which reset the submodule. The build stops with a
clear message if a patch is missing.

Make example for this keyboard:

    make a_jazz/ak820pro:default

VIA-compatible firmware:

    make a_jazz/ak820pro:default VIA_ENABLE=yes

Load [`via/ak820pro.json`](via/ak820pro.json) in VIA (Settings, then Design, then Load Draft
Definition) to use it.

Build options, combinable:

| Option | Values | Default | |
|---|---|---|---|
| `LCD_PANEL` | `v1`, `v2` | `v1` | Panel revision. If the screen is upside down or the colours look inverted, use the other one |
| `DASHBOARD_BACKEND` | `custom`, `qp` | `custom` | `custom` draws from external flash; `qp` uses Quantum Painter with embedded art |

For example `make a_jazz/ak820pro:default VIA_ENABLE=yes LCD_PANEL=v2`.

See the [build environment setup](https://docs.qmk.fm/#/getting_started_build_tools) and the
[make instructions](https://docs.qmk.fm/#/getting_started_make_guide) for more information.
Brand new to QMK? Start with our [Complete Newbs Guide](https://docs.qmk.fm/#/newbs).

## Flashing

Flash with [SonixFlasherC](https://github.com/SonixQMK/SonixFlasherC). On macOS Tahoe, use
[this branch](https://github.com/fpb/SonixFlasherC/tree/fix_for_macos_tahoe).

## Bootloader

Enter the bootloader in 3 ways:

* **Physical reset pins**: two pins under the space bar, right of the switch, under two
  insulation layers and a removable foam strip. Short them while plugging in the cable. The
  bootloader enumerates as `0x0C45`/`0x7140`.
* **Bootmagic reset**: hold `Esc` while plugging in the cable (once QMK is installed).
* **Keycode in layout**: press `Fn`+`Esc` (once QMK is installed).

## Host tools

[ak820ctl](https://github.com/fpb/time-util-ak820pro) sets the LCD clock, builds and uploads the
dashboard images and GIF animations to the external flash (needed once per keyboard for the
`custom` backend). The now-playing view is fed by a host app over raw HID (channel `0x12`,
see `media/media.h`).

## Documentation

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): source layout, dashboard backends, LCD panel
  revisions, and what each ChibiOS-Contrib patch does
- [docs/LCD_FLASH_LAYER.md](docs/LCD_FLASH_LAYER.md): development record of the flash-backed LCD

## Credits and license

This port is the work of [fpb](https://github.com/fpb) (Fernando Birra), including the
hardware reverse engineering, the CH582F driver, the LCD stack and the ChibiOS-Contrib patches.
The hardware watchdog is by JD Lien. It builds on [SonixQMK](https://github.com/SonixQMK)'s SN32
support and on QMK.

Licensed GPL-2.0-or-later, like QMK. See each file's header.
