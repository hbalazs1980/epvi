; =====================================================================
;  variables (page 0, after the program; cleared at start)
; =====================================================================
vars_start:
; ---- per-buffer state: saved in the buffer's own header -------------
bufv_start:
gs:         dw 0
ge:         dw 0
tend:       dw 0
cur_line:   dw 0
tot_lf:     dw 0
top_line:   dw 0
leftcol:    dw 0
want_col:   dw 0
modified:   db 0
file_crlf:  db 0
seg_t:      ds 2            ; text segments (pages 1, 2; FF = none)
useg:       db 0            ; the undo log's own segment (0: in the text segments)
vbig:       db 0            ; big buffer: its text segments (3-4), else 0
wseg:       db 0            ; big buffer: the window (vsegs[wseg], vsegs[wseg+1])
vsegs:      ds 4            ; big buffer: the text segments (per buffer)
tbv:        dw 0            ; CPU address of text position 0 (mod 64K)
tendv:      dw 0            ; CPU address of the text end (tend: clamped)
hdr:        dw 0            ; header address (end of the last segment)
ub:         dw 0            ; undo log area ub..hdr
ue1:        dw 0            ; hdr-1, hdr-8, hdr-16, hdr-17
ue8:        dw 0
ue16:       dw 0
ue17:       dw 0
ulp:        dw 0
ulmax:      dw 0
last_ent:   dw 0
last_ok:    db 0
no_undo:    db 0
marks:      ds NMARK*2
jl_n:       db 0            ; (after marks) jump list entries,
jl_i:       db 0            ;   the current one
fname:      ds 64
bufv_end:
        INCLUDE "x_vars.asm"
vbase:      dw 0

top_phys:   dw 0
cur_row:    dw 0
cur_vcol:   dw 0
txt_w:      db 0
wx:         db 0            ; the window being drawn: first column,
ww:         db COLS         ;   width,
vs_side:    db 0            ;   1/2 = left/right half of a vertical split
vs_c:       db COLS/2       ; vertical split: first column of the right window
dg_on:      db 0            ; diff mode
dg_buf:     ds 2            ; its buffers (left, right)
dm_on:      db 0            ; the window being drawn is in diff mode
dm_side:    db 0            ;   its side (window 0 / 1)
dm_tf:      db 0            ;   filler rows above its top line
ev_lock:    db 0            ; ensure_visible keeps top_line, leftcol
dg_T:       dw 0            ; the active window: top line, left column,
dg_lc:      dw 0            ;   cursor line
dg_cl:      dw 0
dm_t:       ds TROWS        ; rows: 0 line 1 added 2 changed 3 filler
dm_p:       ds TROWS        ;   changed: the part to mark
dm_e:       ds TROWS
set_nu:     db 0
buf_full:   db 0
mode:       db 0
gl_t:       dw 0
gl_p:       dw 0
gv_t:       dw 0

KQ_SIZE     equ 16
kq_n:       db 0
kq_buf:     ds KQ_SIZE
; drawing
rp:         dw 0
rline:      dw 0
rrow:       db 0
r_eof:      db 0
rskip:      dw 0
disp_top:   dw 0
rowtab:     ds SROWS*2
r_gap:      db 0
r_cont:     db 0
r_cnt2:     db 0
brow:       db 0
baddr:      dw 0
bplane:     db 0
hrow:       db 0

; normal mode
count:      dw 0
nkey:       db 0
mkey:       db 0
mtype:      db 0
mfail:      db 0
keep_want:  db 0
op_mode:    db 0
op_key:     db 0
op_mkey:    db 0
gn_on:      db 0            ; :g + :normal running
nm_line:    dw 0            ; :normal: the line now
op_count:   dw 0
op_raw:     dw 0
op_start:   dw 0
op_end:     dw 0
ra:         dw 0
rb:         dw 0
r_ch:       db 0
w_cls:      db 0
w_line:     dw 0
last_fcmd:  db 0
last_fch:   db 0
fc_cmd:     db 0
fc_start:   dw 0
pm_this:    db 0
pm_other:   db 0
pm_depth:   dw 0
ind_dir:    db 0
ind_last:   dw 0
put_before: db 0
put_n:      dw 0
put_at:     dw 0
put_save:   dw 0
yank_len:   dw 0
yank_line:  db 0

; undo
log_off:    db 0
mark_pending: db 0
mark_pos:   dw 0
lg_ch:      db 0
lg_pos:     dw 0
bt_u:       ds NBUF         ; the buffers' undo log segments (0 = none)
grp_st:     dw 0
undo_lost:  db 0
ue_len:     dw 0
ue_pos:     dw 0
ue_data:    dw 0
ue_next:    dw 0
ib_src:     dw 0
ib_len:     dw 0
bt_x:       ds NBUF*2       ; big buffers: their first segments (0 = none)
vm_s:       dw 0
vm_d:       dw 0
vm_n:       dw 0
vm_k:       dw 0
mv_n:       dw 0
yt_d:       dw 0
yt_n:       dw 0
yt_p:       dw 0
tb_d:       dw 0
tb_i:       dw 0
tb_x:       dw 0
tb_n:       dw 0
fw_v:       dw 0
fw_e:       dw 0
fw_n:       dw 0
lg_rl:      dw 0
lg_cp:      dw 0
gl_n:       dw 0
gl_c:       dw 0
vp_v:       dw 0
vp_n:       dw 0
g_need:     dw 0
kb_l:       dw 0
kb_n:       dw 0
kb_p:       dw 0
lb_q:       dw 0
lb_c:       dw 0
lb_g:       dw 0
vb_n:       dw 0
vb_v:       dw 0
vb_p:       dw 0
vb_a:       dw 0

; command line / search / files
cmd_active: db 0
cmd_prompt: db 0
cmd_len:    db 0
cmd_buf:    ds COLS+2
argname:    ds 64
search_pat: ds 64
sub_rep:    ds 64
iobuf:      ds 256
g_pat:      ds 64           ; (moved from the aux variables)

        ALIGN 256               ; (E = column: render, hlsearch, selection)
linebuf:    ds COLS
row_mask:   db 0
row_curs:   db 0
sel_c0:     db 0
sel_c1:     db 0
hl_bits:    ds HLB          ; search match cells (hlsearch)
row_mask2:  db 0            ; colour of columns 40..79
msg_buf:    ds 100
; (moved from the aux variables)
no_abort:   db 0
fi_st:      db 0
fi_opened:  db 0
r_nocur:    db 0
o_force:    db 0
o_win:      db 0
o_vis:      db 0
o_len:      dw 0
o_ulp:      dw 0
w_buf:      ds 2
w_alt:      ds 2            ; (w_buf+2: the windows' alternate buffers)
w_top:      ds 4
w_left:     ds 4
reg_sel:    db 0            ; "x before the command (0 = none)
reg_hold:   db 0
unn:        db 0            ; "" = this register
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
rx_pe:      dw 0
rx_end:     dw 0
rx_max:     dw 0
rx_neg:     db 0
cp_on:      db 0
ind_n:      db 0            ; Visual > < count
ind_k:      db 0
ln_del:     db 0            ; deleting whole lines (marks)
seg_dx:     db 0
seg_x:      db 0            ; the X segment (0: none)
seg_x2:     db 0            ; the second X segment
nfold:      db 0            ; folds (all buffers)            ; diff + sort code (0: none)
sub_pe:     dw 0xFFFF       ; :s///g: no empty match here (after a match)
sub_pat:    ds 64           ; (after linebuf: room before the stack)
ex_word:    ds 11
dot_num:    ds 8            ; (page 0: replayed from here)
dg_sig:     ds 8            ; diff: undo pointer and length at the last run
vert_f:     db 0            ; :vertical: the next split is side by side
s_len:      dw 0
s_start:    dw 0
s_p:        dw 0
s_wrap:     db 0
s_cnt:      dw 0
sub_g:      db 0
sub_n:      dw 0
sub_end:    dw 0
sub_last:   dw 0
rep_len:    db 0
fi_name:    dw 0
fi_start:   dw 0
ld_bytes:   dw 0
wr_bytes:   dw 0
ex_bang:    db 0            ; (these six: room for code before the ALIGN)
ex_arg:     dw 0
pat_len:    db 0
search_dir: db 0
s_dir:      db 0
bigword:    db 0
vars_end:
