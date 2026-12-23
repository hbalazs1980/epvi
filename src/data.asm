; =====================================================================
;  texts
; =====================================================================
esc_pos:    db 27,'=',0x21,0x21
esc_scr:    db 27,'U',0x21,0x20+TROWS
seg_aux:    db 0
seg_yk:     db 0
fseg:       db 0            ; the code segment in page 3 (map_aux)
seg_hp:     db 0            ; registers, . and macro keys (seg_yk or its own)
ib_seg:     db 0
cur_p3:     db 0xFC
ts_m:       db 7            ; tabstop-1 (1 2 4 8 16)
sw_v:       db 8            ; shiftwidth
et_v:       db 0            ; expandtab
dk_open:    db 0            ; TAB disk names: the list file is open,
dk_n:       db 0            ;   names read from it,
dk_dl:      dw 0            ;   length of the word's dir part,
dk_w:       dw 0            ;   the word,
dk_dc:      db 0            ;   DEF_CHAN saved
dk_fn:      ds 64           ;   the list file's name (length first)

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
m_yankbig:  db 'E: Too much text for the register',0
m_full:     db 'E: Text buffer full',0
m_oldest:   db 'Already at oldest change',0
m_newest:   db 'Already at newest change',0
m_noreg:    db 'E353: Nothing in register',0
m_notcmd:   db 'E492: Not an editor command',0
m_nowrite:  db 'E37: No write since last change (add ! to override)',0
m_noname_e: db 'E32: No file name',0
m_err:      db 'E: ',0
m_badopt:   db 'E518: Unknown option',0
m_subst:    db ' substitutions',0
m_match:    db ' matches',0
m_notfound: db 'E486: Pattern not found: ',0
m_nopat:    db 'E35: No previous regular expression',0
m_wrapb:    db 'search hit BOTTOM, continuing at TOP',0
m_wrapt:    db 'search hit TOP, continuing at BOTTOM',0
m_noword:   db 'E348: No string under cursor',0

; the help page is copied to the aux segment at start; the variables
; overlay it afterwards

; messages of the aux code (moved here for room)
m_badrange: db 'E16: Invalid range',0
m_nomark:   db 'E20: Mark not set',0
m_nobuf:    db 'E: Too many buffers',0
m_noalt:    db 'E23: No alternate file',0
m_nobufn:   db 'E86: Buffer does not exist',0
m_e141:     db 'E141: No file name for a buffer',0
m_presskey: db 'Press a key to continue',0
