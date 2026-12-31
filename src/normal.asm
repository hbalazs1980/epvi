; =====================================================================
;  normal mode, operators, insert mode
; =====================================================================
normal_loop:
        ld sp,0x4000
        ld a,(seg_aux)          ; (after an error in help code too)
        ld (fseg),a
        call map_aux
        call x_cmd_end
        ld ix,fd_post           ; (in a closed fold: open it or its top)
        call fdx
        xor a
        ld (op_mode),a
        ld (op_mkey),a
        ld (mode),a
        ld (cmd_active),a
        call clamp_normal
        call begin_cmd
        ld hl,0
        ld (count),hl
.key:   call get_key
        call clear_msg
        call count_digit
        jr nc,.key
        ld (nkey),a
        call x_cmd_start
        ld ix,fd_pre            ; (i a o on a closed fold; Visual .)
        call farDx
        ; operators
        cp 'd'
        jr z,.op
        cp 'c'
        jr z,.op
        cp 'y'
        jr z,.op
        cp '>'
        jr z,.op
        cp '<'
        jr z,.op
        ; commands
        ld hl,cmd_tab
.find:  ld c,(hl)
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld b,a
        ld a,c
        or a
        ld a,b
        jr z,.motion
        cp c
        jr nz,.find
        ex de,hl
        call jp_hl
        jr .sw
.op:    call do_operator
.sw:    call clamp_normal
        call set_want
        jr normal_loop
.motion:
        call do_motion
        jr nc,.mk
        call x_more             ; more commands (aux)
        jr .sw
.mk:
        ld a,(keep_want)
        or a
        call z,set_want
        jp normal_loop

; A = key: a digit of the count?  CF = it was a digit (consumed)
count_digit:
        cp '0'
        jr c,.no
        cp '9'+1
        jr nc,.no
        cp '0'
        jr nz,.yes
        ld hl,(count)           ; a lone 0 is a motion
        ld b,a
        ld a,h
        or l
        ld a,b
        jr z,.no
.yes:   sub '0'
        ld hl,(count)
        add hl,hl
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de               ; *10
        ld e,a
        ld d,0
        add hl,de
        ld (count),hl
        or a                    ; NC = consumed
        ret
.no:    scf
        ret

clear_msg:
        push af
        xor a
        ld (msg_buf),a
        pop af
        ret

; HL = zero-terminated message for the status line
set_msg:
        ld de,msg_buf
.lp:    ld a,(hl)
        ld (de),a
        or a
        ret z
        inc hl
        inc de
        jr .lp

cmd_tab:
        db 'i' : dw c_i
        db K_INS : dw c_i
        db 'a' : dw c_a
        db 'I' : dw c_I
        db 'A' : dw c_A
        db 'o' : dw x_o
        db 'O' : dw x_O
        db 'g' : dw x_gcmd
        db 'x' : dw c_x
        db K_DEL : dw c_x
        db 'X' : dw c_X
        db 'D' : dw c_D
        db 'C' : dw c_C
        db 's' : dw c_s
        db 'S' : dw c_S
        db 'Y' : dw c_Y
        db 'r' : dw c_r
        db 'R' : dw c_R
        db 'J' : dw c_J
        db '~' : dw c_tilde
        db 'u' : dw c_u
        db 0x12 : dw c_redo
        db 'p' : dw c_p
        db 'P' : dw c_P
        db ':' : dw ex_command
        db '/' : dw c_search_f
        db '?' : dw c_search_b
        db 'n' : dw c_n
        db 'N' : dw c_N
        db '*' : dw c_star
        db '#' : dw c_hash
        db 'Z' : dw c_Z
        db 7 : dw c_info
        db 12 : dw c_redraw
        db 6 : dw c_pgdn
        db K_DOWN+1 : dw c_pgdn
        db 2 : dw c_pgup
        db K_UP+1 : dw c_pgup
        db 4 : dw c_halfdn
        db K_DOWN+2 : dw c_halfdn
        db 0x15 : dw c_halfup
        db K_UP+2 : dw c_halfup
        db 5 : dw c_scr_dn
        db 0x19 : dw c_scr_up
        db 0

; ---------------------------------------------------------------------
; operators d c y > <
do_operator:
        ld (op_key),a
        ld hl,(count)
        ld (op_raw),hl
        call count1
        ld (op_count),hl
        ld hl,0
        ld (count),hl
        call cur_pos
        ld (op_start),hl
.k2:    call get_key
        call count_digit
        jr nc,.k2
        cp K_ESC
        ret z
        call dop_chk            ; (diff: do dp)
        ret c
        ld b,a
        ld (op_mkey),a          ; (registers: "1 or "-)
        ld a,(op_key)
        cp b
        ld a,b
        jp z,op_lines
        ; count = op_count * count (stays 0 when neither was given)
        push af
        ld hl,(count)
        ld de,(op_raw)
        ld a,h
        or l
        or d
        or e
        jr z,.nocnt
        call count1
        ld de,(op_count)
        call mul16
        ld (count),hl
.nocnt: pop af
        ; cw on a non-blank works like ce
        ld b,a
        ld a,(op_key)
        cp 'c'
        ld a,b
        jr nz,.mot
        cp 'w'
        jr z,.cw
        cp 'W'
        jr nz,.mot
.cw:    ld b,a
        ld c,0
        cp 'W'
        jr nz,.cw1
        inc c
.cw1:   ld a,c
        ld (bigword),a
        call cur_class
        or a
        jr z,.cw_m
        cp 3
        jr z,.cw_m
        push af                 ; class under the cursor
        call cur_pos
        inc hl
        call char_at
        jr c,.cw_end
        call char_class
        pop de
        cp d
        jr z,.cw_e
        jr .cw_last
.cw_end: pop af
.cw_last:                       ; on the last char of a word: it counts as one
        call count1
        dec hl
        ld (count),hl
        ld a,h
        or l
        ld a,'l'
        jr z,.mot
.cw_e:  ld a,b
        add a,'e'-'w'           ; w -> e, W -> E
        jr .mot
.cw_m:  ld a,b
.mot:   ld b,a
        ld a,1
        ld (op_mode),a
        ld a,b
        call do_motion
        jr c,op_abort
        ld a,(mfail)
        or a
        jr nz,op_abort
        call cur_pos
        ld (op_end),hl
        jr op_apply
op_abort:
        ld hl,(op_start)
        jp goto_pos

; dd cc yy >> << with a count
op_lines:
        ld a,2                  ; (op_mode 2: whole lines, for h_csend)
        ld (op_mode),a
        ld hl,(op_count)
        dec hl
        ld a,h                  ; 3dd on the last line: nothing (as vim)
        or l
        jr z,.c1
        push hl
        ld hl,(cur_line)
        ld de,(tot_lf)
        or a
        sbc hl,de
        pop hl
        jr z,op_abort
.c1:    ld ix,fd_cnt            ; (closed folds count as one line)
        call fdx
        jr c,.c3
        ld de,(cur_line)
        add hl,de
.c3:    call clamp_bottom
        call goto_line
        call cur_pos
        ld (op_end),hl
        ld a,MT_LINE
        ld (mtype),a
        ; fall into op_apply

; range op_start..op_end with mtype -> ra, rb (rb exclusive)
op_apply:
        call pk
        ld hl,(op_start)
        ld de,(op_end)
        or a
        sbc hl,de
        add hl,de
        jr c,.ord
        ex de,hl
.ord:   ld (ra),hl
        ld (rb),de
        ld a,(mtype)
        cp MT_INCL
        jr nz,.ni
        ex de,hl
        inc hl
        push hl
        call buf_len
        pop de
        or a
        sbc hl,de
        jr nc,.incok
        add hl,de
        ex de,hl
.incok: ld (rb),de
.ni:    ld ix,h_dlr             ; d over lines: linewise? (vim rule)
        call far3
        ld ix,fd_ext            ; (a closed fold: all of it)
        call fdx
        ld a,(mtype)
        cp MT_LINE
        jr nz,.go
        ld hl,(ra)              ; whole lines
        call goto_pos
        call line_start
        call cur_pos
        ld (ra),hl
        ld hl,(rb)
        call goto_pos
        call line_end
        call cur_pos
        ld (rb),hl
.go:    ld a,(op_key)
        cp '>'
        jp z,op_indent
        cp '<'
        jp z,op_unindent
        cp 'd'
        jr z,.dcy
        cp 'c'
        jr z,.dcy
        cp 'Z'                  ; (zf: Z, never a motion key)
        jr z,.fold
        cp 'y'
        jr z,.dcy
        jp x_case               ; gu gU g~
.fold:  ld ix,fd_mk             ; zf
        jp x_dx
.dcy:   call yank_range
        ld a,(op_key)
        cp 'y'
        jr z,.yank
        cp 'c'
        jr z,.change
        ; d
        ld a,(mtype)
        cp MT_LINE
        jr nz,.dch
        call del_lines
        jp first_nb
.dch:   ld hl,(ra)
        call goto_pos
        call range_len
        jp del_n
.change:
        ld hl,(ra)
        call goto_pos
        call range_len
        call del_n
        jp insert_mode
.yank:  ld a,(mtype)
        cp MT_LINE
        jr z,.yl
        ld hl,(ra)
        jp goto_pos
.yl:    ld ix,dx_yl             ; (big machines: Visual downwards)
        call farDx
        ret c
        ld hl,(op_start)        ; the earlier end (yk: up, yj: here)
        ld de,(op_end)
        or a
        sbc hl,de
        add hl,de
        jp c,goto_pos
        ex de,hl
        jp goto_pos

; BC = rb - ra
range_len:
        ld hl,(rb)
        ld de,(ra)
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ret

; delete the lines ra..rb (rb at the LF or the end)
del_lines:
        call range_len
        ld hl,(rb)
        push bc
        call buf_len
        pop bc
        ld de,(rb)
        or a
        sbc hl,de
        jr z,.last
        inc bc                  ; with the LF after them
        ld hl,(ra)
.go:    push bc
        call goto_pos           ; (goto_pos changes BC)
        pop bc
        ld a,1                  ; (marks in them go)
        ld (ln_del),a
        call del_n
        xor a
        ld (ln_del),a
        ret
.last:  ld hl,(ra)              ; the last lines: delete the LF before
        ld a,h
        or l
        jr z,.all
        dec hl
        inc bc
.all:   call .go
        jp line_start

; HL*DE -> HL (16 bit)
mul16:
        ld b,h
        ld c,l
        ld hl,0
.lp:    ld a,d
        or e
        ret z
        add hl,bc
        dec de
        jr .lp

; copy ra..rb into the yank register (+ LF if linewise)
yank_range:
        call range_len
        call x_rg_begin         ; the register (aux): yk_dst, CF = no room
        jr nc,.ok
        ld hl,m_yankbig
        call set_msg
        ld hl,0
        ld (yank_len),hl
        ret
.ok:    push bc
        ld hl,(ra)
        call goto_pos
        pop bc
        ld (yank_len),bc
        ld a,b
        or c
        jr z,.e
        ld de,(yk_dst)
        call yk_text
        call pk
.e:     ld a,(mtype)
        cp MT_LINE
        ld a,0
        jr nz,.cw
        ld hl,(yank_len)
        ld de,(yk_dst)
        add hl,de
        call map_yank
        ld (hl),LF
        call map_aux
        ld hl,(yank_len)
        inc hl
        ld (yank_len),hl
        ld a,1
.cw:    ld (yank_line),a
        jp x_rg_end

; > and <: indent / unindent the lines ra..rb
op_indent:
        xor a
        jr op_ind2
op_unindent:
        ld a,1
op_ind2:
        ld (ind_dir),a
        ld hl,(rb)              ; the last line: of rb (charwise: rb-1)
        ld a,(mtype)
        cp MT_LINE
        jr z,.l1
        ld de,(ra)
        or a
        sbc hl,de
        add hl,de
        jr z,.l1
        dec hl
.l1:    call goto_pos
        ld hl,(cur_line)
        ld (ind_last),hl
        ld hl,(ra)
        call goto_pos
.ln:    ld a,(ind_n)            ; Visual 3>: three times
        or a
        jr nz,.n1
        inc a
.n1:    ld (ind_k),a
.rp:    call line_start         ; (Visual v: ra can be inside the line)
        ld a,(ind_dir)
        or a
        jr nz,.un
        call at_eol             ; empty lines stay empty
        jr z,.nk
        call ind_one
        jr .nk
.un:    call cur_char
        cp K_TAB
        jr nz,.sp
        call del_fwd
        jr .nk
.sp:    ld a,(sw_v)
        ld b,a
.spl:   call cur_char
        cp ' '
        jr nz,.nk
        push bc
        call del_fwd
        pop bc
        djnz .spl
.nk:    ld hl,ind_k
        dec (hl)
        jr nz,.rp
        ld hl,(cur_line)
        ld de,(ind_last)
        or a
        sbc hl,de
        jr nc,.done
        call line_end
        call right1
        jr .ln
.done:  xor a
        ld (ind_n),a
        ld hl,(ra)
        call goto_pos
        jp first_nb

; ---------------------------------------------------------------------
; simple commands
c_i:    jp insert_mode
c_a:    call at_eol
        call nz,right1
        jp insert_mode
c_I:    call first_nb
        jp insert_mode
c_A:    call line_end
        jp insert_mode
; x X D C s S Y: an operator with a fixed motion
c_x:    ld bc,'d'*256+'l'
        jr op_fixed
c_X:    ld bc,'d'*256+'h'
        jr op_fixed
c_D:    ld bc,'d'*256+'$'
        jr op_fixed
c_C:    ld bc,'c'*256+'$'
        jr op_fixed
c_s:    ld bc,'c'*256+'l'
        jr op_fixed
c_S:    ld a,'c'
        jr op_line_fixed
c_Y:    ld a,'y'
op_line_fixed:
        ld (op_key),a
        call count1
        ld (op_count),hl
        call cur_pos
        ld (op_start),hl
        jp op_lines
op_fixed:
        ld a,b
        ld (op_key),a
        call cur_pos
        ld (op_start),hl
        ld a,1
        ld (op_mode),a
        ld a,c
        call do_motion
        ld a,(mfail)
        or a
        jr z,.ok
        ld a,(op_key)           ; x on an empty line: nothing
        cp 'c'
        jp nz,op_abort
.ok:    call cur_pos
        ld (op_end),hl
        jp op_apply

; r: replace count characters
c_r:    call get_key
        cp K_ESC
        ret z
        or a                    ; (no ALT, cursor or function keys)
        ret m
        cp K_ENTER
        jr nz,.ch
        ld a,LF
.ch:    ld (r_ch),a
        call count1
        ld b,h
        ld c,l
        push bc
        ; enough characters on the line?
        call cur_pos
        push hl
.chk:   call at_eol
        jr z,.short
        call right1
        dec bc
        ld a,b
        or c
        jr nz,.chk
        pop hl
        call goto_pos
        pop bc
.rep:   push bc
        call del_fwd
        ld a,(r_ch)
        call ins_char
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.rep
        jp left1
.short: pop hl
        pop bc
        jp goto_pos

c_R:    ld a,2
        jp insert_mode2

; J: join lines
c_J:    call count1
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
        jr nc,.end
        call line_end
        call del_fwd            ; the LF
        ; leading blanks of the next line
.bl:    call cur_char
        cp ' '
        jr z,.d
        cp K_TAB
        jr nz,.sp
.d:     call del_fwd
        jr .bl
.sp:    call at_eol
        jr z,.nosp
        call at_bol
        jr z,.nosp
        call prev_char
        cp ' '
        jr z,.nosp
        ld a,' '
        call ins_char
        call left1
        jr .nx
.nosp:  call at_bol
        call nz,left1
.nx:    pop bc
        dec bc
        ld a,b
        or c
        jr nz,.lp
        ret
.end:   pop bc
        ret

; ~: switch case
c_tilde:
        call count1
        ld b,h
        ld c,l
.lp:    call at_eol
        jr z,.dn
        call cur_char
        ld d,a
        and 0xDF
        cp 'A'
        jr c,.hi
        cp 'Z'+1
        jr nc,.hi
        ld a,d
        xor 0x20
.sw:    push bc
        push af
        call del_fwd
        pop af
        call ins_char
        pop bc
        jr .nx
.hi:    ld a,d                  ; (X: the accented letters)
        or a
        ld ix,xc_tog
        call x1c
        jr c,.sw
.mv:    call right1
.nx:    dec bc
        ld a,b
        or c
        jr nz,.lp
.dn:    jp clamp_normal

; u / Ctrl-R
c_u:    call count1
        ld b,h
        ld c,l
.lp:    push bc
        call do_undo
        pop bc
        jr c,.none
        dec bc
        ld a,b
        or c
        jr nz,.lp
        ret
.none:  jp x_unone
c_redo: call count1
        ld b,h
        ld c,l
.lp:    push bc
        call do_redo
        pop bc
        jr c,.none
        dec bc
        ld a,b
        or c
        jr nz,.lp
        ret
.none:  ld hl,m_newest
        jp set_msg

; p / P
c_p:    xor a
        jr put2
c_P:    ld a,1
put2:   ld (put_before),a
        call x_rg_get           ; the register -> yank_len, yk_src
        ld hl,(yank_len)
        ld a,h
        or l
        jr nz,.has
        ld hl,m_noreg
        jp set_msg
.has:   call cur_pos
        ld (put_save),hl
        call count1
        ld (put_n),hl
        ld a,(yank_line)
        or a
        jr z,.chars
        cp 2
        jp z,x_bput             ; a block
        ; lines
        ld a,(put_before)
        or a
        jr nz,.above
        ld hl,(cur_line)
        ld de,(tot_lf)
        or a
        sbc hl,de
        jr c,.mid
        call line_end           ; below the last line: LF + text - LF
        ld a,LF
        call ins_char
        call cur_pos
        ld (put_at),hl
        call put_text
        call del_back           ; the extra LF at the end
        jr .lend
.mid:   call line_end
        call right1
.above: call line_start
        call cur_pos
        ld (put_at),hl
        call put_text
.lend:  ld hl,(put_at)
        call goto_pos
        jp first_nb
.chars: ld a,(put_before)
        or a
        jr nz,.pc
        call at_eol
        call nz,right1
.pc:    ld ix,h_putc
        jp far3

; insert the yank register put_n times at the cursor
put_text:
        call map_aux
        ld bc,(put_n)
.n:     push bc
        ld hl,(yk_src)
        ld bc,(yank_len)
        call ins_yank
        jr c,.full
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.n
        ret
.full:  pop bc
        ld hl,(put_save)        ; no room: the cursor goes back
        call goto_pos
        ld hl,m_full
        call set_msg
        jp normal_loop

; ZZ / ZQ
c_Z:    call get_key
        cp 'Z'
        jr nz,.q
        ld hl,m_full+19         ; (its 0: no name from an old command line)
        ld (ex_arg),hl
        jp x_x
.q:
        cp 'Q'
        jp z,ex_qbang
        ret

c_redraw:
        jp force_redraw

; Ctrl-G: file information
c_info:
        ld de,msg_buf
        ld a,'"'
        ld (de),a
        inc de
        ld hl,fname+1
        ld a,(fname)
        or a
        jr nz,.n
        ld hl,m_noname
        call copy_z
        jr .q
.n:     ld b,a
.c:     ld a,(hl)
        ld (de),a
        inc hl
        inc de
        djnz .c
.q:     ld a,'"'
        ld (de),a
        inc de
        ld a,(modified)
        or a
        jr z,.nm
        ld hl,m_modif
        call copy_z
.nm:    ld a,' '
        ld (de),a
        inc de
        ld hl,(tot_lf)
        inc hl
        call fmt_dec
        ld hl,m_lines
        call copy_z
        push de
        call buf_len
        pop de
        call fmt_dec
        ld hl,m_chars
        call copy_z
        xor a
        ld (de),a
        ret

; ---------------------------------------------------------------------
; scrolling
c_pgdn:
        ld hl,(top_line)
        call wr2
        add hl,de
        call clamp_bottom
        ld (top_line),hl
        jp scr_to
c_pgup:
        ld hl,(top_line)
        call wr2
        or a
        sbc hl,de
        jr nc,.ok
        ld hl,0
.ok:    ld (top_line),hl
        call wr1
        add hl,de
        call clamp_bottom
        jr scr_to
c_halfdn:
        call wrh
        ld hl,(top_line)
        add hl,de
        call clamp_bottom
        ld (top_line),hl
        ld hl,(cur_line)
        call wrh
        add hl,de
        call clamp_bottom
        jr scr_to
c_halfup:
        ld hl,(top_line)
        call wrh
        or a
        sbc hl,de
        jr nc,.ok
        ld hl,0
.ok:    ld (top_line),hl
        ld hl,(cur_line)
        or a
        sbc hl,de
        jr nc,scr_to
        ld hl,0
        jr scr_to
c_scr_dn:                       ; Ctrl-E: the text up by one line
        ld hl,(top_line)
        ld de,(tot_lf)
        or a
        sbc hl,de
        ret nc
        ld hl,(top_line)
        inc hl
        ld (top_line),hl
        ld de,(cur_line)
        or a
        sbc hl,de
        ret c
        ret z
        ld hl,(top_line)
        jr scr_to
c_scr_up:                       ; Ctrl-Y: the text down by one line
        ld hl,(top_line)
        ld a,h
        or l
        ret z
        dec hl
        ld (top_line),hl
        call wr1
        add hl,de
        ld de,(cur_line)
        or a
        sbc hl,de
        ret nc
        ld hl,(top_line)
        call wr1
        add hl,de
; HL = line: cursor there at want_col
scr_to:
        call goto_line
        ld hl,(want_col)
        ld a,h
        and l
        inc a
        jp nz,goto_vcol
        call line_end
        jp clamp_normal

; ---------------------------------------------------------------------
; insert mode (A = 1 insert, 2 replace)
insert_mode:
        ld a,1
insert_mode2:
        ld (mode),a
        ld ix,rs_init           ; (Replace: no old characters kept yet)
        call far3
.mv:    call x_ins_mark         ; where the new text starts (Ctrl-U)
        jr .lp
.alt:   ld ix,xi_acc
        call x1c
.lp:    call get_key
        call clear_msg
        cp K_ESC
        jp z,.esc
        cp K_ENTER
        jr z,.enter
        cp K_ERASE
        jr z,.bs
        cp 8
        jr z,.bs
        cp K_DEL
        jp z,.del
        cp K_LEFT
        jp z,.left
        cp K_RIGHT
        jp z,.right
        cp K_UP
        jp z,.up
        cp K_DOWN
        jp z,.down
        cp K_TAB
        jr z,.tab
        cp ' '
        jr c,.ctl
        cp 0x80
        jr c,.ins
        cp 0xA0
        jr c,.alt               ; ALT + a key: accented letters
        cp 0xC0
        jr c,.lp                ; editing / cursor keys
.ins:   ld b,a
        ld a,(mode)
        cp 2
        jr nz,.i
        ld ix,rs_ovr            ; replace mode: overwrite (keeps the old
        call far3               ; character for BS)
.i:     ld a,b
        call ins_char
        jr nc,.lp
        ld hl,m_full
        call set_msg
        jr .lp
.enter: ld a,(mode)
        cp 2
        ld ix,rs_nl
        call z,far3
        ld a,LF
        call ins_char
        call auto_ind
        jr .lp
.ctl:   call x_ins_ctrl
        jr .lp
.tab:   ld a,(et_v)             ; expandtab: spaces
        or a
        ld a,K_TAB
        jr z,.ins
        call ins_sp
        jp .lp
.bs:    ld a,(mode)
        cp 2
        ld ix,rs_bs             ; Replace: the old character back
        jr z,.bs3
        call del_back
        jp .lp
.bs3:   call far3
        jp .lp
.del:   call del_fwd
        jp .lp
.left:  call at_bol
        call nz,left1
        jp .lp
.right: call at_eol
        call nz,right1
        jp .lp
.up:    call set_want
        call m_up
        jp .lp
.down:  call set_want
        call m_down
        jp .lp
.esc:   call x_ins_esc
        xor a
        ld (mode),a
        call at_bol
        call nz,left1
        jp set_want
