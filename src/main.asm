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
WIN         equ 0xC000      ; page 3 window (video / aux segment)
UNDO_B      equ 0xC000      ; undo log in the aux segment
UNDO_E      equ 0xE000
YANK_B      equ 0xE000      ; yank register in the aux segment
YANK_E      equ 0xF800
HELP_B      equ 0xF800      ; help page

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
        dw prog_end-0x0100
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
        ASSERT help_end-help_text <= 0x800
        ; save before the variables: their ds would overwrite the help text
        SAVEBIN "../build/epvi.com",0x00F0,prog_end-0x00F0
        ORG ovl_start
        INCLUDE "vars.asm"
        ASSERT vars_end <= 0x3F00
