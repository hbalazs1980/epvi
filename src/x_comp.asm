; =====================================================================
;  aux code: Ctrl-N / Ctrl-P in insert mode: complete the word before
;  the cursor from the words of the buffer (next press: next word)
; =====================================================================
x_cnext:
        xor a
        jr cmp_go
x_cprev:
        ld a,1
cmp_go: ld (cp_dir),a
        call cur_pos
        ld a,(cp_on)
        or a
        jr z,.new
        ld de,(cp_end)
        or a
        sbc hl,de
        jr nz,.new
        ld a,(cp_n)             ; the same place again: take back the last one
        or a
        jr z,.srch
        ld b,a
.del:   push bc
        call del_back
        pop bc
        djnz .del
        jr .srch
.new:   xor a                   ; the word before the cursor
        ld (cp_on),a
        ld (cp_n),a
        ld (cp_ln),a
        call cur_pos
        ld b,0
.bk:    ld a,h
        or l
        jr z,.pre
        dec hl
        call wchar_at
        jr nz,.pre0
        inc b
        ld a,b
        cp 30
        ret nc
        jr .bk
.pre0:  inc hl
.pre:   ld a,b
        or a
        ret z
        ld (cp_plen),a
        ld (cp_start),hl
        ld (cp_pos),hl
        ld de,cp_pre
.cp:    push hl
        call char_at
        pop hl
        ld (de),a
        inc hl
        inc de
        djnz .cp
        ld a,1
        ld (cp_on),a
.srch:  call buf_len
        ld (cp_len),hl
        ld hl,(cp_pos)
.lp:    ld a,l
        or a
        call z,pk
        ld a,(cp_dir)           ; the next position (around the end)
        or a
        jr nz,.back
        inc hl
        ld de,(cp_len)
        or a
        sbc hl,de
        add hl,de
        jr c,.t
        ld hl,0
        jr .t
.back:  ld a,h
        or l
        jr nz,.b1
        ld hl,(cp_len)
.b1:    dec hl
.t:     ld (cp_pos),hl
        ld de,(cp_start)        ; round: back at the original
        or a
        sbc hl,de
        jr z,.orig
        ld hl,(cp_pos)
        call cmp_cand
        jr nz,.lp2
        call cmp_same           ; not the one offered just before
        jr nz,.take
.lp2:   ld hl,(cp_pos)
        jr .lp
.orig:  xor a
        ld (cp_n),a
        ld (cp_ln),a
        ld hl,m_orig
        call set_msg
        jr .end
.take:  ld a,(cp_cn)            ; insert it
        ld (cp_n),a
        ld (cp_ln),a
        ld b,a
        ld hl,cp_cand
        ld de,cp_last
        push bc
        ld c,b
        ld b,0
        ldir
        pop bc
        ld hl,cp_cand
.ins:   ld a,(hl)
        call ins_char
        inc hl
        djnz .ins
.end:   call cur_pos
        ld (cp_end),hl
        ret

; HL = position: Z = a word that starts there with the prefix and is
; longer; its rest -> cp_cand, cp_cn
cmp_cand:
        ld a,h
        or l
        jr z,.st
        dec hl
        call wchar_at
        inc hl
        jr z,.no
.st:    ld de,cp_pre
        ld a,(cp_plen)
        ld b,a
.pl:    push hl
        call char_at
        pop hl
        jr c,.no
        ex de,hl
        cp (hl)
        ex de,hl
        jr nz,.no
        inc hl
        inc de
        djnz .pl
        ld de,cp_cand
        ld b,0
.rl:    call wchar_at
        jr nz,.re
        push hl
        call char_at
        pop hl
        ld (de),a
        inc de
        inc hl
        inc b
        ld a,b
        cp 40
        jr c,.rl
.re:    ld a,b
        ld (cp_cn),a
        or a
        jr z,.no
        xor a
        ret
.no:    or 1
        ret

; Z = cp_cand is the same as cp_last
cmp_same:
        ld a,(cp_cn)
        ld b,a
        ld a,(cp_ln)
        cp b
        ret nz
        ld hl,cp_cand
        ld de,cp_last
.c:     ld a,(de)
        cp (hl)
        ret nz
        inc hl
        inc de
        djnz .c
        ret
