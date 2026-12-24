; ---------------------------------------------------------------------
; ex commands of the X segment (ex_word not in ex_tab): CF = done
; (table: full name, 0, shortest abbreviation, handler)
xe_cmd: ld hl,xe_tab
.lk:    ld a,(hl)
        or a
        ret z                   ; (NC: E492)
        ld de,ex_word
        ld b,0
.cmp:   ld a,(de)
        or a
        jr z,.end
        cp (hl)
        jr nz,.nx
        inc hl
        inc de
        inc b
        jr .cmp
.end:   ld a,(hl)               ; the rest of the name
        inc hl
        or a
        jr nz,.end
        ld a,b
        cp (hl)
        inc hl
        jr nc,.hit
        jr .nx2
.nx:    ld a,(hl)
        inc hl
        or a
        jr nz,.nx
        inc hl
.nx2:   inc hl
        inc hl
        jr .lk
.hit:   ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        call .j
        scf
        ret
.j:     jp (hl)

xe_tab: db 'syntax',0,2 : dw xe_syn
        db 0

; :syntax on | off
xe_syn: ld hl,(ex_arg)
        ld a,(hl)
        cp 'o'
        jr nz,.bad
        inc hl
        ld a,(hl)
        cp 'n'
        ld b,0
        jr z,.set
        cp 'f'
        jr nz,.bad
        inc b
.set:   ld a,b
        ld (sy_off),a
        ld ix,force_redraw
        jp far_a
.bad:   ld hl,m_xinv
        jp set_msg
m_xinv: db 'E475: Invalid argument',0
