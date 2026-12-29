; =====================================================================
;  the X segment: code for machines with 256 KB or more, loaded from the
;  end of EPVI.COM at start (x_load).  Called from the diff segment
;  (dx_x) or through it (farDx + a stub there); its routines may call
;  page 0, the aux code only through far_a, the help code through far3.
; =====================================================================
x_magic:
        INCLUDE "verstr.inc"            ; must equal page 0's m_ver
        INCLUDE "x_syn.asm"
        INCLUDE "syn.inc"
        INCLUDE "x_excmd.asm"
        INCLUDE "x_lab.asm"
        INCLUDE "x_qf.asm"
        INCLUDE "x_bas.asm"
        INCLUDE "x_swap.asm"
        INCLUDE "x_vdot.asm"
        INCLUDE "x_rxb.asm"
        INCLUDE "x_part.asm"
        INCLUDE "x_rrow.asm"
        INCLUDE "x_dm.asm"
sy_pb:  ds 52                           ; 26 pointers: BASIC words by first letter
sy_pa:  ds 52                           ; and the assembler words
sy_pc:  ds 52                           ; C
sy_ps:  ds 52                           ; shell scripts
        INCLUDE "x_joy.asm"
