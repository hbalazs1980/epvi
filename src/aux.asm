; code in the aux segment (page 3)
        INCLUDE "x_keys.asm"
        INCLUDE "x_vis.asm"
        INCLUDE "x_cmds.asm"
        INCLUDE "x_ex.asm"
        INCLUDE "x_buf.asm"
        INCLUDE "x_win.asm"
        INCLUDE "x_regs.asm"
        INCLUDE "x_rx.asm"
        INCLUDE "x_comp.asm"
        INCLUDE "x_draw.asm"
        INCLUDE "x_hl.asm"
        INCLUDE "x_grep.asm"
        INCLUDE "x_blk.asm"
        INCLUDE "x_tab.asm"
        INCLUDE "x_vars3.asm"
; messages
m_rec:      db 'recording',0
m_maclong:  db 'E: macro too long / registers full',0
m_badrange: db 'E16: Invalid range',0
m_nomark:   db 'E20: Mark not set',0
m_mvself:   db 'E134: Cannot move a range of lines into itself',0
m_ga1:      db '>  ',0
m_ga2:      db ',  Hex ',0
m_nobuf:    db 'E: Too many buffers',0
m_nomem:    db 'E: No memory for a new buffer',0
m_noalt:    db 'E23: No alternate file',0
m_lgrep:    db 'Live grep',0
m_lgbusy:   db '...',0
m_nobufn:   db 'E86: Buffer does not exist',0
m_e89:      db 'E89: No write since last change for this buffer (add ! to override)',0
m_e162:     db 'E162: No write since last change for buffer ',0
m_e141:     db 'E141: No file name for a buffer',0
m_line:     db 'line ',0
m_e36:      db 'E36: Not enough room (2 windows at most)',0
m_e444:     db 'E444: Cannot close last window',0
m_presskey: db 'Press a key to continue',0
m_more:     db '-- More --',0
m_orig:     db 'Back at original',0
