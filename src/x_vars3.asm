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
