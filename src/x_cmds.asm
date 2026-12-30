; =====================================================================
;  aux code: more normal mode commands, g commands, insert mode keys
; =====================================================================

; normal_loop: a key that is neither a command nor a motion
x_more: ld a,(nkey)
        ld hl,more_tab
        call tab_find
        ret c
        jp (hl)
more_tab:
        db '.' : dw x_dot
        db 'q' : dw x_q
        db '@' : dw x_at
        db 'm' : dw x_m
        db 'v' : dw x_v
        db 'V' : dw x_bigv
        db 1 : dw x_incr
        db 0x18 : dw x_decr
        db '&' : dw x_amp
        db 'z' : dw x_z
        db '"' : dw x_reg
        db 0x1E : dw x_alt
        db 0x17 : dw x_ctlw
        db 0x5C : dw x_leader
        db 0x16 : dw x_ctlv
        db ']' : dw x_rbr
        db '[' : dw x_lbr
        db 0x0F : dw x_cto
        db K_TAB : dw x_cti
        db 0

; motions that do_motion does not know (A = key).  CF = none
x_motion2:
        call mot2
        ret c
        or a
        ret
mot2:   cp "'"
        jp z,m_mark
        cp '`'
        jp z,m_mark
        cp '|'
        jr z,m_bar
        cp '_'
        jr z,m_under
        ld b,a
        ld a,(op_mode)
        or a
        scf
        ret z
        ld a,b
        cp 'i'
        jr z,.obj
        cp 'a'
        jr z,.obj
        ld hl,s_mkeys           ; d/pat  y?pat  cn  dN ...
        call in_list
        jp z,smot
        scf
        ret nz
.obj:   push af
        call get_key
        ld c,a
        pop af
        ld ix,h_tobjn           ; (a count: more of them)
        call far3
        jr nc,.ok
        call mfailed
        or a
        ret
.ok:    ld hl,(to_s)
        ld (op_start),hl
        ld a,(to_type)
        ld (mtype),a
        ld hl,(to_e)
        call goto_pos
        or a
        ret

m_bar:  call count1             ; | : column N
        dec hl
        call goto_vcol
        ld a,1
        ld (keep_want),a
        ld hl,(gv_t)
        ld (want_col),hl
        ret
m_under:                        ; _ : first non-blank, count-1 lines down
        call count1
        dec hl
        ld de,(cur_line)
        add hl,de
        call clamp_bottom
        jp goto_ln_nb

; "x prefix: only the unnamed register exists; the name is skipped
x_reg:  call get_key            ; "x before a command
        ld (reg_sel),a
        ld a,1
        ld (reg_hold),a
        ret

; ---------------------------------------------------------------------
; g commands (normal mode)
x_gcmd: call get_key
        ld hl,g_tab
        call tab_find
        jr c,.mot
        jp (hl)
.mot:   ld a,c
        ld (g_pend),a           ; gg ge g_ ...: a motion
        ld a,'g'
        call do_motion
        ret c
        ld a,(keep_want)
        or a
        call z,set_want
        ret
g_tab:  db 'u' : dw g_op
        db 'U' : dw g_op
        db '~' : dw g_op
        db 'J' : dw x_gJ
        db 'v' : dw x_gv
        db 'i' : dw x_gi
        db 'a' : dw x_ga
        db '&' : dw x_gamp
        db 0

g_op:   ld a,c
        jp do_operator

; the second key of a g motion (m_g in op mode reads it here)
x_gkey: ld a,(g_pend)
        or a
        jr z,.k
        push af
        xor a
        ld (g_pend),a
        pop af
        ret
.k:     jp get_key

; m_g: A = second key (not g)
x_mg:   cp '_'
        jr z,.us
        cp 'e'
        jr z,.e
        cp 'E'
        jr z,.be
        ld ix,xx_mg             ; (big machines: gd gD gO)
        call farDx
        ret c
        jp mfailed
.us:    call count1             ; g_ : last non-blank
        dec hl
        ld de,(cur_line)
        add hl,de
        call clamp_bottom
        call goto_line
        call line_end
.ub:    call at_bol
        jr z,.ud
        call prev_char
        cp ' '
        jr z,.ul
        cp K_TAB
        jr nz,.ud0
.ul:    call left1
        jr .ub
.ud0:   call left1
.ud:    ld a,MT_INCL
        ld (mtype),a
        ret
.be:    ld a,1
        jr .e2
.e:     xor a
.e2:    ld (bigword),a
        ld a,MT_INCL
        ld (mtype),a
        call count1
        push hl
        call ge_once            ; the first one must move
        pop bc
        jp c,mfailed
.n:     dec bc                  ; (the start of the text ends the rest)
        ld a,b
        or c
        ret z
        push bc
        call ge_once
        pop bc
        ret c
        jr .n
; ---------------------------------------------------------------------
; ge / gE once: back to the end of the previous word, over line breaks;
; an empty line is a word, the start of the text stops.  CF = at it
ge_once:   call cur_pos
        ld a,h
        or l
        scf
        ret z
        call .cl
        ld b,a                  ; the class here
        or a
        jr z,.s
        cp 3
        jr z,.s
.w:     ld a,h                  ; back to the start of this word
        or l
        jr z,.s
        dec hl
        call .cl
        inc hl
        cp b
        jr nz,.s
        dec hl
        jr .w
.s:     ld a,h                  ; blanks and line breaks before it
        or l
        jr z,.at
        dec hl
        call .cl
        or a
        jr z,.s
        cp 3
        jr nz,.at
        ld a,h                  ; an empty line?
        or l
        jr z,.at
        dec hl
        call .cl
        inc hl
        cp 3
        jr nz,.s
.at:    call goto_pos
        or a
        ret
.cl:    push hl                 ; HL -> A = class (3: a line break)
        push bc
        call char_at
        jr nc,.c
        ld a,LF
.c:     call char_class
        pop bc
        pop hl
        ret
; gJ: join without changing blanks
x_gJ:   call count1
        dec hl
        ld a,h
        or l
        jr nz,.n
        inc hl
.n:     ld b,h
        ld c,l
.lp:    push bc
        ld hl,(cur_line)
        ld de,(tot_lf)
        or a
        sbc hl,de
        jr nc,.e
        call line_end
        call del_fwd
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.lp
        ret
.e:     pop bc
        ret

; gi: insert where insert mode was left last time
x_gi:   ld a,MK_INS
        call mark_get
        call nc,goto_pos
        jp insert_mode

; ga: the code of the character under the cursor
x_ga:   call cur_char
        ret c
        ld de,msg_buf
        push af
        ld a,'<'
        ld (de),a
        inc de
        pop af
        push af
        cp ' '
        jr nc,.p
        ld a,'^'
        ld (de),a
        inc de
        pop af
        push af
        add a,64
.p:     ld (de),a
        inc de
        ld hl,m_ga1
        call copy_z
        pop af
        push af
        ld l,a
        ld h,0
        call fmt_dec
        ld hl,m_ga2
        call copy_z
        pop af
        call hex2
        xor a
        ld (de),a
        ret
; A -> two hex digits at DE
hex2:   push af
        rrca
        rrca
        rrca
        rrca
        call .d
        pop af
.d:     and 15
        add a,'0'
        cp '9'+1
        jr c,.s
        add a,7
.s:     ld (de),a
        inc de
        ret

; ---------------------------------------------------------------------
; gu gU g~ operators: change the case of ra..rb
x_case: ld hl,(ra)               ; an empty range (g~h at the line
        ld de,(rb)              ; start): one character, as vim
        or a
        sbc hl,de
        jr nz,.g
        ld a,(op_mode)
        dec a
        jr nz,.g
        ld hl,(ra)              ; (only at the line start; g~^ on the
        call goto_pos           ; first non-blank changes nothing)
        call at_bol
        jr nz,.g
        ld de,(rb)
        inc de
        ld (rb),de
.g:     ld hl,(ra)
        call goto_pos
.lp:    call pk                 ; (keys typed meanwhile are kept)
        call cur_pos
        ld de,(rb)
        or a
        sbc hl,de
        jr nc,.e
        call cur_char
        jr c,.e
        ld c,a
        and 0xDF
        cp 'A'
        jr c,.mv
        cp 'Z'+1
        jr nc,.hi
        ld a,(op_key)
        cp 'u'
        ld a,c
        jr z,.lo
        cp 'a'                  ; U and ~
        jr nc,.sw
        ld a,(op_key)
        cp '~'
        jr nz,.mv
        ld a,c
.sw:    xor 0x20
        jr .put
.lo:    cp 'a'
        jr nc,.mv
        or 0x20
.put:   push af
        call del_fwd
        pop af
        call ins_char
        jr .lp
.hi:    ld a,(op_key)           ; (X: the accented letters)
        ld b,a
        ld a,c
        ld ix,xc_op
        call x1c
        jr c,.put
.mv:    call right1
        jr .lp
.e:     ld a,1                  ; (repeatable with . even unchanged)
        ld (dot_chg),a
        ld ix,h_csend
        jp far3

; ---------------------------------------------------------------------
; Ctrl-A / Ctrl-X: add / subtract count to the number at or after the
; cursor
x_decr: ld a,1
        jr incr2
x_incr: xor a
incr2:  ld (inc_neg),a
        call cur_pos
        ld (inc_save),hl
        call hx_try
        ret nc
        ld hl,(inc_save)
        call goto_pos
        ; a digit at or after the cursor on this line
.f:     call cur_char
        jr c,.no
        jr z,.no
        cp '0'
        jr c,.nx
        cp '9'+1
        jr c,.dig
.nx:    call right1
        jr .f
.no:    ld hl,(inc_save)
        jp goto_pos
.dig:   ; back to the first digit, a '-' before it makes it negative
.bk:    call at_bol
        jr z,.st
        call prev_char
        cp '0'
        jr c,.st
        cp '9'+1
        jr nc,.st
        call left1
        jr .bk
.st:    xor a
        ld (inc_sgn),a
        call at_bol
        jr z,.num
        call prev_char
        cp '-'
        jr nz,.num
        call left1
        ld a,1
        ld (inc_sgn),a
        call del_fwd
.num:   ld hl,0
.rd:    call cur_char
        jr c,.rdd
        sub '0'
        jr c,.rdd
        cp 10
        jr nc,.rdd
        push af
        call del_fwd
        add hl,hl
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de
        pop af
        ld e,a
        ld d,0
        add hl,de
        jr .rd
.rdd:   ld a,(inc_sgn)
        or a
        call nz,neg_hl
        ex de,hl
        call count1
        ld a,(inc_neg)
        or a
        call nz,neg_hl
        add hl,de
        ; write it back
        bit 7,h
        jr z,.pos
        call neg_hl
        ld a,'-'
        call ins_char
.pos:   ld de,numtmp
        call fmt_dec
        ld a,e
        sub low numtmp
        ld b,a
        ld hl,numtmp
.w:     ld a,(hl)
        call ins_char
        inc hl
        djnz .w
        jp left1
neg_hl: xor a
        sub l
        ld l,a
        sbc a,a
        sub h
        ld h,a
        ret

; ---------------------------------------------------------------------
; zz zt zb  z. z<Enter> z-
x_z:    call get_key
        cp 'f'
        jr z,.f
        ld ix,fd_z              ; zo zc za zR zM zd zE (big machines)
        call farDx
        ret c
        ld b,0
        cp 't'
        jr z,.t
        cp K_ENTER
        jr z,.tn
        push af
        call wrh
        ld b,e
        pop af
        cp 'z'
        jr z,.t
        cp '.'
        jr z,.tn
        push af
        call wr1
        ld b,e
        pop af
        cp 'b'
        jr z,.t
        cp '-'
        ret nz
.tn:    push bc
        call first_nb
        call set_want
        pop bc
.t:     ld hl,(cur_line)
        ld e,b
        ld d,0
        or a
        sbc hl,de
        jr nc,.ok
        ld hl,0
.ok:    ld (top_line),hl
        ret
.f:     ld a,'Z'                ; zf: an operator (op_key Z)
        jp do_operator

; & : :s again on this line.  g& : on all lines with the same flags
x_amp:  xor a
        ld (sub_g),a
        ld hl,(cur_line)
        ld (ex_l1),hl
        ld (ex_l2),hl
        jp subst_again
x_gamp: ld hl,0
        ld (ex_l1),hl
        ld hl,(tot_lf)
        ld (ex_l2),hl
        jp subst_again

; ---------------------------------------------------------------------
; o / O with autoindent
x_o:    call line_end
        ld a,LF
        call ins_char
        call auto_ind
        jp insert_mode
x_O:    call line_start
        ld a,LF
        call ins_char
        call left1
        ld a,(set_ai)           ; indent like the line below
        or a
        jp z,insert_mode
        call right1
        call ind_copy_cur
        jp insert_mode

; after a new line was started: copy the indent of the line above
auto_ind:
        ld ix,xx_ai             ; (big machines: BASIC line numbers)
        call farDx
        ret c
        ld a,(set_ai)
        or a
        ret z
        call cur_pos
        dec hl                  ; the LF just inserted
        call pos_bol
        jr ind_copy
; cursor at the start of an empty line above line HL... (O): indent of
; the next line, the cursor goes back to this line
ind_copy_cur:
        call cur_pos            ; start of the line below
        push hl
        call left1
        pop hl
; copy the blanks at the start of the line at HL to the cursor
ind_copy:
.lp:    push hl
        call char_at
        pop hl
        ret c
        cp ' '
        jr z,.c
        cp K_TAB
        ret nz
.c:     push hl
        call ins_char
        pop hl
        jr c,.full
        inc hl
        push hl                 ; the source moved if it was after us
        call cur_pos
        pop de
        ex de,hl
        or a
        sbc hl,de
        add hl,de
        jr c,.lp
        inc hl
        jr .lp
.full:  ret

; insert mode: control keys (A = key)
x_ins_ctrl:
        cp 0x17
        jr z,i_cw
        cp 0x15
        jr z,i_cu
        cp 0x14
        jp z,i_ct
        cp 4
        jp z,i_cd
        cp 0x12
        jp z,i_cr
        cp 0x0E
        jp z,x_cnext
        cp 0x10
        jp z,x_cprev
        ret
i_cw:   call at_bol             ; Ctrl-W: the word before the cursor
        jp z,del_back
.bl:    call at_bol
        ret z
        call prev_char
        cp ' '
        jr z,.d
        cp K_TAB
        jr nz,.w
.d:     call del_back
        jr .bl
.w:     call char_class
        ld (w_cls),a
.wl:    call at_bol
        ret z
        call prev_char
        call char_class
        ld c,a
        ld a,(w_cls)
        cp c
        ret nz
        call del_back
        jr .wl
i_cu:   call at_bol             ; Ctrl-U: the new text of this line,
        jp z,del_back           ; else to the start of the line
        call cur_pos
        ld de,(ins_st)
        or a
        sbc hl,de
        jr z,.all
        jr c,.all
        ld b,h
        ld c,l
.n:     call at_bol             ; (not over the line start)
        ret z
        push bc
        call del_back
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.n
        ret
.all:   call at_bol
        ret z
        call del_back
        jr .all
x_ins_mark:
        push hl
        push de
        call cur_pos
        ld (ins_st),hl
        pop de
        pop hl
        ret
i_ct:   call cur_pos            ; Ctrl-T / Ctrl-D: indent / unindent
        push hl
        call line_start
        call ind_one
        pop hl
        ld b,0
        add hl,bc
        jp goto_pos
i_cd:   call cur_pos
        push hl
        call line_start
        call cur_char
        pop hl
        cp K_TAB
        jr z,.t
        cp ' '
        jr nz,.n
.t:     push hl
        call del_fwd
        pop hl
        dec hl
.n:     jp goto_pos
i_cr:   call get_key            ; Ctrl-R x: the register
        cp K_ESC
        ret z
        ld (reg_sel),a
        call x_rg_get
        xor a
        ld (reg_sel),a
        ld hl,(yank_len)
        ld a,h
        or l
        ret z
        ld hl,1
        ld (put_n),hl
        call cur_pos
        ld (put_save),hl
        ld hl,(yk_src)
        ld bc,(yank_len)
        jp ins_yank

; insert mode left: remember the place (gi, '^)
x_ins_esc:
        push af
        call ins_rep
        call cur_pos
        ld a,MK_INS
        call mark_set
        pop af
        ret
