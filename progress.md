# Progress

Last updated: 2026-11-29

## Where we are
**First rev 0.2 board built and working (2026-11-29).** CPLD programmed, CARD.TEST tests 1, 2, 5 passed
at 1 and 3.6 MHz with the 55 ns SRAMs, and the DS3234 answers (temperature read; time not yet set). Remaining
bring-up: set the clock, battery retention, CLOCK.SYSTEM dating files (`docs/bring-up.md` §5).

| Part | Status |
|---|---|
| Board (`hardware/rev02`) | Done: routed, DRC 0/0, parity clean, fab outputs in `fab/`. Clearances and J1 position verified physically. Ordered |
| CPLD (`cpld/rev02`) | Done: fitted (40/64 MC), passes RTL / fitted / fuse-level simulation against **measured** 128EX timing |
| Software (`software/rev02`) | Done and emulator-tested: 122-byte ProDOS driver, CLOCK.SYSTEM, SET.CLOCK, CARD.TEST (with date/time/temperature) |
| Real hardware | First board built: RAM passes at 1 and 3.6 MHz, RTC answers; clock setting and battery tests in progress |

## Next
0. **Re-run CARD.TEST tests 1 and 2 (1 and 3.6 MHz) and the battery test** with the fixed CARD.TEST
   (2026-11-29): until then tests 1-3 only ever covered one 256-byte page (see changelog). Test 5 and the
   Laser's own `C50AG` RAM test were not affected. New menu items 6 (page map) and 7 (show a page) help.
1. Finish bring-up (`docs/bring-up.md` §5): SET.CLOCK, test 4 (seconds advance, OSF clear), CR2032 + test 3
   after an hour off, clock kept time, CLOCK.SYSTEM dates new files.
2. Open first-board checks (`hardware/rev02/todo.md`):
   - Repeat test 5 at 3.6 MHz with the Laser warm (passed cold; 55 ns SRAM looks sufficient).
   - **Resolved: not the card.** Intermittent syntax errors on good lines (BASIC.SYSTEM "SYNTAX ERROR" on BLOAD,
     Applesoft "?SYNTAX ERROR IN 900/10"; also the first SET.CLOCK line-20 failure) were traced with a BLOAD stress loop: card in at 3.6 MHz fails within
     ~3 cycles (with a plain ProDOS boot disk too), card in at 1 MHz 50+ OK, **card removed at 3.6 MHz also
     fails**. Cause, narrowed down later the same day: **this 128EX** misbehaves under ProDOS/BASIC.SYSTEM at
     3.6 MHz even with no disk I/O (a `PREFIX` loop), card out; the language card tests clean; the owner's
     128EX/2 runs the same loop fine. Not a single RAM chip: swapping the socketed Sharp LH2464-12s main <-> aux
     changes nothing. Next ideas (parked): a set of -10 4464s; scope the 5 V rail and the RAM strobes at
     3.6 MHz; compare the second 128EX from storage. Do ProDOS work at 1 MHz on this unit.
     Full write-up: `docs/laser128ex-3.6mhz-fault.md`. Fixed in software: CARD.TEST/SET.CLOCK do their disk I/O at 1 MHz and run tests at the chosen
     speed only; CARD.TEST runs `X = FRE(0)` at its menu (HIMEM is left alone:
     lowering it made BASIC.SYSTEM refuse BLOAD with NO BUFFERS AVAILABLE in a test program). New bootable `dist/LASERCLOCK2-BOOT.po` (ProDOS 2.4.2).
   - RTC_SCLK (CPLD pin 36) stays high through writes at 3.6 MHz.
   - SRAM standby current on battery (estimate 11–15 µA).
   - Optional ERA8 scope check (only if test 2 fails).
3. Fix whatever bring-up finds (software and CPLD are cheap to change; the board isn't).

## Decisions worth knowing (why things are the way they are)
- **DS3234 (SPI) instead of rev 0.1's DS3231 (I²C)** so the whole ProDOS driver fits the 125-byte clock slot and
  never disables interrupts (DClock/GBBS/AppleWorks/ProTERM-friendly). Rev 0.1 never got built.
- **RTC reached through `$C0D3` with an 8-byte unlock key**, because J13 has no spare pins.
- **SCLK gated by /RASB** (Nov 17): scoping showed /RWR lags /E1MOE by up to 4.72 ns in accelerated cycles.
- **45 ns SRAM recommended as a backup** (Nov 17): scoped /ECAS falls at 174 ns, leaving bank-change reads
  only ~2 ns of worst-case margin with 55 ns parts. Adapter: TSOP-II (1.27 mm), e.g. Chip Quik PA0216; DIP-32
  sockets must be dual-wipe for its square pins.
- DS3234 placed beside the CPLD (rev 0.2 PCB) so the three SPI nets are short; J1's fan-out corridor kept clear.
- Laser +5 V measured 5.13–5.20 V on eight supplies: both SRAM options are fine.
- A microcontroller (Pico) version isn't viable: 1 MB + ~80 ns response + battery retention (see changelog
  2026-11-23).

## Parked ideas
- Apple //c (//c+) variant: research moved to `cstodd/AppleIIC-Expansion` (design notes §11).
- Laser 128 "Quad Hi-Res" ROM investigation: moved to `cstodd/Laser128-QHGR`.
- Cost reduction for a larger run: build 10–20 at once; cheaper SPI RTC (e.g. Epson RX6110SA, needs a driver
  rewrite within 125 bytes); SMD/JLC assembly (TQFP-44 CPLD, SOP SRAMs, no sockets).
- New Laser 128 and 128EX/2: same J13 scope routine (`docs/scope-tests.md`) would confirm compatibility.
- Driver v2 (aux-memory body) is parked; rev 0.2 made it unnecessary.
