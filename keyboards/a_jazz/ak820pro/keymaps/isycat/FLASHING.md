# AK820 Pro: flashing the isycat QMK firmware

The release folder holds the files listed below; build the `.bin` files with the commands in `readme.md`.

Read this all the way through before you start. Nothing here can damage the keyboard
permanently. The USB bootloader lives in a separate ROM that flashing can't touch, so you can
always get back to it by shorting the two pins under the spacebar. Still, do the checks in order.

## Files in this folder

| File | What it is |
|---|---|
| `ak820pro_isycat_lcd-v1.bin` | Your firmware, screen panel v1 (the common one, try this first) |
| `ak820pro_isycat_lcd-v2.bin` | Same firmware for the other panel (screen upside-down/odd colours on v1) |
| `ak820_pro_isycat.json` | VIA definition (load it as a draft definition) |
| `sonixflasher.exe` | SonixFlasherC (Windows, hidapi backend, no driver needed), built from source with `tools/sonixflasher-prefer-vendor-interface.patch` so `-r hfd` reaches the stock firmware's vendor interface |
| `AJAZZ_AK820PRO_PID_8009_V1.13_SN32F290.bin` | Stock firmware, for going back. Saved from fpb's repo |

## 1. Check that this is the right keyboard (do this first)

1. Plug the keyboard in by cable with the slider on the cable (USB) position.
2. Open Device Manager, View, "Devices by connection", find the keyboard, open Properties, Details,
   "Hardware Ids". You want **`VID_0C45&PID_8009`**.
   * `PID_8009`: you're good. The stock V1.13 file here is the right way back.
   * `PID_8099` (stock V1.14) or `PID_800A`: **stop.** It's a different firmware
     family, and the board may differ.
   * Anything else: stop, it may not be this board.
3. Note what your screen shows (orientation and colours). That's your reference for the panel check later.

You **can't back up** the firmware that's on it now. The chip is read-protected. The stock
`.bin` in this folder is the backup.

## 2. Get the keyboard into the bootloader

In bootloader mode the keyboard shows up as `VID_0C45&PID_7140` and doesn't type.

**The easy way, no screwdriver (try this first):** the stock firmware has a "reboot to
bootloader" command built in. It's the same command Ajazz's own updater uses, which is why their
updater never needs the pins. With the keyboard plugged in by cable and running stock:

    sonixflasher.exe -v 0c45/8009 -r hfd -f ak820pro_isycat_lcd-v1.bin

It should print "Reboot command sent". The keyboard drops off USB and comes back as the
bootloader. The flasher then reports an error because the old connection is gone. That's
expected, and nothing has been written yet. Check with `sonixflasher.exe -c`: it should list a
SN32F29X at `0c45/7140`. If so, go to step 3.

If it keeps typing and `-c` shows no 7140, close Ajazz's own software if it's running and try once
more. If it still doesn't work, use the pins below.

**The fallback, the pins** (only if the command above doesn't work):
1. Unplug the keyboard. Pull the spacebar keycap off.
2. To the right of the spacebar switch there are two pins under a foam strip and two thin
   insulation layers. Peel the foam strip back, then cut a small window in the insulation with a
   craft knife. Go gently: the danger here is slipping with the knife, not anything in software.
   Photo: https://github.com/fpb/ajazz-ak820-pro (img/bootloader-pins.jpg).
3. Hold the two pins shorted (tweezers or a bit of wire) and plug the cable in. Then let go.
4. Check: `sonixflasher.exe -c` should list a SN32F29X at 0c45/7140.

After QMK is on, you won't need the pins again: **Fn+Esc**, or hold **Esc** while plugging in.

## 3. Flash

    sonixflasher.exe -v 0c45/7140 -f ak820pro_isycat_lcd-v1.bin

Don't pass `-o`/`--offset`. Leave the cable alone until the flasher says it's done and the
checksum matches. The keyboard then restarts into QMK.

If the screen comes up upside-down or with inverted/odd colours, that's the panel variant, not a
broken flash. Fn+Esc, then flash `ak820pro_isycat_lcd-v2.bin` the same way.

## 4. Set up

1. Open VIA, load `ak820_pro_isycat.json` as a draft definition (Settings, "Show Design tab",
   Design, "Load Draft Definition").
2. Check the keys: Ctrl+Left goes to Home, Right Alt + a gives å, a knob press plays/pauses,
   Fn+Del toggles Scroll Lock and lights Del red.
3. Bluetooth/2.4G: pair again (Fn+Q/W/E hold, or Fn+P). The radio has its own firmware, which
   flashing doesn't touch.
4. The screen's clock is set by fpb's `ak820ctl` tool (github.com/fpb/time-util-ak820pro). This is
   optional. Never use its option to unlock and overwrite the stock animation slots. That keeps the
   stock screen images intact in case you go back.

### Bluetooth test list (do these first, in this order)

1. **Pair and reconnect:** pair on Fn+Q (hold). Switch the PC's Bluetooth off and on, then sleep
   and wake the PC. Each time, the keyboard should type again within a few seconds without
   re-pairing.
2. **å ä ö right after a reconnect:** within 5 s of the link coming back, type AltGr+a / o / e
   (and with Shift). Wrong characters, stray cursor moves, or Num Lock left in the wrong state
   would mean the Num Lock fix isn't working. This should now pass: the keyboard waits for the PC
   to confirm Num Lock before it types the code.
3. **å ä ö in a fast burst:** type "åäöÅÄÖ" quickly 10 times in Notepad. Look for missing or
   wrong letters, and for Alt getting stuck (menus opening).
4. **Lock lights:** toggle Scroll Lock (Fn+Del) from the keyboard and from AHK. Del should go red
   and back within about a second. Do the same for game mode (AHK fullscreen switch, Fn+G) and
   check the F1 light.
5. **Nav remaps:** Alt+Left/Right word jumps and Ctrl+Alt+Left/Right tab switches. Watch for a
   menu bar flashing up, which would mean the F22 mask tap didn't arrive in time.
6. **Stuck keys:** hold a key for 10 s near the edge of range, then let go. It should stop repeating.

### Testing deep sleep (optional, battery only)

It's off by default. To try it: unplug the cable and use BT or 2.4G. In VIA, set Lighting, Sleep,
"On battery: deep sleep after" to 1 minute and wait 1 minute plus a few seconds. Then press a key:
it should type that key, and the lights and screen come back. If it doesn't, turn the knob, move
the mode slider, or plug the cable in: each of those also wakes it. Once it works, set a longer time, e.g. 10 minutes.

Worst case: if none of those bring it back, the chip is stuck asleep on battery. The watchdog is
off while it sleeps, just as in stock. It then only restarts when the battery runs flat or is
unplugged inside the case. That's why this is off until you've tested it once.

Every reflash resets the VIA keymap and settings, so export your layout from VIA before you
reflash.

## Going back to stock

From QMK, press **Fn+Esc** (or hold Esc while plugging in) to get to the bootloader. No pins
needed. Then:

    sonixflasher.exe -v 0c45/7140 -f AJAZZ_AK820PRO_PID_8009_V1.13_SN32F290.bin

## If something goes wrong

* **Keyboard dead or hangs after a flash:** try holding Esc while plugging in first. If that
  doesn't work, unplug it, short the pins, plug in, and flash again
  (another build or stock). After an interrupted flash the board may come up in the bootloader by
  itself. If it doesn't, use the pins.
* **Flasher says "Device not found":** it's not in bootloader mode. Check `-c` and the hardware
  ID (it should be 7140).
* **Anything unexpected:** stop and ask before you retry.
