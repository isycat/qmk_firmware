# AK820 Pro port: architecture

How the port is put together, for anyone changing it. Users only need the
[readme](../readme.md).

## Source layout

| Path | What it is |
|---|---|
| `ak820pro.c/.h` | Board glue: mode slider, indicator LEDs, idle sleep, custom keycodes, raw HID/VIA custom channels |
| `bluetooth/ch582f_ajazz.c` | CH582F Bluetooth / 2.4 GHz module, behind QMK's `BLUETOOTH_DRIVER = custom` API |
| `graphics/` | LCD dashboard: bus drivers, the two renderers, now-playing view, external-flash layer |
| `graphics/res/` | Embedded Quantum Painter assets (QP backend only) and the generated flash asset ids |
| `rtc/` | External PCF8563 RTC over software I2C, plus the boot-seeded software clock |
| `media/` | Now-playing state fed from the host over raw HID |
| `watchdog.c` | Hardware watchdog: recovers from a wedged main loop |
| `patches/` | Required patches to `lib/chibios-contrib`, and `apply.sh` |
| `post_rules.mk` | Stops the build early when those patches are missing |
| `via/ak820pro.json` | VIA definition for the `default` keymap built with `VIA_ENABLE=yes` |
| `docs/LCD_FLASH_LAYER.md` | Development record of the flash-backed LCD layer |

Changes outside this folder, in the SonixQMK tree this port is based on:

- `drivers/led/sn32f2xx.c`: SN32F290 support and multi-timer hardware PWM for the RGB matrix,
  plus a PWM period off-by-one fix (RGB dropout at full brightness).
- `quantum/painter/qp_internal.c`: `QUANTUM_PAINTER_INTERNAL_TASK_DISABLE`, which stops QP's
  periodic flush from toggling panel CS in the middle of a DMA transfer.

## Dashboard backends

Both renderers sit on the same SPI base: SPI0 (panel) and SPI1 (external flash) both run under
the ChibiOS SN32 SPI driver, and animations stream from flash to the panel with the
`spiSN32FlashDma*` driver extension. Pick one at build time:

```
qmk compile -kb a_jazz/ak820pro -km default                          # custom (default)
qmk compile -kb a_jazz/ak820pro -km default -e DASHBOARD_BACKEND=qp  # Quantum Painter
```

- **custom** (default): bare-metal RGB565 tile dashboard (`graphics/lcd_bus.c`,
  `graphics/display.c`). Its art lives in external flash and is DMA-drawn, which keeps about
  58 KB out of the firmware. Quantum Painter is not linked.
- **qp**: Quantum Painter dashboard and splash from embedded qgf/qff assets, drawn through the
  stock `gc9107_spi` driver (`graphics/lcd_bus_qp.c`, `graphics/display_qp.c`).

They share the flash layer (`graphics/flash_io.c`: SPID1 reads and `ak820ctl` provisioning)
and the animation DMA, and differ in the panel path, the renderer and the asset encoding.

In the custom backend:

- **SPI0 (panel):** every command and pixel goes through `spiSend`, FIFO-batched by patch 0004.
- **SPI1 (flash):** all CPU-side flash I/O (index read, JEDEC, status, write enable, page
  program, sector erase) goes through `spiSend`/`spiExchange(&SPID1)`.
- **flash to LCD DMA:** patch 0005 borrows both instances for the transfer and isolates SPI1's
  driver handler by disabling its NVIC vector for the DMA window.

Measured on hardware: matrix scan steady at about 1392 Hz, with a dip of about 2% during a full
redraw.

### SN32 details worth knowing

- The flash to LCD DMA is peripheral to peripheral (SPI1 RX to SPI0 TX). It does not fit the
  `hal_spi` buffer API, so it is a driver extension. It cannot stream from SRAM: RAM-resident
  content is CPU-pushed.
- Do **not** mask SPI1's `RXFIFOTHIE` to quiet its handler during the DMA. That bit also gates
  the RX threshold event that triggers the DMA. Disable the NVIC vector instead.
- The SPI0 FIFO interrupt restore after a DMA is gated by `SN32_SPI0_FLASH_DMA_DRIVER_RESIDENT`
  (`mcuconf.h`): on for the custom backend, which drives the driver directly between DMAs, and
  off for QP, which re-runs `spiStart` per flush and would crash on a stray RX threshold
  dispatch.
- QP's internal task used to corrupt the top rows during an animation: its no-op flush toggled
  panel CS (B8) mid-DMA. `QUANTUM_PAINTER_INTERNAL_TASK_DISABLE` stops that; the custom backend
  does not link QP at all.

## LCD panel revisions

At least two panels ship on this board, mounted in different orientations, and one needs
display inversion that the other must not have. The wrong build shows an upside-down picture
with inverted colours. Select with `-e LCD_PANEL=v1|v2` (default `v1`); both backends read it.
The byte-level detail is in the MADCTL comment in `graphics/lcd_bus.c`.

## ChibiOS-Contrib patches

The SN32 HAL in `lib/chibios-contrib` (SonixQMK's fork) needs six changes for this board. They
are kept as patches in `patches/chibios-contrib/`, each with a description at the top, and are
applied in order by `patches/apply.sh`:

| Patch | Why |
|---|---|
| 0001 multi-timer hardware PWM | 15 RGB columns need CT16B0/B1/B2; moves the OS tick to CT16B5 |
| 0002 I2C fallback push-pull SCL | The RTC is on pins the hardware I2C cannot reach; the stock software I2C times out on SN32 |
| 0003 SN32F2xx RTC LLD | On-chip RTC driver |
| 0004 SPI FIFO pump | Fills the SPI FIFO per interrupt instead of one byte per interrupt |
| 0005 SPI flash to LCD DMA | The `spiSN32FlashDma*` extension (apply after 0004) |
| 0006 EFL ops in RAM | Flash program/erase from SRAM so VIA writes cannot stall IRQs and hang the board |

`git submodule update` resets the submodule and drops them. `post_rules.mk` runs
`apply.sh --check` on every build and stops with a clear message when any is missing.

These belong upstream in SonixQMK/ChibiOS-Contrib. Once they are merged there and the submodule
pointer moves, `patches/` and `post_rules.mk` can be deleted.
