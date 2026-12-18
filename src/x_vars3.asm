; aux variables: big buffers (part of the aux image)
g_pat:      ds 64
g_cbuf:     ds COLS+2
sub_pat:    ds 64
sub_m:      ds 64
last_ex:    ds COLS+2
pool_n:     db 0            ; free segments we own
pool:       ds POOLMAX
bt_s:       ds NBUF*2       ; buffers: their segments (0 = free slot)
cur_buf:    db 0
alt_buf:    db 0
new_slot:   db 0
shr_back:   db 0
bd_slot:    db 0
wa_back:    db 0
wa_err:     db 0
o_ub:       dw 0
o_tend:     dw 0
win_n:      db 1            ; windows on the screen
win_cur:    db 0            ; the active one
wy:         db 0            ; the window being drawn: first row,
wrows:      db TROWS        ;   text rows,
wsr:        db TROWS        ;   status row
wst:        db TROWS        ; render_status draws on this row
no_ruler:   db 0
no_abort:   db 0
r_nocur:    db 0
o_force:    db 0
o_win:      db 0
o_vis:      db 0
o_len:      dw 0
o_ulp:      dw 0
w_buf:      ds 2
w_top:      ds 4
w_left:     ds 4
