; SAVE#D:MDUP2.M65  MYDOS 4.50  module
;  Copyright 1984, Charles Marslett, Wordmark Systems
; 
;  Permission is granted by the author for any use whatsoever of this
;    code, so long as this notice remains in the source code, and so
;    long as the source to this routine, however modified or unmodified,
;    is made available for a nominal cost.
; 
;======================================================================
; 
;  START OF NONRESIDENT PORTION OF DUP.SYS
; 
DATA *= *+80    ; ALLOCATE BUFFER FOR BIT MAP, ETC.
DELIM *= *+1
PAR2 *= *+80    ; another bug fixed RP
PAR3 *= *+80
; 
    *=  DATA+512
UNNO *= *+1
PTR *=  *+1
PTRSAV *= *+1
IPTR *= *+1
IPSAV *= *+1
CBYTE *= *+1
SECTOR *= *+2
CSRC *= *+1
CDES *= *+1
CPYTYP *= *+1
SWPFLG *= *+1
RCNT *= *+1
SIZSEC *= *+2
FNPT *= *+1
FNPT2 *= *+1
PAR *=  *+80    ; REAL PARAMETER (LAST)
DUPBASE = *
; 
DOSSYS
    .BYTE "D1:DOS.SYS",$9B
; 
;  CLOSE (BRUTALLY) ALL IOCBS AND REOPEN SCREEN
; 
INITIO
    JSR CIOINV
    LDX #0
    JSR SOPEN   ; OPEN SCREEN AS IOCB #0
    .BYTE $0C
    .BYTE OPEN
    .WORD EC
    STX CDTMV3  ; CLEAR TIMER #3
    STX CDTMV3+1
    LDY #1
    LDA #3
    STA CDTMF3  ; SET TIMER NOT DONE FLAG
    JSR SETVBV
WAITIM
    LDA CDTMF3  ; DONE?
    BNE WAITIM  ; NO, CONTINUE LOOPING
    RTS 
; 
;  DISK UTILITY PROGRAM ENTRY
; 
DOSOS
    CLC 
    CLD 
    LDX #$FF
    STX BRKKEY  ; ENABLE BREAK KEY
    LDA # >MDINIT
    STA DOSINI+1
    LDA # <MDINIT
    STA DOSINI
    LDA #2
    STA LMARGN  ; SET MARGINS
    LDA #39
    STA RMARGN
    LDA DUPFLAG
    ORA STATE
    AND #$C1
    CMP #$80
    BNE NOSWF
    STA WARMST
NOSWF
    LDA #$40
    ORA STATE
    STA STATE   ; ELSE, SAY IT WAS DONE
    LDA #$80
    ORA POKMSK
    STA POKMSK  ; ALLOW BREAK INTERRUPTS
    STA IRQEN
    JSR INITIO  ; CLOSE ALL FILES
    LDA STATE
    AND #1
    BEQ SHMEN
    JSR ERRXIT  ; MEM.SAV ERROR CAN NOW BE SHOWN
    .BYTE "Error loading MEM.SAV or memory!",$9B,0
; 
SHMEN
    LDA DFUNIT
    ORA #'0
    STA DEFAULT
    LDX #28
    LDY #8
DKSLP
    LDA #$20    ; space
    STA D1STAT-1,X
    STA D1STAT,X
    STA D1STAT+1,X
    STA D1STAT+2,X
    CPY RAMDKU
    BNE CKHCD   ; IF NOT RAM DISK
    LDA #'R
    BNE SETUNI
CKHCD
    LDA HDTAB+8-1,Y
    BEQ GENDCD  ; IF NOT HARD DISK
    LDA #'H
SETUNI
    STA D1STAT+1,X
    BNE DKUNIN
GENDCD
    LDA SECSIZ-1,Y
    BEQ NXTDKS
    LSR A       ; DOUBLE DENSITY?
    LDA #'S
    BCS DKSNGD  ; NO, SINGLE
    LDA #'D     ; YES, DOUBLE
DKSNGD
    STA D1STAT+1,X
    LDA DRVDEF-1,Y
    LSR A
    LDA #'-
    BCC DKSSD
    LDA #'=
DKSSD
    STA D1STAT+2,X
DKUNIN
    TYA 
    ORA #'0
    STA D1STAT,X
NXTDKS
    DEX 
    DEX 
    DEX 
    DEX 
    DEY 
    BNE DKSLP
    JSR PRINT
    .BYTE $7D   ; CLEAR SCREEN
    .BYTE "MYDOS 4.50 -- Copyright 1988,"
    .BYTE +$80,"WORDMARK"
    .BYTE $9B,"Disks "
D1STAT
    .BYTE "1S  2S  3S  4S  5S  6S  7S  8S ",$9B
    .BYTE "D: = D"
DEFAULT
    .BYTE "1:",0
    LDA # <DNAME
    LDX # >DNAME
    JSR PRTMSG
    JSR PRINT
    .BYTE $9B,$9B
    .BYTE "1-8.Dir of D1:-D8: *. Dir of D:",$9B
    .BYTE "A. Disk Directory  K. Save Memory",$9B
    .BYTE "B. Run Cartridge   L. Load Memory",$9B
    .BYTE "C. Copy File(s)    M. Run at Address",$9B
    .BYTE "D. Delete File(s)  N. Load MEM.SAV",$9B
    .BYTE "E. Rename File(s)  O. Change Config.",$9B
    .BYTE "F. Lock File(s)    P. Set Density",$9B
    .BYTE "G. Unlock File(s)  Q. Make Directory",$9B
    .BYTE "H. Write DOS Files R. Pick Directory",$9B
    .BYTE "I. Initialize Disk S. Set RAMdisk #",$9B
    .BYTE "J. Duplicate Disk  V. Set Verify Flag",$9B
    .BYTE " ",$9B,0
    LDY CBSAV
    BPL MENUSL
    JSR CIOER1  ; IF LOAD ERROR, REPORT IT
; 
;  SELECT MENU FUNCTION
; 
MENUSL
    LDX #$FF
    TXS 
    INX 
    STX OPT     ; OPT=00 IF NO OPTIONS
    STX SWPFLG
    STX CBSAV   ; FOR DIR SCANS, SKIP NO EXTNS.
    JSR CLOSX   ; CLOSE IOCBs 10 AND 20
    LDX #$30
    JSR CLOS2   ; AND IOCB 30
    JSR PRINT
    .BYTE "Select Item ("
    .BYTE +$80,"RETURN"
    .BYTE " for menu):",0
    LDA #$40    ; FORCE UPPER CASE
    STA SHFLOK
    ORA STATE
    STA STATE   ; SAY DUP.SYS IN MEMORY
    JSR CHRGET
    CMP #$9B
    BNE CKITEM
    JMP SHMEN
;
CKFDIR
    CMP #'1
    BCC CKFDD
    JMP FASTDIR
;
CKFDD
    CMP #'*
    BNE BADITM
    JMP FASTDD
; 
CKITEM
    CMP #'9+1
    BCC CKFDIR
    CMP #'A+NFUNC
    BCS BADITM
    SBC #'A-1
    BCS ITEMV
BADITM
    LDA #NFUNC
ITEMV
    ASL A
    TAY 
    LDA DUPJT,Y
    STA BUFADR
    LDA DUPJT+1,Y
    STA BUFADR+1
    JMP PRTMEN  ; GO TO MENU EXIT (WITH MESSAGE)
; 
TCOMND = *
UCOMND = *
NSI
    .BYTE "No such item!",$9B,0
    JMP MENUSL
; 
DUPJT
    .WORD DIRLST-1,STCAR-1
    .WORD CPYFIL-1,DELFIL-1
    .WORD RENFIL-1,LKFIL-1
    .WORD ULKFIL-1,WBOOT-1
    .WORD FMTDSK-1,DUPDSK-1
    .WORD SAVFIL-1,LDFIL-1
    .WORD BRUN-1,MEMSAV-1
    .WORD CONFGR-1,CHDISK-1
    .WORD MKDIRD-1,SETDIRD-1
    .WORD RAMDRV-1,TCOMND-1
    .WORD UCOMND-1,VERIFY-1
NFUNC = [*-DUPJT]/2
    .WORD NSI-1
; 
;  * AND 1-8.  FAST DIRECTORY LIST
; 
FASTDD
    STA PAR+2
    LDA #':
    STA PAR+1
    BNE DOFDD
FASTDIR
    STA PAR+1
    LDA #':
    STA PAR+2
DOFDD
    LDA #'*
    STA PAR+3
    STA PAR+4
    LDA #'D
    STA PAR
    LDA #$9B
    STA PAR+5   ; fix the 174 errors in menu
    STA CPYTYP
    STA DELIM
    BNE DODIRL
; 
;  A.  DIRECTORY LIST
; 
DIRLST
    .BYTE "Files to list, Destination?",$9B,0
    LDA #$9B
    STA CPYTYP
    JSR GETFN
    JSR DEFPAR
DODIRL
    LDA # <PAR
    LDY # >PAR
    JSR DBUF10
    LDX #$10
    STX CSRC    ; IOCB10 IS SOURCE
    JSR OPDIR   ; OPEN IOCB10 AS DIRECTORY
    LDA # >DATA+512-38
    STA BUFAD+1
    LDA # <DATA+512-38
    STA BUFAD
    LDA #38
    STA BUFLEN
    LDA #0
    STA BUFLEN+1
    LDX #$00    ; CDES=IOCB00
    LDA DELIM
    BMI CPY1FSP
    LDA DELIM
    BMI SGFCPY
    JSR GETFN2
    STY ICBAL+$20
    STA ICBAL+1+$20
SGFCPY
    LDX #$20
    LDA #GETCHR
    BNE DOCALL
CPY1FSP
    LDA #GETREC
DOCALL
    STX CDES
    JSR COPYF
    JMP MENUSL  ; THEN RETURN TO CMD. LINE
; 
BADRN
    JSR ERRXIT
    .BYTE "Need new file name!",$9B,0
CANTDV
    JSR ERRXIT
    .BYTE "No drive or directories allowed in new name!",$9B,0
LKMSG
    .BYTE "Lock ",0
ULMSG
    .BYTE "Unlock ",0
DELMSG
    .BYTE "Delete ",0
; 
;  F.  LOCK FILES
; 
LKFIL
    .BYTE "Lock which file?",$9B,0
    LDY # <LKMSG
    LDX # >LKMSG
    LDA #LOK
    BNE DOCMD2  ; GET FILE NAME THEN LOCK IT
; 
;  G.  UNLOCK FILES
; 
ULKFIL
    .BYTE "Unlock which file?",$9B,0
    LDY # <ULMSG
    LDX # >ULMSG
    LDA #UNLOK
DOCMD2
    STY SIZSEC  ; do mass lock/unlock
    STX SIZSEC+1 ; unless /Q is specified
    PHA 
    JSR GETFN
    JSR CKDSK
    LDX OPT
    CPX #'Q     ; Query?
    BEQ DOPRM
    BNE AFTCHK  ; branch either way
; 
;  D.  DELETE FILE(S)
; 
DELFIL
    .BYTE "Delete what file?",$9B,0
    LDY # <DELMSG
    LDX # >DELMSG
    LDA #DEL
DOCMD
    STY SIZSEC
    STX SIZSEC+1
    PHA 
    JSR GETFN
    JSR CKDSK
    LDX OPT
    CPX #'N     ; IF '/N' THEN DO IT THE EASY WAY
    BEQ AFTCHK
DOPRM
    JSR PRINT
    .BYTE "Answer 'Y' or 'N'",$9B,0
    PLA 
    JSR SETSCN
RDFN
    JSR SCNDIR
    BCS DELX    ; IF END OF DIRECTORY
    LDA SIZSEC
    LDX SIZSEC+1
    JSR PRTMSG
    LDA # <PAR
    LDX # >PAR
    JSR PRTMSG
    JSR PRINT
    .BYTE "?",0
    JSR CHRGET
    CMP #'Y
    BNE NODELT
    LDX #$20
    JSR CIOCL   ; DELETE THE FILE THEN
NODELT
    JMP RDFN
; 
SMPLCMD
    PHA 
    JSR GETFN   ; GET FILE NAME
    JSR CKDSK   ; VERIFY A DISK FILE
AFTCHK
    PLA 
ISSCMD
    STA ICCOM+$10
    LDX #$10
    JSR CIOCL
    LDA ICCOM+$10
    CMP #41
    BEQ SETFNJ
DELX
    JMP MENUSL
; 
SETFNJ
    JMP SETFNM
; 
JCANTDV
    JMP CANTDV
; 
JBADRN
    JMP BADRN
; 
;  E.  RENAME FILE(S)
; 
RENFIL
    .BYTE "File to rename, new name?",$9B,0
    JSR GETFN
    JSR CKDSK
    LDY PTR
    LDA DELIM
    CMP #',
    BEQ CKNAM2
    CMP #$20    ; space
    BNE JBADRN
CKNAM2
    INY 
    LDA (FNPTR),Y
    CMP #':
    BEQ JCANTDV
    CMP #'>     ; check for sparta type
    BEQ JCANTDV
    CMP #'0
    BCC DOREN
    CMP #'z+1
    BCC CKNAM2
DOREN
    LDA #REN
    BNE ISSCMD
; 
;  Q.  MAKE A DIRECTORY
; 
MKDIRD
    .BYTE "Full directory name?",$9B,0
    LDX #8
    STX ICAX1+$10
    LDA #34     ; MAKE DIR. COMMAND
    JMP SMPLCMD
; 
;  R.  SET DIRECTORY
; 
SETDIRD
    .BYTE "Directory to be used as 'D:'?",$9B,0
    JSR GETFN
    JSR CKDSK
    LDY PTR     ; DRIVE OR NULL?
    CPY #4
    BCC CPYDNE
    LDA #41
    JMP ISSCMD
;
SETFNM
    LDX #0
    LDA PTR
    EOR #4
    BEQ ZAPNAM
    LDY #1
    LDA #':
    CMP (FNPTR),Y
    BNE ALLNEW  ; IF NOT SUBDIRECTORY
FNDEND
    INX 
    LDY DNAME-1,X
    BNE FNDEND  ; END OF OLD DIR?
    STA DNAME-1,X
ALLNEW
    INY 
    BEQ CPYDNE
    CMP (FNPTR),Y
    BNE ALLNEW
    DEX         ; POINT BACK AT ':'
    BEQ CPY1ST  ; IF START, NO ':' TO PRESERVE
CPYNAM
    INX 
CPY1ST
    INY 
    LDA (FNPTR),Y
ZAPNAM
    STA DNAME,X
    BNE CPYNAM
    JMP MENUSL
; 
CPYDNE
    JSR ERRXIT
    .BYTE "Invalid directory!",$9B,0
; 
;  SINGLE FILE (DEVICE) COPY
; 
TOERR1
    JMP CIOER1
;
SGCOPY
    LDX #$10
    STX CSRC    ; SOURCE IS IOCB10
    JSR SOPEN
    .BYTE 4     ; INPUT
    .BYTE OPEN  ; OPEN FUNCTION
    .WORD PAR   ; INPUT DEVICE NAM
    BMI TOERR1
    JMP SGFCPY
; 
;  C.  COPY FILES
; 
DUPFIL = *
CPYFIL
    .BYTE "File source, destination?",$9B,0
    LDA #$20    ; space
    STA PAR3+2  ; DEFINE CHAR 3 OF DEVICE NAME
    LDA #$9B
    STA CPYTYP
    JSR GETFN   ; GET SOURCE FILE NAME
    LDA # >DUPEND
    STA BUFAD+1
    LDA # <DUPEND
    STA BUFAD
    LDA MEMTOP
    SEC 
    SBC # <DUPEND
    STA BUFLEN
    LDA MEMTOP+1
    SBC # >DUPEND
    STA BUFLEN+1
    JSR DEFPAR
    LDA DELIM
    BMI SFNAME
    JSR GETFN2
    LDA #0
SFNAME
    STA SWPFLG
    ASL WARMST
    LDA FNPTR+1
    STA ICBAL+1+$20
    LDA FNPTR
    STA ICBAL+$20
    LDA PAR     ; DISK DEVICE?
    CMP #'D
    BNE SGCOPY
    LDA # <PAR
    LDY # >PAR
    JSR DBUF10
    LDA #'?
    LDY #11
QQQ
    STA PAR2-1,Y
    DEY 
    BNE QQQ
    JSR CWFSD
    LDX #$10
    JSR OPDIR   ; OPEN IOCB10 AS DIRECTORY
    LDY #$FF
CPSCL1
    INY 
    LDA (FNPTR),Y
    STA PAR3,Y
    BNE CPSCL1
CPSCL2
    DEY 
    LDA (FNPTR),Y
    CMP #':
    BEQ CPSCL3
    CMP #'>     ; account for sparta type
    BNE CPSCL2
CPSCL3
    INY 
    STY FNPT2
    LDA (FNPTR),Y
    BEQ OPINP
    LDX #0      ; SCAN -PAR- STARTING AT 1-ST BYTE
MVMSK
    LDA (FNPTR),Y
    BMI WCOPYB  ; 1 FILESPEC COPY??
    CMP #'*
    BEQ MVNML
    CMP #'.
    BCC WCOPYB
    BNE DOSTOR
    LDA #$20    ; space
    DEY 
DOSTOR
    STA PAR2,X
    INY 
MVNML
    INX 
    CPX #8
    BCC MVMSK
SKPPRD
    INY 
MVEXT
    LDA (FNPTR),Y
    BEQ WCOPYB
    CMP #'.
    BEQ SKPPRD  ; IF A PERIOD, SKIP OVER IT
    CMP #'*
    BEQ OPINP
    CMP #$20    ; space
    BEQ WCOPYB
    CMP #',
    BEQ WCOPYB
    CMP #$9B
    BEQ WCOPYB
    INY 
SAVBLK
    STA PAR2,X
    INX 
    CPX #11
    BCC MVEXT
    BCS OPINP
WCOPY
    JSR CWFSD
OPINP
    JSR SCNDIR
    BIT CBYTE
    BMI OPINP
    BCC WCNEXT
    JMP MENUSL
; 
WCOPYB
    LDA #$20    ; space
    BNE SAVBLK
WCNEXT
    LDA # >PAR3
    STA ICBAL+$30+1
    LDA # <PAR3
    STA ICBAL+$30
    LDX #0
    LDY FNPT2
WCNBLD
    LDA PAR2,X
    BEQ TERMX
    CMP #'?
    BNE STWCC
    LDA DATA+2,X
STWCC
    STA PAR3,Y
    CMP #$20    ; space
    BEQ OVWRTC
    INY 
OVWRTC
    INX 
    CPX #8
    BCC WCNBLD
    LDA #'.
    STA PAR3,Y
    INY 
WCEBLD
    LDA PAR2,X
    BEQ TERMX
    CMP #'?
    BNE STWCEC
    LDA DATA+2,X
STWCEC
    STA PAR3,Y
    CMP #$20    ; space
    BEQ OVWRTE
    INY 
OVWRTE
    INX 
    CPX #11
    BCC WCEBLD
TERMX
    LDA #'.
    CMP PAR3-1,Y
    BNE NOTOVP
    DEY 
NOTOVP
    LDA #$9B
    LDX OPT
    CPX #'Q
    BNE NOQUERY
    LDA #'?
NOQUERY
    STA PAR3,Y
    LDA #0
    STA PAR3+1,Y
    LDA CPYTYP
    BNE DOONE
    LDA # <PAR
    LDX # >PAR
    JSR PRTMSG
    JSR PRINT
    .BYTE "-->",0
    LDA # <PAR3
    LDX # >PAR3
    JSR PRTMSG
    LDA OPT
    CMP #'Q
    BNE DOONE
    JSR CHRGET
    CMP #'Y
    BNE SKPCOP
DOONE
    LDA ICAX1+5+$10
    STA ICAX1+5+$20
    LDX #$20
    STX CSRC
    LDA #4
    STA ICAX1,X
    LDA # <PAR
    LDY # >PAR
    JSR DEFBUF
    LDA #OPEN
    JSR SCMD
    BMI CPYERR
    LDX #7
CKFDOS
    LDA CKDTST-1,X
    CMP PAR3+2,X
    BNE NOXDOS
    DEX 
    BNE CKFDOS
    LDA PAR3+1
    STA DOSRNM+1
    STA DOSSYS+1
    LDA #$60
    STA PAR3+3
NOXDOS
    LDA # >PAR3
    STA ICBAL+$30+1
    LDA # <PAR3
    STA ICBAL+$30
    LDX #8
    STX ICAX1+$30
    LDX #$30
    STX CDES
    LDA #GETCHR
    JSR COPYF   ; COPY FILE
SKPCOP
    LDA CPYTYP
    BNE TOEXIT
    JMP WCOPY
; 
TOEXIT
    JMP MENUSL
; 
CPYERR
    JMP CIOER1
; 
;  I.  FORMAT A DISK
; 
FMT1050
    LDA #1
    BNE DOFMT
FMTDSK
    .BYTE "Disk to FORMAT:",0
    JSR GETDN   ; GET DRIVE NUMBER OR NAME
    JSR DEFPAR
    LDA # >PAR
    STA ICBAL+$10+1
    LDA # <PAR
    STA ICBAL+$10
    LDY #1
    LDA (FNPTR),Y
    STA FMTDVN
; 
;  MAKE SURE ABOUT DRIVE NUMBER
; 
    JSR PRINT
    .BYTE "(Press "
    .BYTE +$80,"[A]"
    .BYTE " for Enhanced Dns)",155
    .BYTE "Type "
    .BYTE +$80,"[Y]"
    .BYTE " to Format Drive "
FMTDVN
    .BYTE "0:",0
    JSR CHRGET
    CMP #'A
    BEQ FMT1050
    EOR #'Y
    BNE ALFMTD
DOFMT
    STA ICAX1+$10
    LDA #0
    LDX OPT     ; REAL FORMAT?
    CPX #'N
    BNE RELFMT
    ROR A
RELFMT
    STA ICAX1+1+$10
    LDA #FORM
    STA ICCOM+$10
    LDX #$10
    JSR CIOV    ; DO FORMAT OF DISK
    BPL ALFMTD
WBERR
    JMP CIOER1  ; IF ERROR, SAY SO!
; 
ALFMTD
    JMP MENUSL
; 
;  H.  WRITE DOS/DUP TO DISK
; 
DUPFNM
    .BYTE "D1:DUP.SYS",$9B
WBOOT
    .BYTE "Drive to write DOS files to?",0
    JSR GETDN
    LDA DUPSYS+1
    PHA 
    LDA #'1
    STA DUPSYS+1
    STA NMSAV+1
    LDY #1
    LDA (FNPTR),Y
    CMP #':
    BNE CANWB
    LDA DEFAULT
CANWB
    STA DOSSYS+1
    STA DUPFNM+1
    DEY         ; SET UP INITIAL VALUES OF PARMS.
    STY OPT
    LDA #$80
    STA STATE
    LDA # <DOSSYS
    LDY # >DOSSYS
    JSR DBUF10
    LDA #8      ; OPEN OUTPUT=WRITE DOS.SYS
    STA ICAX1+$10
    JSR ANYDEN  ; OPEN AND WRITE DOS.SYS (ANY DENSITY)
    JSR CLOS10
    PLA 
    STA NMSAV+1
    STA DUPSYS+1
; 
;  **** WRITE DUP.SYS HERE ****
; 
    LDY #$70
    LDA # <DUPBASE
    LDX # >DUPBASE
    JSR D2B8A
    LDA # >DUPFNM
    STA ICBAL+$10+1
    LDA # <DUPFNM
    STA ICBAL+$10 ; Bugs fixed RP
    LDA # >DUPEND-1
    STA HDBUF+3
    LDA # <DUPEND-1
    STA HDBUF+2
    LDA # >DUPLEN
    STA HDBUF+5
    LDA # <DUPLEN
    STA HDBUF+4
    LDA #0
    STA TEMP    ; CLEAR 'RUN' FLAG
    JMP WRDUP   ; WRITE DUP.SYS
; 
;  J.  DUPLICATE A DISK
; 
DUPDSK
    .BYTE "Source, Destination (Sectors)?",$9B,0
    JSR GETDN
    LDY #1
    LDA (FNPTR),Y
    AND #$0F    ; GET DRIVE NUMBER
    STA CSRC
    STA CDES
    LDA DELIM   ; IF SINGLE DRIVE DUP.
    CMP #'(
    BEQ SETSSZ  ; GO SET SECTOR SIZE
    JSR GETDN2  ; ELSE, GET SECOND DRIVE NAME
    LDY #1
    LDA (FNPTR),Y
    AND #$0F
    STA CDES
    CMP CSRC    ; SAME DRIVE?
    BNE SETSSZ  ; YES, SINGLE DRIVE DUP.
    LDX #$9B
    STX SWPFLG
SETSSZ
    TAX 
    LDY CSRC
    LDA SWPFLG
    ORA #$40    ; SET DUP-DISK FLAG
    STA SWPFLG
    BMI DODKDP
    JSR PRINT
    .BYTE "Insert both disks, type "
    .BYTE +$80,"RETURN"
    .BYTE 0
    JSR CHRGET
DODKDP
    JSR CWFSD
    LDA CSRC    ; POINT TO SOURCE DRIVE
    JSR GETDEN  ; IDENTIFY DENSITY OF SOURCE DISKETTE
    LDY CDES    ; ELSE, TWO DRIVE DUP.
    LDX CSRC
    LDA SECSIZ-1,X
    CMP SECSIZ-1,Y
    BEQ SAME
    STY UNNO
    JSR SETDEN
    LDY CDES
    LDX CSRC
    LDA SECSIZ-1,X
    CMP SECSIZ-1,Y
    BEQ SAME
    JSR ERRXIT
    .BYTE "Drives not compatible!",$9B,0
SAME
    ASL WARMST
    LSR A
    STA SIZSEC+1
    ROR A
    STA SIZSEC  ; SET SECTOR SIZE (128 OR 256)
    STX DUNIT   ; READ SOURCE VTOC
    LDA DELIM
    PHA 
    LDA #$FF
    TAX 
INIBMP
    STA DATA+128,X
    STA DATA+256,X
    DEX 
    BNE INIBMP
    PLA         ; BOOT COPY?
    CMP #'(
    BEQ BLDVTOC ; YES, BUILD IMAGINARY VTOC
    CMP #$9B
    BEQ RDVTOC  ; NO, DOS COPY
OOPS
    JSR ERRXIT  ; ELSE, ERROR
    .BYTE "Invalid options!",$9B,0
BLDVTOC
    JSR GETNUM
    CPY #'-
    BNE OOPS
    STA DATA+3
    STX DATA+4
    JSR GETNUM
    CPY #')
    BNE OOPS
    STA DATA+1
    STX DATA+2
    LDY #0
    STY PTR
    STY DATA+6
    STY DATA+5
    LDA # >DATA+10
    STA BUFAD+1
    LDA # <DATA+10
    STA BUFAD
    LDA #$FE
D26BB
  LDX DATA+6
  CPX DATA+4
  BNE D26CB
  LDX DATA+5
  CPX DATA+3
  BCS D26D2
D26CB
  SEC 
  ROL A
  JSR NXTSCT
  BNE D26BB
D26D2
  LDX DATA+2
  CPX DATA+6
  BCC D26EA
  BNE D26E4
  LDX DATA+1
  CPX DATA+5
  BCC D26EA
D26E4
  ASL A
  JSR NXTSCT
  BNE D26D2
D26EA
  SEC 
  ROL A
  BCS D26EA
  STA (BUFAD),Y
RDVTOC
  SEC 
  LDA MEMTOP
  SBC SIZSEC
  STA BUFLEN
  LDA MEMTOP+1
  SBC SIZSEC+1
  STA BUFLEN+1
  LDA BUFLEN
  CMP # <DUPEND
  LDA BUFLEN+1
  SBC # >DUPEND
  BCS ENUF
  JSR ERRXIT
  .BYTE "Not enough memory!",$9B,0
NXTSCT
  BCS D272E
  STA (BUFAD),Y
  LDA #$FE
  INC BUFAD
  BNE D272E
  INC BUFAD+1
D272E
  INC DATA+5
  BNE D2736
  INC DATA+6
D2736
  RTS 
; 
ENUF
  LDA PTR
  BEQ SKRDVT  ; IF POS, SKIP READING VTOC
  LDA # <360
  LDX # >360
  STA DAUX1
  STX DAUX1+1
  LDA # <DATA
  LDX # >DATA
  STA DBUFLO
  STX DBUFLO+1
  JSR RSEC1
  BPL NOERFD
  JMP CIOER1
;
NOERFD
  CLC 
  LDA DATA+1
  ADC #12     ; ADD IN THE BOOT, MAP AND DIR SECTORS
  STA DATA+1
  BCC CK2BIT  ; THEN TAKE CARE OF SECOND BIT MAP IF NEC.
  INC DATA+2  ; ELSE, BUMP UPPER BYTE
CK2BIT
  LDA DATA
  CMP #4
  BCC SKRDVT  ; IF SINGLE SECTOR, SKIP READING SECOND
  INC DATA+1
  CLC 
  LDA DBUFLO
  ADC DBYTLO
  STA DBUFLO
  LDA DBUFLO+1
  ADC DBYTLO+1
  STA DBUFLO+1
  DEC DAUX1
  JSR RSEC1
SKRDVT
  LDA #0
  STA DAUX1+1
  LDA #1
  STA DAUX1
  LDA DATA+10
  STA CBYTE
  LDA #8
  STA IPTR
  LDA # >DATA+10
  STA VECTOR+1
  LDA # <DATA+10
  STA VECTOR
DORD
  LDA VECTOR
  STA PTRSAV
  LDA VECTOR+1
  STA PTR
  LDA IPTR
  STA IPSAV
  LDA CBYTE
  STA CBSAV
  LDA DAUX1
  STA SECTOR
  LDA DAUX1+1
  STA SECTOR+1
  LDA #0
  STA CPYTYP  ; SET OPERATION TO 'READ'
LRS
  LDA # >DUPEND
  STA DBUFLO+1
  LDA # <DUPEND
  STA DBUFLO
LRS1
  ASL CBYTE
  DEC IPTR
  BNE CBIT
  INC VECTOR
  BNE PAGE1
  INC VECTOR+1
PAGE1
  LDY #0
  LDA (VECTOR),Y
  STA CBYTE
  LDX #8
  STX IPTR
CBIT
  BIT CBYTE
  BMI ASPT
  LDA CPYTYP
  ASL A       ; CY=0, READ;  CY=1, WRITE
  LDA CSRC
  BCC RSECIN  ; ACC=DRIVE #
  LDA CDES
RSECIN
  JSR SECTIO  ; READ OR WRITE
IOD
  CLC 
  LDA DBUFLO
  ADC SIZSEC
  STA DBUFLO
  LDA DBUFLO+1
  ADC SIZSEC+1
  STA DBUFLO+1
ASPT
  LDA DAUX1
  CMP DATA+1
  LDA DAUX1+1
  SBC DATA+2
  BCC ASPN
  LDA CPYTYP  ; END OF DRIVE
  BPL STDD2   ; IF READ, DO WRITE
  JMP MENUSL  ; IF WRITE, THEN DONE!
; 
ASPN
  INC DAUX1
  BNE ASPX
  INC DAUX1+1
ASPX
  LDA BUFLEN  ; ELSE, END OF THE BUFFER?
  CMP DBUFLO
  LDA BUFLEN+1
  SBC DBUFLO+1
  BCS LRS1    ; NO, GET NEXT SECTOR
  LDA CPYTYP
  BPL STDD2   ; IF WRITE, DO NEXT READ
  JSR CWFSD
  JMP DORD
; 
STDD2
  BIT SWPFLG
  BPL CKFORM
  JSR PRINT
IDD
  .BYTE "Insert DESTINATION disk, press "
  .BYTE +$80,"RETURN"
  .BYTE 0
  JSR CHRGET
CKFORM
  LDA #'N
  CMP OPT
  BEQ NOFORM
  STA OPT
  LDX #$20    ; IF FORMAT REQ., DO IT
  LDA # <DOSSYS
  LDY # >DOSSYS
  JSR DEFBUF
  LDA #FORM
  STA ICCOM+$20
  LDA CDES
  ORA #'0     ; CONVERT DRIVE NO. TO ASCII
  STA DOSSYS+1
  JSR CIOCL
NOFORM
  DEC CPYTYP  ; THEN, MAKE A WRITE
  LDA PTRSAV
  STA VECTOR
  LDA PTR
  STA VECTOR+1
  LDA SECTOR
  STA DAUX1
  LDA SECTOR+1
  STA DAUX1+1
  LDA IPSAV
  STA IPTR
  LDA CBSAV
  STA CBYTE
  JMP LRS
; 
;  P.  CHANGE DISK FORMAT
; 
CHDISK
  .BYTE "Drive, new density:",0
  JSR GETDN   ; GET DRIVE NO.
  LDA DELIM
  CMP #$9B    ; DRIVE NUMBER ONLY?
  BNE CHDSK2  ; IF SO, CHANGE DEFAULT
BADPCMD
  JSR ERRXIT
  .BYTE "Drive unchanged.",$9B,0
CHDSK2
  LDY PTR
  LDA (FNPTR),Y
  TAX 
  LDY #1
  LDA (FNPTR),Y
  CMP #'9
  BCS BADPCMD
  SBC #'1-1
  BCC BADPCMD
  TAY 
  INY 
  STY UNNO
  LDA #1
  CPX #'S
  BEQ TOSGL
  CPX #'D
  BNE BADPCMD
  ASL A
TOSGL 
  STA SECSIZ-1,Y
  JSR DOFSIN
  JMP SHMEN   ; THEN SHOW CHANGED MENU
; 
;  O.  CONFIGURE SYSTEM OR DISK DRIVE
; 
CHKBANKS
  SEI 
  LDY #0      ; This is BOB code...
  STY $D40E   ; uncommented as
  STY $D20E   ; per usual...
  LDA $D301
  PHA 
  LDX #$FF
?L1
  STY $D301
  LDA $4000
  STA MAPBUF,Y
  STX $4000
  TXA 
  STA MAPBUF+256,Y
  INY 
  BNE ?L1
  DEX 
  STX $D301
  STX 0
  STX $4000
  STX $8000
  STX $C000
  LDX #0
?L2
  STY $D301
  LDA $4000
  CMP #$FF
  BNE ?NOT
  INX 
  STX $4000
  TXA 
?NOT
  STA MAPBUF+256,Y
  INY 
  BNE ?L2
  STX RDKLMT
  LDX #1
?L8
  TXA 
  LDY #$FF
?L6
  CMP MAPBUF+256,Y
  BEQ ?FO
  DEY 
  CPY #$FF
  BNE ?L6
  NOP         ; was a DEY
?L9
  STY $D301
  LDA MAPBUF,Y
  STA $4000
  DEY 
  CPY #$FF
  BNE ?L9
  PLA 
  STA $D301
  LDA #$C0
  STA $D40E
  LDA $10
  STA $D20E
  CLI 
  RTS 
; 
?FO
  TYA 
  STA MAPAGE-1,X
  INX 
  CPX #65
  BCC ?L8
  LDY #$FE
  BNE ?L9
GETRDK
  JSR PRINT
  .BYTE "RAM disk present?",0
  JSR CHRGET
  LDY #$FF
  CMP #'N
  BNE RAMDSU
  JMP NOFAST
;
RAMDSU
  JSR PRINT
  .BYTE +$80,"[A]"
  .BYTE "xlon or "
  .BYTE +$80,"[X]"
  .BYTE "E type RAMdisk?",0
  JSR CHRGET
  LDY # <$D301
  LDX # >$D301
  CMP #'A
  BNE SAVADR
  LDY # <$CFFF
  LDX # >$CFFF
SAVADR
  STY RDAD1
  STY RDAD2
  STY RDAD3
  STX RDAD1+1
  STX RDAD2+1
  STX RDAD3+1
  CMP #'A
  BEQ OKP0
  JSR CHKBANKS
  LDA RDKLMT
  BNE OKP1
  JSR PRINT
  .BYTE "No extra memory available!",$9B,0
  LDY #0
  JMP NOFAST
;
OKP0
  JMP RAMDSU2
; 
OKP1
  LDX #0
  STX NMLMAP
  STX FR0+1
  ASL A
  ASL A
  ROL FR0+1
  ASL A
  ROL FR0+1
  ASL A
  STA FR0
  ROL FR0+1
  JSR IFP
  JSR FASCII
  JSR PRINT
  .BYTE "Use default config for ",0
  LDY #0
OKP2
  LDA (INBUFF),Y
  BMI OKP3
  INY 
  BNE OKP2
OKP3
  AND #$7F
  STA (INBUFF),Y
  INY 
  LDA #0
  STA (INBUFF),Y
  LDA INBUFF
  LDX INBUFF+1
  JSR PRTMSG
  JSR PRINT
  .BYTE "K?",0
  JSR CHRGET
  CMP #'N
  BEQ RAMDSU2
  JMP DVNOQ
; 
RAMDSU2
  JSR PRINT
  .BYTE "Size(K)?",0
  JSR GETLIN
  JSR GETNUM
  LSR VECTOR+1
  ROR A
  LSR VECTOR+1
  ROR A
  LSR VECTOR+1
  ROR A
  LSR VECTOR+1
  ROR A
  BNE SAVRDS
  LDA #4
SAVRDS
  STA RDKLMT
GETSEQN
  JSR PRINT
  .BYTE "Page sequence?",0
  JSR GETLIN
  JSR GETNO2
  CPY #CR
  BNE FSNUM
  BEQ RSEQ
DVNOQ
  JSR PRINT
  .BYTE "RAM disk drive no?",0
GETRDRV
  JSR CHRGET
  LDY #9      ; ASSUME 9
  CMP #'0
  BCC NOFAST  ; IF DIGIT, CHANGE RAMDISK CODE
  CMP #'9
  BCS NOFAST
  AND #$0F
  TAY 
NOFAST
  STY RAMDKU  ; SET RAMDISK UNIT NO.
  RTS 
; 
RSEQ
  TAY 
  LDX PGMAP,Y
  STX NMLMAP
  CPY #3
  BCS CPAXSQ
  LDA SQMAP,Y
  LDX #0
CPY0
  ROL A
  ROL A
  PHA 
  ROL A
  ROL A
  ROL A
  AND #$0C
  TAY 
CPY1
  LDA SQTAB,Y
  STA MAPAGE,X
  INX 
  INY 
  TXA 
  AND #3
  BNE CPY1
  PLA 
  CPX #16
  BNE CPY0
CPSEQ
  LDA SQTAB,X
  STA MAPAGE,X
  INX 
  CPX #64
  BNE CPSEQ
  BEQ DVNOQ
CPAXSQ
  LDX #64
AXSQL
  DEX 
  TXA 
  STA MAPAGE,X
  BNE AXSQL
  BEQ DVNOQ
FSNUM
  LDX #0
  PHA 
  TXA 
FSNCL
  STA DATA+256,X
  INX 
  BNE FSNCL
  PLA 
FSLP1
  STX UNNO
  CPY #CR
  BEQ TONML
  STA DATA+256-64,X
  TAX 
  LDA DATA+256,X
  BNE BADSEQ
  DEC DATA+256,X
  LDY PTR
  LDA (FNPTR),Y
  CMP #CR
  BNE FSLP4
  JSR GETLIN
FSLP4
  JSR GETNO2
  LDX UNNO
  INX 
  CPX #64
  BNE FSLP1
TONML
  CPX RDKLMT
  BNE WRONG
  STA NMLMAP
UPDLP1
  DEX 
  LDA DATA+256-64,X
  STA MAPAGE,X
  TXA 
  BNE UPDLP1
  JMP DVNOQ
;
BADSEQ
  JSR PRINT
  .BYTE "Duplicated sequence number!",$9B,0
  JMP GETSEQN
; 
WRONG
  JSR PRINT
  .BYTE "Wrong number of entries!",$9B,0
  JMP GETSEQN
; 
PGMAP
  .BYTE $00,$00,$00,$FF,$FF,$FF
; 
SQMAP
  .BYTE $9C,$D8,$4B,$FF,$FF,$00
; 
SQTAB
  .BYTE $A3,$A7,$AB,$AF
  .BYTE $C3,$C7,$CB,$CF
  .BYTE $E3,$E7,$EB,$EF
  .BYTE $83,$87,$8B,$8F
; 
  .BYTE $A1,$A5,$A9,$AD
  .BYTE $C1,$C5,$C9,$CD
  .BYTE $E1,$E5,$E9,$ED
  .BYTE $81,$85,$89,$8D
; 
  .BYTE $A2,$A6,$AA,$AE
  .BYTE $C2,$C6,$CA,$CE
  .BYTE $E2,$E6,$EA,$EE
  .BYTE $82,$86,$8A,$8E
; 
  .BYTE $A0,$A4,$A8,$AC
  .BYTE $C0,$C4,$C8,$CC
  .BYTE $E0,$E4,$E8,$EC
  .BYTE $80,$84,$88,$8C
; 
CONSYS
  JSR PRINT
  .BYTE "Verify WRITEs?",0
  JSR DOVRFY
  JSR PRINT
  .BYTE "Number of File Buffers?",0
  JSR GETLIN
  JSR GETNUM
  TAX 
  BEQ SKPFCT
  CMP #17
  BCS SKPFCT
  STA FILES   ; SET NUMBER OF FILES (0-16)
SKPFCT
  JSR GETRDK
  JSR MDINIT  ; REINITIALIZE DOS3
  JMP DOSOS
; 
ZAPDRV
  LDA #$D2
  .BYTE $2C   ; SKIP 2 BYTES
SET52
  LDA #$52
  LDY UNNO
  STA DRVDEF-1,Y
  JSR CLRHDS
CONXIT
  JMP MENUSL
; 
CONFGR
  .BYTE "Drive number or "
  .BYTE +$80,"RETURN"
  .BYTE ":",0
  JSR CHRGET  ; GET DRIVE NUMBER
  CMP #$9B    ; IF RETURN, GO TO SYSTEM CONFIGURATION
  BNE CONDRIV
  JMP CONSYS
;
CONDRIV
  CMP #'9
  BCC SAVDVN
TOBADP
  JMP BADPCMD
; 
SAVDVN
  SBC #'1-1
  BCC TOBADP
  TAY 
  INY 
  STY UNNO
  LDA #0      ; THEN ZERO CONFIGURATION BYTE
  STA DRVDEF-1,Y
  JSR PRINT
  .BYTE "Remove drive?",0
  JSR CHRGET
  CMP #'Y
  BEQ ZAPDRV
  JSR PRINT
  .BYTE "Is drive configurable?",0
  JSR CHRGET
  CMP #'Y     ; IF NO, SET TO $52 AND EXIT
  BNE SET52
  JSR PRINT
  .BYTE "High capacity drive?",0
  JSR CHRGET
  CMP #'Y
  BEQ GETHCD
  JSR PRINT
  .BYTE "Is drive double sided?",0
  JSR CHRGET
  CMP #'Y
  BNE SETSS
  LDA #$01
  JSR ORDRV
SETSS
  JSR PRINT
  .BYTE "Tracks/side?",0
  JSR GETLIN
  JSR GETNUM
  CMP #35
  BEQ SET35
  TAY 
  LDA #$30
  CPY #77
  BEQ SETTKS
  LDA #$20
  CPY #80
  BEQ SETTKS
  LDA #$10
  CPY #40
  BNE SETSS
SETTKS
  JSR ORDRV
SET35
  JSR PRINT
  .BYTE "Step rate?",0
  JSR CHRGET
  CMP #'4
  BCS SET35
  SBC #'0-1
  BCC SET35
  ASL A
  JSR ORDRV
  JSR CLRHDS
  JMP MENUSL
; 
GETHCD
  JSR PRINT
  .BYTE "Drive size (in sectors)?",0
  JSR GETLIN
  JSR GETNUM
  CPX #0
  BEQ GETHCD  ; INVALID SIZE
  PHA 
  LDY UNNO
  LDA #$12
  STA DRVDEF-1,Y
  LDA #2
  STA SECSIZ-1,Y
  PLA 
  JSR SETHDS
  JMP MENUSL
; 
;  S.  Set RAMdisk Drive Number
; 
RAMDRV
  .BYTE "RAM disk drive no?",0
  JSR GETRDRV
  JMP MENUSL
; 
;  V.  Set Verify Flag ON or OFF
; 
VERIFY
  .BYTE "Verify WRITEs?",0
  JSR DOVRFY
  JMP MENUSL
; 
DOVRFY
  JSR CHRGET
  LDX #$57    ; ASSUME YES!
  CMP #'N
  BNE DOVFY
  LDX #$50
DOVFY
  STX WRCMD   ; SAVE THE WRITE COMMAND IN DOS
  RTS 
; 
ORDRV
  LDY UNNO
  ORA DRVDEF-1,Y
  STA DRVDEF-1,Y
  RTS 
; 
CLRHDS
  LDX #0
  TXA 
SETHDS
  LDY UNNO
  STA HDTAB-1,Y
  TXA 
  STA HDTAB+8-1,Y
  JMP DOFSIN
;