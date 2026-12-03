# Changelog

Newest first. Rule (see `CLAUDE.md`): add an entry at least every couple of hours of work, and before ending a
session. Earlier entries were reconstructed from the git history.

## 2026-12-03
- **Merged `claude/nice-archimedes-ky1g0j`** (work from another session, 17–21 Nov, never merged): design notes
  §12 (the Laser's port-5 firmware already keeps a battery-backed `/RAM5`) and §13 (idea: a driverless clock via a
  6.0X ROM hook), and **`LASERCLOCK2.po` as a bootable ProDOS 2.4 disk** (`software/rev02/mkboot.py`,
  `software/prodisk.py`, ProDOS 2.4 in `software/prodos/`; STARTUP lists the utilities). That replaces this
  branch's separate `LASERCLOCK2-BOOT.po` and `build.py --prodos` option (both removed; docs updated). Rebuilt:
  CARDTEST 1148 bytes, driver 122, `test_drv.py` ALL PASS. All branches are now merged into this one.

## 2026-12-01
- **Battery current with the Laser off: 3.63 µA** (UT61E in series with the CR2032), against an 11–15 µA
  estimate: about 6–7 years per 220 mAh cell on paper, probably limited by self-discharge. Only the RTC_SCLK scope
  check is left from the first-board list.

## 2026-11-30
- **Battery retention passes after 13 hours powered off**: CARD.TEST test 3 (952K checked) and test 4 (clock) clean
  at 1 and 3.6 MHz. The first board's bring-up is complete apart from checking CLOCK.SYSTEM dates new files and
  the optional measurements (battery current, RTC_SCLK, warm test 5).
- **CLOCK.SYSTEM dates files** (`SAVE TEST`, `CAT` shows the date/time). **Warm test:** tests 2 and 5 pass at
  3.6 MHz after the Laser had been on for 12 hours (55 ns SRAM confirmed). Left: battery current and the
  RTC_SCLK check (scope pulse-width trigger, since a logic probe can't see the ~5 ns glitch it guards against).

## 2026-11-29 — first rev 0.2 board built and brought up
- **128EX 3.6 MHz fault solved: slow DRAM.** Replacing the four Sharp LH2464-12 with 41464-10 (owner's stock)
  fixed it: CARD.TEST tests 1 and 2 now pass at 3.6 MHz (so the card is validated at every speed) and the ProDOS
  `PREFIX` loop runs 250+ iterations. `docs/laser128ex-3.6mhz-fault.md` marked resolved.
- **Battery retention works** (30 s power-off, 1 MHz, fixed CARD.TEST): the page map after test 2 + power-off
  differed only in `$022000-$022FFF` and `$086000-$086FFF`, the two 4K areas the Laser 6.0 ROM's RAM-disk format
  routine (`$CC93`, called with `$02:$20` and `$08:$60`) clears and signs at boot when `/RAM5` looks unformatted
  (which test 2 causes). Test 3 now skips those too (952K checked); new emulator checks. A formatted `/RAM5` is
  left alone at boot, so normal use is unaffected. With the updated test 3: **clean pass after 30 s off**.
  Long power-off test running (owner).
- **CARD.TEST bug fixed: "all 1 MB" tests only covered one page.** CARDTEST computed the end of the range as
  regions x 16 in one byte, so 16 regions wrapped to 0 and tests 1, 2 and 3 stopped after their first 256-byte
  page (present since rev 0.1; the emulator tests only used a 64K range). So today's test 1/2 passes covered one
  page, and the battery test's "255 errors at $010000, wrote 13 read 179" (identical every time, with or without
  a power-off) was test 3 reading the one page test 2 had never written. The card, the battery and the Laser were
  never at fault there. Fixed (end region compared directly); new emulator tests fill and verify all 1 MB and
  reach $0FFFFF. Test 5 (bank hop) and the Laser's own `C50AG` test were unaffected. Rev 0.1's CARDTEST has the
  same bug (superseded, not fixed).
- CARD.TEST menu: **6) page map** (CARDTEST command 6: lists every 256-byte page that differs from test 2's
  pattern, first 64 shown) and **7) show a page** (hex, `*` on bytes that differ). Speed/quit are now 8/9.
- CARD.TEST progress now counts up in place ("  64K" ... "1024K") instead of printing dots (owner's request).
- **Card speed vs the 128EX's 3.6 MHz fault:** with the fixed test 1, 1 MHz and **2.3 MHz pass** and 3.6 MHz fails
  (first at $000183, wrote 138 read 0); test 2 at 3.6 MHz fails too ($0000EA, wrote 234 read 208). Card cycles
  run with identical timing at 2.3 and 3.6 MHz (Tech Ref App. A, and scoped), so the card and its 55 ns SRAMs are
  fine at full card speed; the 3.6 MHz failures belong to this 128EX's own fault (`docs/laser128ex-3.6mhz-fault.md`).
- **Laser 128EX language-card fault found** (not the card): a ProDOS call with no disk I/O (`PREFIX` loop) corrupts
  memory at 3.6 MHz, card out, stock-path ROM (the 6.0X boot menu changes only the reset path; compared byte for
  byte). A monitor test with no ProDOS showed errors only in the two-bank `$D000-$DFFF` area (all bits, every
  speed, first error repeatable), never in `$E000-$FFFF`. But a bootable LCTEST disk (bank-flip and full
  fill/check, saving and restoring the language card under ProDOS) is **clean at 1, 2.3 and 3.6 MHz**, so the
  language card is fine and the monitor result was an artefact of that boot path.
- Further: interrupts off makes no difference; the command buffer reaches BASIC.SYSTEM intact (`PREFIX`+CR) yet
  is rejected; nothing is written to text page 2; the damage doesn't persist (1 MHz works again without a
  reboot). **The owner's 128EX/2 runs the same loop at 3.6 MHz without errors**, so this is a fault in this one
  128EX (S/N 1002869), not the card, the ROM or ProDOS. Candidates: RAM or timing marginal at 3.6 MHz; a
  main-memory test at speed is the next step (a second 128EX in storage could also be compared).
- 128EX main RAM (Tech Ref sheet 2, D-100): four 64K x 4 DRAMs, U8 (D0-3) + U9 (D4-7) on RCAS (main), U7 (D0-3)
  + U10 (D4-7) on ACAS (aux). This unit: **Sharp LH2464-12, socketed**. Reseated, then swapped main <-> aux
  (U8<->U7, U9<->U10; a bent leg on U9 first stopped it booting): **still fails the same way**, so not one bad
  chip. Remaining suspects: all four -12s marginal at 3.6 MHz (try -10 4464/41464s), the 3.6 MHz strobe timing
  in this unit, or power/decoupling. Parked; chips going back to their original places. Whole investigation
  summarised in `docs/laser128ex-3.6mhz-fault.md`.
- HIMEM change reverted: a test program with `HIMEM: 7424` got BASIC.SYSTEM's NO BUFFERS AVAILABLE on its first
  BLOAD, so CARD.TEST/SET.CLOCK no longer lower HIMEM; CARD.TEST runs `X = FRE(0)` at its menu instead.
- Assembled by the owner. CPLD programmed on the bench from J3 (only U1 fitted) with ATDH1150USB + ATMISP
  (JTAG-A; Read UES as link test, then Program/Verify of `cpld/rev02/fit/laser128_ramcard.jed`: OK).
  Supply leads were briefly reversed at a 100 mA limit before programming; no harm found (CPLD programs, DS3234
  answers).
- Currents: blank CPLD ~2 mA, programmed 57 mA, all chips fitted 60 mA (~103 mA peak at switch-on). VBB (U7 pin
  2) 4.93 V from 4.94 V: the MAX693A drop is ~10 mV at standby load, not the 0.2–0.3 V the docs assumed.
- In the Laser: boots; firmware RAM test (`C50AG`) passes at 1 and 3.6 MHz; **CARD.TEST tests 1, 2, 5 pass at 1
  and 3.6 MHz** with the AS6C4008-55 (bank-hop margin question closed at room temperature); clock test reads
  the DS3234 (temperature shown, 2000-01-01 power-on default). SET.CLOCK set the clock; seconds advance.
- Intermittent syntax errors on good BASIC lines (BLOAD commands, CARD.TEST lines 900/30) chased with a BLOAD
  stress loop: fails at 3.6 MHz **with the card removed too**, fine at 1 MHz, so it's disk access at 3.6 MHz
  (FloppyEmu on this Laser), not the card. CARD.TEST leaves the CPU at the test speed, which is how disk
  commands ended up at 3.6 MHz. Added `HIMEM: 24576` to CARD.TEST and SET.CLOCK as a precaution (strings could
  otherwise grow into the machine code at $6000).
- Software: CARD.TEST and SET.CLOCK now BLOAD at 1 MHz; CARD.TEST sets the chosen speed only around each test
  and drops back to 1 MHz (menu shows "Test speed"). New **bootable `dist/LASERCLOCK2-BOOT.po`** (volume
  /LASERBOOT): `build.py --prodos <image>` takes the boot blocks, PRODOS and BASIC.SYSTEM from a ProDOS 2.4.2
  image (Asimov archive) and puts CLOCK.SYSTEM first so it installs at boot; `mkdisk.build_image` got an
  optional boot-block argument. Build OK, driver 122 bytes, `test_drv.py` ALL PASS. Environment: allowed
  `releases.prodos8.com` (its certificate doesn't cover that name, so the Asimov mirror was used instead).
- Docs: `bring-up.md` (measured currents/voltages, ATMISP steps, U4 orientation, bench-supply warning, data-disk
  note), `todo.md`, `mechanical.md`, `progress.md`.

## 2026-11-25
- Added session hand-off docs: `CLAUDE.md` (rules and reading order), `architecture.md`, `building.md`,
  `progress.md` and this changelog, so a fresh session can pick up without re-reading old conversations.

## 2026-11-20 – 2026-11-23
- Boards and parts ordered (JLCPCB, leaded HASL, tented vias, order mark removed). CPLD programmer chosen:
  ATDH1150USB (an FT232H + OpenOCD is the flexible alternative; MAXQ kit, T48/TL866 and FT232RL aren't
  suitable for the ATF1504AS). -10JU44 vs -7JX44: either, same `.jed` (U = industrial, X = commercial grade).
- Laser +5 V measured at J13 pin 1 on eight supplies: 5.13–5.20 V. Both SRAM options OK (`docs/mechanical.md`).
- Board physical clearances and J1 position verified on the printed/real board.
- ERA8 scope check deferred to the first board (CARD.TEST test 2 covers it). `hardware/rev02/todo.md` updated.
- Cost-reduction and Pico/Pi discussion: a microcontroller can't meet 1 MB + ~80 ns response + battery
  retention; savings would come from volume, a cheaper RTC, or SMD assembly (`progress.md`, parked ideas).

## 2026-11-17
- **Scope session on a bare 128EX** (procedure: `docs/scope-tests.md`; results: `cpld/rev02/README.md`):
  - /RWR lags /E1MOE by up to 4.72 ns in accelerated cycles (leads by 8.7–14 ns at 1 MHz) → **CPLD fix: SCLK
    gated by /RASB** (no board change). Old logic fails the new testbench; new logic passes all three checks.
  - /RASB, /ECAS, MEMRD, write data (D0) and ERA0 timing measured at both speeds; the testbench now models all
    of them, including ERA moving on mid-cycle at 1 MHz.
  - /ECAS falls 174 ns after /E1MOE → bank-change read margin ~2 ns with 55 ns SRAM → order the 45 ns
    CY62148ELL as a backup; CARD.TEST test 5 at 3.6 MHz decides.
- Docs pass before ordering: new `README.md`, `docs/bring-up.md`; `docs/ordering.md` rewritten for rev 0.2;
  CPLD programming section; `$C074` speed register documented; 11 mm clearance to the RF shield; PA0216
  TSOP-II adapter checked; dual-wipe DIP-32 sockets; PLCC socket 8.28 mm; battery estimate updated for the
  DS3234 (~11–15 µA, ~1.7–2 years). `hardware/rev02/todo.md` added.
- SET.CLOCK and CARD.TEST show weekday, date, time and temperature (°C/°F); CLOCK.SET got a read-only mode.
- Side research moved to their own repos: Apple //c expansion (`cstodd/AppleIIC-Expansion`), Laser 128 Quad
  Hi-Res ROM analysis (`cstodd/Laser128-QHGR`).

## 2026-11-16
- CPLD fitted for the ATF1504AS (Yosys + Atmel fitter under Wine), with post-fit and prjbureau fuse-level
  simulation and an exhaustive key-matcher test; testbench gaps closed by fuse-corruption trials.
- Rev 0.1 driver work (I²C, stub + aux-memory body), DClock/GBBS/AppleWorks compatibility study, hardware tests
  (IRQ.TEST, LC.CANARY). Then the **rev 0.2 direction**: DS3234 on SPI so the driver fits ProDOS's 125-byte slot.
- Rev 0.2: CPLD SPI port, 122-byte driver, CLOCK.SYSTEM/CLOCK.SET/CARDTEST, disk image. Rev 0.1 material moved
  into `*/rev01`.
- Rev 0.2 board: DS3234 footprint and nets, DS3234 cluster moved beside the CPLD, routed (last two nets, ground
  bridging and U8 ground pins by hand in KiCad 10), silkscreen/parity fixes, fab outputs, renders.
  `tools/export_fab.py` origin bug fixed (Gerbers and drill were on different origins).

## 2026-11-15
- Project start: Laser expansion interface documented from the Tech Reference Manual; architecture B chosen
  (socketed through-hole: ATF1504AS + '574/'573/'245 + 2 × AS6C4008 + MAX693A + RTC); MAX693A replaces the
  obsolete DS1210; generated KiCad library, schematic and 100 × 90 mm board; autorouting with Freerouting.
- CPLD logic and timing testbench; rev 0.1 ProDOS clock software, CARD.TEST, disk image (verified with
  AppleCommander). Owner finished the rev 0.1 board in KiCad 10 (origin, holes, island vias).
