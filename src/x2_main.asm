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
        ld ix,x3_wrng
        jp far3

xw_feq: ld ix,x3_feq            ; f t F T: an accented letter for ALT
        jp far3
xw_ev:  ld ix,x3_ev             ; ensure_visible: a far jump
        jp far3
