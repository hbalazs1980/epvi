; =====================================================================
;  page 0 code moved out of the aux segment (it runs with the aux
;  segment in page 3, as the aux code does)
; =====================================================================

; u with nothing (more) to undo
x_unone:
        ld hl,m_oldest
        ld a,(undo_lost)
        or a
        jp z,set_msg
        ld hl,m_ulost
        jp set_msg
m_ulost:    db 'Older changes lost: undo log full',0

; 3ia<ESC>, 2o...: the typed text again count-1 times
ins_rep:
        ld a,(cmd_key)
        ld hl,rep_keys
        call in_list
        ret nz
        ld hl,(count)
        dec hl
        ld a,h
        or a
        ret nz
        or l
        ret z
        ld b,l
        push bc
        call cur_pos
        ld de,(ins_st)
        or a
        sbc hl,de
        pop bc
        ret c
        ld a,h
        or a
        ret nz
        ld a,l
        cp 80
        ret nc
        or a
        ret z
        ld c,a                  ; C = length, B = times
        ex de,hl
        ld de,g_cbuf
        push bc
.cp:    push hl
        push de
        push bc
        call char_at
        pop bc
        pop de
        pop hl
        ld (de),a
        inc hl
        inc de
        dec c
        jr nz,.cp
        pop bc
.rp:    push bc
        ld a,(cmd_key)
        or 0x20
        cp 'o'
        jr nz,.t
        ld a,LF
        call ins_char
        call auto_ind
.t:     ld hl,g_cbuf
        ld b,c
.in:    call pk                 ; (keys typed meanwhile are kept)
        push hl
        push bc
        ld a,(hl)
        cp LF
        ld ix,rs_ovm            ; (3Rab: overwrites as it goes)
        call nz,far3
        pop bc
        pop hl
        push hl
        push bc
        ld a,(hl)
        call ins_char
        pop bc
        pop hl
        inc hl
        djnz .in
        pop bc
        djnz .rp
        ret
rep_keys:   db 'iaIAoOR',0
