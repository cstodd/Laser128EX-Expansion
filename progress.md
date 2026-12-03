# Progress

Last updated: 2026-11-30

## Where we are
**First rev 0.2 board built and working (2026-11-29).** CPLD programmed; with the fixed CARD.TEST, tests 1, 2
and 5 pass at 1, 2.3 and 3.6 MHz with the 55 ns SRAMs; the clock is set and keeps time; **battery retention passes
after 13 hours off** (tests 3 and 4 clean at 1 and 3.6 MHz). Remaining bring-up: CLOCK.SYSTEM dating new files
(`docs/bring-up.md` §5); then only optional measurements.

| Part | Status |
|---|---|
| Board (`hardware/rev02`) | Done: routed, DRC 0/0, parity clean, fab outputs in `fab/`. Clearances and J1 position verified physically. Built and working |
| CPLD (`cpld/rev02`) | Done: fitted (40/64 MC), passes RTL / fitted / fuse-level simulation against **measured** 128EX timing; programmed and working |
| Software (`software/rev02`) | Done: 122-byte ProDOS driver, CLOCK.SYSTEM, SET.CLOCK, CARD.TEST (page map, page view, KB progress), bootable `dist/LASERCLOCK2.po` (ProDOS 2.4) |
| Real hardware | First board: RAM tests pass at all speeds, RTC set and running, battery retention clean after 13 h off |

## Next
1. ~~Long power-off retention~~: done 2026-11-30, 13 h off, tests 3 and 4 clean at 1 and 3.6 MHz.
2. ~~CLOCK.SYSTEM dates files~~: done 2026-11-30.
3. Open first-board checks (`hardware/rev02/todo.md`):
   - ~~Test 5 warm at 3.6 MHz~~: passes after 12 h on (tests 2 and 5); 55 ns SRAM confirmed.
   - RTC_SCLK (CPLD pin 36) stays high through writes at 3.6 MHz: scope, pulse trigger negative < ~30 ns,
     Normal mode, write loop at 3.6 MHz; must never trigger (a logic probe is too slow for the ~5 ns glitch).
   - ~~Battery current~~: **3.63 µA** with the Laser off (2026-12-01): ~6–7 years per CR2032 on paper.
   - Optional ERA8 scope check (only if test 2 fails; it now passes).
4. Fix whatever bring-up finds (software and CPLD are cheap to change; the board isn't).

## Found during bring-up (2026-11-29)
- **CARD.TEST bug:** tests 1-3 stopped after one 256-byte page (fixed); test 3 also skips the areas the Laser's
  RAM-disk format writes at boot (`$022000-$022FFF`, `$086000-$086FFF`).
- **The owner's 128EX failed at 3.6 MHz** (ProDOS errors, expansion-RAM address jumps) with or without the card:
  **slow main DRAM** (Sharp LH2464-12), fixed with 41464-10. Write-up: `docs/laser128ex-3.6mhz-fault.md`.
- Tools: CARD.TEST/SET.CLOCK do their disk I/O at 1 MHz and run tests at the chosen speed only; CARD.TEST runs
  `X = FRE(0)` at its menu (lowering HIMEM made BASIC.SYSTEM refuse BLOAD with NO BUFFERS AVAILABLE).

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
