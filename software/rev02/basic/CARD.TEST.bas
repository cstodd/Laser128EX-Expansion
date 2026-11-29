10 TEXT : D$ = CHR$(4) : PRINT D$;"PR#3" : PRINT CHR$(17); : POKE 49167,0 : HOME : DEF FN B(X) = INT(X / 16) * 10 + X - INT(X / 16) * 16
20 PRINT CHR$(15);"   Laser 128 RAM Expansion Clock Test   ";CHR$(14); : POKE 34,1 : HOME : PRINT
30 POKE 49268,0 : PRINT D$;"BLOAD CARDTEST"
40 HOME : PRINT "Speed: 1) 1 MHz 2) 2.3 MHz 3) 3.6 MHz"
50 INPUT "Choose (1-3): ";S : IF S < 1 OR S > 3 THEN 50
60 SP = 0 : S$ = "1" : IF S = 2 THEN SP = 128 : S$ = "2.3"
70 IF S = 3 THEN SP = 192 : S$ = "3.6"
80 REM THE SPEED IS SET ONLY WHILE A TEST RUNS: DISK I/O AT 3.6 MHZ IS UNRELIABLE
90 X = FRE(0) : HOME : PRINT "Test speed: ";S$;" MHz" : PRINT : PRINT "1) Quick RAM test (keeps RAM disk)"
100 PRINT "2) Full address test (erases RAM disk)"
110 PRINT "3) Battery check (after test 2)"
120 PRINT "4) Clock test"
125 PRINT "5) Bank hop test (keeps RAM disk)"
130 PRINT "6) Page map (pages not like test 2)"
132 PRINT "7) Show a page"
134 PRINT "8) Change speed"
135 PRINT "9) Quit"
140 INPUT "Choose (1-9): ";C : IF C < 1 OR C > 9 THEN 140
150 IF C = 9 THEN POKE 34,0 : POKE 49268,0 : HOME : END
160 IF C = 8 THEN 40
165 IF C = 6 THEN 1000
167 IF C = 7 THEN 1100
170 IF C = 4 THEN 400
180 IF C = 2 THEN INPUT "Erase all RAM disk data (Y/N)? ";A$ : IF A$ <> "Y" AND A$ <> "y" THEN 90
185 IF C = 3 THEN GOSUB 800 : IF A$ <> "Y" AND A$ <> "y" THEN 900
190 POKE 768,C : POKE 777,0 : POKE 778,(C = 3) : PRINT "Testing: ";
200 POKE 49268,SP : CALL 24576
210 IF C = 2 AND PEEK(769) = 0 THEN POKE 768,3 : CALL 24576
220 PRINT : R = PEEK(769)
230 IF R = 255 THEN PRINT "Card not responding." : GOTO 900
240 IF R = 0 THEN PRINT "Pass." : GOTO 300
250 E = PEEK(775) + 256 * PEEK(776)
260 PRINT "Fail: ";E;" errors"; : IF E = 65535 THEN PRINT " or more";
270 PRINT : N = PEEK(770) + 256 * PEEK(771) + 65536 * PEEK(772)
280 PRINT "First at $"; : GOSUB 600 : PRINT ": wrote ";PEEK(773);", read ";PEEK(774)
290 GOTO 900
300 IF C <> 2 THEN 320
302 PRINT "Pattern left in RAM; RAM disk erased."
304 PRINT "To check the battery: power off, wait"
306 PRINT "a while, boot, then run test 3."
320 GOTO 900
400 POKE 49268,SP : POKE 768,4 : CALL 24576 : IF PEEK(769) <> 0 THEN PRINT "Clock not found." : GOTO 900
410 S0 = PEEK(784) : PRINT "Checking the clock..."
420 FOR I = 1 TO 600 : POKE 768,4 : CALL 24576 : IF PEEK(784) <> S0 THEN 450
430 NEXT I
440 PRINT "Clock not running (seconds stuck)." : GOSUB 500 : GOTO 470
450 PRINT "Clock running." : GOSUB 500
470 GOTO 900
500 M = PEEK(789) : IF M > 127 THEN M = M - 128
505 H = PEEK(786) : IF H > 63 THEN H = H - 64
510 W = PEEK(787) : IF W >= 1 AND W <= 7 THEN PRINT MID$("SunMonTueWedThuFriSat",W * 3 - 2,3);" ";
520 PRINT 2000 + FN B(PEEK(790));"-"; : V = FN B(M) : GOSUB 700 : PRINT "-"; : V = FN B(PEEK(788)) : GOSUB 700
530 PRINT " "; : V = FN B(H) : GOSUB 700 : PRINT ":"; : V = FN B(PEEK(785)) : GOSUB 700 : PRINT ":"; : V = FN B(PEEK(784)) : GOSUB 700 : PRINT
540 T = PEEK(801) * 4 + INT(PEEK(802) / 64) : IF T > 511 THEN T = T - 1024
550 C = T / 4 : F = INT((C * 1.8 + 32) * 10 + .5) / 10
560 PRINT "Temperature: ";C;" C / ";F;" F"
570 IF PEEK(799) > 127 THEN PRINT "Note: the clock stopped since it was" : PRINT "set (battery?): time may be wrong." : PRINT "Run SET.CLOCK."
580 RETURN
600 H$ = "0123456789ABCDEF" : FOR K = 4 TO 0 STEP - 1 : P = 16 ^ K : D = INT(N / P) : N = N - D * P : PRINT MID$(H$,D + 1,1); : NEXT K : RETURN
700 PRINT RIGHT$("0" + STR$(V),2); : RETURN
800 PRINT "Was test 2 run before the last"
810 INPUT "power-off (Y/N)? ";A$ : IF A$ = "Y" OR A$ = "y" THEN 840
820 PRINT "Run test 2 first: it fills the RAM with" : PRINT "a pattern. Then power off, wait, boot,"
830 PRINT "and run test 3 to see if it survived." : RETURN
840 PRINT "Checking 952K; skipping what the boot's" : PRINT "RAM disk format writes:" : PRINT "$000000-$00FFFF, $022000-$022FFF and" : PRINT "$086000-$086FFF." : RETURN
900 POKE 49268,0 : PRINT : PRINT "Press any key for the menu."; : GET K$ : GOTO 90
1000 PRINT "Compares with test 2's pattern." : INPUT "Skip the first 64K (Y/N)? ";A$ : F = (A$ = "Y" OR A$ = "y")
1010 POKE 768,6 : POKE 777,0 : POKE 778,F : POKE 49268,SP : PRINT "Checking: "; : CALL 24576 : POKE 49268,0 : PRINT
1020 IF PEEK(769) = 255 THEN PRINT "Card not responding." : GOTO 900
1030 E = PEEK(775) + 256 * PEEK(776) : NP = PEEK(779) : PRINT "Bytes that differ: ";E; : IF E = 65535 THEN PRINT " or more";
1040 PRINT : PRINT "Pages that differ: ";NP; : IF NP = 255 THEN PRINT " or more";
1050 PRINT : IF NP = 0 THEN 900
1060 N = NP : IF N > 64 THEN N = 64
1070 FOR K = 0 TO N - 1 : PRINT "$"; : V = PEEK(833 + 2 * K) : GOSUB 1200 : V = PEEK(832 + 2 * K) : GOSUB 1200 : PRINT "00 "; : IF K - INT(K / 5) * 5 = 4 THEN PRINT
1075 NEXT K
1080 IF NP > 64 THEN PRINT : PRINT "(first 64 shown)"
1090 PRINT : GOTO 900
1100 PRINT "Page in hex, e.g. 0100 = $010000" : INPUT "(Return = menu): ";A$ : P = 0 : IF A$ = "" THEN 90
1110 FOR K = 1 TO LEN(A$) : D = ASC(MID$(A$,K,1)) : D = D - 48 - 7 * (D > 64) - 32 * (D > 96) : IF D < 0 OR D > 15 THEN 1100
1115 P = P * 16 + D : NEXT K : IF P > 4095 THEN 1100
1120 H = INT(P / 256) : M = P - H * 256 : X = PEEK(50432) : NB = 0 : B = 0
1130 HOME : PRINT "$"; : V = H : GOSUB 1200 : V = M : GOSUB 1200 : PRINT "00 +";B;"  (* = not test 2's)"
1140 FOR R = 0 TO 15 : I = B + R * 8 : V = I : GOSUB 1200 : PRINT ": ";
1150 FOR J = 0 TO 7 : A = I + J : POKE 49360,A : POKE 49361,M : POKE 49362,H : V = PEEK(49363) : GOSUB 1200
1160 W = A + 7 * M + 13 * H : W = W - 256 * INT(W / 256) : Q$ = " " : IF V <> W THEN Q$ = "*" : NB = NB + 1
1170 PRINT Q$; : NEXT J : PRINT : NEXT R
1180 IF B = 0 THEN B = 128 : PRINT "Press a key for the rest."; : GET K$ : GOTO 1130
1190 PRINT "Bytes not like test 2: ";NB : GOTO 900
1200 H$ = "0123456789ABCDEF" : PRINT MID$(H$,INT(V / 16) + 1,1);MID$(H$,V - INT(V / 16) * 16 + 1,1); : RETURN
