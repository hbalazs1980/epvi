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
SROWS       equ 25          ; rows on the video page
TROWS       equ 24          ; text rows (the last row is the status line)
COLS        equ 80
ROWB        equ 9*COLS      ; bytes of one character row in the bitmap

TB          equ 0x4000      ; text buffer start (pages 1-2)
SHW         equ COLS+4      ; shadow row: chars, mask, cursor, selection
WIN         equ 0xC000      ; page 3 window (video / aux segment)
; aux segment (page 3): code + help image, then buffers
AUXF        equ (aux_img_end+0xFF) & 0xFF00
DOT_T       equ AUXF        ; keys of the command being recorded (256)
DOT_B       equ AUXF+0x100  ; keys of the last change (256)
MAC_T       equ AUXF+0x200  ; macro being recorded (256)
MAC_B       equ AUXF+0x300  ; macro registers (512)
MAC_E       equ AUXF+0x500
YANK_B      equ AUXF+0x500  ; yank register
YANK_E      equ 0xFFF0
UNDO1       equ 0x0C00      ; undo log of a 1 / 2 segment buffer
UNDO2       equ 0x1800
POOLMAX     equ 64
NBUF        equ 8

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
        INCLUDE "data.asm"
prog_end:
        ; the aux segment image: loaded by EXOS into page 1, then the
        ; segment is moved to page 3 (code runs at 0xC000)
        ORG 0x4000
        DISP 0xC000
aux_start:
        INCLUDE "aux.asm"
        INCLUDE "help.asm"
aux_img_end:
        ENT
com_end     equ 0x4000+aux_img_end-0xC000
        ASSERT YANK_E-YANK_B >= 0x1000
        ASSERT bufv_end-bufv_start <= 0x100
        SAVEBIN "../build/epvi.com",0x00F0,com_end-0x00F0
        ORG prog_end
        INCLUDE "vars.asm"
        ASSERT vars_end <= 0x3F00
