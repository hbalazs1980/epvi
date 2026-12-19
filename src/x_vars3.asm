; aux variables: big buffers (part of the aux image)
g_pat:      ds 64
g_cbuf:     ds COLS+2
sub_pat:    ds 64
sub_m:      ds 128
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
win_vert:   db 0            ; 1 = side by side (:vsplit)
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
reg_sel:    db 0            ; "x before the command (0 = none)
reg_hold:   db 0
unn:        db 0            ; "" = this register
heap_end:   dw YANK_B
r_off:      ds NREG*2
r_len:      ds NREG*2
r_ln:       ds NREG
rg_tgt:     db 0
rg_app:     db 0
rg_old:     dw 0
rg_start:   dw 0
rd_off:     dw 0
rd_len:     dw 0
yk_dst:     dw 0
yk_src:     dw 0
rl_i:       db 0
rl_key:     db 0
m_len:      dw 0            ; length of the last match
sub_ml:     db 0
rx_pe:      dw 0
rx_end:     dw 0
rx_max:     dw 0
rx_neg:     db 0
cp_on:      db 0
cp_dir:     db 0
cp_n:       db 0            ; characters inserted by the last press
cp_ln:      db 0
cp_cn:      db 0
cp_plen:    db 0
cp_start:   dw 0
cp_pos:     dw 0
cp_end:     dw 0
cp_len:     dw 0
cp_pre:     ds 32
cp_cand:    ds 40
cp_last:    ds 40
rs_len:     dw 0
rs_src:     dw 0
set_hls:    db 1            ; :set hlsearch (on by default, like neovim)
hl_off:     db 0            ; :noh
hl_n:       db 0
hl_any:     db 0
hl_max:     db 0
hl_on:      db 0
hl_cb:      dw 0
hl_lit:     db 0
hl_atg:     db 0
hl_cap:     db 0
hl_pp:      dw 0
hl_k:       db 0
hl_nx:      dw 0xFFFF
hl_ip:      dw 0
hl_r:       ds 4*HL_MAX
lg_n:       db 0
lg_sel:     db 0
lg_top:     db 0
lg_done:    db 0
lg_slot:    db 0
lg_new:     db 0
lg_orig:    db 0
lg_spl:     db 0
lg_sw:      db 0
lg_ic:      db 0
lg_scs:     db 0
lg_col:     db 0
lg_len:     db 0
lg_rp:      dw 0
lg_line:    dw 0
lg_p:       dw 0
lg_t1:      dw 0
lg_t2:      dw 0
lg_k:       db 0
bk_c0:      dw 0
bk_c1:      dw 0
bk_l0:      dw 0
bk_l1:      dw 0
bk_ln:      dw 0
bk_a:       dw 0
bk_b:       dw 0
bk_tot:     dw 0
bk_dst:     dw 0
bk_fn:      dw 0
bk_s0:      db 0
bk_s1:      db 0
bk_sh:      db 0
bk_pad:     db 0
bk_n:       db 0
ev_n:       db 0
tc_end:     db 0xFF
tc_ws:      db 0
tc_pl:      db 0
tc_i:       db 0
tc_wrap:    db 0
sk_lim:     dw 0
sk_p:       dw 0
sk_n:       dw 0
sk_a:       dw 0
ins_st:     dw 0
nm_line:    dw 0
hl_emp:     db 0
