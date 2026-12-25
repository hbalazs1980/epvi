; =====================================================================
;  fast row blit (big machines): blit_row0 -> xb_row.  Only the columns
;  that changed are drawn (from the first to the last differing cell),
;  with an unrolled loop.  The screen data segment (font, shadow) is put
;  in page 1 meanwhile.  Rows with a vertical split, a visual selection
;  or search matches, and rows that cross a 16 KB video segment, are
;  left to the page-0 code (NC, A kept).  CF = done.
; =====================================================================
XFONT       equ font-0x8000
XSHAD       equ shadow-0x8000

xb_row:
        ld (xb_r),a
        ld a,(vs_side)
        or a
        jr nz,.no
        ld a,(sel_c1)
        ld c,a
        ld a,(sel_c0)
        cp c
        jr c,.no                ; a selection in this row
        ld hl,hl_bits
        ld b,HLB
        xor a
.hb:    or (hl)
        inc hl
        djnz .hb
        or a
        jr nz,.no               ; search matches in this row
        ld a,(xb_r)
        call row_addr           ; HL = Nick address of the row
        ld (xb_ad),hl
        jr .go
.no:    ld a,(xb_r)
        or a
        ret
.go:    ld a,(row_mask)
        ld (row_mask2),a
        ld a,(seg_yk)
        out (0xB1),a
        ; the shadow row: XSHAD + row * SHW (95)
        ld a,(xb_r)
        ld l,a
        ld h,0
        ld e,l
        ld d,h
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl               ; * 32
        ld b,h
        ld c,l
        add hl,hl
        add hl,bc               ; * 96
        or a
        sbc hl,de               ; * 95
        ld de,XSHAD
        add hl,de
        ld (xb_sh),hl
        ; the part after the cells: a change there redraws the whole row
        ; (except the cursor, below)
        ld de,COLS
        add hl,de
        ex de,hl                ; DE = shadow + COLS
        ld hl,linebuf+COLS
        ld a,(de)
        cp (hl)
        jr nz,.full             ; the colour (or an invalid row)
        inc de                  ; (shadow rows may cross 256)
        inc l
        inc de
        inc l                   ; skip the cursor
        ld b,SHW-COLS-2
.tl:    ld a,(de)
        cp (hl)
        jr nz,.full
        inc de
        inc l
        djnz .tl
        ; the first and the last differing cell
        ld hl,(xb_sh)
        ex de,hl
        ld hl,linebuf
        call xb_cmp             ; (jumps to .f1 at the first difference)
        ld a,0xFF               ; no cell changed
        ld (xb_s),a
        ld (xb_e),a
        jr .cur
.f1:    pop af                  ; (the return address of xb_cmp)
        ld a,l
        ld (xb_s),a
        ld hl,(xb_sh)
        ld de,COLS-1
        add hl,de
        ex de,hl
        ld hl,linebuf+COLS-1
.fe:    ld a,(de)
        cp (hl)
        jr nz,.f2
        dec de
        dec l
        jr .fe
.f2:    ld a,l
        ld (xb_e),a
.cur:   ld hl,(xb_sh)           ; the cursor moved: both cells
        ld de,COLS+1
        add hl,de
        ld a,(linebuf+COLS+1)
        cp (hl)
        jr z,.rng
        call xb_wid
        ld a,(hl)
        call xb_wid
.rng:   ld a,(xb_s)
        inc a
        jr z,.done0
        ld a,(xb_r)             ; the status row: always to its end (the
        cp TROWS                ; EXOS cursor parks in its last cell)
        jr c,.draw
        ld a,COLS-1
        ld (xb_e),a
        jr .draw
.done0:
        ; nothing to draw (the copy below is the same)
        jp .done
.full:  xor a
        ld (xb_s),a
        ld a,COLS-1
        ld (xb_e),a
.draw:  ld hl,linebuf           ; the shadow becomes the new row
        ld de,(xb_sh)
        ld bc,SHW
        ldir
        ld a,(xb_e)             ; the unrolled loop stops after xb_e
        inc a
        ld l,a
        ld h,0
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de               ; * 5
        ld de,xb_rep
        add hl,de
        ld (xb_pp),hl
        ld a,(hl)
        ld (xb_pv),a
        ld (hl),0xC9            ; ret
        ld a,(xb_s)
        ld l,a
        ld h,0
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de
        ld de,xb_rep
        add hl,de
        ld (xb_ent),hl          ; the entry: column xb_s
        ld hl,(xb_ad)
        ld a,(xb_s)
        ld e,a
        ld d,0
        add hl,de
        ld (xb_d),hl            ; Nick address of the first cell
        ld a,high XFONT
        ld (xb_pl),a
        ld a,9
.pl:    push af
        ld hl,(xb_d)
        push hl
        ld de,COLS
        add hl,de
        ld (xb_d),hl
        pop hl
        push hl                 ; does the span cross a video segment?
        ld a,(xb_s)
        ld e,a
        ld a,(xb_e)
        sub e
        ld e,a
        ld d,0
        add hl,de
        ld a,h
        pop hl
        xor h
        and 0xC0
        jp nz,.sl
        call vmap
        push hl                 ; (for the colour)
        ex de,hl                ; DE = destination
        ld a,(xb_s)
        ld l,a
        ld h,high linebuf
        ld a,(xb_pl)
        ld b,a
        ld ix,(xb_ent)
        call .jix
        pop hl
        ld a,(row_mask)         ; a coloured row: its palette bits
        or a
        jr z,.nm
        ld c,a
        ld a,(xb_e)
        ld b,a
        ld a,(xb_s)
        sub b
        neg
        inc a
        ld b,a
.mk:    ld a,(hl)
        or c
        ld (hl),a
        inc hl
        djnz .mk
.nm:    ld hl,xb_pl
        inc (hl)
        pop af
        dec a
        jr nz,.pl
        ld hl,(xb_pp)           ; the loop as it was
        ld a,(xb_pv)
        ld (hl),a
        ; the cursor cell
        ld a,(row_curs)
        cp COLS
        jr nc,.done
        ld e,a
        ld d,0
        ld hl,(xb_ad)
        add hl,de               ; HL = its Nick address
        ld d,high linebuf
        ld a,(de)
        ld e,a
        ld d,high XFONT         ; DE = its glyph
        ld b,9
.cc:    push hl
        call vmap
        ld a,(de)
        or CM_CURS
        ld (hl),a
        pop hl
        push de
        ld de,COLS
        add hl,de
        pop de
        inc d
        djnz .cc
.done:  ld a,(seg_t)
        out (0xB1),a
        scf
        ret
.jix:   jp (ix)
; a span that crosses a video segment: byte by byte (HL = Nick address)
.sl:    ld a,(xb_s)
        ld (xb_c),a
.sb:    push hl
        call vmap
        ld a,(xb_c)
        ld e,a
        ld d,high linebuf
        ld a,(de)
        ld e,a
        ld a,(xb_pl)
        ld d,a
        ld a,(de)
        ld de,row_mask
        ex de,hl
        or (hl)
        ex de,hl
        ld (hl),a
        pop hl
        inc hl
        ld a,(xb_e)
        ld e,a
        ld a,(xb_c)
        cp e
        inc a
        ld (xb_c),a
        jr c,.sb
        jp .nm
; A = a column to draw too (none when >= COLS)
xb_wid: cp COLS
        ret nc
        ld c,a
        ld a,(xb_s)
        inc a
        jr nz,.h
        ld a,c
        ld (xb_s),a
        ld (xb_e),a
        ret
.h:     dec a
        cp c
        jr c,.s1
        ld a,c
        ld (xb_s),a
.s1:    ld a,(xb_e)
        cp c
        ret nc
        ld a,c
        ld (xb_e),a
        ret
xb_cmp: REPT COLS
        ld a,(de)
        cp (hl)
        jp nz,xb_row.f1
        inc de
        inc l
        ENDR
        ret
xb_rep: REPT COLS
        ld c,(hl)
        ld a,(bc)
        ld (de),a
        inc de
        inc l
        ENDR
        ret
xb_r:   db 0
xb_c:   db 0
xb_s:   db 0
xb_e:   db 0
xb_pl:  db 0
xb_pv:  db 0
xb_ad:  dw 0
xb_sh:  dw 0
xb_d:   dw 0
xb_pp:  dw 0
xb_ent: dw 0
