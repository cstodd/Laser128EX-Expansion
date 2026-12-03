# Rev 0.2 clock software (DS3234 / SPI)

Status: complete and emulator-tested (below); not yet run on a real card.

`clkdrv.s`: the **whole ProDOS clock driver in ProDOS's 125-byte clock slot** (currently 122 bytes, enforced
by an assert). No aux-memory body, no stub, no checksum, no /RAM removal. Needs the rev 0.2 CPLD
(`cpld/rev02/`) and board (DS3234 on SPI, **pull-down** on the shared DIN/DOUT line).

How it works:
1. Enable the expansion RAM (`bit $C500`), point the slinky address at byte `00` of the current page, save
   that one RAM-disk byte.
2. Write the 8-byte unlock key **and** the chip-select control byte, all to that same byte (low address byte
   reset to 0 before each write). The last write is the chip-select because RTC mode starts after the 8th.
3. 64 reads, each one SPI clock: with DIO undriven, the pull-down sends address 00h; the first byte read is
   discarded, then registers 00h–06h (BCD → binary in the loop) land in `$200-$206`.
4. Lock and restore the saved byte, both aimed at byte `00`, so a card without the RTC (never in RTC mode)
   can only ever touch that one restored byte.
5. Pack ProDOS DATE/TIME.

**Interrupts are never disabled** (no interrupts-off window). This relies on no interrupt handler using the
expansion RAM while the driver runs (serial, mouse and timer handlers don't). `php/sei/plp` would push the
driver past 125 bytes. About 1,600 cycles per call (~1.6 ms at 1 MHz).

Scratch: `$3B-$3D` (ProDOS's own clock driver uses `$3A-$3E`) and `$200-$207` (ProDOS TN #1). The slinky
address's mid/high bytes are kept; its low byte ends at `01` (the RAM-disk firmware sets the address before
each transfer, as with the DClock driver).

## Programs (`dist/LASERCLOCK2.po`, built by `python3 software/rev02/build.py`)
`LASERCLOCK2.po` is a **bootable ProDOS 2.4 disk**: PRODOS, CLOCK.SYSTEM (the first `.SYSTEM` file, so it runs
first and chains to BASIC.SYSTEM), BASIC.SYSTEM, the utilities, and a STARTUP that lists them. The disk image is
made by `mkboot.py` (called by `build.py`), which can also be run on its own: it needs no ca65, only the
assembled programs in `dist/`. ProDOS 2.4 comes from `software/prodos/` via `software/prodisk.py`.

| File | Type | What it does |
|---|---|---|
| `CLOCK.SYSTEM` | SYS | Put it before BASIC.SYSTEM. Probes for the rev 0.2 card, copies the driver into ProDOS's clock slot (patching its key pointer), sets `DATETIME` and the MACHID clock bit, chains to BASIC.SYSTEM. **Leaves /RAM and all aux memory alone.** If a clock is already active (MACHID bit or `DATETIME` not RTS) it stands aside. |
| `SET.CLOCK` | BAS | Shows what the clock reads now (weekday, date, time, temperature in °C and °F, and a warning if the oscillator-stopped flag is set), asks whether to set it, then asks for the date/time and whether to skip temperature compensation on battery (BB_TD), runs `CLOCK.SET` and shows the new reading. |
| `CLOCK.SET` | BIN | `$0309` = 0: writes 00h–06h (24-hour), 0Fh = 00h (clears the oscillator-stopped flag, 64 s conversions, 32 kHz output off) and 13h BB_TD from `$0308`. `$0309` = 1: only reads registers 00h–12h into `$0310-$0322` (time, control/status, temperature at 11h–12h). |
| `CARD.TEST` / `CARDTEST` | BAS / BIN | Same as rev 0.1 (`../rev01/`), with the clock read over SPI: registers 00h–12h. The clock test (4) shows weekday, date, time and the DS3234's temperature in °C and °F (0.25 °C steps, updated every 64 s; it's the chip's own temperature, a few degrees above the room once the Laser is warm). Menu 6 maps the 256-byte pages that differ from test 2's pattern (CARDTEST command 6, list at `$0340`); menu 7 shows a page in hex with `*` on bytes that differ. Fixed 2026-11-29: tests 1-3 used to stop after one page. |

No `CLOCK.MAIN` any more: the whole driver lives in ProDOS's slot. (The STARTUP on the disk only lists the
utilities.)
`rtcspi.inc` holds the shared SPI routines for the utilities (unlock/lock with a one-byte save, send, receive).

CARD.TEST runs `X = FRE(0)` at its menu so Applesoft compacts its strings back to the top of memory, away from
the machine code at `$6000` (lowering HIMEM instead made BASIC.SYSTEM refuse BLOAD). Both do their disk
I/O at 1 MHz; CARD.TEST sets the chosen speed only while a test runs (disk access at 3.6 MHz failed on
the first board until its 128EX's slow DRAM was replaced).

## Test
`python3 software/rev02/test_drv.py`: 65C02 emulation (the rev 0.1 harness) with the rev 0.2 CPLD port
and a DS3234 model. Six dates/times (incl. 2099-12-31 23:59 and months 8–12) at slinky addresses on page
boundaries and the 1 MB wrap: correct DATE/TIME, RAM disk bit-for-bit unchanged, address mid/high kept,
card back in RAM mode, no DIO contention, main memory untouched outside the scratch areas, interrupts never
disabled; plus a card without the RTC (returns, RAM disk unchanged). Then the real programs: CLOCK.SYSTEM
installs (driver bytes and key pointer checked), chains, leaves /RAM, aux memory and the RAM disk alone, stands
aside for another clock, reports NOT FOUND without the RTC; CLOCK.SET writes 00h–06h, 0Fh and 13h and the driver
reads the new time back; CARDTEST reads 00h–0Fh and runs a RAM test; no-RTC paths report $FF with the RAM disk
intact. **ALL PASS.**
