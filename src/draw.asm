; =====================================================================
;  screen: ensure the cursor is visible, render rows, blit changed rows
; =====================================================================

; colour masks (bit 0 / bit 7 of every bitmap byte select the palette pair)
CM_TEXT     equ 0x00
CM_CURS     equ 0x81
CM_STAT     equ 0x01
CM_TILDE    equ 0x80

redraw: jp x_redraw              ; (aux: the windows)
redraw_abort:
        xor a                   ; (no half-row merging outside redraw)
        ld (vs_side),a
        pop hl
        pop de
        pop bc
        pop af
        ret

; B = number of lines to go back from the cursor line -> HL = phys
; start of that line (all of it lies before the gap)
line_back:
        ld e,b                  ; E = lines still to pass
        ld hl,(gs)
        push hl
        ld bc,TB
        or a
        sbc hl,bc
        ld b,h
        ld c,l                  ; BC = bytes before the gap
        pop hl
        ld a,b
        or c
        ret z                   ; buffer start
        dec hl
        ld a,LF
.lp:    cpdr
        jr nz,.st               ; no more LF: the buffer start
        inc e
        dec e
        jr z,.fnd
        dec e
        ld a,b
        or c
        jr z,.st
        ld a,LF
        jr .lp
.fnd:   inc hl
        inc hl
        ret
.st:    ld hl,TB
        ret

; HL = visual column of the cursor (tabs = 8)
cursor_vcol:
        ld b,0
        call line_back
        ex de,hl                ; DE = line start
        ld hl,0
.lp:    push hl
        ld hl,(gs)
        or a
        sbc hl,de
        pop hl
        ret z
        ld a,(de)
        inc de
        cp K_TAB
        jr z,.tab
        inc hl
        jr .lp
.tab:   ld a,(ts_m)
        or l
        ld l,a
        inc hl
        jr .lp

; ---------------------------------------------------------------------
; render the text rows into linebuf and blit the ones that changed
render_text:
        call dm_rows            ; (diff: which rows are what)
        ld hl,(top_phys)
        ld (rp),hl
        ld hl,(top_line)
        ld (rline),hl
        xor a
        ld (rrow),a
        ld (r_eof),a
        ld (r_cont),a           ; (not the last row of the previous redraw)
.row:   call dm_fill            ; (a diff filler row: no line)
        push af
        call nc,rr_syn
        ld a,(rrow)
        ld hl,wy
        add a,(hl)              ; the window's first row
        call blit_row
        pop af
        jr c,.same
        ld a,(r_cont)           ; (a wrapped line goes on: same line)
        or a
        jr nz,.same
        ld hl,(rline)
        inc hl
        ld (rline),hl
.same:
        ld a,(rrow)
        inc a
        ld (rrow),a
        ld hl,wrows
        cp (hl)
        ret z
        ld a,(no_abort)
        or a
        jr z,.ab
        call pk                 ; (keys are kept meanwhile)
        jr .row
.ab:    call key_ready          ; a key is waiting: draw the rest later
        jr z,.row
        pop hl                  ; return from redraw at once
        jp redraw_abort

rr_syn: ld ix,xx_rr              ; (big machines: fast, with the colours)
        call farDx
        ret c                   ; (else on into render_row)
; render one row from rp into linebuf; sets row_mask, row_curs
render_row:
        ld hl,linebuf
        ld de,linebuf+1
        ld bc,COLS-1
        ld (hl),' '
        ldir
        ld a,0xFF
        ld (row_curs),a
        ld a,CM_TEXT
        ld (row_mask),a
        ld a,(r_eof)
        or a
        jr z,.text
        ld a,(wx)
        ld l,a
        ld h,high linebuf
        ld (hl),'~'
        ld a,CM_TILDE
        ld (row_mask),a
        ret
.text:  call x_hl_line          ; search matches of this line
        call dm_line            ; (diff: colour, the differing part)
        ld a,(r_cont)
        ld (r_cnt2),a
        xor a
        ld (r_cont),a
        ld a,(r_cnt2)           ; the rest of a wrapped line: no number
        or a
        jr nz,.nonu
        ld a,(set_nu)
        or a
        jr z,.nonu
        ld hl,(rline)
        inc hl
        ld a,(wx)
        ld e,a
        ld d,high linebuf
        call fmt_num5
.nonu:  ld hl,(leftcol)
        ld (rskip),hl
        ld a,(txt_w)
        ld ixl,a                ; cells left in the window
        ld ixh,0                ; visual column (low byte, for tabs)
        neg
        ld hl,wx
        add a,(hl)
        inc hl
        add a,(hl)              ; wx + ww - txt_w (linebuf is aligned)
        ld e,a
        ld d,high linebuf       ; DE = first text cell
        ; BC = bytes up to the gap (or to the end)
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
        jr z,.ff                ; the window is full: skip to the LF
        ld a,(hl)
        inc hl
        dec bc
        cp LF
        jr z,.eol
        cp K_TAB
        jr z,.tab
        call cell
        jr .ch
.tab:   ld a,' '
        call cell
        ld a,(ts_m)
        and ixh
        jr nz,.tab
        jr .ch
.ff:    ld a,(set_wrap)
        or a
        jr nz,.wrap
        ld a,LF
        cpir
        jr z,.eol
.lim:   ld a,(r_gap)            ; at the gap = the cursor
        or a
        jr z,.eof
        ld a,ixl
        or a
        jr nz,.lm2
        ld a,(set_wrap)
        or a
        jr nz,.wrap2            ; full row: the cursor on the next one
.lm2:   xor a
        ld (r_gap),a
        ld a,(r_nocur)          ; (the other window: no cursor)
        or a
        jr nz,.nocur
        ld a,ixl
        or a
        jr z,.nocur
        ld a,(rskip)
        ld c,a
        ld a,(rskip+1)
        or c
        jr nz,.nocur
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
        jr .ch
.eof:   ld a,1
        ld (r_eof),a
.eol:   ld (rp),hl
        ret
.wrap:  ld a,(hl)               ; :set wrap - the line goes on below
        cp LF
        jr nz,.wrap2
        inc hl
        jr .eol
.wrap2: ld a,1
        ld (r_cont),a
        jr .eol

; one cell: A = character (skipped left of the window)
cell:
        inc ixh
        push hl
        ld hl,(rskip)
        push af
        ld a,h
        or l
        jr z,.put
        pop af
        dec hl
        ld (rskip),hl
        pop hl
        ret
.put:   pop af
        pop hl
        inc ixl
        dec ixl
        ret z                   ; window full
        ld (de),a
        ld a,(vis_on)
        or a
        call nz,x_selcell       ; visual selection
        ld a,(hl_k)             ; search match (hlsearch) here?
        or a
        jr z,.nohl
        push de
        ld de,(hl_nx)
        scf
        sbc hl,de
        add hl,de               ; CF = before the next match
        inc hl
        pop de
        call nc,x_hlcell
.nohl:
        inc de
        dec ixl
        ret

; ---------------------------------------------------------------------
; A = screen row: compare linebuf + mask + cursor with the shadow copy,
; blit the row if it changed
blit_row:
        call blit_row0
        ld hl,sel_c0            ; no highlight on the next row
        ld (hl),0xFF
        inc hl
        ld b,HLB+1
.rs:    ld (hl),0
        inc hl
        djnz .rs
        jp scr_done             ; page 3 is the aux segment outside drawing
blit_row0:
        push af
        ld a,(seg_x)            ; big machines: the fast blit (x_blit.asm;
                                ; seg_x is 0 unless both X segments loaded)
        or a
        jr z,.old
        pop af
        push ix
        ld ix,xb_row
        call to_x2
        pop ix
        ret c
        push af
.old:   pop af
        call map_scr
        ld (brow),a
        ld hl,shadow
        ld de,SHW
        or a
.mu:    jr z,.mud
        add hl,de
        dec a
        jr .mu
.mud:   ex de,hl                ; DE = shadow row
        ld a,(row_mask)
        ld (row_mask2),a
        ld a,(vs_side)          ; vertical split: the other half stays
        or a
        call nz,vs_merge
        ld hl,linebuf
        ld b,SHW
        push de
.cmp:   ld a,(de)
        cp (hl)
        jr nz,.diff
        inc hl
        inc de
        djnz .cmp
        pop de
        ret
.diff:  pop de
        ld hl,linebuf
        ld bc,SHW
        ldir
        ; Nick address of the row
        ld a,(brow)
        call row_addr
        ld (baddr),hl
        ld b,9
        ld a,high font
        ld (bplane),a
.scan:  push bc
        ld hl,(baddr)
        push hl
        ld de,COLS
        add hl,de
        ld (baddr),hl
        pop hl
        ; does the 80 byte span cross a segment boundary?
        ld a,h
        and 0x3F
        cp 0x3F
        jr nz,.fast
        ld a,l
        cp 0x100-COLS+1
        jp nc,.slow
.fast:  call vmap
        ex de,hl                ; DE = destination
        ld hl,linebuf
        ld a,(bplane)
        ld b,a                  ; B = font plane high byte
        REPT COLS
        ld c,(hl)
        ld a,(bc)
        ld (de),a
        inc de
        inc l
        ENDR
        ; selected cells (visual mode)
        ld a,(sel_c1)
        ld c,a
        ld a,(sel_c0)
        cp c
        jr nc,.nosel
        push de
        ex de,hl
        ld de,-COLS
        add hl,de
        ld e,a
        ld d,0
        add hl,de
        ld a,c
        sub e
        ld b,a
.sel:   ld a,(hl)
        or CM_STAT
        ld (hl),a
        inc hl
        djnz .sel
        pop de
.nosel: ; search matches (hlsearch): one bit per cell
        push de
        ld hl,-COLS
        add hl,de
        ld de,hl_bits
        ld c,COLS/8
.hb:    ld a,(de)
        inc de
        or a
        jr z,.hb0
        ld b,8
.hbb:   rrca
        jr nc,.hbn
        set 0,(hl)
.hbn:   inc hl
        djnz .hbb
        jr .hb1
.hb0:   ld a,8
        add a,l
        ld l,a
        adc a,h
        sub l
        ld h,a
.hb1:   dec c
        jr nz,.hb
        pop de
        ld a,(row_mask2)
        ld c,a
        ld a,(row_mask)
        or c
        jr z,.next
        ; coloured row: set the palette bits (right part, left part)
        ld a,(vs_c)
        cpl
        add a,COLS+1            ; COLS - vs_c
        ld b,a
.msl:   dec de
        ld a,(de)
        or c
        ld (de),a
        djnz .msl
        ld a,(vs_c)
        ld b,a
        ld a,(row_mask)
        ld c,a
.msl2:  dec de
        ld a,(de)
        or c
        ld (de),a
        djnz .msl2
        jr .next
.slow:  ld ix,linebuf
        ld c,COLS
.sl:    push hl
        call vmap
        ld a,(bplane)
        ld d,a
        ld e,(ix+0)
        ld a,(de)
        ld e,a
        ld a,COLS               ; column = COLS - C
        sub c
        ld d,a
        ld a,(sel_c0)
        dec a
        cp d
        jr nc,.ns0
        ld a,(sel_c1)
        dec a
        cp d
        jr c,.ns0
        set 0,e
.ns0:   push hl
        ld a,d
        rrca
        rrca
        rrca
        and 0x1F
        add a,low hl_bits
        ld l,a
        ld a,high hl_bits
        adc a,0
        ld h,a
        ld a,d
        and 7
        ld b,a
        inc b
        ld a,(hl)
.sb:    rrca
        djnz .sb
        pop hl
        jr nc,.ns
        set 0,e
.ns:    ld a,(vs_c)             ; right part (column >= vs_c): mask2
        dec a
        cp d
        ld a,(row_mask2)
        jr c,.nl
        ld a,(row_mask)
.nl:    or e
        ld (hl),a
        pop hl
        inc hl
        inc ix
        dec c
        jr nz,.sl
.next:  ld hl,bplane
        inc (hl)
        pop bc
        dec b
        jp nz,.scan
        ; cursor cell
        ld a,(row_curs)
        cp COLS
        ret nc
        ld a,(brow)
        call row_addr
        ld a,(row_curs)
        ld e,a
        ld d,0
        add hl,de
        ld a,(row_curs)
        ld e,a
        ld d,0
        push hl
        ld hl,linebuf
        add hl,de
        ld a,(hl)
        pop hl
        ld e,a
        ld d,high font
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
        ret

; A = screen row -> HL = Nick address of its bitmap (rows move when the
; page is scrolled)
row_addr:
        add a,a
        ld l,a
        ld h,0
        ld de,rowtab
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ret


; DE = rows of the window - 1 / - 2 / half
wr1:    ld a,(wrows)
        dec a
        jr wrd
wr2:    ld a,(wrows)
        sub 2
        jr wrd
wrh:    ld a,(wrows)
        srl a
wrd:    ld e,a
        ld d,0
        ret

; fill rowtab with the initial row addresses
init_rowtab:
        ld hl,(vbase)
        ld ix,rowtab
        ld b,SROWS
.lp:    ld (ix+0),l
        ld (ix+1),h
        inc ix
        inc ix
        ld de,ROWB
        add hl,de
        djnz .lp
        ret

; the screen shows disp_top, the text wants top_line: scroll the page
; (EXOS moves the line pointers, no copying) when the step is small
scroll_page:
        ld hl,(top_line)
        ld a,(set_wrap)         ; wrapped lines: no page scrolling
        or a
        jr nz,.no
        ld a,(win_n)
        dec a
        jr z,.one
.no:
        ld (disp_top),hl        ; 2 windows: no page scrolling
        ret
.one:   ld de,(disp_top)
        ld (disp_top),hl
        or a
        sbc hl,de
        ret z
        jr c,.down
        ld de,TROWS/2+1
        push hl
        sbc hl,de
        pop hl
        ret nc                  ; a big jump: draw everything
        ld b,l
.u:     push bc
        call scroll_up1
        call pk                 ; (keys typed meanwhile)
        pop bc
        djnz .u
        ret
.down:  ex de,hl
        ld hl,0
        or a
        sbc hl,de               ; HL = lines to scroll down
        ld de,TROWS/2+1
        push hl
        or a
        sbc hl,de
        pop hl
        ret nc
        ld b,l
.d:     push bc
        call scroll_down1
        call pk
        pop bc
        djnz .d
        ret

scroll_up1:
        ld a,'U'
        call exos_scroll
        ; rows 0..TROWS-1 move up: rotate rowtab and shadow left
        ld hl,(rowtab)
        push hl
        ld hl,rowtab+2
        ld de,rowtab
        ld bc,(TROWS-1)*2
        ldir
        pop hl
        ld (rowtab+(TROWS-1)*2),hl
        call map_scr
        ld hl,shadow+SHW
        ld de,shadow
        ld bc,(TROWS-1)*(SHW)
        ldir
        ld hl,shadow+(TROWS-1)*(SHW)
        jr shadow_bad

scroll_down1:
        ld a,'D'
        call exos_scroll
        ld hl,(rowtab+(TROWS-1)*2)
        push hl
        ld hl,rowtab+(TROWS-1)*2-1
        ld de,rowtab+TROWS*2-1
        ld bc,(TROWS-1)*2
        lddr
        pop hl
        ld (rowtab),hl
        call map_scr
        ld hl,shadow+(TROWS-1)*(SHW)-1
        ld de,shadow+TROWS*(SHW)-1
        ld bc,(TROWS-1)*(SHW)
        lddr
        ld hl,shadow
; the shadow row at HL no longer matches the screen
shadow_bad:
        ld d,h
        ld e,l
        inc de
        ld (hl),0xFE
        ld bc,COLS+1
        ldir
        jp map_aux

; vertical split (blit_row0, page 3 = screen data): the half that is
; not being drawn comes from the shadow row at DE (kept)
vs_merge:
        ld a,(brow)
        cp TROWS
        ret nc                  ; the command line row
        push de
        pop ix
        push de
        ld hl,0                 ; HL = shadow offset, DE = linebuf of
        ld de,linebuf           ;   the other half
        ld a,(vs_side)
        dec a
        jr z,.l
        ld a,(row_mask)         ; drawing the right half
        ld (row_mask2),a
        ld a,(ix+COLS)
        ld (row_mask),a
        jr .cp
.l:     ld a,(vs_c)
        ld l,a
        ld e,l
        ld a,(ix+SHW-1)
        ld (row_mask2),a
.cp:    ld a,(ix+COLS)
        cp 0xFE                 ; the shadow row is not valid: blank
        jr nz,.ok
        ld hl,row_mask          ; (its colour too)
        ld a,(vs_side)
        dec a
        jr nz,.z
        ld hl,row_mask2
.z:     ld (hl),0
        jr .sep
.ok:    push de
        push ix
        pop bc
        add hl,bc
        call vs_cnt
        ld c,a
        ld b,0
        ldir
        pop de                  ; E = first column of the other half
        ld a,(row_curs)         ; the cursor / selection over there
        inc a
        jr nz,.c1
        ld a,(ix+COLS+1)
        call .oth
        jr nz,.c1
        ld (row_curs),a
.c1:    ld a,(sel_c1)
        ld c,a
        ld a,(sel_c0)
        cp c
        jr c,.s1
        ld a,(ix+COLS+2)
        call .oth
        jr nz,.s1
        ld (sel_c0),a
        ld a,(ix+COLS+3)
        ld (sel_c1),a
.s1:    call vs_cnt             ; the match bits of those columns
        rrca
        rrca
        rrca
        and 0x1F
        push af                 ; (their bytes)
        ld a,e
        rrca
        rrca
        rrca
        ld c,a
        ld b,0
        push ix
        pop hl
        ld de,COLS+4
        add hl,de
        add hl,bc
        ex de,hl
        ld hl,hl_bits
        add hl,bc
        ex de,hl
        pop af
        ld c,a
        ld b,0
        ldir
.sep:   ld a,(brow)
        cp TROWS-1
        jr nc,.x
        ld a,(vs_c)
        add a,low (linebuf-1)
        ld l,a
        ld h,high linebuf
        ld (hl),'|'
.x:     pop de
        ret
; A = a column: Z = it is in the other half (E = its first column)
.oth:   cp COLS
        jr nc,.nz
        push bc
        ld c,a
        ld a,e
        or a
        ld a,c
        jr z,.lh
        cp e                    ; other = right half (E = vs_c)
        ccf
        jr .r
.lh:    ld a,(vs_c)             ; other = left half
        dec a
        cp c
        ccf
        ld a,c
.r:     pop bc
        jr nc,.nz
        cp a
        ret
.nz:    or 1
        ret
; E = first column of the other half -> A = its width
vs_cnt: ld a,e
        or a
        ld a,(vs_c)
        ret z
        ld a,COLS
        sub e
        ret

; A = 'U' or 'D': EXOS scroll of the text rows 1..TROWS
exos_scroll:
        ld (esc_scr+1),a
        call sys_in
        ld a,CH_VID
        ld de,esc_scr
        ld bc,4
        EXOS 8
        jp sys_out

; every shadow row is out of date (called from the aux code)
shadow_clr:
        call map_scr
        ld hl,shadow
        ld de,shadow+1
        ld bc,SROWS*SHW-1
        ld (hl),0xFE
        ldir
        jp map_aux
