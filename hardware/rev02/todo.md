# Rev 0.2 to-do

## Before ordering
- [x] **J1 position and orientation** (physical clearances verified on the board, Nov 2026). Print `fab/laser128-ramcard-F_Cu.gtl` (or the KiCad PCB) at 1:1 and lay it
      on the stock card or a real 2×15 socket: pin 1 in the same place (J1 uses DIP-style numbering, pins 1–15
      down one row and 16–30 back up the other, not KiCad's odd/even), and 23.0 mm from the J1 bottom pins to the
      H1 centre. The board can't be fixed after ordering.
- [x] **Laser +5 V at J13 pin 1** (Nov 2026): **5.13–5.20 V** across eight supplies (Buggie 5.19 V; 8bitstuff
      USB-C //c adapter on 15 V PD 5.15 V; five VTech L-128PS bricks dated 09/87–06/89, 5.13–5.20 V; Apple //c
      supply 1987, 5.13 V), varying only slightly with the disk drive running and acceleration on. Enough for
      both SRAM options. Original item: The MAX693A deselects the SRAMs below 4.40 V, and the optional
      45 ns CY62148ELL needs ≥ 4.5 V after the MAX693A's 0.2–0.3 V drop, so ≳ 4.8 V at J13. If it is lower,
      the 45 ns fallback is doubtful.

## On the first board (`docs/bring-up.md`)
- [x] **Passed on the first board (2026-11-29)** with AS6C4008-55 at room temperature: test 5 (bank hop, the deciding one) at
      1 and 3.6 MHz passes; 55 ns SRAM is enough. Tests 1 and 2 with the fixed CARD.TEST also pass at
      1, 2.3 and 3.6 MHz (3.6 after the 128EX's own slow DRAM was replaced). Worth repeating test 5 at 3.6 MHz with the Laser warm.
      Original item: CARD.TEST test 5 (bank hop) at 3.6 MHz: decides 55 ns vs 45 ns SRAM (the CPU's read-sample point can't be
      scoped; ~2 ns worst-case paper margin with 55 ns parts).
- [ ] RTC_SCLK (CPLD pin 36) stays high through writes at 3.6 MHz.
      How: scope pulse-width trigger (negative, < ~30 ns, Normal mode) on pin 36 with the write loop at 3.6 MHz;
      it must never trigger. A 25 ns logic probe cannot see the ~5 ns glitch this guards against.
- [x] **Battery retention**: passes after 30 s off (2026-11-29) and after **13 hours** off (2026-11-30); tests 3
      and 4 clean at 1 and 3.6 MHz.
- [x] **Battery current, Laser off: 3.63 µA** (2026-12-01; UT61E µA range in series with the CR2032 via an
      insulating strip; includes both SRAMs, U7 and the DS3234 with temperature conversions every 64 s). Much
      better than the 11–15 µA estimate: ~6–7 years per 220 mAh CR2032 on paper, likely limited by the cell's
      self-discharge (~5 years). Original item: SRAM standby current on battery (estimate 11–15 µA total).
- [ ] *(optional, deferred from before ordering)* **ERA8 timing, J13 pin 10.** CARD.TEST test 2 (full address test)
      also catches a mis-latched address bit 8, so a scope check is only needed if test 2 fails. Only ERA0 was scoped; ERA8 is the address line the CPLD registers
      itself (row bit 8 on /RASB↓, column bit 8 on /ECAS↓). Plain write loop at 3.6 MHz
      (`docs/scope-tests.md`): it should switch where ERA0 does (~90 ns before and ~148 ns after /E1MOE falls).
