; code in the aux segment (page 3)
        INCLUDE "x_keys.asm"
        INCLUDE "x_vis.asm"
        INCLUDE "x_cmds.asm"
        INCLUDE "x_ex.asm"
        INCLUDE "x_buf.asm"
        INCLUDE "x_vars3.asm"
; messages
m_rec:      db 'recording',0
m_maclong:  db 'E: macro too long / registers full',0
m_badrange: db 'E16: Invalid range',0
m_nomark:   db 'E20: Mark not set',0
m_mvself:   db 'E134: Cannot move a range of lines into itself',0
m_ga1:      db '>  ',0
m_ga2:      db ',  Hex ',0
