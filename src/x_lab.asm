; ---------------------------------------------------------------------
; gd gD gO (from x_mg: A = the key after g).  CF = done (mfail set when
; it failed), NC = not ours
xm_g:   cp 'd'
        jr z,xg_d
        cp 'D'
        jr z,xg_d
        cp 'O'
        jr z,xg_o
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
