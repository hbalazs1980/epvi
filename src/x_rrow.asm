; =====================================================================
;  fast row render (big machines): render_text -> rr_syn -> farDx xx_rr
;  -> xr_row.  The common case (no visual mode, no diff, no numbers, no
;  wrap, no sideways scroll, no search match in the row) is drawn here
;  with a tight loop; anything else goes to page 0's render_row.  Then
;  the syntax colours.  Returns CF (done).
; =====================================================================
xr_row:
        ld a,(r_eof)
        ld hl,vis_on
        or (hl)
        ld hl,dm_on
        or (hl)
        ld hl,set_nu
        or (hl)
        ld hl,set_wrap
        or (hl)
        ld hl,r_cont
        or (hl)
        ld hl,(leftcol)
        or h
        or l
        jr nz,.slow
        ld ix,x_hl_line         ; search matches of this line
        call far_a
        ld hl,hl_k
        call rd_aux
        or a
        jr z,xr_fast
.slow:  ld ix,render_row
        call far_a
.syn:   call xsyn_row
        scf
        ret

xr_fast:
        ld a,(txt_w)            ; the window starts at column 0: the cells
        neg                     ; are cleared after the text (xr_end)
        ld hl,wx
        add a,(hl)
        inc hl
        add a,(hl)
        jr z,.cl0
        ld hl,linebuf
        ld de,linebuf+1
        ld bc,COLS-1
        ld (hl),' '
        ldir
.cl0:   ld a,0xFF
        ld (row_curs),a
        xor a                   ; (CM_TEXT)
        ld (row_mask),a
        ld (r_cnt2),a
        ld hl,0
        ld (rskip),hl
        ld a,(txt_w)
        ld ixl,a                ; cells left in the window
        ld ixh,0                ; visual column (for tabs)
        neg
        ld hl,wx
        add a,(hl)
        inc hl
        add a,(hl)              ; wx + ww - txt_w
        ld e,a
        ld d,high linebuf
        ld hl,(gs)
        ld bc,(rp)
        or a
        sbc hl,bc
        jr c,.after
        ld b,h
        ld c,l
        ld a,1
        ld (r_gap),a
        ld hl,(rp)
        jr .ch
.after: xor a
        ld (r_gap),a
        ld hl,(tend)
        ld bc,(rp)
        or a
        sbc hl,bc
        ld b,h
        ld c,l
        ld hl,(rp)
.ch:    ld a,b
        or c
        jr z,.lim
        ld a,ixl
        or a
        jr z,.ff
        ; a run of K = min(cells left, bytes left) characters
        push bc
        inc b
        dec b
        jr nz,.k
        cp c
        jr c,.k
        ld a,c
.k:     ld b,a
        ld (xr_k),a
.f:     ld a,(hl)
        cp 32
        jr c,.ctl
.st:    ld (de),a
        inc hl
        inc e
        djnz .f
        call .acct
        jr .ch
.ctl:   cp LF
        jr z,.lf
        cp K_TAB
        jr nz,.st
        call .acct              ; the tab: 1 byte, spaces up to the stop
        inc hl
        dec bc
.tab:   inc ixh
        ld a,ixl
        or a
        jr z,.tb2
        ld a,' '
        ld (de),a
        inc e
        dec ixl
.tb2:   ld a,(ts_m)
        and ixh
        jr nz,.tab
        jp .ch
.lf:    call .acct
        inc hl
        jr .eol
; N = K - B characters stored: cells and visual column, BC (on the stack)
.acct:  ld a,(xr_k)
        sub b
        ld (xr_k),a
        ld b,a
        ld a,ixl
        sub b
        ld ixl,a
        ld a,ixh
        add a,b
        ld ixh,a
        pop af                  ; (return address)
        pop bc
        push af
        ld a,(xr_k)
        push hl
        ld h,b
        ld l,c
        ld c,a
        ld b,0
        or a
        sbc hl,bc
        ld b,h
        ld c,l
        pop hl
        ret
.ff:    ld a,LF                 ; the window is full: skip to the LF
        cpir
        jr z,.eol
.lim:   ld a,(r_gap)            ; at the gap = the cursor
        or a
        jr z,.eof
        xor a
        ld (r_gap),a
        ld a,(r_nocur)          ; (the other window: no cursor)
        or a
        jr nz,.nocur
        ld a,ixl
        or a
        jr z,.nocur
        ld a,e
        sub low linebuf
        ld (row_curs),a
.nocur: ld hl,(tend)
        ld bc,(ge)
        or a
        sbc hl,bc
        ld b,h
        ld c,l
        ld hl,(ge)
        jp .ch
.eof:   ld a,1
        ld (r_eof),a
.eol:   ld (rp),hl
        ld l,e                  ; spaces from E to the end of the row
        ld h,0
        add hl,hl
        ld bc,xr_fill
        add hl,bc
        push hl
        pop ix
        ld l,e
        ld h,high linebuf
        ld a,' '
        call .jx
        jp xr_row.syn
.jx:    jp (ix)
xr_fill:
        REPT COLS
        ld (hl),a
        inc l
        ENDR
        ret
xr_k:   db 0
