; =====================================================================
;  EPVI - vim-szeru szovegszerkeszto Enterprise 128-ra
;  Z80 assembly, sjasmplus.  EXOS type-5 (.COM) program.
; =====================================================================
        DEVICE NOSLOT64K

        MACRO EXOS fn
            rst 0x30
            db fn
        ENDM

; ---- channels / screen ----------------------------------------------
CH_VID      equ 1
CH_KBD      equ 2
CH_FILE     equ 3
CH_RC       equ 4           ; EPVI.RC at start
CH_DIR      equ 5           ; disk names (TAB)
SROWS       equ 25          ; rows on the video page
TROWS       equ 24          ; text rows (the last row is the status line)
COLS        equ 80
ROWB        equ 9*COLS      ; bytes of one character row in the bitmap

TB          equ 0x4000      ; text buffer start (pages 1-2)
HLB         equ COLS/8      ; hlsearch bitmap bytes per row
SHW         equ COLS+5+HLB  ; shadow row: chars, mask, cursor, selection, matches, mask2
WIN         equ 0xC000      ; page 3 window (video / aux segment)
AUX3        equ 0xC000      ; the diff + sort code (own segment, page 3)
; the 2nd segment (help, yank): after the help text come
; the screen data (read in page 3 while drawing; the video is in page 2)
font        equ (aux2_end+0xFF) & 0xFF00    ; 9 planes of 256 glyphs
shadow      equ font+0x900  ; what each screen row shows now
YANK_B      equ shadow+SROWS*SHW    ; registers (also the macros)
YANK_E      equ 0xFC00
DOT_T       equ 0xFC00      ; keys of the command being recorded (256)
DOT_B       equ 0xFD00      ; keys of the last change (256)
MAC_T       equ 0xFE00      ; macro being recorded (256)
NRM_B       equ 0xFF00      ; the keys of :normal (128)
UNDO1       equ 0x0C00      ; undo log of a 1 / 2 segment buffer
UNDO2       equ 0x1800
POOLMAX     equ 128
NBUF        equ 32

; ---- key codes (EXOS keyboard) ---------------------------------------
K_UP        equ 0xB0
K_DOWN      equ 0xB4
K_LEFT      equ 0xB8
K_RIGHT     equ 0xBC
K_DEL       equ 0xA0
K_ERASE     equ 0xA4
K_INS       equ 0xA8
K_ESC       equ 0x1B
K_ENTER     equ 0x0D
K_TAB       equ 0x09

LF          equ 10

        ORG 0x00F0
        db 0,5
        dw com_end-0x0100
        ds 12,0

        INCLUDE "sys.asm"
        INCLUDE "draw.asm"
        INCLUDE "buf.asm"
        INCLUDE "undo.asm"
        INCLUDE "normal.asm"
        INCLUDE "motion.asm"
        INCLUDE "ex.asm"
        INCLUDE "file.asm"
        INCLUDE "p0x.asm"
        INCLUDE "vbuf.asm"
        INCLUDE "p0d.asm"
        INCLUDE "p0t.asm"
        INCLUDE "data.asm"
prog_end:
        ; the aux segment image: loaded by EXOS into page 1, then the
        ; segment is moved to page 3 (code runs at 0xC000)
        ORG 0x4000
        DISP 0xC000
aux_start:
        db "EPVI-AUX"           ; start-up finds the segment by this
        INCLUDE "aux.asm"
aux_img_end:
        IF $ < 0x10000
        BLOCK 0x10000-$,0       ; the image fills its segment
        ENDIF
        ENT
        ; the second segment (page 2 at load): help pages, yank register
        ORG 0x8000
        DISP 0xC000
aux2_start:
        INCLUDE "help.asm"
        INCLUDE "x_extab.asm"
        INCLUDE "x_more3.asm"
        INCLUDE "x_rx.asm"
        INCLUDE "x_mot.asm"
aux2_end:
        ENT
        ; the diff + sort code: after the help segment's data in the file,
        ; copied at start to a segment of its own (big machines, seg_dx)
a3_load     equ 0x8000+aux2_end-0xC000
        ORG a3_load
        DISP AUX3
aux3_start:
        INCLUDE "x_diff.asm"
        INCLUDE "x_sort.asm"
        INCLUDE "x_dx2.asm"
        INCLUDE "x_fold.asm"
aux3_end:
        ENT
A3N         equ aux3_end-aux3_start
        ; one-time start-up code: in the help segment after the diff code
        ; image (that memory is the yank area later)
        ORG a3_load+A3N
        DISP aux2_end+A3N
init_start:
        INCLUDE "x_init.asm"
init_end:
        INCLUDE "x_ascgl.inc"
        ENT
        ASSERT init_start >= YANK_B
        ASSERT init_end <= DOT_B        ; (no keys are recorded before it ends)
        ASSERT asc_end <= DOT_B
        ; the first code that runs (from start, in page 1: the last loaded
        ; segment; the memory is reused later): EXOS 2.0 leaves the
        ; interrupts off after the start guard (EPDIAG 1.2.5: IRQ_ENABLE
        ; is EXOS variable 0; 0 -> 14h, then the video interrupt again)
        ORG a3_load+A3N+asc_end-init_start
pre_start:
        ld sp,0x4000
        ld bc,0x0000
        EXOS 16
        ld a,d
        or a
        jr nz,.ok
        ld bc,0x0100
        ld d,0x14
        EXOS 16
        ld a,0x3C
        out (0xB4),a
        ld a,0x14
        out (0xB4),a
.ok:    in a,(0xB3)             ; EXOS 2.0 has no USER_ISR (2.1-2.4 call it
        ld b,a                  ; at C4CFh of ROM segment 0: ld hl,(BFEDh))
        xor a
        out (0xB3),a
        ld hl,(0xC4CF)
        ld a,(0xC4D1)
        ld c,a
        ld a,b
        out (0xB3),a
        ld de,0xED2A
        or a
        sbc hl,de
        jr nz,.x20
        ld a,c
        cp 0xBF
        jr z,.go
.x20:   ld hl,tick              ; (BFEDh is something else there)
        ld (isr_adr),hl
        ld hl,0
        ld (poll_tj),hl
.go:    ld de,xe_s-0x4000       ; EXDOS asks what to do with a disk error
        ld bc,0                 ; (write protected, no disk) on its own
        EXOS 26                 ; screen, unseen behind EPVI's: EPVI would
        ld hl,EXH_E             ; seem to hang.  DE = its variables
        or a
        jr nz,.ne
        ld a,d
        cp 0x80
        jr c,.ne
        cp 0xBF
        jr nc,.ne
        ld hl,-0x3A             ; its flag byte, then the handler's address
        add hl,de               ; (used once the flag is set: xe_set)
        ld (xe_fl-0x4000),hl
        push hl
        in a,(0xB2)
        push af
        ld a,0xFF
        out (0xB2),a
        inc hl
        ld (hl),low EXH
        inc hl
        ld (hl),high EXH
        pop af
        out (0xB2),a
        pop hl
.ne:    ld (xe_rf+1-0x4000),hl  ; (none: the exit writes a harmless byte)
        ld hl,xe_t-0x4000       ; the handler etc. under the stack
        ld de,EXH
        ld bc,xe_n
        ldir
        jp start.go
; copied to EXH (page 0, under the stack)
xe_t:   ld a,b                  ; EXH: EXDOS's question (B = the error):
        ld (EXH_E),a            ; give up at once, keep the error
        ld a,1
        ret
        db 0                    ; EXH_E
        call file_close         ; EXH_C: file_write's end: NZ = a disk
        ld a,(EXH_E)            ; error at the close (file_write clears it
        or a                    ; first)
        ret
        in a,(0xB2)             ; EXH_X: the exit (quit_editor): EXDOS
        push af                 ; asks again
        ld a,0xFF
        out (0xB2),a
        xor a
xe_rf:  ld (EXH_E),a            ; (patched: EXDOS's flag byte)
        pop af
        out (0xB2),a
        ld ix,xx_quit
        jp farDx
xe_n    equ $-xe_t
        ASSERT xe_n == 37
; from rc_open (help segment in page 3: +0x4000), after the start's
; error exits: EXDOS's questions come to EXH now
xe_set: ld hl,(xe_fl+0x4000)
        ld a,h
        or a
        ret z
        in a,(0xB2)
        push af
        ld a,0xFF
        out (0xB2),a
        in a,(0xB0)             ; (the handler's segment: page 0's)
        ld (hl),a
        pop af
        out (0xB2),a
        ret
xe_fl:  dw 0
xe_s:   db 6,'EXDOS',0xFD
com_end:
dtx         equ aux3_end                ; NP x (startA, endA, startB, endB)
d_lb        equ iobuf                   ; a B line (256)
d_h         equ dtx+NP*4                ; hunks: a0, an, b0, bn, pair index
NH          equ (FT-d_h)/10
        ASSERT NH >= 60
        ASSERT com_end <= 0xC000      ; (EXOS: data 0x0100..0xBFFF)
        ASSERT YANK_E-YANK_B >= 0xE00
        ASSERT bufv_end-bufv_start <= 0x100
        SAVEBIN "../build/epvi.com",0x00F0,com_end-0x00F0

; the X segment (big machines): code read from the end of EPVI.COM at
; start into a segment of its own (x_load), run in page 3
        ORG 0xC000
x_img:
        INCLUDE "x_main.asm"
x_img_end:
        ASSERT x_img_end <= 0x10000
        BLOCK 0x10000-$,0               ; (the second one starts in page 2)
        SAVEBIN "../build/epvi_x.bin",0xC000,0x4000
        ORG 0xC000
x2_img:
        INCLUDE "x2_main.asm"
x2_img_end:
        ASSERT x2_img_end <= 0x10000
        SAVEBIN "../build/epvi_x2.bin",0xC000,x2_img_end-x2_img
X_N         equ 0x4000+x2_img_end-x2_img
; the third part (big machines): code read after the second one into
; the help segment's yank area (a big machine keeps the registers in a
; segment of their own), run in page 3 via far3
        ORG YANK_B
x3_img:
        INCLUDE "x3_main.asm"
x3_img_end:
        ASSERT x3_img_end <= init_start  ; (read while the init code runs)
        SAVEBIN "../build/epvi_x3.bin",x3_img,x3_img_end-x3_img
X3_N        equ x3_img_end-x3_img
EXH         equ 0x3F7C                  ; EXDOS error handler (xe_t)
EXH_E       equ EXH+7
EXH_C       equ EXH+8
EXH_X       equ EXH+16
GUARD_N     equ 171                     ; tools/guard.bin in front (build.sh)
X_OFF       equ com_end-0x00F0+GUARD_N  ; its place in the file
        ORG prog_end
        INCLUDE "vars.asm"
        ASSERT vars_end <= EXH         ; (then EXH; the stack: 95 bytes, at most ~72 used)
