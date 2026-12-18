; =====================================================================
;  texts
; =====================================================================
esc_pos:    db 27,'=',0x21,0x21
esc_scr:    db 27,'U',0x21,0x20+TROWS
seg_list:   ds 3
seg_n:      db 0
seg_tmp:    dw 0
seg_t:      ds 2            ; text segments (pages 1, 2)
seg_aux:    db 0
tend:       dw 0
cur_p3:     db 0xFC

m_welcome:  db 'EPVI - vim-like editor for Enterprise 128.  :help for keys',0
m_insert:   db '-- INSERT --',0
m_replace:  db '-- REPLACE --',0
m_noname:   db '[No Name]',0
m_plus:     db ' [+]',0
m_modif:    db ' [Modified]',0
m_lines:    db ' lines, ',0
m_chars:    db ' characters',0
m_linesw:   db 'L, ',0
m_byteswr:  db 'B written',0
m_dos:      db ' [dos]',0
m_newfile:  db '[New file]',0
m_yankbig:  db 'Too much text for the register (6 KB)',0
m_full:     db 'E: Text buffer full',0
m_oldest:   db 'Already at oldest change',0
m_newest:   db 'Already at newest change',0
m_noreg:    db 'E353: Nothing in register',0
m_notcmd:   db 'E492: Not an editor command',0
m_nowrite:  db 'E37: No write since last change (add ! to override)',0
m_noname_e: db 'E32: No file name',0
m_err:      db 'E: ',0
m_badopt:   db 'E518: Unknown option (nu / nonu)',0
m_subst:    db ' substitutions',0
m_notfound: db 'E486: Pattern not found: ',0
m_nopat:    db 'E35: No previous regular expression',0
m_wrapb:    db 'search hit BOTTOM, continuing at TOP',0
m_wrapt:    db 'search hit TOP, continuing at BOTTOM',0
m_noword:   db 'E348: No string under cursor',0

; the help page is copied to the aux segment at start; the variables
; overlay it afterwards
