; CARDTEST (rev 0.2: clock read over SPI, otherwise identical to rev 0.1): machine-language engine for CARD.TEST (BLOAD CARDTEST, CALL 24576).
; Parameter block at $0300:
;   $0300 CMD     1 = quick non-destructive RAM test, 2 = fill (destructive), 3 = verify fill,
;                 4 = read clock registers 00h-12h into $0310-$0322 (11h-12h = temperature),
;                 5 = bank-hop test (non-destructive): every access changes 256K bank, which is
;                     the card's slowest path (A18 / chip select through the CPLD)
;   $0301 RESULT  0 = pass, 1 = errors, $FF = card/clock not responding
;   $0302 ERRADR  first failing address L,M,H
;   $0305 ERREXP  value written, $0306 ERRGOT value read
;   $0307 ERRCNT  error count (16-bit, stops at $FFFF)
;   $0309 NREG    number of 64K regions to test (0 = all 16)
;   $030A FIRST   first 64K region to test (commands 1-3; normally 0). The retention check uses 1:
;                 after test 2 the RAM disk's directory is gone, so the Laser firmware reformats the
;                 start of the RAM disk at the next boot, overwriting the pattern there.
;                 6 = page map (non-destructive): like 3, and also lists the 256-byte pages that differ
;   $030B NBAD    pages that differ (CMD 6; stops at 255); $0340-$03BF the first 64 of them as (mid, high) pairs
;   $0310 CLOCK   DS3234 registers 00h-12h ($0321/$0322 = temperature MSB/LSB)
; Address pattern: byte at H:M:L = L + 7*M + 13*H (detects stuck/shorted address lines).
        .setcpu "65C02"
        .include "../rev01/defs.inc"
CMD     = $0300
RESULT  = $0301
ERRADR  = $0302
ERREXP  = $0305
ERRGOT  = $0306
ERRCNT  = $0307
NREG    = $0309
FIRST   = $030A
NBAD    = $030B
BADLST  = $0340                         ; 64 x (mid, high)
CLOCK   = $0310
NCLK    = $13                           ; registers 00h-12h (time, alarms, control, aging, temperature)
ZTMP    = $3A
SAVE    = $6F00                         ; block save buffer (above this program)

        .segment "BIN"
start:  bit     XEN                     ; enable the expansion RAM
        lda     #0
        sta     RESULT
        sta     ERRCNT
        sta     ERRCNT+1
        sta     NBAD
        lda     XAH                     ; keep the slinky address for whoever had it
        pha
        lda     XAM
        pha
        lda     XAL
        pha
        lda     CMD
        cmp     #4
        bne     :+
        jmp     clock
:       jsr     probe                   ; RAM answers? (write/read two patterns)
        bcc     :+
        jmp     dead
:
        lda     CMD
        cmp     #5
        bne     :+
        jmp     dohop
:       lda     NREG
        and     #$0F
        bne     :+
        lda     #16
:       sta     endh                    ; end region (exclusive), 1-16. (Was regions x 16 in one byte,
                                        ; which made "all 16" wrap to 0 and stop after one page.)
        lda     #0
        sta     bm
        lda     FIRST                   ; start region (0 unless the caller skips some)
        and     #$0F
        sta     bh
blk:    lda     CMD
        cmp     #1
        beq     doquick
        cmp     #2
        beq     dofill
        cmp     #6
        beq     domap
        jsr     fwpage                  ; 3 = verify, except where the boot's RAM-disk format writes
        bcs     :+
        jsr     check_k
:       jmp     next
domap:  lda     ERRCNT                  ; 6 = verify, and note the page if it added errors
        sta     ysave
        lda     ERRCNT+1
        pha
        jsr     check_k
        pla
        cmp     ERRCNT+1
        bne     :+
        lda     ysave
        cmp     ERRCNT
        beq     next
:       lda     NBAD
        cmp     #64
        bcs     :+
        asl     a
        tax
        lda     bm
        sta     BADLST,x
        lda     bh
        sta     BADLST+1,x
:       inc     NBAD
        bne     next
        dec     NBAD
dofill: jsr     write_k
        jmp     next
doquick:
        jsr     setblk                  ; save the block
        ldx     #0
:       lda     PORT
        sta     SAVE,x
        inx
        bne     :-
        ldy     #3
:       sty     ysave
        lda     pats,y
        jsr     write_c
        ldy     ysave
        lda     pats,y
        jsr     check_c
        ldy     ysave
        dey
        bpl     :-
        jsr     write_k
        jsr     check_k
        jsr     setblk                  ; restore the block
        ldx     #0
:       lda     SAVE,x
        sta     PORT
        inx
        bne     :-
next:   inc     bm
        bne     :+
        inc     bh
        jsr     showk                   ; progress: "  64K" ... "1024K", updated in place
:       lda     bh
        cmp     endh
        bcs     fin
        jmp     blk
fin:    lda     ERRCNT
        ora     ERRCNT+1
        beq     out
        lda     #1
        sta     RESULT
        bne     out
dead:   lda     #$FF
        sta     RESULT
out:    pla
        sta     XAL
        pla
        sta     XAM
        pla
        sta     XAH
        rts

clock:  jsr     rtcregs
        jmp     out

; ---- bank-hop test: 1024 offsets x 4 banks. Each location is saved, written and read back
; with two complementary patterns in an order where every access is in a different bank
; from the one before, then restored.
dohop:  lda     #0
        sta     hq
hq_lp:  lda     #0
        sta     hi
hi_lp:  lda     hi
        sta     am
        asl     a
        clc
        adc     hi
        clc
        adc     #1
        sta     al                      ; low byte = 3*i + 1
        ldy     #0                      ; save: read twice, the 2nd read is in the same bank
:       jsr     hset
        lda     PORT
        jsr     hset
        lda     PORT
        sta     hsave,y
        iny
        cpy     #4
        bne     :-
        lda     #0
        jsr     hpass
        lda     #$FF
        jsr     hpass
        ldy     #0                      ; restore
:       jsr     hset
        lda     hsave,y
        sta     PORT
        iny
        cpy     #4
        bne     :-
        inc     hi
        bne     hi_lp
        lda     #'.' | $80
        jsr     COUT
        inc     hq
        lda     hq
        cmp     #4
        bne     hq_lp
        jmp     fin

hpass:  sta     hmask                   ; write 4 banks, then read them in hopping order
        ldy     #0
:       jsr     hset
        jsr     hopval
        sta     PORT
        iny
        cpy     #4
        bne     :-
        ldx     #0
hp_rd:  ldy     horder,x
        stx     xs
        jsr     hset
        jsr     hopval
        sta     expv
        lda     PORT
        cmp     expv
        beq     :+
        pha
        lda     am
        sta     bm
        lda     curh
        sta     bh
        pla
        ldx     al
        jsr     recerr
:       ldx     xs
        inx
        cpx     #8
        bne     hp_rd
        rts

hset:   lda     al                      ; address = bank Y (256K) + hq*64K + am*256 + al
        sta     XAL
        lda     am
        sta     XAM
        tya
        asl     a
        asl     a
        ora     hq
        sta     XAH
        sta     curh
        rts

hopval: lda     al                      ; value differs per bank and per pass
        eor     htab,y
        eor     hmask
        rts

; ---- block helpers (block = bh:bm, 256 bytes)
setblk: lda     #0
        sta     XAL
        lda     bm
        sta     XAM
        lda     bh
        sta     XAH
        rts

write_c: pha                           ; A = constant (setblk clobbers A)
        jsr     setblk
        pla
        ldx     #0
:       sta     PORT
        inx
        bne     :-
        rts

check_c: sta    expv                    ; A = constant
        jsr     setblk
        ldx     #0
:       lda     PORT
        cmp     expv
        beq     :+
        jsr     recerr
:       inx
        bne     :--
        rts

kval:   lda     bm                      ; K = 7*bm + 13*bh (mod 256)
        asl     a
        asl     a
        asl     a
        sec
        sbc     bm
        sta     kk
        lda     bh
        asl     a
        asl     a
        asl     a
        asl     a
        sec
        sbc     bh
        sec
        sbc     bh
        sec
        sbc     bh
        clc
        adc     kk
        sta     kk
        rts

write_k: jsr    kval
        jsr     setblk
        ldx     #0
:       txa
        clc
        adc     kk
        sta     PORT
        inx
        bne     :-
        rts

check_k: jsr    kval
        jsr     setblk
        ldx     #0
:       txa
        clc
        adc     kk
        sta     expv
        lda     PORT
        cmp     expv
        beq     :+
        jsr     recerr
:       inx
        bne     :--
        rts

; A = value read, expv = expected, X = byte in block
recerr: pha
        lda     ERRCNT
        ora     ERRCNT+1
        bne     :+
        stx     ERRADR                  ; first error: where and what
        lda     bm
        sta     ERRADR+1
        lda     bh
        sta     ERRADR+2
        lda     expv
        sta     ERREXP
        pla
        pha
        sta     ERRGOT
:       inc     ERRCNT                  ; count, stopping at $FFFF
        bne     :+
        inc     ERRCNT+1
        bne     :+
        dec     ERRCNT
        dec     ERRCNT+1
:       pla
        rts

; is there RAM? write $5A/$A5 at block 0 and read back (restoring the 2 bytes). C=1 if not.
; Only "both read-backs equal" counts as absent (no card reads $FF/$FF); bit faults are left
; for the real tests to report.
probe:  lda     #0
        sta     bm
        sta     bh
        jsr     setblk
        lda     PORT
        sta     SAVE
        lda     PORT
        sta     SAVE+1
        jsr     setblk
        lda     #$5A
        sta     PORT
        lda     #$A5
        sta     PORT
        jsr     setblk
        lda     PORT
        sta     ysave
        lda     PORT
        eor     ysave                   ; 0 if both read the same -> nothing there
        pha
        jsr     setblk
        lda     SAVE
        sta     PORT
        lda     SAVE+1
        sta     PORT
        pla
        beq     :+                      ; equal read-backs: nothing there
        clc
        rts
:       sec
        rts

; ---- clock: unlock (saving the 8 RAM bytes), read registers 00h-12h, lock, restore
rtcregs:                                ; DS3234 registers 00h-12h -> CLOCK (rev 0.2, SPI)
        php
        sei
        jsr     rtc_open
        bcc     :+
        lda     #$FF
        sta     RESULT
        plp
        rts
:       lda     #$00                    ; read from 00h
        jsr     rtc_start
        jsr     rtc_rdmode
        ldx     #0
:       jsr     rtc_rx
        sta     CLOCK,x
        inx
        cpx     #NCLK
        bne     :-
        jsr     rtc_stop
        jsr     rtc_close
        plp
        rts

        .include "rtcspi.inc"

; C=1 if bh:bm is in an area the Laser firmware's RAM-disk format writes at boot (ROM 6.0 $CC93, called with
; $02:$20 and $08:$60, 16 pages each): $022000-$022FFF and $086000-$086FFF. After test 2 wipes the RAM disk's
; directory, the next boot formats it and overwrites these (and the first 64K, skipped by FIRST = 1).
fwpage: lda     bh
        ldx     #$20
        cmp     #$02
        beq     :+
        ldx     #$60
        cmp     #$08
        bne     :++
:       stx     kk                      ; kk is free here (check_k sets it again)
        lda     bm
        and     #$F0
        cmp     kk
        beq     :++
:       clc
        rts
:       sec
        rts

; print bh x 64 as "nnnnK" (5 characters), then back the cursor up over it
showk:  lda     bh
        asl     a
        asl     a
        tax
        ldy     #4
:       lda     ktab-4,x
        ora     #$80
        jsr     COUT
        inx
        dey
        bne     :-
        lda     #'K' | $80
        jsr     COUT
        ldy     #5
:       lda     #$88                    ; backspace
        jsr     COUT
        dey
        bne     :-
        rts
ktab:   .byte   "  64", " 128", " 192", " 256", " 320", " 384", " 448", " 512"
        .byte   " 576", " 640", " 704", " 768", " 832", " 896", " 960", "1024"
pats:   .byte   $00, $FF, $55, $AA
htab:   .byte   $00, $FF, $5A, $A5
horder: .byte   0, 1, 2, 3, 0, 2, 1, 3   ; covers A18-only, chip-only and both changing
hsave:  .res    4
hq:     .byte   0
hi:     .byte   0
al:     .byte   0
am:     .byte   0
curh:   .byte   0
hmask:  .byte   0
xs:     .byte   0
bm:     .byte   0
bh:     .byte   0
endh:   .byte   0
kk:     .byte   0
expv:   .byte   0
ysave:  .byte   0
        .assert * < SAVE, error, "CARDTEST overlaps its save buffer"
