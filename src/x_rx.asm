; =====================================================================
;  aux code: regular expressions (vim "magic" subset) for / ? :s :g
;  .  [abc] [a-z] [^x]  *  \+  \=  \?  ^  $  \< \>
;  \s \S \d \D \w \W \a \A \l \u \t   \x = x
;  \( \) groups (* \+ \= after them too), \| alternatives, \1-\9
;  Matches stay inside one line.  Runs in the help segment (far3).
;  A group being matched is an entry on cs_buf: GS (its first branch),
;  R (the pattern after it), its start in the text, q (bits 0-3 number,
;  6 at least once, 7 repeated).  At its \) the entry comes off, the
;  capture is set and matching goes on at R (or at GS again).
; =====================================================================

; Z = search_pat matches at s_p; m_len = its length
; Z = search_pat matches at s_p (m_len).  When the gap in page 1 is big,
; it is the stack meanwhile (the text does not change while matching):
; groups that repeat many times need a deep one.  (iy) = the stack's limit
rx_at:  call rx_a0
        ret nz
        xor a                   ; (128 KB: Z)
        ld ix,xx_ne             ; :s///g: an empty match just after a
        jp farDx                ; match does not count (as in vim)
rx_a0:  ld iy,rx_lh
        ld (iy+0),0x3F          ; (page 0: down to 0x3F00)
        ld hl,(ge)
        bit 7,h
        jr z,.t
        ld hl,0x8000
.t:     ld de,(gs)
        or a
        sbc hl,de
        jr c,rx_bd
        ld a,h
        cp 6
        jr c,rx_bd              ; (less than 1.5 KB)
        add hl,de
        inc d
        inc d
        ld (iy+0),d             ; down to gs + 512 or so
        ex de,hl
        ld hl,0
        add hl,sp
        ex de,hl
        ld sp,hl
        push de                 ; the old stack
        call rx_bd
        pop hl
        ld sp,hl
        ret
rx_bd:  ld a,(pat_len)
        or a
        jr nz,.go
        inc a                   ; (no pattern: NZ)
        ret
.go:    ld hl,search_pat
        ld e,a
        ld d,0
        add hl,de
        ld (rx_pe),hl
        call rx_chk             ; (a new pattern: its first characters)
        ld a,(rx_fa)
        or a
        jr nz,.any
        ld hl,(s_p)             ; can a match start with this character?
        call char_at
        jr c,.no
        call fs_bit
        and (hl)
        jr z,.no
.any:   ld hl,rg_dt             ; no captures yet (a failed try leaves
        ld a,(hl)               ; them as they were)
        or a
        jr z,.cc
        ld (hl),0
        ld hl,rg_s+2
        ld b,36
.cl:    ld (hl),0
        inc hl
        djnz .cl
.cc:    ld a,(rx_lit)           ; a plain string: compare it in place
        or a
        jr nz,rx_fast
.full:  ld hl,cs_buf
        ld (cs_p),hl
        ld de,search_pat
.alt:   push de                 ; each top-level alternative
        ld hl,(s_p)
        call rx_m
        pop hl
        jr z,.ok
        push hl                 ; (no | in it: no more alternatives)
        ld hl,search_pat
        ld a,(pat_len)
        ld c,a
        ld b,0
        ld a,'|'
        cpir
        pop hl
        jr nz,.no
.nx:    call rx_scan
        or a
        jr z,.no
        inc hl
        inc hl
        cp '|'
        jr nz,.nx
        ex de,hl
        jr .alt
.ok:    ld a,1
        ld (rg_dt),a
        ld hl,(rx_end)
        ld de,(s_p)
        or a
        sbc hl,de
        ld (m_len),hl
        xor a
        ret
.no:    or 1
        ret
rx_fast:                        ; a plain string: compare it in place
        ld hl,(s_p)
        call v_addrw
        jr c,rx_bd.full
        ex de,hl                ; DE = its address
        ld hl,(gs)
        or a
        sbc hl,de
        jr nc,.bg               ; before the gap: up to it
        ld hl,(tend)
        or a
        sbc hl,de
.bg:    ld a,(pat_len)
        ld b,a
        inc h
        dec h
        jr nz,.lc
        ld a,l
        cp b
        jr c,rx_bd.full              ; (it runs past the gap or the window)
.lc:    ex de,hl
        ld de,search_pat
.lcl:   ld c,(hl)
        ld a,(de)
        push bc
        call rx_ceq
        pop bc
        jr nz,rx_bd.no
        inc hl
        inc de
        djnz .lcl
        ld a,(pat_len)
        ld l,a
        ld h,b                  ; (B = 0)
        ld (m_len),hl
        xor a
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
        jp rx_close             ; the pattern is used up
.atom:  ld a,(de)
        cp '^'
        jr z,.bol
        cp '$'
        jr nz,.esc
        push hl                 ; $ before the end, \| or \): line end
        ld h,d
        ld l,e
        inc hl
        call rx_eoa
        pop hl
        jp nz,.gen
        push hl
        call char_at
        pop hl
        jr c,.eol
        cp LF
        jp nz,.fail
.eol:   inc de
        jp rx_m
.bol:   push hl                 ; ^ first (or after \( \|): line start
        ld hl,search_pat
        or a
        sbc hl,de
        jr z,.b1
        ld h,d
        ld l,e
        dec hl
        ld a,(hl)
        cp '('
        jr z,.b0
        cp '|'
        jr nz,.b9
.b0:    dec hl
        ld a,(hl)
        cp 0x5C
        jr nz,.b9
.b1:    pop hl
        ld a,h
        or l
        jr z,.eol
        push hl
        dec hl
        call char_at
        pop hl
        cp LF
        jr z,.eol
        jr .fail
.b9:    pop hl
        jr .gen
.esc:   cp 0x5C
        jr nz,.gen
        inc de
        ld a,(de)
        dec de
        cp '<'
        jr z,.bow
        cp '('
        jp z,rx_open
        cp ')'
        jp z,rx_close
        cp '|'
        jp z,rx_bar
        cp '1'
        jr c,.e2
        cp '9'+1
        jp c,rx_bref
.e2:    cp '>'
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
        jp rx_m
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
        cp (iy+0)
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

; DE = just after an atom: rx_parse for its quantifier only
rx_pq:  push hl
        ld h,d
        ld l,e
        jr rx_parse.q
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
        cp '{'
        jr z,.brc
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
.brc:   push de
        ld ix,xx_rxb            ; \{n,m} (256 KB: the X segment reads it)
        call farDx              ; -> BC after it, A min, DE max; CF = done
        jr nc,.bk0
        ld (rx_max),de
        pop de
        ld h,b
        ld l,c
        jr .ret
.bk0:   pop de
        jr .bk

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
; Z = a word character at position HL
rx_wch: push hl
        push bc
        call char_at
        jr c,.n
        ld c,a
        call is_word
        pop bc
        pop hl
        ret
.n:     pop bc
        pop hl
        or 1
        ret

; Z = HL is at the end of a branch: the pattern end, \| or \)
rx_eoa: call rx_lt
        jr nc,.y
        ld a,(hl)
        cp 0x5C
        ret nz
        inc hl
        ld a,(hl)
        cp '|'
        ret z
        cp ')'
        ret
.y:     xor a
        ret

; HL = pattern -> HL at the first \| or \) not inside a group that starts
; after HL: A = '|' or ')'; at the end A = 0 (BC DE changed)
rx_scan:
        ld c,0                  ; depth
.lp:    call rx_lt
        jr nc,.end
        ld a,(hl)
        cp '['
        jr z,.cls
        cp 0x5C
        jr nz,.n1
        inc hl
        call rx_lt
        jr nc,.end
        ld a,(hl)
        dec hl
        cp '('
        jr z,.op
        cp '|'
        jr z,.top
        cp ')'
        jr nz,.n2
.top:   inc c
        dec c
        ret z
        cp '|'
        jr z,.n2
        dec c
        jr .n2
.op:    inc c
.n2:    inc hl
.n1:    inc hl
        jr .lp
.cls:   inc hl
        push hl
        call cls_end
        pop de
        jr nc,.lp               ; HL after the ]
        ex de,hl                ; no ]: a plain [
        jr .lp
.end:   xor a
        ret

; DE = a \( -> A = its number (1-9; 9 after that too).  HL DE kept
rx_gno: push hl
        ld hl,search_pat
        ld b,1
.lp:    or a
        sbc hl,de
        add hl,de
        jr nc,.e
        ld a,(hl)
        inc hl
        cp 0x5C
        jr nz,.lp
        ld a,(hl)
        inc hl
        cp '('
        jr nz,.lp
        inc b
        jr .lp
.e:     ld a,b
        cp 10
        jr c,.ok
        ld a,9                  ; (vim: E51)
.ok:    pop hl
        ret

; rx_m at a \( (DE), HL = text
rx_open:
        push hl                 ; text
        call rx_gno
        ld h,d
        ld l,e
        inc hl
        inc hl
        push hl                 ; GS
        push af                 ; its number
.f:     call rx_scan            ; to its \)
        or a
        jr z,.fe
        inc hl
        inc hl
        cp ')'
        jr nz,.f
.fe:    ld d,h
        ld e,l
        call rx_pq              ; BC = R, A = min, rx_max
        rrca
        rrca                    ; min 1 -> 0x40
        ld e,a
        ld a,(rx_max+1)
        and 0x80                ; more than once -> 0x80
        or e
        ld e,a
        pop af
        or e                    ; A = q
        pop de                  ; GS
        pop hl                  ; text
        push af
        push bc
        push hl
        call rx_ent
        pop hl
        pop de                  ; R
        pop bc                  ; B = q
        ret z
        bit 6,b                 ; may be left out: the rest without it
        jp z,rx_m
        ret

; the group entry (DE GS, BC R, HL start, A q) on cs_buf, then its
; branches.  Z = the whole pattern matched
rx_ent: push hl
        push de
        ld hl,(cs_p)
        ld de,cs_buf+7*CS_N
        or a
        sbc hl,de
        pop de
        pop hl
        jr nc,rx_no             ; nested too deep
        call cs_push
        call rx_alt
        ret z
        ld hl,(cs_p)
        ld bc,-7
        add hl,bc
        ld (cs_p),hl
rx_no:  or 1
        ret
cs_push:
        ld ix,(cs_p)
        ld (ix+0),e
        ld (ix+1),d
        ld (ix+2),c
        ld (ix+3),b
        ld (ix+4),l
        ld (ix+5),h
        ld (ix+6),a
        push bc
        ld bc,7
        add ix,bc
        pop bc
        ld (cs_p),ix
        ret

; DE = the first branch, HL = text: Z = one of the branches (and the
; rest of the pattern) matched
rx_alt: ld ix,0                 ; (a small stack: give up when deep)
        add ix,sp
        ld a,ixh
        cp (iy+0)
        jr c,rx_no
.lp:    push hl
        push de
        call rx_m
        pop hl                  ; the branch
        pop de                  ; the text
        ret z
        push de
        call rx_scan            ; to its \| or \)
        pop de
        cp '|'
        jr nz,rx_no
        inc hl
        inc hl
        ex de,hl
        jr .lp

; rx_m at a \| (DE): this branch matched up to HL; go on after the \)
rx_bar: call cs_top
        jr z,rx_close.top
        push hl
        ex de,hl
        inc hl
        inc hl
.f:     call rx_scan
        or a
        jr z,.e
        cp ')'
        jr z,.e
        inc hl
        inc hl
        jr .f
.e:     pop hl
; rx_m at a \) or the pattern end, HL = text
rx_close:
        call cs_top
        jr nz,.pop
.top:   ld (rx_end),hl          ; outside groups: the match ends here
        xor a
        ret
.pop:   ld ix,(cs_p)
        ld bc,-7
        add ix,bc
        ld (cs_p),ix
        ld c,(ix+0)             ; the entry onto the stack
        ld b,(ix+1)
        push bc                 ; GS
        ld c,(ix+2)
        ld b,(ix+3)
        push bc                 ; R
        ld c,(ix+4)
        ld b,(ix+5)
        push bc                 ; start
        ld a,(ix+6)
        push af                 ; q
        call rg_ptr             ; IX = its capture
        ld e,(ix+0)
        ld d,(ix+1)
        push de                 ; the old capture
        ld e,(ix+18)
        ld d,(ix+19)
        push de
        ld (ix+0),c             ; capture = start .. text
        ld (ix+1),b
        ld (ix+18),l
        ld (ix+19),h
        push hl                 ; text
        ; frame: +0 text, +2 old end, +4 old start, +7 q, +8 start,
        ; +10 R, +12 GS
        ld ix,0
        add ix,sp
        bit 7,(ix+7)
        jr z,.rest
        or a
        sbc hl,bc
        jr z,.rest              ; (an empty round: no more)
        ld l,(ix+0)             ; once more (greedy)
        ld h,(ix+1)
        ld e,(ix+12)
        ld d,(ix+13)
        ld c,(ix+10)
        ld b,(ix+11)
        ld a,(ix+7)
        call rx_ent
        jr z,.ok
.rest:  ld ix,0
        add ix,sp
        ld l,(ix+0)
        ld h,(ix+1)
        ld e,(ix+10)
        ld d,(ix+11)
        call rx_m               ; the pattern after the group
        jr z,.ok
        pop hl                  ; failed: put things back
        pop de                  ; old end
        pop bc                  ; old start
        pop af
        push af
        call rg_ptr
        ld (ix+0),c
        ld (ix+1),b
        ld (ix+18),e
        ld (ix+19),d
        pop af
        pop hl
        pop bc
        pop de
        call cs_push
        or 1
        ret
.ok:    ld hl,14
        add hl,sp
        ld sp,hl
        xor a
        ret
; Z = no group is open
cs_top: push hl
        ld hl,(cs_p)
        ld bc,cs_buf
        or a
        sbc hl,bc
        pop hl
        ret
; A = q -> IX = rg_s + 2 * its number (A, BC, DE, HL kept)
rg_ptr: push af
        push de
        and 0x0F
        add a,a
        ld e,a
        ld d,0
        ld ix,rg_s
        add ix,de
        pop de
        pop af
        ret

; rx_m at \1-\9 (DE, A = the digit), HL = text: the group's text again
rx_bref:
        push de
        sub '0'
        call rg_ptr
        ld c,(ix+0)
        ld b,(ix+1)             ; BC = its start
        ld e,(ix+18)
        ld d,(ix+19)
        ex de,hl                ; DE = text
        or a
        sbc hl,bc               ; HL = its length
        jr c,.emp
        jr z,.emp
.lp:    push hl
        push bc
        ld h,b
        ld l,c
        call char_at
        ld c,a
        ld h,d
        ld l,e
        call char_at
        jr c,.f3
        call rx_ceq
        jr nz,.f3
        pop bc
        pop hl
        inc bc
        inc de
        dec hl
        ld a,h
        or l
        jr nz,.lp
.emp:   ex de,hl
        pop de
        inc de
        inc de
        jp rx_m
.f3:    pop bc
        pop hl
        pop de
        jp rx_no
; A, C: Z = the same character (s_ic: either case).  B changed
rx_ceq: push af
        call case2
        pop af
        cp c
        ret z
        cp b
        ret

; A = group 0-9 -> HL = its start - s_p, BC = its length (0: the match)
rx_gget:
        or a
        jr nz,.g
        ld hl,0
        ld bc,(m_len)
        ret
.g:     call rg_ptr
        ld l,(ix+18)
        ld h,(ix+19)
        ld c,(ix+0)
        ld b,(ix+1)
        or a
        sbc hl,bc
        jr nc,.p
        ld hl,0
.p:     push hl
        ld h,b
        ld l,c
        ld bc,(s_p)
        or a
        sbc hl,bc
        pop bc
        ret

; rx_lit = 1: the pattern has none of \ . * [ ~ ^ $
rx_litc:
        ld de,rx_spc
.l:     ld hl,search_pat
        ld a,(pat_len)
        ld c,a
        ld b,0
        ld a,(de)
        inc de
        cpir
        jr z,.n
        or a
        jr nz,.l
        inc a
        db 0x26                 ; (ld h,n: skips the xor)
.n:     xor a
        ld (rx_lit),a
        ret
rx_spc: db 0x5C,'.*[~^$',0
; the pattern (with s_ic) changed?  Then rx_first.  (A 16-bit check sum)
rx_chk: ld a,(pat_len)
        ld b,a
        ld a,(s_ic)
        ld h,a
        ld l,b
        ld de,search_pat
.lp:    ld a,(de)
        inc de
        add hl,hl
        jr nc,.n
        inc l
.n:     add a,l
        ld l,a
        jr nc,.m
        inc h
.m:     djnz .lp
        ld de,(rx_ck)
        ld (rx_ck),hl
        or a
        sbc hl,de
        ret z
        call rx_litc
; rx_fs: the characters a match can start with; rx_fa = 1: any (it can
; be empty, or starts with $ or \1)
rx_first:
        ld hl,rx_fs
        ld b,33
.cl:    ld (hl),0
        inc hl
        djnz .cl                ; (rx_fa too)
        ld de,search_pat
        call fs_alt
        ret nz
fs_any: ld a,1
        ld (rx_fa),a
        ret
; DE = the first branch: their first characters.  Z = one can be empty
fs_alt: push de
        call fs_seq
        pop hl
        push af
        call rx_scan
        cp '|'
        jr nz,.e
        inc hl
        inc hl
        ex de,hl
        call fs_alt
        jr z,.z
.e:     pop af
        ret
.z:     pop af
        cp a
        ret
; DE = a branch.  Z = it can be empty
fs_seq: ld h,d
        ld l,e
        call rx_eoa
        ret z
        ld a,(de)
        cp '^'
        jr z,.zw
        cp '$'
        jr z,fs_any
        cp 0x5C
        jr nz,.at
        inc de
        ld a,(de)
        dec de
        cp '<'
        jr z,.zw2
        cp '>'
        jr z,.zw2
        cp '('
        jr z,.grp
        sub '1'
        cp 9
        jr c,fs_any             ; \1-\9: any
.at:    call rx_parse           ; BC = after it, A = min
        push af
        push bc
        ld c,1
.ch:    ld a,c                  ; every character it takes
        call atom_ok
        jr nz,.nx
        ld a,c
        call fs_bit
        or (hl)
        ld (hl),a
.nx:    ld a,c
        and 0x3F                ; (slow for [...]: EXOS keeps one key)
        call z,pk
        inc c
        jr nz,.ch
        pop de
        pop af
        or a
        ret nz
        jr fs_seq
.zw2:   inc de
.zw:    inc de
        jr fs_seq
.grp:   inc de
        inc de
        push de
        call fs_alt             ; Z = empty
        pop hl
        push af
.f:     call rx_scan            ; after its \) and quantifier
        or a
        jr z,.fe
        inc hl
        inc hl
        cp ')'
        jr nz,.f
.fe:    ld d,h
        ld e,l
        call rx_pq
        ld d,b
        ld e,c
        or a
        jr z,.ge                ; may be left out
        pop af
        ret nz
        jr fs_seq
.ge:    pop af
        jr fs_seq
; A = character -> HL = its byte in rx_fs, A = its bit
fs_bit: push bc
        ld c,a
        rrca
        rrca
        rrca
        and 0x1F
        ld hl,rx_fs             ; (in one 256-byte page)
        add a,l
        ld l,a
        ld a,c
        and 7
        ld b,a
        ld a,1
        jr z,.e
.s:     add a,a
        djnz .s
.e:     pop bc
        ret

rx_ck:  dw 0xFFFF
rx_fs:  ds 32
        ASSERT high rx_fs == high (rx_fs+31)
rx_fa:  db 1
rx_lit: db 0                    ; 1 = no special characters in the pattern
rx_lh:  db 0
CS_N    equ 8
rg_s    equ $-2                 ; captures 1-9: start ..
        ds 18
rg_e    equ $-2                 ; .. end
        ds 18
cs_p:   dw cs_buf
rg_dt:  db 0                    ; captures set
cs_buf: ds 7*CS_N
