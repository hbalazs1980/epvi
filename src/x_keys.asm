; =====================================================================
;  aux code: key replay and recording, . repeat, macros, marks
;  (runs in page 3; page 3 is the aux segment outside blit_row)
; =====================================================================
RPD     equ 4                   ; replay stack depth
NMARK   equ 34
MK_Q    equ 26                  ; '' (previous context)
MK_LT   equ 27                  ; '<
MK_GT   equ 28                  ; '>
MK_DOT  equ 29                  ; '.  last change
MK_INS  equ 30                  ; '^  where insert mode was left
MK_W0   equ 32                  ; the windows' cursors
MK_W1   equ 33

; get_key: replayed keys first, then the keyboard; every key is recorded
x_get_key:
        ld a,(rp_n)
        or a
        jr z,.real
        push hl
        push de
        push bc
        push ix
        call rp_next
        pop ix
        pop bc
        pop de
        pop hl
        jr nc,rec_key
.real:  call get_key_raw
; A = key: append it to the . recording and the macro recording
rec_key:
        push hl
        push af
        ld a,(dot_on)
        or a
        jr z,.m
        ld a,(dot_len)
        cp 0xFF
        jr nc,.m
        ld l,a
        ld h,high DOT_T
        pop af
        push af
        ld (hl),a
        ld hl,dot_len
        inc (hl)
.m:     ld a,(mac_on)
        or a
        jr z,.e
        ld a,(mac_len)
        cp 0xFF
        jr nc,.e
        ld l,a
        ld h,high MAC_T
        pop af
        push af
        ld (hl),a
        ld hl,mac_len
        inc (hl)
.e:     pop af
        pop hl
        ret

; next replayed key -> A.  CF = nothing left
rp_next:
        ld a,(rp_n)
        or a
        scf
        ret z
        call rp_top
        ld l,(ix+0)
        ld h,(ix+1)
        ld e,(ix+2)
        ld d,(ix+3)
        or a
        sbc hl,de
        jr nc,.end
        add hl,de
        ld a,(hl)
        inc hl
        ld (ix+0),l
        ld (ix+1),h
        or a
        ret
.end:   ld l,(ix+6)             ; one round done: again or pop
        ld h,(ix+7)
        dec hl
        ld (ix+6),l
        ld (ix+7),h
        ld a,h
        or l
        jr z,.pop
        ld a,(ix+4)
        ld (ix+0),a
        ld a,(ix+5)
        ld (ix+1),a
        jr rp_next
.pop:   ld hl,rp_n
        dec (hl)
        jr rp_next

rp_top: ld a,(rp_n)
        dec a
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld ix,rp_stk
        add ix,de
        ret

; replay BC keys from HL, DE times
rp_push:
        ld a,(rp_n)
        cp RPD
        ret nc
        inc a
        ld (rp_n),a
        push de
        call rp_top
        pop de
        ld (ix+0),l
        ld (ix+1),h
        ld (ix+4),l
        ld (ix+5),h
        add hl,bc
        ld (ix+2),l
        ld (ix+3),h
        ld (ix+6),e
        ld (ix+7),d
        ret

; HL = zero-terminated key list, A = key.  Z = in the list (A kept)
in_list:
        ld c,a
.lp:    ld a,(hl)
        or a
        jr z,.no
        cp c
        jr z,.yes
        inc hl
        jr .lp
.no:    inc a                   ; NZ
.yes:   ld a,c
        ret

; ---------------------------------------------------------------------
; normal_loop calls x_cmd_start with the command key (A kept) and
; x_cmd_end before the next command
x_cmd_start:
        push af
        xor a
        ld (mfail),a
        call cur_pos
        ld (jm_pos),hl
        ld hl,(cur_line)
        ld (jm_line),hl
        pop af
        ld (cmd_key),a
        ld hl,dot_excl
        call in_list
        jr z,.no
        ld hl,(count)
        ld (dot_cnt_t),hl
        ld (DOT_T),a
        ld a,1
        ld (dot_on),a
        ld (dot_len),a
        xor a
        ld (dot_chg),a
        ld a,c
        ret
.no:    xor a
        ld (dot_on),a
        ld a,c
        ret
dot_excl:   db 'u',0x12,'.',':','q','@',0

x_cmd_end:
        ld a,(reg_hold)         ; "x: for the next command only
        or a
        jr nz,.rh
        ld (reg_sel),a
.rh:    xor a
        ld (reg_hold),a
        ld a,(dot_on)
        or a
        jr z,.j
        xor a
        ld (dot_on),a
        ld a,(dot_chg)
        or a
        jr z,.j
        ld a,(dot_len)
        cp 0xFF
        jr nc,.j
        ld (dot_blen),a
        ld c,a
        ld b,0
        ld hl,DOT_T
        ld de,DOT_B
        ldir
        ld hl,(dot_cnt_t)
        ld (dot_cnt),hl
.j:     ld a,(cmd_key)
        ld hl,jump_keys
        call in_list
        jr nz,.f
        ld hl,(cur_line)
        ld de,(jm_line)
        or a
        sbc hl,de
        jr z,.f
        ld hl,(jm_pos)
        ld (marks+MK_Q*2),hl
.f:     xor a
        ld (cmd_key),a
        ld a,(mfail)            ; a failed motion stops macros
        or a
        ret z
        xor a
        ld (rp_n),a
        ret
jump_keys:  db 'G','g','/','?','n','N','*','#','%','{','}','H','M','L',"'",'`',':',0

; . : repeat the last change (a count replaces the old one)
x_dot:
        ld a,(dot_blen)
        or a
        ret z
        ld hl,(count)
        ld a,h
        or l
        jr nz,.c
        ld hl,(dot_cnt)
.c:     push hl
        ld hl,DOT_B             ; the keys, below the count digits
        ld a,(dot_blen)
        ld c,a
        ld b,0
        ld de,1
        call rp_push
        pop hl
        ld a,h
        or l
        ret z
        ld de,dot_num
        call fmt_dec
        ex de,hl
        ld de,dot_num
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ex de,hl
        ld de,1
        jp rp_push

; ---------------------------------------------------------------------
; q{a-z} ... q : record a macro.  @{a-z}, @@, @: : run it
x_q:    ld a,(mac_on)
        or a
        jr nz,.stop
        call get_key
        call reg_idx
        ret c
        ld (mac_reg),a
        xor a
        ld (mac_len),a
        inc a
        ld (mac_on),a
        ld hl,m_rec
        jp set_msg
.stop:  xor a
        ld (mac_on),a
        ld a,(mac_len)
        cp 0xFF
        jr nc,.long
        or a
        jr z,.e0
        dec a                   ; without the closing q
.e0:    ld (mac_len),a
        ld a,(mac_reg)
        call mac_del
        ld a,(mac_len)
        ld c,a
        ld b,0
        ld hl,(mac_used)
        add hl,bc
        inc hl
        inc hl
        ld de,MAC_E-MAC_B
        ex de,hl
        or a
        sbc hl,de
        jr c,.long
        ld hl,(mac_used)
        ld de,MAC_B
        add hl,de
        ld a,(mac_reg)
        ld (hl),a
        inc hl
        ld (hl),c
        inc hl
        ex de,hl
        ld hl,MAC_T
        ld a,b
        or c
        jr z,.nd
        ldir
.nd:    ld hl,(mac_used)
        ld a,(mac_len)
        add a,2
        ld e,a
        ld d,0
        add hl,de
        ld (mac_used),hl
        ret
.long:  ld hl,m_maclong
        jp set_msg

; A = key -> A = 0..25 for a..z.  CF = not a register name
reg_idx:
        sub 'a'
        ret c
        cp 26
        ccf
        ret

; A = register -> HL = its entry.  CF = none
mac_find:
        ld c,a
        ld hl,MAC_B
.lp:    push hl
        ld de,(mac_used)
        ld a,low MAC_B
        add a,e
        ld e,a
        ld a,high MAC_B
        adc a,d
        ld d,a
        or a
        sbc hl,de
        pop hl
        ccf
        ret c                   ; past the last entry
        ld a,(hl)
        cp c
        ret z
        inc hl
        ld e,(hl)
        ld d,0
        inc hl
        add hl,de
        jr .lp

; A = register: remove its macro
mac_del:
        call mac_find
        ret c
        push hl
        inc hl
        ld a,(hl)
        add a,2
        ld c,a
        ld b,0                  ; BC = entry size
        pop de                  ; DE = entry
        push bc
        ld h,d
        ld l,e
        add hl,bc               ; HL = next entry
        push hl
        ld hl,(mac_used)
        ld bc,MAC_B
        add hl,bc
        pop bc
        push bc
        or a
        sbc hl,bc               ; bytes after it
        ld b,h
        ld c,l
        pop hl
        ld a,b
        or c
        jr z,.nm
        ldir
.nm:    pop bc
        ld hl,(mac_used)
        or a
        sbc hl,bc
        ld (mac_used),hl
        ret

x_at:   call get_key
        cp ':'
        jr z,.ex
        cp '@'
        jr nz,.r
        ld a,(mac_last)
        jr .g
.r:     call reg_idx
        ret c
.g:     ld (mac_last),a
        call mac_find
        jr c,.none
        inc hl
        ld c,(hl)
        ld b,0
        inc hl
        push hl
        push bc
        call count1
        ex de,hl
        pop bc
        pop hl
        jp rp_push
.none:  ld hl,m_noreg
        jp set_msg
.ex:    ld hl,last_ex           ; @: repeats the last command line
        ld a,(hl)
        or a
        ret z
        ld de,cmd_buf
        ld bc,COLS
        ldir
        ld hl,cmd_buf
        jp x_ex_go

; ---------------------------------------------------------------------
; marks
x_m:    call get_key
        call mark_idx
        ret c
        call cur_pos
mark_set:                       ; A = mark index, HL = position
        add a,a
        ld e,a
        ld d,0
        push hl
        ld hl,marks
        add hl,de
        pop de
        ld (hl),e
        inc hl
        ld (hl),d
        ret

; A = mark index -> HL = position.  CF = not set
mark_get:
        add a,a
        ld e,a
        ld d,0
        ld hl,marks
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        and h
        inc a
        jr z,.no
        or a
        ret
.no:    scf
        ret

; A = key -> mark index.  CF = not a mark
mark_idx:
        cp 'a'
        jr c,.sp
        cp 'z'+1
        ccf
        ret c
        sub 'a'
        ret
.sp:    ld hl,mark_ch
        ld c,a
        ld b,MK_Q
.lp:    ld a,(hl)
        or a
        scf
        ret z
        cp c
        ld a,b
        ret z
        inc hl
        inc b
        jr .lp
mark_ch:    db "'<>.^",0

x_marks_reset:
        ld hl,marks
        ld b,NMARK*2
.lp:    ld (hl),0xFF
        inc hl
        djnz .lp
        ret

; ' and ` motions (A = the key)
m_mark: ld (mk_cmd),a
        call get_key
        cp '`'
        jr nz,.n
        ld a,"'"
.n:     call mark_idx
        jp c,mfailed
        push af
        call cur_pos
        ld (mk_from),hl
        pop af
        call mark_get
        jp c,mfailed
        push hl
        call buf_len
        pop de
        or a
        sbc hl,de
        jr nc,.ok
        add hl,de
        ex de,hl                ; past the end: the end
.ok:    ex de,hl
        call goto_pos
        ld hl,(mk_from)         ; the jump sets ''
        ld (marks+MK_Q*2),hl
        ld a,(mk_cmd)
        cp '`'
        ret z
        ld a,MT_LINE
        ld (mtype),a
        jp first_nb

; ---------------------------------------------------------------------
; the buffer changed: marks follow the text (all registers kept)
x_ins1: push af
        push bc
        push de
        push hl
        call cur_pos
        ld bc,1
        call adj_ins
        jr adj_ret
x_insb: push af                 ; ins_block: ib_len bytes at the cursor
        push bc
        push de
        push hl
        call cur_pos
        ld bc,(ib_len)
        call adj_ins
        jr adj_ret
x_del1: push af
        push bc
        push de
        push hl
        ld a,(adj_skip)
        or a
        jr nz,adj_ret
        call cur_pos
        ld bc,1
        call adj_del
adj_ret:
        pop hl
        pop de
        pop bc
        pop af
        ret
; del_n: BC characters (clamped to the end) in one step
x_deln: push af
        push bc
        push de
        push hl
        push bc
        call buf_len
        push hl
        call cur_pos
        ex de,hl
        pop hl
        or a
        sbc hl,de               ; HL = characters after the cursor
        pop bc
        push hl
        or a
        sbc hl,bc
        pop hl
        jr c,.cl
        ld h,b
        ld l,c
.cl:    ld b,h
        ld c,l
        ex de,hl
        call adj_del
        ld a,1
        ld (adj_skip),a
        jr adj_ret
x_adj_on:
        push af
        xor a
        ld (adj_skip),a
        pop af
        ret

; HL = position, BC = inserted length
adj_ins:
        ld (adj_p),hl
        ld (adj_n),bc
        ld a,1
        ld (dot_chg),a
        ld hl,marks
        ld b,NMARK
.lp:    ld e,(hl)
        inc hl
        ld d,(hl)
        ld a,d
        and e
        inc a
        jr z,.nx
        push hl
        ld hl,(adj_p)
        ex de,hl
        or a
        sbc hl,de
        jr c,.k                 ; before the change
        add hl,de
        ld de,(adj_n)
        add hl,de
        ex de,hl
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        inc hl
        jr .nx
.k:     pop hl
.nx:    inc hl
        djnz .lp
        ld hl,(adj_p)
        ld (marks+MK_DOT*2),hl
        ret

; HL = position, BC = deleted length
adj_del:
        ld (adj_p),hl
        ld (adj_n),bc
        ld a,1
        ld (dot_chg),a
        ld hl,marks
        ld b,NMARK
.lp:    ld e,(hl)
        inc hl
        ld d,(hl)
        ld a,d
        and e
        inc a
        jr z,.nx
        push hl
        ld hl,(adj_p)
        ex de,hl
        or a
        sbc hl,de               ; mark - pos
        jr c,.k
        ld de,(adj_n)
        or a
        sbc hl,de
        jr nc,.s
        ld hl,0
.s:     ld de,(adj_p)
        add hl,de
        ex de,hl
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        inc hl
        jr .nx
.k:     pop hl
.nx:    inc hl
        djnz .lp
        ld hl,(adj_p)
        ld (marks+MK_DOT*2),hl
        ret
