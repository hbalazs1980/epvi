; =====================================================================
;  diff mode drawing helpers (moved from page 0; diff mode needs the
;  X segment anyway).  Called by dm_fill / dm_line through to_x.
; =====================================================================
; A = dm_t of this row, HL = its entry
xdm_row:
        ld a,(rrow)
        ld e,a
        ld d,0
        ld hl,dm_t
        add hl,de
        ld a,(hl)
        ret
; CF = a filler row (drawn into linebuf)
xdm_fill:
        call xdm_row
        cp 3
        scf
        ccf
        ret nz
        ld hl,linebuf
        ld de,linebuf+1
        ld bc,COLS-1
        ld (hl),' '
        ldir
        ld a,(wx)
        ld l,a
        ld h,high linebuf
        ld a,(ww)
        ld b,a
.f:     ld (hl),'-'
        inc hl
        djnz .f
        ld a,CM_TILDE
        ld (row_mask),a
        ld a,0xFF
        ld (row_curs),a
        scf
        ret
; an added line is coloured, a changed one gets its differing part
; marked as a search match (the aux variables: aux in page 1 meanwhile)
xdm_line:
        call xdm_row
        cp 1
        jr nz,.c
        ld a,CM_TILDE
        ld (row_mask),a
        ret
.c:     cp 2
        ret nz
        ld de,TROWS
        add hl,de
        ld c,(hl)               ; first byte
        add hl,de
        ld b,(hl)               ; end (255: the end of the line)
        ld a,c
        cp b
        ret nc
        push bc
        ld l,c
        ld h,0
        call xdm_adr
        ld (xdm_a),hl
        pop bc
        ld a,b
        inc a
        ld hl,0xFFFE
        jr z,.e
        ld l,b
        ld h,0
        dec hl
        call xdm_adr
.e:     ex de,hl                ; DE = the end
        ld a,(seg_aux)
        out (0xB1),a
        ld hl,(xdm_a)
        ld (hl_r-0x8000),hl
        ld (hl_nx-0x8000),hl
        ld (hl_r+2-0x8000),de
        ld hl,hl_r
        ld (hl_ip-0x8000),hl
        ld a,1
        ld (hl_k-0x8000),a
        ld a,(seg_t)
        out (0xB1),a
        ret
xdm_a:  dw 0
; HL = offset in the line at rp -> its address (over the gap)
xdm_adr:
        ld de,(rp)
        add hl,de
        ex de,hl                ; DE = rp + offset
        ld bc,(gs)
        or a
        sbc hl,bc
        jr z,.g
        jr c,.g
        ex de,hl                ; the line is after the gap
        ret
.g:     ex de,hl
        or a
        sbc hl,bc
        jr c,.b
        ld bc,(ge)
.b:     add hl,bc
        ret
