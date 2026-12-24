; ---------------------------------------------------------------------
; gd gD gO (from x_mg: A = the key after g).  CF = done (mfail set when
; it failed), NC = not ours
xm_g:   cp 'd'
        jr z,xg_d
        cp 'D'
        jr z,xg_d
        cp 'O'
        jr z,xg_o
        cp 'f'
        jp z,xg_f
        or a
        ret

; gO: the labels (a live grep of lines that start with a word; in BASIC
; of DEF lines); typing filters them by their beginning
xg_o:   ld a,(op_mode)
        or a
        jr nz,xg_fail
        ld ix,x_grep_init
        call far_a
        call sy_lang
        ld hl,xo_asm
        cp 1
        jr nz,.p
        ld hl,xo_bas
.p:     ld de,search_pat
        ld b,0
.c:     ld a,(hl)
        or a
        jr z,.e
        ld (de),a
        inc hl
        inc de
        inc b
        jr .c
.e:     ld a,b
        ld (pat_len),a
        ld ix,lg_run
        call far_a
        ld a,MT_EXCL
        ld (mtype),a
        scf
        ret
xo_asm: db '^\<',0
xo_bas: db 'DEF \<',0

xg_fail:
        ld a,1
        ld (mfail),a
        scf
        ret

; gd gD: to where the word under the cursor is defined: in assembler the
; label at a line start, in BASIC the line with that number; else (or
; when there is no such line) the first place of the word in the text.
; The pattern becomes the last search pattern (as in vim)
xg_d:   call xw_get
        jr nc,.w
        ld hl,m_noword
        call set_msg
        jr xg_fail
.w:     call sy_lang
        ld c,a
        ld a,c
        cp 2
        jr z,.lab
        dec a
        jr nz,.any
        ld hl,xw_buf            ; BASIC: a number?
        ld b,(hl)
        inc hl
.dg:    ld a,(hl)
        sub '0'
        cp 10
        jr nc,.any
        inc hl
        djnz .dg
.lab:   ld de,search_pat        ; ^word\>
        ld a,'^'
        ld (de),a
        inc de
        call xg_pat
        call xg_find
        jr nc,.ok
.any:   ld de,search_pat        ; \<word\>
        ld a,0x5C
        ld (de),a
        inc de
        ld a,'<'
        ld (de),a
        inc de
        call xg_pat
        call xg_find
        jr c,xg_fail
.ok:    ld a,MT_EXCL
        ld (mtype),a
        scf
        ret
; DE: + word + \> -> pat_len
xg_pat: ld hl,xw_buf
        ld c,(hl)
        ld b,0
        inc hl
        ldir
        ld a,0x5C
        ld (de),a
        inc de
        ld a,'>'
        ld (de),a
        inc de
        ld hl,-search_pat
        add hl,de
        ld a,l
        ld (pat_len),a
        ret
; search the pattern from the start of the text (forward from its last
; character, with the wrap).  CF = not found (the cursor stays)
xg_find:
        call cur_pos
        ld (xg_org),hl
        ld ix,x_srch_new        ; (a regex, no whole-word flag)
        call far_a
        xor a
        ld (search_dir),a
        call buf_len
        ld a,h
        or l
        scf
        ret z
        dec hl
        ld (xg_end),hl
        ld ix,goto_pos
        call far_a
        ld ix,do_search
        call far_a
        call cur_pos
        ld de,(xg_end)
        or a
        sbc hl,de
        jr z,.no
        call clear_msg          ; (no "search hit BOTTOM")
        or a
        ret
.no:    ld hl,(xg_org)
        ld ix,goto_pos
        call far_a
        scf
        ret
xg_org: dw 0
xg_end: dw 0

; the word (letters, digits, _) under or after the cursor in its line ->
; xw_buf (length, characters).  CF = none
xw_get: call cur_pos
.f:     call xw_ca
        cp 1
        jr z,.b
        cp 3
        scf
        ret z
        inc hl
        jr .f
.b:     ld a,h                  ; back to its start
        or l
        jr z,.s
        dec hl
        call xw_ca
        cp 1
        jr z,.b
        inc hl
.s:     ld de,xw_buf+1
        ld b,0
.c:     call xw_ca
        cp 1
        jr nz,.e
        ld a,(xw_ch)
        ld (de),a
        inc de
        inc hl
        inc b
        ld a,b
        cp 30
        jr c,.c
.e:     ld a,b
        ld (xw_buf),a
        or a
        ret
; HL = position -> A = class (char_class; 3 = line end), xw_ch
xw_ca:  push hl
        push bc
        call char_at
        jr nc,.c
        ld a,LF
.c:     ld (xw_ch),a
        push de
        call char_class
        pop de
        pop bc
        pop hl
        ret
xw_ch:  db 0
xw_buf: ds 31

; ---------------------------------------------------------------------
; gf: open the file named under the cursor: the text in quotes on the
; line (INCLUDE "x.inc"), else the name the cursor is on (a PROJECT.PRJ
; line).  Not absolute: beside the current file.  A buffer of its own
xg_f:   ld a,(op_mode)
        or a
        jp nz,xg_fail
        call cur_pos            ; the line into xf_ln, C = cursor column
        ld b,0
.bk:    ld a,h
        or l
        jr z,.ls
        dec hl
        push hl
        call char_at
        pop hl
        inc b
        cp LF
        jr nz,.bk
        inc hl
        dec b
.ls:    ld c,b
        ld de,xf_ln
        ld b,COLS
.cp:    push hl
        call char_at
        pop hl
        jr c,.ce
        cp LF
        jr z,.ce
        ld (de),a
        inc de
        inc hl
        djnz .cp
.ce:    xor a
        ld (de),a
        ld hl,xf_ln             ; a quote on the line?
.q:     ld a,(hl)
        or a
        jr z,.nq
        inc hl
        cp '"'
        jr z,.qt
        cp 0x27
        jr nz,.q
.qt:    ld b,a                  ; HL = the name, up to the same quote
        ld d,h
        ld e,l
.qe:    ld a,(hl)
        or a
        jr z,.got
        cp b
        jr z,.got
        inc hl
        jr .qe
.nq:    ld a,c                  ; the name the cursor is on
        cp COLS
        jr c,.c1
        ld a,COLS-1
.c1:    ld l,a
        ld h,0
        ld de,xf_ln
        add hl,de
.nb:    ld a,(hl)
        call xf_ch
        jr nz,.nb2
        ld a,l                  ; (back to its start)
        cp low xf_ln
        jr nz,.nb1
        ld a,h
        cp high xf_ln
        jr z,.ns
.nb1:   dec hl
        ld a,(hl)
        call xf_ch
        jr z,.nb1c
        inc hl
        jr .ns
.nb1c:  ld a,l
        cp low xf_ln
        jr nz,.nb1
        ld a,h
        cp high xf_ln
        jr nz,.nb1
.ns:    ld d,h
        ld e,l
.ne:    ld a,(hl)
        call xf_ch
        jr nz,.got
        inc hl
        jr .ne
.nb2:   ld hl,m_nofn            ; not on a name
        call set_msg
        jp xg_fail
.got:   or a                    ; DE..HL = the name
        sbc hl,de
        ld a,l
        or a
        jr z,.nb2
        ld b,l
        ld hl,iobuf+1           ; directory of the current file first
        ld a,(de)
        cp 0x5C
        jr z,.abs
        cp '/'
        jr z,.abs
        push de
        push bc
.cl:    ld a,(de)               ; (a : in it: a drive)
        inc de
        cp ':'
        jr z,.abs0
        djnz .cl
        pop bc
        pop de
        push de
        push bc
        ld de,fname
        ld a,(de)
        ld b,a
        inc de
        ld c,0
.d:     ld a,b
        or a
        jr z,.de
        ld a,(de)
        ld (hl),a
        inc de
        inc hl
        dec b
        cp 0x5C
        jr z,.ds
        cp '/'
        jr z,.ds
        cp ':'
        jr nz,.d
.ds:    ld c,l                  ; (the end of the directory so far)
        jr .d
.de:    ld a,c
        or a
        ld hl,iobuf+1
        jr z,.abs0
        ld l,c
        ld h,high (iobuf+1)
.abs0:  pop bc
        pop de
.abs:   ld a,(de)               ; the name, / as \
        cp '/'
        jr nz,.a1
        ld a,0x5C
.a1:    ld (hl),a
        inc de
        inc hl
        ld a,l
        cp low (iobuf+COLS)
        jr z,.ae
        djnz .abs
.ae:    ld a,l
        sub low (iobuf+1)
        ld (iobuf),a
        ld (hl),0
        call sys_in             ; is it there?
        ld a,CH_FILE
        ld de,iobuf
        EXOS 1
        push af
        ld a,CH_FILE
        EXOS 3
        call sys_out
        pop af
        or a
        jr z,.op
        ld hl,m_nofl
        ld de,msg_buf
        call xf_cpz
        ld hl,iobuf+1
        call xf_cpz
        ld hl,m_nofl2
        call xf_cpz
        xor a
        ld (de),a
        jp xg_fail
.op:    ld hl,iobuf+1           ; :e name
        ld de,cmd_buf
        ld bc,COLS
        ldir
        ld hl,cmd_buf
        ld (ex_arg),hl
        xor a
        ld (ex_bang),a
        ld ix,x_edit
        call far_a
        ld a,MT_EXCL
        ld (mtype),a
        scf
        ret
; Z = A is a character of a file name
xf_ch:  cp '!'
        jr c,.n
        cp '"'
        jr z,.n
        cp 0x27
        jr z,.n
        cp ','
        jr z,.n
        cp ';'
        jr z,.n
        cp '='
        jr z,.n
        cp 0x7F
        jr nc,.n
        cp a
        ret
.n:     or a                    ; (A <> 0 here, or 0 = the end: NZ)
        ret nz
        inc a
        ret
xf_cpz: ld a,(hl)
        or a
        ret z
        ld (de),a
        inc hl
        inc de
        jr xf_cpz
m_nofn: db 'E446: No file name under cursor',0
m_nofl: db "E447: Can't find file \"",0
m_nofl2: db '"',0
xf_ln:  ds COLS+1
