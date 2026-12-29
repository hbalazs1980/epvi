; =====================================================================
;  the second X segment (big machines): read from EPVI.COM after the
;  first one, into page 2 at start (x_load), run in page 3 via fx2
; =====================================================================
        INCLUDE "x_tree.asm"
        INCLUDE "x_khelp.asm"
        INCLUDE "x_blit.asm"
        INCLUDE "x_sfast.asm"
        INCLUDE "x_utf.asm"
