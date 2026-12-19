; =====================================================================
;  aux code: regular expressions (vim "magic" subset) for / ? :s :g
;  .  [abc] [a-z] [^x]  *  \+  \=  \?  ^  $  \< \>
;  \s \S \d \D \w \W \a \A \l \u \t   \x = x
;  Matches stay inside one line.
; =====================================================================

; Z = search_pat matches at s_p; m_len = its length
rx_at:  ld hl,search_pat
        ld a,(pat_len)
        ld e,a
        ld d,0
        add hl,de
        ld (rx_pe),hl
        ld de,search_pat
        ld hl,(s_p)
        ld a,(pat_len)
        or a
        jr z,.no
        ld a,(de)
        cp '^'
        jr nz,.go
        ld a,h                  ; ^: only at a line start
        or l
        jr z,.bol
        push hl
        dec hl
        call char_at
        pop hl
        cp LF
        jr nz,.no
.bol:   inc de
.go:    call rx_m
        ret nz
        ld hl,(rx_end)
        ld de,(s_p)
        or a
        sbc hl,de
        ld (m_len),hl
        xor a
        ret
.no:    or 1
        ret

; CF = HL is before the pattern end
rx_lt:  push de
        ld de,(rx_pe)
        or a
        sbc hl,de
        add hl,de
        pop de
        ret

; DE = pattern, HL = text position.  Z = the rest matches (rx_end)
rx_m:   ex de,hl
        call rx_lt
        ex de,hl
        jr c,.atom
        ld (rx_end),hl          ; the pattern is used up
        xor a
        ret
.atom:  ld a,(de)
        cp '$'
        jr nz,.esc
        push hl                 ; $ as the last character: line end
        ld h,d
        ld l,e
        inc hl
        call rx_lt
        pop hl
        jr c,.gen
        push hl
        call char_at
        pop hl
        jr c,.eol
        cp LF
        jr nz,.fail
.eol:   ld (rx_end),hl
        xor a
        ret
.esc:   cp 0x5C
        jr nz,.gen
        inc de
        ld a,(de)
        dec de
        cp '<'
        jr z,.bow
        cp '>'
        jr nz,.gen
        ; \> : a word character before, none here
        ld a,h
        or l
        jr z,.fail
        dec hl
        call rx_wch
        inc hl
        jr nz,.fail
        call rx_wch
        jr z,.fail
        jr .zw
.bow:   call rx_wch           ; \< : a word character here, none before
        jr nz,.fail
        ld a,h
        or l
        jr z,.zw
        dec hl
        call rx_wch
        inc hl
        jr z,.fail
.zw:    inc de
        inc de
        jr rx_m
.deep:  pop af
.fail:  or 1
        ret
.gen:   call rx_parse           ; BC = after the quantifier, A = min
        push af
        push hl
        ld hl,(rx_max)
        dec hl
        ld a,h
        or l
        pop hl
        jr nz,.quant0
        pop af
        push hl                 ; exactly one: no backtracking needed
        call char_at
        pop hl
        jr c,.fail
        call atom_ok
        jr nz,.fail
        inc hl
        ld d,b
        ld e,c
        jp rx_m
.quant0: pop af
.quant: ld ix,0                 ; (a small stack: give up when deep)
        add ix,sp
        push af
        ld a,ixh
        cp 0x3F
        jr c,.deep
        pop af
        push af
        push bc
        push de
        push hl
        ld bc,0                 ; as many as possible
.cnt:   push hl
        ld hl,(rx_max)
        or a
        sbc hl,bc
        pop hl
        jr z,.try
        push hl
        call char_at
        pop hl
        jr c,.try
        call atom_ok
        jr nz,.try
        inc bc
        inc hl
        jr .cnt
.try:   ld ix,0                 ; then fewer, until the rest matches
        add ix,sp
        ld a,b
        or a
        jr nz,.ge
        ld a,c
        cp (ix+7)
        jr c,.f4
.ge:    push bc
        push hl
        ld e,(ix+4)
        ld d,(ix+5)
        call rx_m
        pop hl
        pop bc
        jr z,.ok4
        ld a,b
        or c
        jr z,.f4
        dec bc
        dec hl
        jr .try
.ok4:   ld hl,8
        add hl,sp
        ld sp,hl
        xor a
        ret
.f4:    ld hl,8
        add hl,sp
        ld sp,hl
        or 1
        ret

; DE = atom -> BC = the pattern after it and its quantifier,
; A = minimum count, rx_max = maximum
rx_parse:
        push hl
        ld h,d
        ld l,e
        ld a,(hl)
        inc hl
        cp 0x5C
        jr nz,.nb
        call rx_lt
        jr nc,.q
        inc hl
        jr .q
.nb:    cp '['
        jr nz,.q
        push hl
        call cls_end
        pop bc
        jr nc,.q                ; HL after the ]
        ld h,b                  ; no ]: a plain [
        ld l,c
.q:     ld bc,1
        ld (rx_max),bc
        call rx_lt
        jr nc,.one
        ld a,(hl)
        cp '*'
        jr nz,.q2
        inc hl
        ld bc,0xFFFF
        ld (rx_max),bc
        xor a
        jr .ret
.q2:    cp 0x5C
        jr nz,.one
        inc hl
        call rx_lt
        jr nc,.bk
        ld a,(hl)
        cp '+'
        jr z,.plus
        cp '='
        jr z,.opt
        cp '?'
        jr z,.opt
.bk:    dec hl
.one:   ld a,1
        jr .ret
.plus:  inc hl
        ld bc,0xFFFF
        ld (rx_max),bc
        ld a,1
        jr .ret
.opt:   inc hl
        xor a
.ret:   ld b,h
        ld c,l
        pop hl
        ret

; HL = just after [ -> HL after the closing ].  CF = there is none
cls_end:
        call rx_lt
        ccf
        ret c
        ld a,(hl)
        cp '^'
        jr nz,.f
        inc hl
.f:     call rx_lt
        ccf
        ret c
        ld a,(hl)               ; ] first is a plain ]
        cp ']'
        jr nz,.lp
        inc hl
.lp:    call rx_lt
        ccf
        ret c
        ld a,(hl)
        inc hl
        cp ']'
        jr nz,.lp
        or a
        ret

; DE = atom, A = character.  Z = it matches (BC DE HL kept)
atom_ok:
        cp LF
        jr nz,.go
        or a                    ; (NZ)
        ret
.go:    push bc
        push hl
        ld c,a
        call case2              ; B = the other case (or the same)
        ld h,d
        ld l,e
        ld a,(hl)
        cp '.'
        jp z,.yes
        cp 0x5C
        jr z,.esc
        cp '['
        jr z,.cls
.lit:   ld a,(hl)
        cp c
        jp z,.yes
        cp b
        jp z,.yes
        jp .no
.esc:   inc hl
        call rx_lt
        jr c,.e2
        dec hl
        jr .lit
.e2:    ld a,(hl)
        push hl
        ld hl,esc_tab
.et:    cp (hl)
        jr z,.ef
        inc hl
        inc hl
        inc hl
        bit 7,(hl)
        jr z,.et
        pop hl                  ; not a class: the character itself
        jr .lit
.ef:    inc hl
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ex (sp),hl
        ret                     ; to the test: C = char, HL, BC on stack
.cls:   inc hl
        ld a,(hl)
        push hl
        call cls_end
        pop hl
        jr nc,.cv
        ld h,d                  ; no ]: a plain [
        ld l,e
        jr .lit
.cv:    xor a
        ld (rx_neg),a
        ld a,(hl)
        cp '^'
        jr nz,.c1
        ld a,1
        ld (rx_neg),a
        inc hl
.c1:    ld a,(hl)               ; the first item may be ]
        jr .item
.cl:    ld a,(hl)
        cp ']'
        jr z,.cend
.item:  inc hl
        push af
        ld a,(hl)
        cp '-'
        jr nz,.single
        inc hl
        ld a,(hl)
        cp ']'
        jr z,.dash
        pop af                  ; range A .. (HL)
        push de
        ld e,a
        ld d,(hl)
        inc hl
        ld a,c
        call in_rng
        jr z,.hitp
        ld a,b
        call in_rng
.hitp:  pop de
        jr z,.hit
        jr .cl
.dash:  dec hl                  ; x- at the end: x and -
.single:
        pop af
        cp c
        jr z,.hit
        cp b
        jr z,.hit
        jr .cl
.hit:   ld a,(hl)               ; skip to the ]
        inc hl
        cp ']'
        jr nz,.hit
        ld a,(rx_neg)
        or a
        jr z,.yes
        jr .no
.cend:  ld a,(rx_neg)
        or a
        jr nz,.yes
.no:    pop hl
        pop bc
        or 1
        ret
.yes:   pop hl
        pop bc
        xor a
        ret
; E <= A <= D : Z
in_rng: cp e
        jr c,.n
        push bc
        ld b,a
        ld a,d
        cp b
        ld a,b
        pop bc
        jr c,.n
        cp a
        ret
.n:     or 1
        ret
; C = char -> B = the other case when ignoring case, else C
case2:  ld b,c
        ld a,(s_ic)
        or a
        ret z
        ld a,c
        or 0x20
        cp 'a'
        ret c
        cp 'z'+1
        ret nc
        ld a,c
        xor 0x20
        ld b,a
        ret

; \x classes: char, test routine (C = the character).  End: 0x80
esc_tab:
        db 'd' : dw t_dig
        db 'D' : dw t_ndig
        db 's' : dw t_sp
        db 'S' : dw t_nsp
        db 'w' : dw t_word
        db 'W' : dw t_nword
        db 'a' : dw t_alpha
        db 'A' : dw t_nalpha
        db 'l' : dw t_low
        db 'u' : dw t_up
        db 't' : dw t_tab
        db 0x80
t_res:  pop hl                  ; Z/NZ from the test
        pop bc
        ret
t_not:  pop hl
        pop bc
        jr z,.n
        xor a
        ret
.n:     or 1
        ret
t_dig:  call is_dig
        jr t_res
t_ndig: call is_dig
        jr t_not
t_sp:   call is_sp
        jr t_res
t_nsp:  call is_sp
        jr t_not
t_word: call is_word
        jr t_res
t_nword: call is_word
        jr t_not
t_alpha: call is_alpha
        jr t_res
t_nalpha: call is_alpha
        jr t_not
t_low:  push de
        ld a,c
        ld de,'z'*256+'a'
        call in_rng
        pop de
        jr t_res
t_up:   push de
        ld a,c
        ld de,'Z'*256+'A'
        call in_rng
        pop de
        jr t_res
t_tab:  ld a,c
        cp 9
        jr t_res
is_dig: ld a,c
        cp '0'
        jr c,.n
        cp '9'+1
        jr nc,.n
        cp a
        ret
.n:     or 1
        ret
is_sp:  ld a,c
        cp ' '
        ret z
        cp 9
        ret
is_alpha:
        ld a,c
        or 0x20
        cp 'a'
        jr c,.n
        cp 'z'+1
        jr nc,.n
        cp a
        ret
.n:     or 1
        ret
is_word:
        call is_alpha
        ret z
        call is_dig
        ret z
        ld a,c
        cp '_'
        ret

; Z = a word character at position HL (a copy of wchar_at)
rx_wch: push hl
        push bc
        call char_at
        jr c,.n
        ld c,a
        xor a
        ld (bigword),a
        ld a,c
        call char_class
        pop bc
        pop hl
        cp 1
        ret
.n:     pop bc
        pop hl
        or 1
        ret
