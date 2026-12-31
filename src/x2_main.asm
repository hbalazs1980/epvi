; =====================================================================
;  the second X segment (big machines): read from EPVI.COM after the
;  first one, into page 2 at start (x_load), run in page 3 via fx2
; =====================================================================
        INCLUDE "x_tree.asm"
        INCLUDE "x_khelp.asm"
        INCLUDE "x_blit.asm"
        INCLUDE "x_sfast.asm"
; the UTF-8 code and the fast file loops are in X3 (help segment)
xf_rd:  ld ix,x3_rd
        jp far3
xw_t1:  ld ix,x3_wbig
        jp far3
xw_t2:  ld ix,x3_wsm
        jp far3
xw_mk:  ld ix,x3_mk
        jp far3
xw_cw:  ld ix,dw_cw             ; Ctrl-W + a key that aux does not know
        jp far3
xw_bd:  ld ix,dw_bd             ; :bd with two windows
        jp far3
xw_wr:  push de                  ; write_to (DE = name): a file in parts,
        ld ix,pm_wr             ; then a range of lines
        call x1c
        pop de
        ret c
        xor a
        ld (EXH_E),a            ; (no disk error yet)
        push de
        ld ix,x3_wrng
        call far3
        pop de
        ret c
        push de                 ; the whole file: as write_to, but a disk
        call file_write         ; error that EXDOS gave only at the close
        pop de                  ; (write protected) is not lost
        or a
        call nz,w_mk            ; (no such folder: make it?)
        jr nz,.er
        ld a,(EXH_E)
        or a
        jr nz,.dk
        ld ix,wt_msg            ; "name" NL, NB written (Z)
        call far_a
        scf
        ret
.dk:    ld hl,modified          ; not saved
        ld (hl),1
.er:    ld ix,show_error        ; (NZ, CF)
        call far_a
        or 1
        scf
        ret

; EXDOS asks what to do with a disk error (write protected, no disk) on
; its own screen, which is not seen behind EPVI's: EPVI would seem to
; hang.  While EPVI runs, a handler under the stack in page 0 gives up
; at once (the EXOS call ends with an error) and keeps the error code.
EXH     equ 0x3F78
EXH_E   equ EXH+7
xw_exi: ld hl,xe_s              ; at start (rc_open): EXOS 26 "EXDOS" FD
        ld de,iobuf             ; gives the address of its variables
        ld bc,7
        ldir
        ld de,iobuf
        ld bc,0
        call sys_in
        EXOS 26
        call sys_out
        or a
        ret nz
        ld a,d
        cp 0x80
        ret c
        cp 0xBF
        ret nc
        ld (xe_iy),de
        ld hl,xe_h
        ld de,EXH
        ld bc,8
        ldir
        in a,(0xB0)             ; (the handler's segment: page 0's)
        jr xe_set
xw_exr: xor a                   ; at the exit: EXDOS asks again
xe_set: ld hl,(xe_iy)
        inc h
        dec h
        ret z
        ld de,-0x3A
        add hl,de
        ld c,a
        in a,(0xB2)
        push af
        ld a,0xFF
        out (0xB2),a
        ld (hl),c
        inc hl
        ld (hl),low EXH
        inc hl
        ld (hl),high EXH
        pop af
        out (0xB2),a
        ret
xe_h:   ld a,b                  ; (copied to EXH: B = the error)
        ld (EXH_E),a
        ld a,1                  ; give up
        ret
        db 0
xe_s:   db 6,'EXDOS',0xFD
xe_iy:  dw 0
xw_quit:                        ; the exit (xx_quit)
        call xw_exr
        ld ix,xs_quit
        jp x1c
xw_feq: ld ix,x3_feq            ; f t F T: an accented letter for ALT
        jp far3
xw_ev:  ld ix,x3_ev             ; ensure_visible: a far jump
        jp far3
