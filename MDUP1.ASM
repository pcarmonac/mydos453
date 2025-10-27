; SAVE#D:MDUP1.M65  MYDOS 4.50  module
;  Copyright 1984, Charles Marslett, Wordmark Systems
; 
;  Permission is granted by the author for any use whatsoever of this
;    code, so long as this notice remains in the source code, and so
;    long as the source to this routine, however modified or unmodified,
;    is made available for a nominal cost.
; 
;  INITIALIZE MYDOS 4.50  INTERFACE
; 
DUPIN
    LDA # >DUPENT
    STA DOSVEC+1
    LDA # <DUPENT
    STA DOSVEC
    LDA #0
    STA DNAME
    LDA #$20
    BIT STATE
    BNE CKMDOS  ; IF WARM START CHECK FOR DUP LOADED
; 
;  COLD START CODE
; 
    STA STATE   ; SET MODE TO WARMSTART
    LDX #$10
    JSR SOPEN   ; RUN AUTORUN.SYS FILE
    .BYTE 6
    .BYTE 39
    .WORD AFN
    BMI CLOSX
    JSR CLOSX
    JMP (RUNAD)
; 
;  CLOSE IOCBS  10  AND 20
; 
CLOSX
    JSR CLOS20
CLOS10
    LDX #$10    ; CLOSE IOCB 10
    .BYTE $2C   ; SKIP 2 BYTES
CLOS20
    LDX #$20    ; CLOSE IOCB 20
CLOS2
    LDA #CLOSE  ; CLOSE ANY IOCB
SCMD
    STA ICCOM,X
    JMP CIOV
; 
DBUF10
    LDX #$10
DEFBUF
    STA ICBAL,X
    TYA 
    STA ICBAL+1,X
CKMDOS
    RTS 
; 
AFN
    .BYTE "D1:AUTORUN.SYS",$9B
; Moved AUTORUN FN so SUPERARC will not think this is <=4.3 DOS
; 
;  OPEN FILE
; 
;  CALLING SEQUENCE:
;     JSR SOPEN
;     DB  AUX
;     DB  CMD
;     DW  BUFFER ADDRESS
; 
SOPEN
    SEC 
    .BYTE $A9   ; LDA #IMM OPCODE
; 
;  DO A READ/WRITE TYPE I/O REQUEST
; 
;  CALLING SEQUENCE:
;     JSR DOIO
;     DB  IOCB#
;     DW  BUFFER LENGTH
;     DB  CMD
;     DW  BUFFER ADDRESS
; 
DOIO
    CLC 
    PLA 
    STA BUFADR
    PLA 
    STA BUFADR+1
    LDY #1
    LDA (BUFADR),Y
    BCC DOIO1
    STA ICAX1,X
    BCS XTRCB
DOIO1
    TAX 
    INY 
    LDA (BUFADR),Y
    STA ICBLL,X
    INY 
    LDA (BUFADR),Y
    STA ICBLL+1,X
XTRCB
    INY 
    LDA (BUFADR),Y
    STA ICCOM,X
    INY 
    LDA (BUFADR),Y
    STA ICBAL,X
    INY 
    LDA (BUFADR),Y
    STA ICBAL+1,X
    TYA 
    CLC 
    ADC BUFADR
    TAY 
    LDA #0
    ADC BUFADR+1
    PHA 
    TYA 
    PHA 
    JMP CIOV    ; DO I/O REQUEST
; 
;  IF NO DUP.SYS, INCREMENT DRIVE NO.
; 
RETRYOS
    INC DUPSYS+1
    LDA DUPSYS+1
    AND #$0F
    CMP #9
    BCC RTYOSV
    BNE GOTO1
    CMP RAMDKU
    BEQ RTYOSV
GOTO1
    LDA #'1
    STA DUPSYS+1
RTYOSV
    TAX 
    LDA SECSIZ-'1,X
    BEQ RETRYOS
    BNE NOWMS
; 
;  LOAD PROGRAM FUNCTION
; 
LDFILE
    JSR LDMEM
    LDX #$10
    JSR TOVECT  ; LOAD PROGRAM OR GO TO IT
    .BYTE $2C   ; skip the LDY #1
; 
; *************************************
; 
;    STANDARD EXIT POINT FOR PROGRAMS
; 
; *************************************
; 
;  RESTORE DOS/DUP INIT VECTOR
; 
DUPENT
    LDY #1
SAVERR
    STY CBSAV
    BIT STATE
    BVS GODOS
    BPL NOWMS
    JSR CLOS10
    JSR SOPEN
    .BYTE $08   ; WRITE MEM.SAV FILE
    .BYTE OPEN
    .WORD NMSAV
    BMI NOWMS
    JSR DOIO
    .BYTE $10
    .WORD MSLEN
    .BYTE PUTCHR
    .WORD MSBASE
NOWMS
    JSR CLOS10
    JSR SOPEN   ; GET DUP.SYS INTO MEMORY
    .BYTE $06
    .BYTE 39
    .WORD DUPSYS
    BMI RETRYOS
    LDA DOSINI
    STA INISAV
    LDA DOSINI+1
    STA INISAV+1
GODOS
    JSR CLOSX
    JMP DOSOS   ; THEN START IT UP
; 
; 
;  RUN AT ADDRESS
; 
TOVECT
    JMP (VECTOR) ; TO 'RUN AT' ADDRESS
; 
;  LOAD MEM.SAV IF NEED BE
; 
LDMEM
    BIT STATE   ; LOAD MEM.SAV?
    BPL NOLDMS
    LDX #$20
    JSR SOPEN
    .BYTE $04
    .BYTE OPEN
    .WORD NMSAV
    BMI NOLDMS
;
    JSR DOIO
    .BYTE $20
    .WORD MSLEN
    .BYTE GETCHR
    .WORD MSBASE
NOLDMS
    JMP CLOS20
; 
NMSAV
    .BYTE "D1:MEM.SAV",$9B
EC
    .BYTE "E:"
DUPSYS
    .BYTE "D1:DUP.SYS",$9B
OPT
    .BYTE 0
DUPFLAG
    .BYTE 0     ; DUP RESIDENT = $80
INISAV
    .WORD MDINIT
CBSAV
    .BYTE 0     ; ERROR CODE FROM PROG EXECUTED
DNAME
    .BYTE 0
    *=  *+39    ; ALLOW FOR 40 CHAR DEF DIR
; 
RESEND *= *+$0300 ; ALLOW FOR 3 FILE BUFFERS
DRIVERS *= *+$0800 ; ALLOW 2K FOR RESIDENT CODE
MSBASE = *
;