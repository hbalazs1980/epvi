; =====================================================================
;  aux code: two windows (:split).  Window 0 = rows 0..10 + status 11,
;  window 1 = rows 12..22 + status 23, row 24 = messages / command line.
;  The active window uses the live variables; the other one keeps its
;  buffer, top line and left column here and its cursor in a mark of
;  its buffer (MK_W0/MK_W1), so edits move it.
; =====================================================================

; A = window: wy, wrows, wst for it (one window: the whole screen)
win_geom:
        ld b,a
        ld hl,geo1
        ld a,(win_n)
        dec a
        jr z,.set
        ld hl,geo2a
        ld a,(win_vert)
        or a
        jr z,.h
        ld hl,geova
.h:     ld a,b
        or a
        jr z,.set
        ld de,6
        add hl,de
.set:   ld de,wy
        ld bc,3
        ldir
        ld de,wx
        ld c,3
        ldir
        ret
;          wy wrows wsr  wx ww vs_side
geo1:   db 0,TROWS,TROWS,0,COLS,0
geo2a:  db 0,11,11,0,COLS,0
geo2b:  db 12,11,23,0,COLS,0
geova:  db 0,TROWS-1,TROWS-1,0,COLS/2-1,1
geovb:  db 0,TROWS-1,TROWS-1,COLS/2,COLS/2,2

x_redraw:
        push af
        push bc
        push de
        push hl
        call wg_act
        call ensure_visible
        call x_vis_prep
        call render_text        ; (a key: it returns from x_redraw)
        call render_status
        ld a,(win_n)
        dec a
        jr z,.done
        ld a,(win_cur)
        call win_geom
        ld a,(wsr)          ; its status row
        ld b,a
        ld a,CM_STAT
        call win_status
        call other_render
.done:  jp redraw_abort

; A = mask, B = row: the window status line (name, [+], line,col)
win_status:
        ld (row_mask),a
        ld a,b
        ld (wst),a
        ld hl,linebuf
        ld de,linebuf+1
        ld bc,COLS-1
        ld (hl),' '
        ldir
        ld a,0xFF
        ld (row_curs),a
        call render_status.ruler2
        ld a,TROWS
        ld (wst),a
        ret

; window A -> HL = its w_buf entry, DE = its w_top entry, BC = w_left
w_ptrs: ld e,a
        ld d,0
        ld hl,w_buf
        add hl,de
        push hl
        ld hl,w_top
        add hl,de
        add hl,de
        push hl
        ld hl,w_left
        add hl,de
        add hl,de
        ld b,h
        ld c,l
        pop de
        pop hl
        ret

; the active window's state into its slot
win_save:
        ld a,(win_cur)
        call w_ptrs
        ld a,(cur_buf)
        ld (hl),a
        inc hl                  ; (w_alt: each window has its own
        inc hl                  ; alternate buffer, as in vim)
        ld a,(alt_buf)
        ld (hl),a
        ld hl,(top_line)
        ex de,hl
        ld (hl),e
        inc hl
        ld (hl),d
        ld hl,(leftcol)
        ld a,l
        ld (bc),a
        inc bc
        ld a,h
        ld (bc),a
        call cur_pos
        ld a,(win_cur)
        add a,MK_W0
        jp mark_set

; window A: its buffer, cursor, top line, left column become current
win_take:
        push af
        call w_ptrs
        push de
        push bc
        inc hl
        inc hl
        ld a,(hl)
        ld (alt_buf),a
        dec hl
        dec hl
        ld a,(hl)
        call buf_visit
        pop bc
        pop de
        ex de,hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld (top_line),de
        ld a,(bc)
        ld l,a
        inc bc
        ld a,(bc)
        ld h,a
        ld (leftcol),hl
        pop af
        add a,MK_W0
        call mark_get
        jr nc,.p
        ld hl,0
.p:     push hl
        call buf_len
        pop de
        or a
        sbc hl,de               ; past the end?
        ex de,hl
        jr nc,.go
        add hl,de
.go:    jp goto_pos

; draw the other window when it needs it (not while keys wait)
other_render:
        call key_ready
        ret nz
        ld a,(win_cur)
        xor 1
        ld (o_win),a
        ld a,(o_force)
        ld hl,dg_on             ; (diff: it scrolls along)
        or (hl)
        jr nz,.go
        ld a,(o_win)            ; same buffer, changed?
        call w_ptrs
        ld a,(cur_buf)
        cp (hl)
        ret nz
        call buf_len
        ld de,(o_len)
        or a
        sbc hl,de
        jr nz,.go
        ld hl,(ulp)
        ld de,(o_ulp)
        or a
        sbc hl,de
        ret z
.go:    xor a
        ld (o_force),a
        ld a,(vis_on)           ; no selection over there
        ld (o_vis),a
        xor a
        ld (vis_on),a
        call dg_wsave           ; the active window
        ld a,(o_win)
        call win_take
        ld a,(o_win)
        call win_geom
        ld a,1
        ld (r_nocur),a
        ld (no_abort),a
        call dg_osync
        call ensure_visible
        call render_text
        ld a,(wsr)
        ld b,a
        ld a,CM_TEXT
        call win_status
        xor a
        ld (r_nocur),a
        ld (no_abort),a
        ld (ev_lock),a
        ld a,(win_cur)          ; save it, back to the active window
        push af
        ld a,(o_win)
        ld (win_cur),a
        call win_save
        pop af
        ld (win_cur),a
        call win_take
        ld a,(o_vis)
        ld (vis_on),a
        call buf_len
        ld (o_len),hl
        ld hl,(ulp)
        ld (o_ulp),hl
        ld a,(win_cur)
        jp win_geom

; :sp [file]  :split  Ctrl-W s
x_vsplit:
        ld a,1
        jr x_sp1
x_split:
        ld a,(vert_f)           ; (:vertical: side by side)
x_sp1:  ld c,a
        ld a,(win_n)
        dec a
        jr z,.ok
        ld hl,m_e36
        jp set_msg
.ok:    ld a,c
        ld (win_vert),a
        xor a
        ld (win_cur),a
        call win_save           ; both windows show this view
        ld a,1
        ld (win_cur),a
        call win_save
        xor a
        ld (win_cur),a
        ld a,2
        ld (win_n),a
        ld a,1
        ld (no_ruler),a
        call force_redraw
        call get_arg_name
        ret z
        jp x_edit
; :new  Ctrl-W n
x_vnew: call x_vsplit
        jr x_wn1
x_wnew: call x_split
x_wn1:  ld a,(win_n)
        cp 2
        ret nz
        jp x_enew

; :diffsplit name  :diffthis  :diffoff  :diffupdate
x_dsplit:
        ld a,(seg_dx)           ; (128 KB: no diff, so no split either)
        or a
        call nz,x_split         ; (one above the other, as in vim)
x_dthis:
        ld ix,d_this
.j:     jp x_dx
x_doff: ld ix,d_off
        jr x_dthis.j
x_dupd: ld ix,d_upd
        jr x_dthis.j
; ]c  [c : the next / previous change
x_rbr:  xor a
        jr x_brk
x_lbr:  ld a,1
x_brk:  push af
        call get_key
        cp 'c'
        pop bc
        ret nz
        ld a,b
        ld ix,d_jump
        jr x_dthis.j

; Ctrl-W w / W / p / j / k: the other window
win_other:
        ld a,(win_n)
        dec a
        ret z
        call win_save
        ld a,(win_cur)
        xor 1
        ld (win_cur),a
        call win_take
        call set_want
        jp force_redraw
win_down:
        ld a,(win_cur)
        or a
        ret nz
        jr win_other
win_up: ld a,(win_cur)
        or a
        ret z
        jr win_other

; :close  Ctrl-W c : the active window goes (the other one stays)
x_close:
        ld a,(win_n)
        dec a
        jr nz,win_close
        ld hl,m_e444
        jp set_msg
win_close:
        ld a,(win_cur)
        xor 1
        call win_take
        call set_want
; :only  Ctrl-W o : the active window fills the screen
x_only: ld a,1
        ld (win_n),a
        xor a
        ld (win_cur),a
        ld (no_ruler),a
        call win_geom
        jp force_redraw

; Ctrl-W x
x_ctlw: call get_key
        ld c,a
        ld ix,xw_cw             ; (X3 first: h j k l t b x r H J K L ^ ...)
        call x2c
        ret c
        ld hl,cw_tab
        call tab_find+1         ; (C = the key)
        ret c
        jp (hl)
cw_tab: db 'w' : dw win_other
        db 0x17 : dw win_other
        db 'W' : dw win_other
        db 'p' : dw win_other
        db 'v' : dw x_vsplit0
        db 's' : dw x_split0
        db 'n' : dw x_wnew0
        db 'c' : dw x_close
        db 'o' : dw x_only
        db 'q' : dw x_wq0
        db 'j' : dw win_down    ; (no X: as before)
        db K_DOWN : dw win_down
        db 'k' : dw win_up
        db K_UP : dw win_up
        db 0
x_split0:
        call no_arg
        jp x_split
x_vsplit0:
        call no_arg
        jp x_vsplit
x_wnew0:
        call no_arg
        jp x_wnew
x_wq0:  call no_arg
        xor a
        ld (ex_bang),a
        jp x_quit
; an empty argument for the ex handlers called from keys
no_arg: ld hl,no_arg_z
        ld (ex_arg),hl
        ret
no_arg_z: db 0

; :bd / :bw: with two windows a window that shows the buffer closes
; first (vim; X3), then the old :bd
x_bdw:  ld ix,xw_bd
        call x2c
        ret c
        jp x_bd
; :bd: a window that showed the deleted buffer (A) shows the current one
win_fixbuf:
        ld c,a
        ld hl,w_buf
        ld b,2
.lp:    ld a,(hl)
        cp c
        jr nz,.n
        ld a,(cur_buf)
        ld (hl),a
.n:     inc hl
        djnz .lp
        ret
; Ctrl-O / Ctrl-I (TAB): back / forward in the jump list
x_cto:  jp jl_back
x_cti:  jp jl_fwd
x_sort: ld ix,s_sort
        jp x_dx
x_echo: ld hl,(ex_arg)           ; :echo text (for the shell)
        jp set_msg
x_deb:  scf                     ; :debug
        jr x_run.d
x_run:  or a
.d:     ld ix,h_run
        jp far3
