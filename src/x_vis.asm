; =====================================================================
;  aux code: visual mode (v, V, gv) and text objects
; =====================================================================
x_v:    ld a,1
        jr vis_go
x_bigv: ld a,2
vis_go: ld (vis),a
        call cur_pos
        ld (vstart),hl
vis_loop:
        ld hl,0
        ld (count),hl
.k:     call get_key
        call clear_msg
        call count_digit
        jr nc,.k
        ld (nkey),a
        cp K_ESC
        jp z,vis_exit
        cp 'v'
        jr z,.v
        cp 'V'
        jr z,.bv
        cp 0x16                 ; Ctrl-V
        jr z,.cv
        cp 'o'
        jr z,.o
        cp 'O'
        jr z,.o
        cp 'i'
        jp z,.obj
        cp 'a'
        jr z,.obj
        ld a,(vis)
        cp 3
        jr nz,.nb
        ld a,(nkey)
        ld hl,blk_tab
        call tab_find
        jr c,.nb2
        call jp_hl
        jr vis_loop
.nb2:   ld a,(nkey)             ; other operators: on the whole lines
        ld hl,vis_tab
        call tab_find
        jp c,.mot
        ld a,2
        ld (vis),a
        jr .nb3
.nb:    ld a,(nkey)
        ld hl,vis_tab
        call tab_find
        jp c,.mot
.nb3:   call jp_hl
        jr vis_loop
.cv:    ld a,(vis)
        cp 3
        jp z,vis_exit
        ld a,3
        ld (vis),a
        jr vis_loop
.v:     ld a,(vis)
        cp 1
        jp z,vis_exit
        ld a,1
        ld (vis),a
        jp vis_loop
.bv:    ld a,(vis)
        cp 2
        jp z,vis_exit
        ld a,2
        ld (vis),a
        jp vis_loop
.o:     call cur_pos
        ld de,(vstart)
        ld (vstart),hl
        ex de,hl
        call goto_pos
        call set_want
        jp vis_loop
.obj:   push af                 ; (get_key may change B)
        call get_key
        ld c,a
        pop af
        ld ix,h_tobjn           ; (a count: more of them)
        call far3
        jp c,vis_loop
        ld hl,(to_s)
        ld (vstart),hl
        ld a,(to_type)
        cp MT_LINE
        jr nz,.oc
        ld a,2
        ld (vis),a
        ld hl,(to_e)            ; linewise: to_e is in the last line
        jr .oe
.oc:    ld hl,(to_e)
        ld de,(to_s)
        or a
        sbc hl,de
        add hl,de
        jr z,.oe
        dec hl                  ; inclusive end
.oe:    call goto_pos
        jp vis_loop
.mot:   ld a,(nkey)
        cp 'g'
        jr nz,.m2
        call get_key
        cp 'v'
        jp z,vis_loop
        ld (g_pend),a
        ld a,'g'
.m2:    xor a
        ld (op_mode),a
        ld a,(nkey)
        call do_motion
        jp c,vis_loop
        ld a,(keep_want)
        or a
        call z,set_want
        jp vis_loop

vis_tab:
        db 'd' : dw vo_d
        db 'x' : dw vo_d
        db K_DEL : dw vo_d
        db 'X' : dw vo_dl
        db 'D' : dw vo_dl
        db 'y' : dw vo_y
        db 'Y' : dw vo_yl
        db 'c' : dw vo_c
        db 's' : dw vo_c
        db 'C' : dw vo_cl
        db 'S' : dw vo_cl
        db 'R' : dw vo_cl
        db '>' : dw vo_ind
        db '<' : dw vo_und
        db '~' : dw vo_tg
        db 'u' : dw vo_lo
        db 'U' : dw vo_up
        db 'J' : dw vo_J
        db 'r' : dw vo_r
        db 'z' : dw vo_z
        db ':' : dw vo_ex
        db 'p' : dw vo_p
        db 'P' : dw vo_p
        db 0

; HL = table of (key, address), A = key -> HL = address.  CF = none
tab_find:
        ld c,a
.lp:    ld a,(hl)
        or a
        scf
        ret z
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        cp c
        jr nz,.lp
        ex de,hl
        or a
        ret

; leave visual mode: '< '> marks, gv remembers the mode
vis_exit:
        call vis_range
        ld a,(vis)
        ld (vis_last),a
        xor a
        ld (vis),a
        ld (vis_on),a
        ld a,(mtype)
        ret

; selection -> op_start, op_end, mtype; sets '< '>
vis_range:
        call cur_pos
        ld de,(vstart)
        or a
        sbc hl,de
        add hl,de
        jr nc,.o
        ex de,hl
.o:     ld (op_start),de
        ld (op_end),hl
        push hl
        ex de,hl
        ld a,MK_LT
        call mark_set
        pop hl
        ld a,MK_GT
        call mark_set
        ld a,(vis)
        cp 2
        ld a,MT_LINE
        jr z,.l
        ld a,MT_INCL
.l:     ld (mtype),a
        ret

vo_dl:  ld a,2
        ld (vis),a
vo_d:   ld a,'d'
vo_op:  pop hl                  ; leave the visual loop
        ld (op_key),a
        call vis_exit
        jp op_apply
vo_yl:  ld a,2
        ld (vis),a
vo_y:   ld a,'y'
        jr vo_op
vo_cl:  ld a,2
        ld (vis),a
vo_c:   ld a,(vis)
        cp 2
        ld a,'c'
        jr nz,vo_op
        pop hl                  ; c on whole lines keeps an empty line
        ld (op_key),a
        call vis_exit
        ld hl,(op_end)
        call goto_pos
        call line_end
        call cur_pos
        ld (op_end),hl
        ld hl,(op_start)
        call goto_pos
        call line_start
        call cur_pos
        ld (op_start),hl
        ld a,MT_EXCL
        ld (mtype),a
        jp op_apply
vo_ind: ld b,'>'
        jr vo_i2
vo_und: ld b,'<'
vo_i2:  call count1             ; 3> shifts three times
        ld a,l
        ld (ind_n),a
        ld a,b
        jr vo_op
vo_tg:  ld a,'~'
        jr vo_op
vo_lo:  ld a,'u'
        jr vo_op
vo_up:  ld a,'U'
        jr vo_op
vo_J:   call vis_exit
        ld hl,(op_end)
        call goto_pos
        ld hl,(cur_line)
        push hl
        ld hl,(op_start)
        call goto_pos
        pop hl
        ld de,(cur_line)
        or a
        sbc hl,de
        inc hl
        ld (count),hl
        pop hl                  ; leave visual mode
        jp c_J

vo_r:   call get_key
        pop hl                  ; leave the visual loop
        cp K_ESC
        jp z,vis_exit
        cp K_ENTER
        jr nz,.c
        ld a,LF
.c:     ld (r_ch),a
        call vis_exit
        ld a,(mtype)
        cp MT_LINE
        jr nz,.ch
        ld hl,(op_start)
        call goto_pos
        call line_start
        call cur_pos
        ld (op_start),hl
        ld hl,(op_end)
        call goto_pos
        call line_end
        call cur_pos
        ld (op_end),hl
        jr .go
.ch:    ld hl,(op_end)
        inc hl
        ld (op_end),hl
.go:    ld hl,(op_start)
        call goto_pos
.lp:    call pk                 ; (keys typed meanwhile are kept)
        call cur_pos
        ld de,(op_end)
        or a
        sbc hl,de
        jr nc,.dn
        call cur_char
        jr c,.dn
        cp LF
        jr z,.sk
        call del_fwd
        ld a,(r_ch)
        call ins_char
        jr .lp
.sk:    call right1
        jr .lp
.dn:    ld hl,(op_start)
        jp goto_pos

; zf in Visual mode: a fold of the lines (big machines)
vo_z:   call get_key
        pop hl                  ; leave the visual loop
        cp 'f'
        jp nz,vis_exit
        call vis_exit
        ld ix,fd_mkv
        jp x_dx

vo_ex:  call vis_exit
        pop hl
        ld a,1
        ld (vis_rng),a
        jp ex_command

; p in visual mode: the selection is replaced by the register
vo_p:   call vis_exit
        pop hl
        ld a,(mtype)
        cp MT_LINE
        jr nz,.ch
        ld hl,(op_start)
        ld (ra),hl
        ld hl,(op_end)
        call goto_pos
        call line_end
        call cur_pos
        ld (rb),hl
        ld hl,(ra)
        call goto_pos
        call line_start
        call cur_pos
        ld (ra),hl
        call del_lines
        call cur_pos            ; the next line moved up: put above it
        ld de,(ra)
        or a
        sbc hl,de
        jp z,c_P
        jp c_p
.ch:    ld hl,(op_start)
        call goto_pos
        ld hl,(op_end)
        ld de,(op_start)
        or a
        sbc hl,de
        inc hl
        ld b,h
        ld c,l
        call del_n
        jp c_P

; gv: the last selection again
x_gv:   ld a,(vis_last)
        or a
        ret z
        ld (vis),a
        ld a,MK_LT
        call mark_get
        ret c
        ld (vstart),hl
        ld a,MK_GT
        call mark_get
        ret c
        call goto_pos
        jp vis_loop

; redraw: the selection as physical addresses for render_row
x_vis_prep:
        ld a,(vis)
        ld (vis_on),a
        or a
        ret z
        cp 3
        jp z,bk_prep
        call cur_pos
        ld de,(vstart)
        or a
        sbc hl,de
        add hl,de
        jr nc,.o
        ex de,hl
.o:     inc hl                  ; DE = first, HL = after the last
        ld a,(vis)
        cp 2
        jr nz,.ph
        dec hl
        push hl
        ex de,hl
        call pos_bol
        ex de,hl
        pop hl
        push de
        call pos_eol
        inc hl
        pop de
.ph:    push hl
        ex de,hl
        call to_phys
        ld (vis_p0),hl
        pop hl
        call to_phys
        ld (vis_p1),hl
        ret

; HL = position -> physical address in the gap buffer
to_phys equ v_addr

; HL = position -> start of its line / position of its LF (or the end)
pos_bol equ f_bol
pos_eol equ f_eol

; render_row: HL = after the character, E = column
x_selcell:
        push hl
        push de
        dec hl
        ld de,(vis_p0)
        or a
        sbc hl,de
        jr c,.no
        add hl,de
        ld de,(vis_p1)
        or a
        sbc hl,de
        jr nc,.no
        pop de
        push de
        ld a,(vis_on)           ; block: only its columns
        cp 3
        jr nz,.in
        ld a,(bk_s0)
        ld l,a
        ld a,e
        cp l
        jr c,.no
        ld a,(bk_s1)
        cp e
        jr c,.no
.in:    ld a,(sel_c0)
        cp 0xFF
        jr nz,.s1
        ld a,e
        ld (sel_c0),a
.s1:    ld a,e
        inc a
        ld (sel_c1),a
.no:    pop de
        pop hl
        ret

; ---------------------------------------------------------------------
; text objects.  A = 'i' or 'a', C = object key.
; -> to_s, to_e (exclusive), to_type.  CF = no such object here
tobj:   ld (to_ia),a
        ld a,MT_EXCL
        ld (to_type),a
        ld a,c
        cp 'w'
        jr z,.w
        cp 'W'
        jr z,.bw
        cp 'p'
        jp z,to_para
        cp '"'
        jp z,to_quote
        cp "'"
        jp z,to_quote
        cp '`'
        jp z,to_quote
        ld hl,to_br
        ld b,10
.br:    ld a,(hl)
        cp c
        jr z,.bh
        inc hl
        inc hl
        inc hl
        djnz .br
        scf
        ret
.bh:    inc hl
        ld a,(hl)
        ld (pm_this),a          ; open
        inc hl
        ld a,(hl)
        ld (pm_other),a         ; close
        jp to_brk
.bw:    ld a,1
        jr .w2
.w:     xor a
.w2:    ld (bigword),a
        jp to_word
to_br:  db '(','(',')', ')','(',')', 'b','(',')'
        db '{','{','}', '}','{','}', 'B','{','}'
        db '[','[',']', ']','[',']', '<','<','>', '>','<','>'
to_br_e:

; class at position HL (3 at the end) -> A
cls_at: push hl
        push bc
        call char_at
        jr c,.e
        call char_class
        pop bc
        pop hl
        ret
.e:     pop bc
        pop hl
        ld a,3
        ret

to_word:
        call cur_pos
        call cls_at
        cp 3
        scf
        ret z
        ld (w_cls),a
        ld d,h
        ld e,l
.bk:    ld a,d                  ; back to the start of the run
        or e
        jr z,.bd
        dec de
        ex de,hl
        call cls_at
        ex de,hl
        ld c,a
        ld a,(w_cls)
        cp c
        jr z,.bk
        inc de
.bd:    ld (to_s),de
        call to_run             ; HL = after the run
        ld (to_e),hl
        ld a,(to_ia)
        cp 'i'
        ret z
        ld a,(w_cls)
        or a
        jr z,.bl
        ; aw on a word: + the blanks after it, or the blanks before
        call cls_at
        or a
        jr nz,.before
        ld (w_cls),a
        call to_run
        ld (to_e),hl
        or a
        ret
.before:
        ld hl,(to_s)
.bb:    ld a,h
        or l
        jr z,.bbd
        dec hl
        call cls_at
        or a
        jr z,.bb
        inc hl
.bbd:   ld (to_s),hl
        or a
        ret
.bl:    ; aw on blanks: + the word after them
        call cls_at
        cp 3
        jr z,.ok
        ld (w_cls),a
        call to_run
        ld (to_e),hl
.ok:    or a
        ret
; HL = position in a run of class w_cls -> HL = after the run
to_run: call cls_at
        ld c,a
        ld a,(w_cls)
        cp c
        ret nz
        inc hl
        jr to_run

; i" a": quotes on the current line
to_quote:
        ld a,c
        ld (to_q),a
        call cur_pos
        ld (to_c),hl
        call pos_bol
        ; walk the line: find the pair around (or after) the cursor
        ld de,0xFFFF            ; DE = open quote (none)
.lp:    push hl
        call char_at
        pop hl
        jr c,.no
        cp LF
        jr z,.no
        ld c,a
        ld a,(to_q)
        cp c
        jr nz,.nx
        ld a,d
        and e
        inc a
        jr nz,.close
        ld d,h                  ; an opening quote
        ld e,l
        jr .nx
.close: push hl                 ; HL = closing quote: does it contain the cursor?
        ld bc,(to_c)
        or a
        sbc hl,bc
        pop hl
        jr nc,.got
        ld de,0xFFFF
.nx:    inc hl
        jr .lp
.no:    scf
        ret
.got:   ld (to_e),hl
        inc de
        ld (to_s),de
        ld a,(to_ia)
        cp 'i'
        ret z
        ld hl,(to_s)
        dec hl
        ld (to_s),hl
        ld hl,(to_e)
        inc hl
        xor a                   ; + blanks after
        ld (w_cls),a
        call to_run
        ld (to_e),hl
        or a
        ret

; i( a( i{ ...: the enclosing pair
to_brk: call cur_pos
        ld (to_c),hl
        ; back to the unmatched open bracket (the cursor char counts)
        ld bc,0                 ; depth
        push hl
        call char_at
        pop hl
        jr c,.b1
        ld d,a
        ld a,(pm_other)
        cp d
        jr nz,.b1
        ld a,h                  ; on the close bracket: start before it
        or l
        jr z,.no
        dec hl
.b1:
.bl:    push hl
        call char_at
        pop hl
        jr c,.bn
        ld d,a
        ld a,(pm_this)
        cp d
        jr nz,.bc
        ld a,b
        or c
        jr z,.open
        dec bc
        jr .bn
.bc:    ld a,(pm_other)
        cp d
        jr nz,.bn
        inc bc                  ; a nested close bracket
.bn:    ld a,h
        or l
        jr z,.no
        dec hl
        call pk
        jr .bl
.no:    ld ix,h_tbn             ; not in a block: the next one (vim 9.1)
        jp far3
.open:  ld (to_s),hl
        ; forward to the matching close bracket
        ld bc,0
.fl:    inc hl
        push hl
        call char_at
        pop hl
        jr c,.no
        ld d,a
        ld a,(pm_this)
        cp d
        jr nz,.fc
        inc bc
        jr .fl
.fc:    ld a,(pm_other)
        cp d
        jr nz,.fl
        ld a,b
        or c
        jr z,.close
        dec bc
        jr .fl
.close: inc hl
        ld (to_e),hl            ; a(: open .. close
        ld a,(to_ia)
        cp 'a'
        ret z
        dec hl
        ld (to_e),hl
        ld hl,(to_s)
        inc hl
        ld (to_s),hl
        ; i{ with the brackets on their own lines: whole lines
        call char_at
        cp LF
        ret nz
        ld hl,(to_e)
        ld b,h
        ld c,l
.ws:    dec hl
        push hl
        call char_at
        pop hl
        cp ' '
        jr z,.ws
        cp K_TAB
        jr z,.ws
        cp LF
        ret nz                  ; text before the close bracket
        ld de,(to_s)
        inc de                  ; first line after the open bracket
        or a
        sbc hl,de
        jr c,.empty
        add hl,de
        ld (to_e),hl            ; the LF of the last inner line
        ld (to_s),de
        ld a,MT_LINE
        ld (to_type),a
        or a
        ret
.empty: ld (to_s),bc            ; nothing inside
        ld (to_e),bc
        or a
        ret

; ip ap: paragraph (linewise)
to_para:
        ld a,MT_LINE
        ld (to_type),a
        call cur_pos
        call pos_bol
        call line_blank
        ld (w_cls),a
        call para_back
        ld (to_s),hl
        call cur_pos
        call pos_bol
        call para_fwd
        ld a,(to_ia)
        cp 'i'
        jr z,.e
        ld a,(w_cls)
        xor 1
        ld (w_cls),a
        push hl
        call pos_eol
        inc hl
        call buf_len_cmp
        pop hl
        jr nc,.bk
        push hl
        call pos_eol
        inc hl
        call para_fwd
        pop de
.e:     ld (to_e),hl
        or a
        ret
.bk:    push hl                 ; nothing after it: the blank lines before
        ld hl,(to_s)
        call para_back
        ld (to_s),hl
        pop hl
        jr .e
; HL = position: C = 0 if HL is past the end
buf_len_cmp:
        push hl
        call buf_len
        pop de
        or a
        sbc hl,de               ; CF = past the end
        ccf
        ex de,hl
        ret
; HL = line start -> A = 1 if the line is blank
line_blank:
        push hl
.lp:    push hl
        call char_at
        pop hl
        jr c,.y
        cp LF
        jr z,.y
        cp ' '
        jr z,.n
        cp K_TAB
        jr nz,.no
.n:     inc hl
        jr .lp
.y:     pop hl
        ld a,1
        ret
.no:    pop hl
        xor a
        ret
; HL = line start: back over lines with the same blankness
para_back:
.lp:    ld a,h
        or l
        ret z
        push hl
        dec hl
        call pos_bol
        call line_blank
        ld c,a
        ld a,(w_cls)
        cp c
        jr nz,.st
        pop de
        jr .lp
.st:    pop hl
        ret
; HL = line start -> HL = LF of the last line with the same blankness
para_fwd:
.lp:    call pos_eol
        push hl
        inc hl
        call buf_len_cmp
        jr nc,.st
        call line_blank
        ld c,a
        ld a,(w_cls)
        cp c
        jr nz,.st
        pop de
        jr .lp
.st:    pop hl
        ret
