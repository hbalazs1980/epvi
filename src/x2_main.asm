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
xw_hi:  ld ix,x3_whi
        jp far3
xw_t1:  ld ix,x3_wbig
        jp far3
xw_t2:  ld ix,x3_wsm
        jp far3
