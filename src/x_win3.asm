; =====================================================================
;  windows and buffers as in vim (1.24): :vertical, :sbuffer, :sbnext,
;  :sbprevious, :bfirst, :blast, :hide, Ctrl-W h j k l t b x r H J K L
;  ^, :bd closes the window of the buffer.  (X3, help segment, via far3)
; =====================================================================
; ex_word not in ex_tab nor in the X table: CF = done
xe2_cmd:
        ld hl,xe2_tab
.lk:    ld a,(hl)
        or a
        ret z                   ; (NC: E492)
        ld de,ex_word
        ld b,0
.cmp:   ld a,(de)
        or a
        jr z,.end
        cp (hl)
        jr nz,.nx
        inc hl
        inc de
        inc b
        jr .cmp
.end:   ld a,(hl)
        inc hl
        or a
        jr nz,.end
        ld a,b
        cp (hl)
        inc hl
        jr nc,.hit
        jr .nx2
.nx:    ld a,(hl)
        inc hl
        or a
        jr nz,.nx
        inc hl
.nx2:   inc hl
        inc hl
        jr .lk
.hit:   ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        call .j
        scf
        ret
.j:     jp (hl)
xe2_tab:
        db 'vertical',0,4 : dw dv_vert
        db 'sbuffer',0,2 : dw dv_sb
        db 'sbnext',0,3 : dw dv_sbn
        db 'sbprevious',0,3 : dw dv_sbp
        db 'sbNext',0,3 : dw dv_sbp
        db 'bNext',0,2 : dw dv_bp
        db 'bfirst',0,2 : dw dv_bf
        db 'brewind',0,2 : dw dv_bf
        db 'blast',0,2 : dw dv_bl
        db 'hide',0,3 : dw dv_hide
        db 0

; :vertical {cmd}: a split of cmd is side by side
dv_vert:
        ld a,1
        ld (vert_f),a
        ld hl,(ex_arg)
        ld ix,x_ex_go
        call far_a
        xor a
        ld (vert_f),a
        ret
; :sb [N]  :sbn  :sbp : a new window (above / left), then :b N, :bn, :bp
dv_sb:  ld ix,x_b
        jr dv_s
dv_sbn: ld ix,x_bn
        jr dv_s
dv_sbp: ld ix,x_bp
dv_s:   push ix
        ld hl,win_n
        call rd_aux
        dec a
        ld hl,(ex_arg)
        push hl
        push af
        ld ix,x_split0          ; (two windows already: E36)
        call far_a
        pop af
        pop hl
        ld (ex_arg),hl
        pop ix
        ret nz
        jp far_a
dv_bp:  ld ix,x_bp
        jp far_a
dv_hide:
        ld ix,x_close
        jp far_a
; :bfirst / :brewind  :blast
dv_bf:  xor a
        ld c,1
        jr dv_bfl
dv_bl:  ld a,NBUF-1
        ld c,NBUF-1
dv_bfl: ld b,NBUF
.lp:    push af
        push bc
        ld ix,bt_used           ; (Z: used)
        call far_a
        pop bc
        jr z,.go
        pop af
        add a,c
        and NBUF-1
        djnz .lp
        ret
.go:    pop af
        ld ix,buf_switch
        jp far_a

; Ctrl-W + a key that aux does not know (C)
dw_cw:  call .go                 ; (CF: done; NC: a key of aux, C kept)
        scf
        ret
.go:    ld a,c
        ld hl,dw_tab
.lp:    ld c,(hl)
        inc c
        dec c
        jr z,.no
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        cp c
        jr nz,.lp
        ex de,hl
        jp (hl)
.no:    pop hl                  ; (not this table: aux)
        ld c,a
        or a
        ret
dw_tab: db 'j' : dw dw_j
        db K_DOWN : dw dw_j
        db 0x0A : dw dw_j
        db 'k' : dw dw_k
        db K_UP : dw dw_k
        db 0x0B : dw dw_k
        db 'l' : dw dw_l
        db K_RIGHT : dw dw_l
        db 0x0C : dw dw_l
        db 'h' : dw dw_h
        db K_LEFT : dw dw_h
        db 0x08 : dw dw_h
        db 't' : dw dw_t
        db 0x14 : dw dw_t
        db 'b' : dw dw_b
        db 0x02 : dw dw_b
        db 'x' : dw dw_x
        db 0x18 : dw dw_x
        db 'r' : dw dw_r
        db 0x12 : dw dw_r
        db 'R' : dw dw_r
        db 'H' : dw dw_H
        db 'L' : dw dw_L
        db 'K' : dw dw_K
        db 'J' : dw dw_J
        db '^' : dw dw_hat
        db 0x1E : dw dw_hat
        db 'S' : dw dw_s
        db 0x13 : dw dw_s
        db 0x16 : dw dw_v
        db 0x0E : dw dw_n
        db 0x0F : dw dw_o
        db 0x11 : dw dw_q
        db 0
dw_s:   ld ix,x_split0
        jp far_a
dw_v:   ld ix,x_vsplit0
        jp far_a
dw_n:   ld ix,x_wnew0
        jp far_a
dw_o:   ld ix,x_only
        jp far_a
dw_q:   ld ix,x_wq0
        jp far_a
; j k only between windows one above the other, h l side by side
dw_j:   call dw_hv
        ret nz
dw_b:   ld ix,win_down
        jp far_a
dw_k:   call dw_hv
        ret nz
dw_t:   ld ix,win_up
        jp far_a
dw_l:   call dw_hv
        ret z
        jr dw_b
dw_h:   call dw_hv
        ret z
        jr dw_t
dw_hv:  ld hl,win_vert
        call rd_aux
        or a
        ret
; Ctrl-W ^ : a new window with the alternate buffer
dw_hat: ld ix,x_split0
        call far_a
        ld ix,x_alt
        jp far_a
; Ctrl-W x : the two windows change places, the cursor stays where it
; is (on the other one now).  Ctrl-W r : they change places, the cursor
; goes with its window
dw_x:   ld hl,win_cur
        call rd_aux
        ld b,a
        jr dw_sw
dw_r:   ld hl,win_cur
        call rd_aux
        xor 1
        ld b,a
dw_sw:  ld hl,win_n
        call rd_aux
        dec a
        ret z
        jr w_swap
; Ctrl-W H / L : side by side, this window on the left / right;
; K / J : one above the other, this window on the top / bottom
dw_H:   ld bc,0x0001
        jr dw_lay
dw_L:   ld bc,0x0101
        jr dw_lay
dw_K:   ld bc,0x0000
        jr dw_lay
dw_J:   ld bc,0x0100
dw_lay: ld hl,win_n
        call rd_aux
        dec a
        ret z
        ld a,c
        ld hl,win_vert
        call wr_aux
        ld hl,win_cur
        call rd_aux
        cp b
        jr nz,w_swap
        ld ix,force_redraw
        jp far_a
; the views of the two windows change places; B = the window that is
; active after it
w_swap: push bc
        ld ix,win_save
        call far_a
        xor a                   ; window 0 -> ws_*
        ld ix,win_take
        call far_a
        ld hl,cur_buf
        call rd_aux
        ld (ws_buf),a
        ld hl,(top_line)
        ld (ws_top),hl
        ld hl,(leftcol)
        ld (ws_lc),hl
        call cur_pos
        ld (ws_pos),hl
        ld a,1                  ; window 1 -> slot 0
        ld ix,win_take
        call far_a
        xor a
        ld hl,win_cur
        call wr_aux
        ld ix,win_save
        call far_a
        ld a,(ws_buf)           ; ws_* -> slot 1
        ld ix,buf_visit
        call far_a
        ld hl,(ws_top)
        ld (top_line),hl
        ld hl,(ws_lc)
        ld (leftcol),hl
        ld hl,(ws_pos)
        call goto_pos
        ld a,1
        ld hl,win_cur
        call wr_aux
        ld ix,win_save
        call far_a
        pop bc
        ld a,b
        ld hl,win_cur
        call wr_aux
        ld a,b
        ld ix,win_take
        call far_a
        call set_want
        ld a,(dg_on)            ; diff: the sides changed; it runs again
        or a                    ; before the next redraw (d_check)
        jr z,.nd
        ld hl,(w_buf)
        ld (dg_buf),hl
        ld hl,dg_sig
        ld b,8
.ff:    ld (hl),0xFF
        inc hl
        djnz .ff
.nd:    ld ix,force_redraw
        jp far_a
ws_buf: db 0
ws_top: dw 0
ws_lc:  dw 0
ws_pos: dw 0

; :bd [N] with two windows: CF = done; NC = the old :bd goes on (its
; number in ex_arg).  A window that shows the buffer closes (vim)
dw_bd:  ld hl,win_n
        call rd_aux
        cp 2
        jp nz,.no
        ld hl,cur_buf
        call rd_aux
        ld b,a
        ld hl,(ex_arg)
        ld a,(hl)
        cp '0'
        jr c,.s
        cp '9'+1
        jr nc,.s
        call parse_num
        ld a,h
        or a
        jp nz,.no
        ld a,l
        dec a
        cp NBUF
        jp nc,.no
        ld b,a
.s:     ld a,b
        ld (ws_buf),a
        ld a,(ex_bang)          ; changed and no !: the old :bd says E89
        or a
        jr nz,.ok
        ld a,b
        ld ix,buf_modq
        call far_a
        jp z,.no
.ok:    ld ix,win_save
        call far_a
        ld hl,win_cur
        call rd_aux
        ld e,a
        ld d,0
        ld hl,w_buf
        add hl,de
        ld a,(ws_buf)
        cp (hl)
        ld ix,x_close           ; this window shows it: it closes
        jr z,.cl
        ld a,e
        xor 1
        ld e,a
        ld hl,w_buf
        add hl,de
        ld a,(ws_buf)
        cp (hl)
        jr nz,.num
        ld ix,x_only            ; the other one shows it
.cl:    call far_a
.num:   ld a,(ws_buf)           ; ex_arg = its number
        inc a
        ld hl,argname
        cp 10
        jr c,.d1
        ld b,'0'-1
.t:     inc b
        sub 10
        jr nc,.t
        add a,10
        ld (hl),b
        inc hl
.d1:    add a,'0'
        ld (hl),a
        inc hl
        ld (hl),0
        ld hl,argname
        ld (ex_arg),hl
.no:    or a
        ret

; ensure_visible (X): the cursor line is far outside the window: it goes
; to the middle, as in vim (measured with vim 9.1, heights 12, 23, 24):
; below by more than (h+1)/2 lines: h/2 lines above it (more than h
; below: (h-1)/2); above by h/2-1 or more: (h-1)/2 above it.  The last
; line stays at the bottom.  Near jumps: the old way (edge of the window)
x3_ev:  ld a,(set_wrap)         ; (wrapped lines: rows are not lines)
        or a
        ret nz
        ld hl,wrows
        call rd_aux
        ld c,a                  ; C = h
        ld e,a
        ld d,0
        ld hl,(cur_line)
        ld a,(top_line)
        ld b,a
        ld a,l
        sub b
        ld l,a
        ld a,(top_line+1)
        ld b,a
        ld a,h
        sbc a,b
        ld h,a                  ; HL = cur - top
        jr c,.up
        or a
        sbc hl,de               ; HL = cur - top - h
        ret c                   ; (visible)
        inc hl                  ; lines below the window
        ld a,c
        inc a
        srl a                   ; (h+1)/2
        ld e,a
        push hl
        or a
        sbc hl,de
        pop hl
        ret c
        ret z                   ; near: the old way
        ld e,c
        or a
        sbc hl,de
        ld a,c
        jr c,.h2                ; at most h lines below: h/2
        jr z,.h2
        dec a
.h2:    srl a
        jr .set
.up:    ex de,hl                ; DE = cur - top (negative)
        ld hl,0
        or a
        sbc hl,de               ; HL = lines above the window
        ld a,c
        srl a
        dec a                   ; h/2 - 1
        ld e,a
        ld d,0
        or a
        sbc hl,de
        ret c                   ; near: the old way
        ld a,c
        dec a
        srl a                   ; (h-1)/2
.set:   ld e,a
        ld d,0
        ld hl,(cur_line)
        or a
        sbc hl,de
        jr nc,.t0
        ld hl,0
.t0:    push hl                 ; the last line at the bottom at most
        ld hl,(tot_lf)
        ld e,c
        dec e
        or a
        sbc hl,de               ; max top = last - (h-1)
        jr nc,.mx
        ld hl,0
.mx:    ex de,hl
        pop hl
        push hl
        or a
        sbc hl,de
        pop hl
        jr c,.ok
        ex de,hl
.ok:    ld (top_line),hl
        ret

; :N,Mw name (and :N,Mwq ...): only those lines (vim).  DE = the name
; (length byte first).  NC = not a range (the whole file as before);
; CF: Z = written (message), NZ = error (message)
x3_wrng:
        ld a,(ex_nr)
        or a
        ret z
        ld (wr_nm),de
        ld hl,(ex_l1)           ; 1,$ : the whole file
        ld a,h
        or l
        jr nz,.part
        ld hl,(ex_l2)
        ld de,(tot_lf)
        or a
        sbc hl,de
        ld de,(wr_nm)
        jr c,.part
        xor a                   ; (write_to: not a part)
        ld (ex_nr),a
        ret
.part:  ld hl,fname             ; the file itself: only with !
        or a
        sbc hl,de
        jr nz,.go
        ld a,(ex_bang)
        or a
        jr nz,.go
        ld hl,m_e140
        call set_msg
        or 1
        scf
        ret
.go:    call cur_pos
        push hl
        ld hl,(ex_l1)
        call goto_line
        call cur_pos
        ld (wr_p),hl
        ld hl,(ex_l2)
        call goto_line
        call line_end
        call cur_pos
        ld (wr_e),hl
        pop hl
        call goto_pos
        call sys_in             ; an old file of that name goes first
        ld a,CH_FILE
        ld de,(wr_nm)
        EXOS 1
        or a
        jr nz,.cl
        ld a,CH_FILE
        EXOS 4
        or a
        jr z,.cr
.cl:    ld a,CH_FILE
        EXOS 3
.cr:    ld a,CH_FILE
        ld de,(wr_nm)
        EXOS 2
        call sys_out
        or a
        jr z,.op
        ld c,a                  ; no such folder: make it? (as :w)
        ld de,(wr_nm)
        call x3_mk
        ld a,c
        jr z,.er2
        call sys_in
        jr .cl
.op:    ld hl,0
        ld (wr_bytes),hl
        ld de,iobuf
.lp:    ld hl,(wr_p)
        ld bc,(wr_e)
        or a
        sbc hl,bc
        jr z,.end
        add hl,bc
        push hl
        inc hl
        ld (wr_p),hl
        pop hl
        call char_at
        cp 0x80
        jr nc,.hi
        call wr_char
        jr nz,.err
        jr .lp
.hi:    ld c,a
        call x3_whi
        jr nz,.err
        jr .lp
.end:   ld a,LF                 ; (the last line's LF)
        call wr_char
        jr nz,.err
        call wr_flush
        jr nz,.err
        call file_close
        ld a,(EXH_E)            ; (a disk error EXDOS gave at the close)
        or a
        jr nz,.er2
        ld hl,(tot_lf)          ; "name" NL, NB written: write_to's
        push hl                 ; message, with the range's lines
        ld hl,(ex_l2)
        ld de,(ex_l1)
        or a
        sbc hl,de
        ld (tot_lf),hl
        ld de,(wr_nm)
        ld ix,wt_msg
        call far_a
        pop hl
        ld (tot_lf),hl
        xor a
        scf
        ret
.err:   push af
        call file_close
        pop af
.er2:   ld ix,show_error        ; (as pm_wr: run as aux)
        call far_a
        or 1
        scf
        ret
wr_nm:  dw 0
wr_p:   dw 0
wr_e:   dw 0
m_e140: db 'E140: Use ! to write partial buffer',0

; f t F T ; , with ALT + a vowel: the letter under the cursor is one of
; that vowel's accented letters (small or capital) -> CF
x3_feq: call cur_char
        or a
        ld hl,ut_cod
        ld bc,18
        cpir
        ret nz
        ld a,17
        sub c
        cp 9
        jr c,.l
        sub 9
.l:     ld e,a
        ld d,b
        ld hl,fq_t
        add hl,de
        ld a,(last_fch)
        cp (hl)
        scf
        ret z
        or a
        ret
fq_t:   db 0x81,0x85,0x89,0x8F,0x8F,0x8F,0x95,0x95,0x95

; ALT letters (xi_acc, X1): A = the letter.  In R mode a new one (D = FF)
; overwrites the character under the cursor (BS gives it back)
x3_ains:
        ld b,a
        ld a,(mode)
        cp 2
        jr nz,.i
        inc d
        call z,rs_ovr
.i:     ld a,b
        ld ix,ins_char
        jp far_a
