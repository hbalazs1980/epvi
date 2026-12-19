; =====================================================================
;  aux code: blockwise visual mode (Ctrl-V)
;  d x y c s I A r on the block; p / P put a block register as a block.
; =====================================================================

x_ctlv: ld a,3
        jp vis_go

; the keys of block mode (others act on the whole lines)
blk_tab:
        db 'd' : dw bk_d
        db 'x' : dw bk_d
        db K_DEL : dw bk_d
        db 'y' : dw bk_y
        db 'c' : dw bk_c
        db 's' : dw bk_c
        db 'I' : dw bk_I
        db 'A' : dw bk_A
        db 'r' : dw bk_r
        db 0

; HL = position -> HL = its display column
vcol_at:
        push hl
        call pos_bol
        pop de
        ld bc,0
.lp:    push hl
        or a
        sbc hl,de
        pop hl
        jr nc,.e
        push hl
        push de
        call char_at
        pop de
        pop hl
        inc hl
        inc bc
        cp K_TAB
        jr nz,.lp
        dec bc
        ld a,(ts_m)
        or c
        ld c,a
        inc bc
        jr .lp
.e:     ld h,b
        ld l,c
        ret

; HL, DE -> HL = the smaller, DE = the larger
sort_hd:
        push hl
        or a
        sbc hl,de
        pop hl
        ret c
        ex de,hl
        ret

; the corners: bk_c0..bk_c1 columns; HL = first, DE = last position
bk_corners:
        call cur_pos
        push hl
        call vcol_at
        push hl
        ld hl,(vstart)
        call vcol_at
        pop de
        call sort_hd
        ld (bk_c0),hl
        ld (bk_c1),de
        pop hl
        ld de,(vstart)
        jr sort_hd

; redraw: the block's lines (vis_p0, vis_p1) and screen columns
bk_prep:
        call bk_corners
        push de
        call pos_bol
        call to_phys
        ld (vis_p0),hl
        pop hl
        call pos_eol
        inc hl
        call to_phys
        ld (vis_p1),hl
        ld hl,(bk_c0)
        call bk_scr
        ld (bk_s0),a
        ld hl,(bk_c1)
        call bk_scr
        ld (bk_s1),a
        ret
; HL = display column -> A = its screen column (0..255)
bk_scr: ld de,(leftcol)
        or a
        sbc hl,de
        ld a,0
        ret c
        ld a,(wx)
        ld e,a
        ld a,(ww)
        add a,e
        ld e,a
        ld a,(txt_w)
        neg
        add a,e
        ld e,a
        ld d,0
        add hl,de
        ld a,h
        or a
        ld a,l
        ret z
        ld a,255
        ret

; an operator key: leave visual mode, block lines into bk_l0, bk_l1
bk_init:
        call bk_corners
        push de
        call goto_pos
        ld hl,(cur_line)
        ld (bk_l0),hl
        pop hl
        call goto_pos
        ld hl,(cur_line)
        ld (bk_l1),hl
        jp vis_exit

; call (bk_fn) for every line with bk_a..bk_b = its part of the block
; (bk_a = bk_b: the line ends before the block, bk_sh = 1)
bk_each:
        ld hl,(bk_l0)
.lp:    ld (bk_ln),hl
        call goto_line
        ld hl,(bk_c0)
        call goto_vcol
        call cur_pos
        ld (bk_a),hl
        call at_eol
        ld a,1
        jr z,.e                 ; short line
        ld hl,(bk_c1)
        call goto_vcol
        call at_eol
        call nz,right1
        xor a
.e:     ld (bk_sh),a
        call cur_pos
        ld (bk_b),hl
        ld hl,(bk_fn)
        call jp_hl
        ld hl,(bk_ln)
        ld de,(bk_l1)
        or a
        sbc hl,de
        ret nc
        ld hl,(bk_ln)
        inc hl
        jr .lp
; DE = function: bk_each with it
bk_with:
        ld (bk_fn),de
        jr bk_each

; HL = bk_b - bk_a
bk_len: ld hl,(bk_b)
        ld de,(bk_a)
        or a
        sbc hl,de
        ret

; the block into the register (op_key: y = "0, else "1).  CF = no room
bk_yank:
        ld hl,0
        ld (bk_tot),hl
        ld de,.sz
        call bk_with
        ld bc,(bk_tot)
        call x_rg_begin
        jr nc,.ok
        ld hl,m_yankbig
        call set_msg
        scf
        ret
.ok:    ld hl,(yk_dst)
        ld (bk_dst),hl
        ld de,.cp
        call bk_with
        ld hl,(bk_tot)
        ld (yank_len),hl
        ld a,2
        ld (yank_line),a
        call x_rg_end
        or a
        ret
.sz:    call bk_len
        inc hl
        ld de,(bk_tot)
        add hl,de
        ld (bk_tot),hl
        ret
.cp:    ld hl,(bk_a)
        call goto_pos
        call bk_len
        ld b,h
        ld c,l
        ld hl,(ge)
        ld de,(bk_dst)
        ld a,b
        or c
        call nz,yk_move
        ex de,hl
        ld a,LF
        call yk_wr
        inc hl
        ld (bk_dst),hl
        ret

bk_y:   pop hl                  ; leave the visual loop
        ld a,'y'
        ld (op_key),a
        call bk_init
        call bk_yank
        jr bk_home

bk_d:   pop hl
        call bk_del
bk_home:
        ld hl,(bk_l0)           ; the cursor to the top left corner
        call goto_line
        ld hl,(bk_c0)
        call goto_vcol
        jp set_want
bk_del: ld a,'d'
        ld (op_key),a
        call bk_init
        call bk_yank
        ret c
        ld de,.dl
        jp bk_with
.dl:    ld hl,(bk_a)
        call goto_pos
        call bk_len
        ld b,h
        ld c,l
        ld a,b
        or c
        ret z
        jp del_n

; c: the block goes, the text typed on the first line goes to every line
bk_c:   pop hl
        call bk_del
        jr bk_ins
; I: insert before the block on every line
bk_I:   pop hl
        call bk_init
bk_ins: xor a
        jr bk_ia
; A: append after the block on every line (short lines are padded)
bk_A:   pop hl
        ld hl,(want_col)        ; after $: at every line's end
        inc hl
        ld a,h
        or l
        push af
        call bk_init
        ld hl,(bk_c1)
        inc hl
        ld (bk_c0),hl
        pop af
        ld a,1
        jr nz,bk_ia
        inc a
bk_ia:  ld (bk_pad),a
        ld hl,(bk_l0)
        call goto_line
        call bk_col
        ret c
        call buf_len
        ld (bk_tot),hl
        call cur_pos
        ld (bk_a),hl
        call insert_mode
        call buf_len            ; the typed text = the growth of the text
        ld de,(bk_tot)
        or a
        sbc hl,de
        ret z
        ret c
        ld a,h
        or a
        ret nz
        ld a,l
        cp 80
        ret nc
        ld (bk_n),a
        ld b,a
        ld hl,(bk_a)
        ld de,g_cbuf
.cp:    push hl
        push de
        call char_at
        pop de
        pop hl
        cp LF
        ret z                   ; (more lines: only the first one)
        ld (de),a
        inc hl
        inc de
        djnz .cp
        ; the other lines
        ld hl,(bk_l0)
.ln:    push hl
        ld de,(bk_l1)
        or a
        sbc hl,de
        pop hl
        jr nc,.dn
        inc hl
        push hl
        call goto_line
        call bk_col
        jr c,.nx
        ld hl,g_cbuf
        ld a,(bk_n)
        ld b,a
.in:    ld a,(hl)
        push hl
        push bc
        call ins_char
        pop bc
        pop hl
        inc hl
        djnz .in
.nx:    pop hl
        jr .ln
.dn:    ld hl,(bk_a)
        call goto_pos
        jp set_want

; on the current line to column bk_c0; bk_pad: pad a short line with
; blanks, else CF = the line is too short
bk_col: ld a,(bk_pad)
        cp 2
        jr nz,.c
        call line_end
        or a
        ret
.c:     ld hl,(bk_c0)
        call goto_vcol
        call at_eol
        ret nz
        call cursor_vcol
        ld de,(bk_c0)
        ex de,hl
        or a
        sbc hl,de               ; columns missing
        ret z
        ld a,(bk_pad)
        or a
        scf
        ret z
        ld b,l
.pd:    ld a,' '
        push bc
        call ins_char
        pop bc
        djnz .pd
        or a
        ret

; r: every character of the block becomes the next key
bk_r:   call get_key
        pop hl
        cp K_ESC
        jp z,vis_exit
        ld (bk_n),a
        call bk_init
        ld de,.rl
        call bk_with
        jp bk_home
.rl:    ld hl,(bk_a)
        call goto_pos
        call bk_len
        ld a,l
        or a
        ret z
        ld b,a
.r1:    push bc
        call del_fwd
        ld a,(bk_n)
        call ins_char
        pop bc
        djnz .r1
        ret

; p / P with a block register (from put2): each line of it into the
; next text line at the cursor column (P) or after it (p)
x_bput: call cursor_vcol
        ld a,(put_before)
        or a
        jr nz,.b
        call at_eol
        jr z,.b
        inc hl
.b:     ld (bk_c0),hl
        ld a,1
        ld (bk_pad),a
        ld hl,(cur_line)
        ld (bk_ln),hl
        ld hl,(yk_src)
        ld (bk_dst),hl
        ld hl,(yank_len)
        ld (bk_tot),hl
.ln:    ld hl,(bk_ln)
        ld de,(tot_lf)
        or a
        sbc hl,de
        jr c,.has
        jr z,.has
        ld hl,(tot_lf)          ; past the last line: a new line
        call goto_line
        call line_end
        ld a,LF
        call ins_char
.has:   ld hl,(bk_ln)
        call goto_line
        call bk_col
.ch:    ld hl,(bk_tot)
        ld a,h
        or l
        jr z,.dn
        dec hl
        ld (bk_tot),hl
        ld hl,(bk_dst)
        call yk_rd
        inc hl
        ld (bk_dst),hl
        cp LF
        jr z,.nl
        call ins_char
        jr .ch
.nl:    ld hl,(bk_tot)
        ld a,h
        or l
        jr z,.dn                ; (the last line's LF)
        ld hl,(bk_ln)
        inc hl
        ld (bk_ln),hl
        jr .ln
.dn:    ld hl,(put_save)
        call goto_pos
        jp set_want
