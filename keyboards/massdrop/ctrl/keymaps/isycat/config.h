/* Copyright 2022 dsluo (me@dsluo.dev), 2026 isycat
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
#pragma once

// Enable additional LED functionality
#define USB_LED_INDICATOR_ENABLE
#define RGB_MATRIX_FRAMEBUFFER_EFFECTS
#define RGB_MATRIX_KEYPRESSES

// Persistent settings for the keymap (see user_config_t in keymap.c)
#define EECONFIG_USER_DATA_SIZE 160

// Give Windows time to see each key of an Alt code
#define TAP_CODE_DELAY 5

// Keep the VIA keymap across reflashes: VIA normally resets it whenever the
// build date changes. Change this date to force a reset to the built-in keymap.
#define VIA_EEPROM_MAGIC_DATE "2026-11-27"
