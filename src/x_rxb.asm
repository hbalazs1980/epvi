; ---------------------------------------------------------------------
; regex \{n,m} \{n} \{n,} \{,m} \{} (and \{-...}, taken as greedy): from
; rx_parse in the help segment.  HL = the {  ->  BC = after the } (or \}),
; A = min (at most 255), DE = max (FFFF = any), CF = done
xr_brc: inc hl
        ld a,(hl)
        cp '-'
        jr nz,.b0
        inc hl
.b0:    call xr_num             ; DE = min, CF = none
        push af                 ; (none?)
        ld a,d
        or a
        jr z,.m
        ld e,255
.m:     ld a,e
        ld (xr_mn),a
        pop af
        ld a,(hl)
        jr nc,.b4
        cp ','                  ; no min: \{} = *, \{,m}
        jr z,.b1
        ld de,0xFFFF
        jr .b2
.b4:    cp ','
        jr nz,.b2               ; \{n}: max = n (DE)
.b1:    inc hl
        call xr_num
        jr nc,.b2
        ld de,0xFFFF
.b2:    ld a,(hl)
        cp 0x5C
        jr nz,.b3
        inc hl
.b3:    inc hl                  ; the }
        ld b,h
        ld c,l
        ld a,(xr_mn)
        scf
        ret
; HL = digits -> DE = their value, HL after them.  CF = none
xr_num: ld de,0
        ld b,0
.l:     ld a,(hl)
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
        jr .l
.e:     ld a,b
        cp 1                    ; (no digits: CF)
        ret
xr_mn:  db 0

; after a match of rx_at: NZ = it is empty and where the last :s///g
; replacement ended (sub_pe), or at the line end one after it
xr_ne:  ld hl,(m_len)
        ld a,h
        or l
        jr nz,.y
        ld hl,(s_p)
        ld de,(sub_pe)
        sbc hl,de               ; (CF clear)
        jr z,.n
        dec hl                  ; one after it (an empty match, then a
        ld a,h                  ; character over): not at the line end
        or l
        jr nz,.y
        ld hl,(s_p)
        ld a,h
        or l
        jr z,.y
        dec hl
        call char_at            ; (an empty line: it counts)
        cp LF
        jr z,.y
        ld hl,(s_p)             ; (char_at changes HL)
        call char_at
        jr c,.n
        cp LF
        jr z,.n
.y:     xor a
        ret
.n:     or 1
        ret
