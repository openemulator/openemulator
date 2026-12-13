# Apple III Video Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (inline). Steps use checkbox syntax.

**Goal:** the "Apple III" template boots, shows its screen and draws every video mode.

**Architecture:** rewrite the `AppleIIIVideo` stub in place. Two control bus timers
per frame (start and end of vertical blank); the whole frame is rendered at the
start of blanking into an `OEImage` and posted only when it changed.

**Spec:** `docs/superpowers/specs/2026-12-13-apple-iii-video-design.md`

## Global Constraints

- C++98. Changes live in `modules/libemulation`; Apple II and Apple-1 code untouched.
- No disk images or ROMs committed. Commit and push only when the user asks.
- Hardware behaviour follows the reference (MAME `apple3_v.cpp`, facts only, own code).

## Hardware facts

- Soft switches `$C050-$C057`: text, mixed, page2, hires (odd address sets).
- RAM offsets: graphics bank 0 at `0x0000`, system bank at `0x10000`.
- Mode = hires,mixed,text: 0/1 text40 (colour if text set, native mode only),
  2/3 text80, 4 hires 280 mono, 5 colour 280, 6 mono 560, 7 colour 140.
- Text40: chars at `0x10400 + 0x400*page2`, attributes in the other page
  (fg high nibble, bg low). Text80: left from `0x10400`, right from `0x10800`.
- Glyph: 8 rows of 7 pixels, bit 0 leftmost. Char bit 7 clear means inverted,
  unless the row has bit 7 set and the flash phase is off.
- Character RAM (1 KB) is loaded at the end of blanking while enabled
  (`$C0DB` on, `$C0DA` off): in screen hole `h` (0x478+0x80*h), for `j` 0..7,
  code = `ram[0x10800 + 0x78 + 0x80*h + j] & 0x7f`,
  `charRAM[code*8 + 2*(h&3) + (j>=4)] = ram[0x10400 + 0x78 + 0x80*h + j]`.
- Graphics, page1 A/B = `0x0000`/`0x2000`, page2 A/B = `0x4000`/`0x6000`.
  Mono 280 uses `0x0000`/`0x2000` by page. Colour 280: pixels A, colours B.
  Mono 560: A then B per byte pair. Colour 140: A0 B0 A1 B1, 28 bits = 7 pixels of 4.
- Vertical blank drives E-VIA CB1/CB2 through `APPLEII_VBL_DID_CHANGE`.

## Review Focus

- Monitor disconnected or power off: no crash, blank screen.
- Emulation saved and reopened: the loaded character set survives.
- Missing `characterRAM` file or wrong size: buffer stays 1 KB.
- Apple II emulation mode: monochrome text and lores/hires, no Apple III modes.
- Flash phase must repaint even when memory does not change.

## Task 1: Test bench, timing and monitor output

**Files:** create `modules/libemulation/tests/AppleIIIVideoTest.cpp`; modify
`CMakeLists.txt` (option `BUILD_TESTS`), `AppleIIIVideo.{h,cpp}`,
`OEComponentFactory.cpp`, the Apple III template.

**Produces:** refs `controlBus`, `systemControl`, `vram`, `monitor`; data
`characterRAM`; message `APPLEIII_UPDATE_CHARACTERSET` with `bool *`.

- [x] Test: with fake bus, RAM and monitor, one frame emits VBL true then false;
  the two intervals add to 65*262 cycles; one `CANVAS_POST_IMAGE`; none on an
  unchanged second frame. See it fail.
- [x] Implement timing, VBL, monitor, power, `IS_VBL`, `IS_BL`; register the class;
  template accepts every property. See it pass.

## Task 2: Character RAM and text modes

- [x] Tests: upload places a glyph row; text40 mono pixel doubling; inverse;
  flash repaints; colour attributes as gray levels; text80 left and right columns. Fail.
- [x] Implement; `AppleIIIDiskIO::setVideoCharacterWrite` sends the flag. Pass.

## Task 3: Graphics modes and Apple II mode

- [x] Tests: one known byte pattern per mode (hires mono, colour 280, mono 560,
  colour 140, lores in Apple II mode), second page, vertical address of row 1 and 64. Fail.
- [x] Implement. Pass.

## Task 4: Boot the real machine

- [x] Run the template in the integration harness; screenshot shows the ROM's
  start screen. Debug whatever else stops it. AddressSanitizer clean.
- [x] Apple II template still boots. Build of the app has no warnings.

## Found while booting (fixed, each with a test unless noted)

- `AppleIIIMOS6502::setRef` removed its zero page observer instead of adding it.
- `AppleIIIGamePort`: A/D done bit inverted, switches ignored reads, channel bits shifted twice.
- `MOS6522_GET_PA/PB` returned the output latch instead of the pins.
- `AppleIIISystemControl::init` used the RAM mask before computing it (checked by
  saving and reopening the machine).

## Task 5: SOS and BASIC (needs disk images from the user)

- [x] Boot from disk, type in BASIC, run the demo; fix what fails.

Found while running SOS and BASIC (fixed, each with a test):

- MOS6502, W65C02S and the Apple III CPU took an NMI whenever a masked IRQ was pending.
- MOS6522 read the CA2/CB2 edge select from the wrong PCR bit, and a chip reset
  cleared the input line levels.
- Extended addressing was missing for `(zp,X)` and for code running in the zero
  page; extended accesses below `$100` and to the alternate stack were misrouted.
- The keyboard reported shift inverted.

Verified: SOS 1.0, 1.1 and 1.3 utilities; Business BASIC 1.1; the system
demonstration (WOZ image). The `.dsk` copy of the demonstration stops with
`SYSTEM FAILURE = $06`.

## Task 6: Colour output

- [ ] RGB image for a colour monitor, chosen once the modes are verified on screen.
