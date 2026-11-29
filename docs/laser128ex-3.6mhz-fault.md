# Laser 128EX: ProDOS fails at 3.6 MHz (investigation, Nov 2026)

**Status: resolved (2026-11-29): slow main DRAM.** The four original **Sharp LH2464-12** (120 ns) were all
marginal at 3.6 MHz. With **41464-10** (100 ns) fitted in U7-U10, CARD.TEST tests 1 and 2 pass at 3.6 MHz and
the ProDOS `PREFIX` loop runs 250+ iterations cleanly. That also explains why swapping main <-> aux changed
nothing: every chip was too slow, not one. The rest of this page is the investigation as it happened, kept so the
dead ends aren't repeated. Lessons: with "fine at 1 MHz, fails at 3.6 MHz" on a 128EX, try faster DRAM first;
and a single bad DRAM read can masquerade as almost anything (BASIC.SYSTEM rejecting good commands, a program
line rewritten, the expansion RAM's address "jumping" mid-page).

It was a fault in **this one 128EX** (S/N 1002869), not the RAM card: it happened with the card removed, and the
owner's 128EX/2 ran the same test cleanly.

## Symptom
At 3.6 MHz, any ProDOS/BASIC.SYSTEM command, even one with **no disk access** (`PREFIX`), soon fails with a
bogus error on a correct line:
- BASIC.SYSTEM `SYNTAX ERROR` / `BREAK IN nn`, or `PATH NOT FOUND` for a bare `PREFIX`;
- Applesoft `?SYNTAX ERROR IN nn`;
- sometimes the BASIC program in memory is damaged (`10 N=N+1 : PRINT NEXT @`, bytes at `$0808-$080A`).

It usually fails within 2 to 4 commands. At 1 MHz it never fails, and after a failure at 3.6 MHz the same
program runs fine at 1 MHz **without a reboot** (nothing stays damaged that matters).

## Machine
- Laser 128EX **S/N 1002869** (the owner's main one), ROM 6.0X (boot menu, `cstodd/Laser128-ROMHacks`).
- Main RAM: four **Sharp LH2464-12** (64K x 4, 120 ns, 18-pin), **socketed**. From the Tech Ref (Laser 128 Series
  Technical Reference Manual, 128EX schematic sheet 2, p. D-100): U8 = D0-D3 and U9 = D4-D7 on RCAS (main 64K),
  U7 = D0-D3 and U10 = D4-D7 on ACAS (aux 64K). Main/aux is read from the CAS names on a fuzzy scan.
- Storage: FloppyEmu (5.25" mode) and a CFFA in slot 7. ProDOS 2.4.2 and 2.0.3.
- Speed set with `$C074` (0 / 128 / 192 = 1 / 2.3 / 3.6 MHz).

## Tests and results
Stress loop used throughout (prefix set to a disk holding CARDTEST):
```
10 N = N + 1 : PRINT CHR$(4);"BLOAD CARDTEST" : PRINT N : GOTO 10
```
(variants: `VERIFY CARDTEST`, `PREFIX`). "Fails" = stops with one of the errors above, typically by cycle 2-4.

| # | Test | Result | Conclusion |
|---|---|---|---|
| 1 | BLOAD loop, RAM card in, 3.6 MHz | fails ~3 | |
| 2 | same, 1 MHz | 50+ OK | speed-dependent |
| 3 | same, 3.6 MHz, plain ProDOS boot disk (not the tools disk) | fails ~3 | not the boot disk's contents |
| 4 | same, 3.6 MHz, **RAM card removed** | fails at 4 | **not the RAM card** |
| 5 | BASIC loop toggling `$C074` 1 <-> 3.6 MHz, no disk | 9,000+ OK | speed switching itself is fine |
| 6 | Drive motor on/off (`$C0E9`/`$C0E8`) loop at 3.6 MHz, no reads | 50+ OK | the motor / auto-slowdown alone is fine |
| 7 | `VERIFY` loop (directory read only), 3.6 MHz | fails | a tiny read is enough |
| 8 | BLOAD/VERIFY loops from a **CFFA in slot 7**, 3.6 MHz | fails the same way | not FloppyEmu or slot 6 |
| 9 | Boot-menu ROM 6.0X compared byte for byte with stock 6.0 | only the banner, two reset-path `JSR`s and code in formerly empty space | ROM not involved at run time |
| 10 | **`PREFIX` loop** (an MLI call, no disk I/O), 3.6 MHz | fails at once, program damaged | **no disk I/O needed** |
| 11 | Applesoft's CHRGET (`$B1-$C8`) after a failure | intact | zero-page code not damaged |
| 12 | Language card test from the monitor, booted to BASIC without ProDOS | errors at 1, 2.3 and 3.6 MHz, only `$D000-$DFFF`, all bits, first error always `$D000` wrote `$D0` read `$66` | **unexplained**; the test's logic checks out against a language-card model, and test 13 contradicts it, so treat as an artefact of that boot path |
| 13 | **LCTEST disk** under ProDOS (saves/restores the card): bank flip x 65,536 and full fill/check of both `$D000` banks and `$E000-$FFFF` | **0 errors at 1, 2.3 and 3.6 MHz** | language-card RAM and bank switching are fine |
| 14 | Program moved to `$0C01`, text page 2 (`$0800-$0BFF`) zero-filled, PREFIX loop at 3.6 MHz | page 2 untouched; loop still fails ~3 | not stray screen writes; program damage is a symptom |
| 15 | PREFIX loop with interrupts disabled (`SEI`) | still fails (`PATH NOT FOUND`) | not an interrupt |
| 16 | ONERR capture of the input buffer `$0200` at the failure | `PREFIX` + Return, intact | BASIC.SYSTEM got a correct command and rejected it |
| 17 | After a 3.6 MHz failure, `POKE 49268,0` and RUN again | runs fine | fault only while running fast |
| 18 | **Owner's 128EX/2**, PREFIX loop at 3.6 MHz | **runs clean** | design is OK; **this unit** is faulty |
| 19 | RAM chips reseated, then main <-> aux swapped (U8<->U7, U9<->U10) | still fails the same way | **not one bad DRAM chip** |

Notes on method: an Applesoft `ONERR` handler that errors itself repeatedly overflows the stack and crashes into
the monitor (`BRK`); that is a side effect of the test, not the fault. Reading `$B8/$B9` after an error shows the
pointer into the typed command, not into the program.

## The expansion RAM at 3.6 MHz (same day, RAM card fitted, fixed CARD.TEST)
| Test | Result |
|---|---|
| CARD.TEST 1 (quick, all 1 MB) at 1 and **2.3 MHz** | pass |
| same at 3.6 MHz | fail, 65,535+ errors, first at `$000183` (wrote 138, read 0) |
| test 2 (full fill + verify) at 3.6 MHz | fail, first at `$0000EA` (wrote 234, read 208) |
| page map of that fill, **read at 1 MHz** | 63,768 bad bytes in 255+ scattered pages |
| page `$005300` at 1 MHz | `$00-$24` correct, then **every byte from `$25` to the end of the page wrong**, random-looking (never written) |

- The Laser runs card cycles with the same timing at 2.3 and 3.6 MHz (Tech Ref App. A; scoped), so 2.3 MHz passing
  means the card and its 55 ns SRAMs are fine at full card speed.
- Test 2 sets the card address once per page and then writes 256 bytes, the **Laser** auto-incrementing the address.
  A page that is right up to some offset and unwritten from there to its end means the Laser's expansion-RAM
  **address counter jumped mid-page** at 3.6 MHz and stayed off until the next page reset it. The card latches a
  fresh address from the Laser on every access, so a glitch on the card side would spoil single bytes, not the
  rest of a page. So writes (and reads) to the expansion RAM also go wrong at 3.6 MHz on this unit, through the
  Laser's own address logic: possibly the same stray CPU/bus activity that upsets ProDOS.

## Ruled out
The RAM card; the boot-menu ROM; FloppyEmu, the CFFA and disk I/O in general; the ProDOS version (2.0.3 and
2.4.2); interrupts; the language-card RAM and its bank switching; writes to text page 2; any single DRAM chip;
the 128EX design (the EX/2 is fine).

## What was still open before the fix (in order of cost)
0. **Delay line U16 (top suspect after the expansion-RAM results).** On this board: **PCA EP8703** ("4 MHZ"),
   **soldered**, a 5-tap *active* (TTL) delay line, taps 30/60/90/120/150 ns, tolerance ±5% or ±2 ns (PCA 1986
   catalogue, EP87XX datasheet). Active lines age less than passive ones, so slow RAM stays equally likely.
   Expect 60 ± 3, 90 ± 4.5, 120 ± 6 ns. -10 DRAMs ordered (2026-11-29). Tech Ref sheet 2 (D-100): pin 1 DELIN, taps
   D60 pin 4, D90 pin 10, D120 pin 6; +5 V pin 14, GND pin 7. The MMU times its strobes from these taps only in
   accelerated cycles (the scoped /RWR lag), so a drifted tap would hurt only at speed, main RAM and expansion RAM
   alike. Scope the taps against DELIN at 3.6 MHz and compare with the EX/2; swap if both are socketed. Also run
   the ProDOS `PREFIX` loop at 2.3 MHz. (Bad RAM reads still fit too: a misread `STA $C0D3` operand becoming
   `$C0D1`/`$C0D2` would explain the mid-page address jump.)
1. **All four -12 DRAMs marginal at 3.6 MHz** (same batch and age, slowed together). Try a set of -10 4464 /
   41464 / TMS4464 / MB81464 / HM50464 (18-pin, 64K x 4), or borrow the EX/2's RAM chips if they are the same
   type and socketed. Note: 4164 / 41256 are x1, 16-pin, and don't fit.
2. **Timing in this unit:** the memory strobe timing at 3.6 MHz (delay line / gate array), or the 3.6 MHz
   clock. Scope /RAS, /CAS and a data line at U8 at 3.6 MHz and compare with the EX/2.
3. **Power / decoupling:** scope +5 V at the RAM chips at 3.6 MHz; look for dried-out electrolytics.
4. Compare the **second 128EX** (in storage).
5. If needed, a main-memory test at speed (main and aux, saving what ProDOS needs) that reports failing bits.

Background for 2/3: the accelerated Lasers keep a shadow copy of the screen memory (the "extra 64K") so the CPU
can have main RAM to itself at 3.6 MHz. The CPU never reads that copy, so it isn't the cause, but it means main
RAM timing at 3.6 MHz is much tighter than at 1 MHz.

## Side effects on this project
- CARD.TEST and SET.CLOCK BLOAD at 1 MHz; CARD.TEST sets the chosen speed only while a test runs.
- `HIMEM:` must not be lowered in these programs: a test program with `HIMEM: 7424` got BASIC.SYSTEM's
  `NO BUFFERS AVAILABLE` on its first BLOAD. CARD.TEST runs `X = FRE(0)` at its menu instead.
- The LCTEST disk (test 13) lives in `cstodd/Laser128-ROMHacks`, `software/lctest/` (source, model-checked
  build, `dist/LCTEST.po`), next to a copy of this write-up (`docs/laser128ex-3.6mhz-fault.md`).
