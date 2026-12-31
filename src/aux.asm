; code in the aux segment (page 3)
        INCLUDE "x_keys.asm"
        INCLUDE "x_vis.asm"
        INCLUDE "x_cmds.asm"
        INCLUDE "x_ex.asm"
        INCLUDE "x_buf.asm"
        INCLUDE "x_win.asm"
        INCLUDE "x_regs.asm"
        INCLUDE "x_more4.asm"
        INCLUDE "x_comp.asm"
        INCLUDE "x_draw.asm"
        INCLUDE "x_hl.asm"
        INCLUDE "x_grep.asm"
        INCLUDE "x_blk.asm"
        INCLUDE "x_tab.asm"
        INCLUDE "x_vars3.asm"
; messages
m_rec:      db 'recording',0
m_ga1:      db '>  ',0
m_ga2:      db ',  Hex ',0
m_lgrep:    db 'Live grep',0
m_lgbusy:   db '...',0
m_line:     db 'line ',0
m_more:     db '-- More --',0
m_orig:     db 'Back at original',0
m_mvself:   db 'E134: Cannot move a range of lines into itself',0
m_e89:      db 'E89: No write since last change (add ! to override)',0
m_e162:     db 'E162: No write since last change for buffer ',0
m_maclong:  db 'E: macro too long',0
m_nomem:    db 'E: No memory for a buffer',0
m_e36:      db 'E36: Not enough room',0
m_ept:      db 6,'EPTEST',0     ; (:eptest: EXOS 26 for the EPSUITE installer)
m_e444:     db 'E444: Cannot close last window',0
