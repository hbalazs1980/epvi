; ---------------------------------------------------------------------
; IS-BASIC helpers: :renum [start [step]] and line numbers for new lines
RN_MAX  equ 1200                ; numbered lines :renum handles
RN_TOP  equ 9999                ; the largest IS-BASIC line number

; X = 1: a BASIC file (by its extension)
xb_isb: call sy_lang
        cp 1
        ret

; HL = position -> A = character there (LF past the end)
xb_ch:  push hl
        push bc
        push de
        call char_at
        jr nc,.c
        ld a,LF
.c:     pop de
        pop bc
        pop hl
        ret
; HL = position: the number there (blanks skipped first) -> DE, B =
; its digits, HL after them.  CF = no number
xb_num: call xb_ch
        cp ' '
        jr nz,.d
        inc hl
        jr xb_num
.d:     ld de,0
        ld b,0
.l:     call xb_ch
        sub '0'
        cp 10
        jr nc,.e
        push hl
        ld h,d
        ld l,e
        add hl,hl
        add hl,hl
        add hl,de
        add hl,hl
        ld e,a
        ld d,0
        add hl,de
        ex de,hl
        pop hl
        inc hl
        inc b
        ld a,b
        cp 6
        jr c,.l
.e:     ld a,b
        cp 1
        ret
; HL = position -> the start of the next line (CF = there is none)
xb_nl:  push de
.l:     call .end
        jr nc,.e
        call xb_ch
        inc hl
        cp LF
        jr nz,.l
        call .end
.e:     ccf
        pop de
        ret
.end:   push hl                 ; CF = HL before the end of the text
        ex de,hl
        call buf_len
        scf
        sbc hl,de
        ccf
        pop hl
        ret

; ---------------------------------------------------------------------
; after a new line in insert mode, o (from auto_ind): in a BASIC file
; the number between the line above and the one below (+10, or half
; way).  CF = done (no indent then)
xa_num: ld a,(xa_off)
        or a
        ret nz
        call xb_isb
        jr z,.bas
        or a                    ; (not BASIC: NC)
        ret
.bas:   call cur_pos            ; the line above: back over the LF
        ld a,h
        or l
        ret z
        dec hl
.b:     ld a,h
        or l
        jr z,.s
        dec hl
        call xb_ch
        cp LF
        jr nz,.b
        inc hl
.s:     call xb_num
        ccf
        ret nc                  ; (no number there)
        ld (xa_n),de
        ld hl,10
        add hl,de
        ld (xa_new),hl
        call cur_pos            ; the next line: after this one
        call xb_nl
        jr c,.ok
        call xb_num
        jr c,.ok
        ld hl,(xa_new)          ; new < M ?
        or a
        sbc hl,de
        jr c,.ok
        ex de,hl                ; half way: (N + M) / 2
        ld de,(xa_n)
        push hl
        or a
        sbc hl,de
        pop hl
        ld a,h
        or a
        jr nz,.h
        ld a,l
        cp 2
        ccf
        ret nc                  ; (no room between them)
.h:     add hl,de
        rr h
        rr l
        ld (xa_new),hl
.ok:    ld hl,(xa_new)
        ld de,RN_TOP+1
        or a
        sbc hl,de
        ret nc                  ; (above 9999: none)
        ld hl,(xa_new)
        ld de,linebuf
        call xb_d16
        ld a,' '
        ld (de),a
        inc de
        ld hl,-linebuf
        add hl,de
        ld b,h
        ld c,l
        ld hl,linebuf
        ld ix,ins_block
        call far_a
        scf
        ret
xa_off: db 0
xa_n:   dw 0
xa_new: dw 0

; :autonumber on | off
xa_cmd: ld hl,(ex_arg)
        ld a,(hl)
        cp 'o'
        jr nz,.bad
        inc hl
        ld a,(hl)
        ld b,0
        cp 'n'
        jr z,.s
        inc b
        cp 'f'
        jr nz,.bad
.s:     ld a,b
        ld (xa_off),a
        ret
.bad:   ld hl,m_xinv
        jp set_msg

; (from auto_ind: BC DE kept)
xa_nw:  push bc
        push de
        call xa_num
        pop de
        pop bc
        ret

; HL -> decimal at DE (no leading zeros)
xb_d16: push de
        ld de,xq_tmp
        ld bc,-10000
        call xq_d16.dg
        ld bc,-1000
        call xq_d16.dg
        ld bc,-100
        call xq_d16.dg
        ld bc,-10
        call xq_d16.dg
        ld a,l
        add a,'0'
        ld (de),a
        pop de
        ld hl,xq_tmp
        ld b,4
.z:     ld a,(hl)
        cp '0'
        jr nz,.c
        inc hl
        djnz .z
.c:     inc b
.cp:    ld a,(hl)
        ld (de),a
        inc hl
        inc de
        djnz .cp
        ret

; ---------------------------------------------------------------------
; :renum [start [step]] (100 10): the line numbers again, and the GOTO
; GOSUB THEN ELSE RESTORE RUN numbers that name them
xr_cmd: call xb_isb
        jr z,.bas
        ld hl,m_rnb
        jp set_msg
.bas:   ld hl,(ex_arg)
        ld de,100
        call xr_arg
        ret c
        ld (xr_st),de
        ld de,10
        call xr_arg
        ret c
        ld a,d
        or e
        jp z,xr_bad
        ld (xr_sp),de
        ; pass 1: the old numbers
        ld hl,0
        ld (xr_n),hl
.p1:    push hl
        call xb_num
        jr c,.p1n
        ld hl,(xr_n)
        ld bc,RN_MAX
        or a
        sbc hl,bc
        jp nc,.many
        add hl,bc
        push hl
        add hl,hl
        ld bc,xr_old
        add hl,bc
        ld (hl),e
        inc hl
        ld (hl),d
        pop hl
        inc hl
        ld (xr_n),hl
.p1n:   pop hl
        call xb_nl
        jr nc,.p1
        ld hl,(xr_n)            ; the last new number <= 9999 ?
        ld a,h
        or l
        jr z,.none
        dec hl
        ld de,(xr_sp)
        call xr_mul             ; HL = (n-1) * step (CF: too big)
        jr c,.big
        ld de,(xr_st)
        add hl,de
        jr c,.big
        ld de,RN_TOP+1
        sbc hl,de
        jr nc,.big
        ; pass 2: the text
        call cur_pos
        ld (xr_cur),hl
        ld hl,0
        ld (xr_i),hl
        ld (xr_p),hl
.ln:    ld hl,(xr_p)            ; a line: its own number
        call xb_num
        jr c,.rest
        ld a,b
        ld (xr_dg),a
        ld hl,(xr_i)
        push hl
        inc hl
        ld (xr_i),hl
        pop hl
        call xr_newi
        ld a,(xr_dg)
        ld b,a
        ld hl,(xr_p)
        call xr_put
.rest:  call xr_line            ; the numbers in the statements
        ld hl,(xr_p)
        call xb_nl
        ld (xr_p),hl
        jr nc,.ln
        ld hl,(xr_cur)
        ld ix,goto_pos
        call far_a
        ld ix,force_redraw
        call far_a
        ld hl,(xr_n)
        ld de,msg_buf
        call xb_d16
        ld hl,m_rnok
        jp xq_cpz0
.many:  pop hl
        ld hl,m_rnmany
        jp set_msg
.none:  ld hl,m_rnnone
        jp set_msg
.big:   ld hl,m_rnbig
        jp set_msg
xr_bad: ld hl,m_xinv
        call set_msg
        scf
        ret
m_rnb:  db 'E: :renum is for BASIC (.BAS) files',0
m_rnmany: db 'E: more than 1200 numbered lines',0
m_rnnone: db 'E: no line numbers',0
m_rnbig: db 'E: the numbers would go above 9999',0
m_rnok: db ' lines renumbered',0
xq_cpz0:
        call xq_cpz
        xor a
        ld (de),a
        ret
; HL = argument text: a number -> DE (else DE as it was), HL after it.
; CF = bad
xr_arg: ld a,(hl)
        cp ' '
        jr nz,.n
        inc hl
        jr xr_arg
.n:     or a
        ret z
        sub '0'
        cp 10
        jp nc,xr_bad
        ld de,0
.l:     ld a,(hl)
        sub '0'
        cp 10
        jr nc,.ok
        push hl
        ld h,d
        ld l,e
        add hl,hl
        add hl,hl
        add hl,de
        add hl,hl
        ld e,a
        ld d,0
        add hl,de
        ex de,hl
        pop hl
        inc hl
        ld a,d
        cp high (RN_TOP+1)
        jr c,.l
        jp xr_bad
.ok:    or a
        ret
; HL * DE -> HL (CF = above 65535)
xr_mul: ld b,h
        ld c,l
        ld hl,0
        ld a,16
.l:     add hl,hl
        ret c
        ex de,hl
        add hl,hl
        ex de,hl
        jr nc,.n
        add hl,bc
        ret c
.n:     dec a
        jr nz,.l
        ret
; HL = index -> xr_new = start + index * step
xr_newi:
        ld de,(xr_sp)
        call xr_mul
        ld de,(xr_st)
        add hl,de
        ld (xr_new),hl
        ret
; HL = position of a number (B digits, after blanks): xr_new instead;
; xr_p moves with the change
xr_put: push bc
.b:     call xb_ch              ; (over the blanks)
        cp ' '
        jr nz,.g
        inc hl
        jr .b
.g:     ld ix,goto_pos
        call far_a
        pop bc
        ld c,b
        ld b,0
        push bc
        ld ix,del_n
        call far_a
        ld hl,(xr_new)
        ld de,linebuf
        call xb_d16
        ld hl,-linebuf
        add hl,de
        ld b,h
        ld c,l
        pop de                  ; the old length
        push de
        push bc
        ld hl,linebuf
        ld ix,ins_block
        call far_a
        pop bc
        pop de
        or a                    ; xr_e: the end of the line moves too
        ld hl,(xr_e)
        sbc hl,de
        add hl,bc
        ld (xr_e),hl
        ret
; the statements of the line at xr_p: GOTO GOSUB THEN ELSE RESTORE RUN
; and their numbers (ON n GOTO a, b: all of them); not in strings, REM
; or ! comments
xr_line:
        ld hl,(xr_p)
        call xb_nl
        jr nc,.e
        call buf_len
        inc hl
.e:     dec hl
        ld (xr_e),hl            ; (the LF)
        ld hl,(xr_p)
        ld c,0                  ; C = 1: in a string
        ld b,' '                ; B = the character before
.lp:    ex de,hl
        ld hl,(xr_e)
        or a
        sbc hl,de
        ex de,hl
        ret z
        ret c
        call xb_ch
        cp '"'
        jr nz,.q
        ld a,c
        xor 1
        ld c,a
        ld a,'"'
.q:     bit 0,c
        jr nz,.nx
        cp '!'
        ret z
        call sy_isw             ; a word starts here?
        jr nc,.nx
        ld a,b
        call sy_isw
        jr c,.nx
        push bc
        call xr_word            ; DE = after it, Z = REM, A = 1: a list
        pop bc
        ret z
        jr c,.nx1
        ex de,hl
        push bc
        call xr_refs
        pop bc
        ld b,' '
        jr .lp
.nx1:   ex de,hl                ; (another word: after it)
        dec hl
        call xb_ch
        ld b,a
        inc hl
        jr .lp
.nx:    call xb_ch
        ld b,a
        inc hl
        jr .lp
; HL = a word: the next one.  DE = after it.  Z = REM; NC = a keyword
; with numbers (A = 1: GOTO GOSUB, a list), CF = another word
xr_word:
        ld de,sy_buf
        ld b,0
        push hl
.w:     call xb_ch
        call sy_isw
        jr nc,.we
        cp 'a'
        jr c,.u
        sub 0x20
.u:     ld (de),a
        inc de
        inc hl
        inc b
        ld a,b
        cp 8
        jr c,.w
.we:    xor a
        ld (de),a
        ex de,hl
        pop hl
        push de
        ld hl,xr_rem
        call xr_eq
        pop de
        jr nz,.k
        xor a                   ; Z
        ret
.k:     ld hl,xr_kw
.kl:    ld a,(hl)
        or a
        jr z,.no
        push de
        push hl
        inc hl
        call xr_eq
        pop hl
        pop de
        jr z,.yes
.ks:    inc hl
        ld a,(hl)
        or a
        jr nz,.ks
        inc hl
        jr .kl
.yes:   ld a,(hl)               ; 1 or 2 (NZ, NC)
        or a
        ret
.no:    scf
        ld a,1
        or a                    ; (NZ)
        scf
        ret
; HL = a word (0 at the end): Z = the same as sy_buf
xr_eq:  ld de,sy_buf
.l:     ld a,(de)
        cp (hl)
        ret nz
        or a
        ret z
        inc hl
        inc de
        jr .l
xr_rem: db 'REM',0
xr_kw:  db 1,'GOTO',0, 1,'GOSUB',0, 2,'THEN',0, 2,'ELSE',0
        db 2,'RESTORE',0, 2,'RUN',0, 0
; HL = after the keyword, A = 1: a list: each number as the new one
xr_refs:
        ld (xr_lst),a
.n:     ld (xr_q),hl            ; (with the blanks before it)
        call xb_num
        ret c
        ld a,b
        ld (xr_dg),a
        push hl
        call xr_find
        pop hl
        jr c,.cm
        ld a,(xr_dg)
        ld b,a
        ld hl,(xr_q)
        call xr_put
        ld hl,(xr_q)
        call xr_after
.cm:    call xb_ch              ; , and the next one (a list)
        cp ' '
        jr nz,.c
        inc hl
        jr .cm
.c:     cp ','
        ret nz
        ld a,(xr_lst)
        dec a
        ret nz
        inc hl
        jr .n
; HL = where the replaced number started (blanks before it skipped
; again): after its new digits
xr_after:
.b:     call xb_ch
        cp ' '
        jr nz,.d
        inc hl
        jr .b
.d:     call xb_ch
        sub '0'
        cp 10
        ret nc
        inc hl
        jr .d
; DE = old number -> xr_new.  CF = not a line of the text
xr_find:
        ld hl,xr_old
        ld bc,0                 ; index
.l:     push hl
        ld hl,(xr_n)
        or a
        sbc hl,bc
        pop hl
        scf
        ret z
        ld a,(hl)
        inc hl
        cp e
        jr nz,.n
        ld a,(hl)
        cp d
        jr z,.hit
.n:     inc hl
        inc bc
        jr .l
.hit:   ld h,b
        ld l,c
        call xr_newi
        or a
        ret
xr_st:  dw 0
xr_sp:  dw 0
xr_n:   dw 0
xr_i:   dw 0
xr_p:   dw 0
xr_e:   dw 0
xr_cur: dw 0
xr_new: dw 0
xr_lst: db 0
xr_dg:  db 0
xr_q:   dw 0
xr_old: ds RN_MAX*2
