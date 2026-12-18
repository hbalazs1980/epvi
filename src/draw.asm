; =====================================================================
;  screen: ensure the cursor is visible, render rows, blit changed rows
; =====================================================================

; colour masks (bit 0 / bit 7 of every bitmap byte select the palette pair)
CM_TEXT     equ 0x00
CM_CURS     equ 0x80
CM_STAT     equ 0x01
CM_TILDE    equ 0x81

redraw: jp x_redraw              ; (aux: the windows)
redraw_abort:
        pop hl
        pop de
        pop bc
        pop af
        ret

; ---------------------------------------------------------------------
; scroll so that the cursor line is on screen; derive top_pos from
; top_line by scanning back from the cursor; horizontal scroll
ensure_visible:
        ld a,(set_nu)
        or a
        ld a,COLS
        jr z,.w
        ld a,COLS-6
.w:     ld (txt_w),a
        ld hl,(cur_line)
        ld de,(top_line)
        or a
        sbc hl,de
        jr nc,.below
        ld hl,(cur_line)        ; cursor above the screen
        ld (top_line),hl
        jr .vok
.below: ld a,(wrows)
        ld e,a
        ld d,0
        or a
        sbc hl,de
        jr c,.vok
        ld hl,(cur_line)        ; below: cursor on the last row
        call wr1
        or a
        sbc hl,de
        ld (top_line),hl
.vok:   call scroll_page
        ld hl,(cur_line)
        ld de,(top_line)
        or a
        sbc hl,de
        ld (cur_row),hl
        ld b,l                  ; lines to go back
        call line_back          ; HL = phys start of that line
        ld (top_phys),hl
        ; horizontal
        call cursor_vcol        ; HL = vcol
        ld (cur_vcol),hl
        ld de,(leftcol)
        or a
        sbc hl,de
        jr nc,.right
        ld hl,(cur_vcol)        ; left of the window
        ld de,20
        or a
        sbc hl,de
        jr nc,.hl
        ld hl,0
.hl:    ld (leftcol),hl
        ret
.right: ld a,(txt_w)
        ld e,a
        ld d,0
        or a
        sbc hl,de
        ret c
        ld hl,(cur_vcol)        ; right of the window
        ld a,(txt_w)
        srl a
        ld e,a
        or a
        sbc hl,de
        ld (leftcol),hl
        ret

; B = number of lines to go back from the cursor line -> HL = phys
; start of that line (all of it lies before the gap)
line_back:
        ld hl,(gs)
        ld de,TB
.lp:    or a
        sbc hl,de
        add hl,de
        ret z                   ; buffer start
        dec hl
        ld a,(hl)
        cp LF
        jr nz,.lp
        ld a,b
        or a
        jr z,.fnd
        dec b
        jr .lp
.fnd:   inc hl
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
.tab:   ld a,l
        or 7
        ld l,a
        inc hl
        jr .lp

; ---------------------------------------------------------------------
; render the text rows into linebuf and blit the ones that changed
render_text:
        ld hl,(top_phys)
        ld (rp),hl
        ld hl,(top_line)
        ld (rline),hl
        xor a
        ld (rrow),a
        ld (r_eof),a
.row:   call render_row
        ld a,(rrow)
        ld hl,wy
        add a,(hl)              ; the window's first row
        call blit_row
        ld hl,(rline)
        inc hl
        ld (rline),hl
        ld a,(rrow)
        inc a
        ld (rrow),a
        ld hl,wrows
        cp (hl)
        ret z
        ld a,(no_abort)
        or a
        jr nz,.row
        call key_ready          ; a key is waiting: draw the rest later
        jr z,.row
        pop hl                  ; return from redraw at once
        jp redraw_abort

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
        ld a,'~'
        ld (linebuf),a
        ld a,CM_TILDE
        ld (row_mask),a
        ret
.text:  ld a,(set_nu)
        or a
        jr z,.nonu
        ld hl,(rline)
        inc hl
        ld de,linebuf
        call fmt_num5
.nonu:  ld hl,(leftcol)
        ld (rskip),hl
        ld a,(txt_w)
        ld ixl,a                ; cells left in the window
        ld ixh,0                ; visual column (low byte, for tabs)
        neg
        add a,low linebuf+COLS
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
        ld a,ixh
        and 7
        jr nz,.tab
        jr .ch
.ff:    ld a,LF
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
        inc de
        dec ixl
        ret

; ---------------------------------------------------------------------
; A = screen row: compare linebuf + mask + cursor with the shadow copy,
; blit the row if it changed
blit_row:
        call blit_row0
        ld a,0xFF               ; no selection on the next row
        ld (sel_c0),a
        xor a
        ld (sel_c1),a
        jp map_aux              ; page 3 is the aux segment outside drawing
blit_row0:
        ld (brow),a
        ld hl,shadow
        ld de,SHW
        or a
.mu:    jr z,.mud
        add hl,de
        dec a
        jr .mu
.mud:   ex de,hl                ; DE = shadow row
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
.nosel: ld a,(row_mask)
        or a
        jp z,.next
        ; coloured row: set the palette bits
        ld b,COLS
        ld c,a
.msl:   dec de
        ld a,(de)
        or c
        ld (de),a
        djnz .msl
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
        jr nc,.ns
        ld a,(sel_c1)
        dec a
        cp d
        jr c,.ns
        set 0,e
.ns:    ld a,(row_mask)
        or e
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

; ---------------------------------------------------------------------
; status line (row TROWS)
render_status:
        ld hl,linebuf
        ld de,linebuf+1
        ld bc,COLS-1
        ld (hl),' '
        ldir
        ld a,0xFF
        ld (row_curs),a
        ld a,CM_STAT
        ld (row_mask),a
        ld a,(cmd_active)
        or a
        jr z,.nocmd
        ; command line: prompt + text, cursor after it
        ld a,(cmd_prompt)
        ld (linebuf),a
        ld hl,cmd_buf
        ld de,linebuf+1
        ld a,(cmd_len)
        or a
        jr z,.ce
        ld c,a
        ld b,0
        ldir
.ce:    ld a,(cmd_len)
        inc a
        ld (row_curs),a
        jr .blit
.nocmd: ld a,(msg_buf)
        or a
        jr z,.mode
        ld hl,msg_buf
        ld de,linebuf
        call copy_z
        ld a,e
        sub low linebuf
        cp 45
        jr nc,.blit
        jr .ruler
.mode:  call x_stat_hl            ; mode / visual / recording / version
        ld de,linebuf
        call copy_z
.ruler: ld a,(no_ruler)         ; 2 windows: they have their own
        or a
        jr nz,.blit
.ruler2: ; file name, [+], line,col at column 46
        ld de,linebuf+46
        ld hl,fname+1
        ld a,(fname)
        or a
        jr nz,.fn
        ld hl,m_noname
        call copy_z
        jr .fe
.fn:    ld b,a
        cp 18
        jr c,.fl
        ld b,18
.fl:    ld a,(hl)
        ld (de),a
        inc hl
        inc de
        djnz .fl
.fe:    ld a,(modified)
        or a
        jr z,.nm
        ld hl,m_plus
        call copy_z
.nm:    ld de,linebuf+68
        ld hl,(cur_line)
        inc hl
        call fmt_dec
        ld a,','
        ld (de),a
        inc de
        call cursor_col1
        call fmt_dec
.blit:  ld a,(wst)
        jp blit_row

; status line, left part (no message): HL = text
x_stat_hl:
        ld a,(mode)
        ld hl,m_insert
        cp 1
        ret z
        ld hl,m_replace
        cp 2
        ret z
        ld a,(vis)
        ld hl,m_visual
        cp 1
        ret z
        ld hl,m_vline
        cp 2
        ret z
        ld a,(mac_on)
        or a
        ld hl,m_ver
        ret z
        ld a,(mac_reg)
        add a,'a'
        ld (m_recr+11),a
        ld hl,m_recr
        ret
m_visual:   db '-- VISUAL --',0
m_vline:    db '-- VISUAL LINE --',0
m_recr:     db 'recording @a',0
        INCLUDE "version.inc"

; HL = column (1-based, chars) of the cursor in its line
cursor_col1:
        push de
        ld b,0
        call line_back
        ex de,hl
        ld hl,(gs)
        or a
        sbc hl,de
        inc hl
        pop de
        ret

; copy zero-terminated HL -> DE (DE ends after the text)
copy_z:
        ld a,(hl)
        or a
        ret z
        ld (de),a
        inc hl
        inc de
        jr copy_z

; HL -> decimal text at DE (DE ends after the text)
fmt_dec:
        push bc
        ld b,0                  ; leading zero suppression
        ld ix,dec_tab
.dg:    ld c,(ix+0)
        ld a,(ix+1)
        push de
        ld d,a
        ld e,c
        ld a,'0'-1
.sb:    inc a
        or a
        sbc hl,de
        jr nc,.sb
        add hl,de
        pop de
        ld c,a
        ld a,(ix+0)
        dec a
        jr z,.put               ; the last digit always
        ld a,c
        cp '0'
        jr nz,.put
        ld a,b
        or a
        jr z,.skip
.put:   ld a,c
        ld (de),a
        inc de
        ld b,1
.skip:  inc ix
        inc ix
        ld a,(ix-2)
        dec a
        jr nz,.dg
        pop bc
        ret
dec_tab: dw 10000,1000,100,10,1

; HL -> 5 columns right aligned + space at DE (line numbers)
fmt_num5:
        push de
        ld de,numtmp
        call fmt_dec
        ex de,hl                ; HL = end
        ld de,numtmp
        or a
        sbc hl,de               ; L = length
        ld a,5
        sub l
        pop de
        jr c,.cp
        add a,e
        ld e,a
        jr nc,.cp
        inc d
.cp:    ld b,l
        ld hl,numtmp
.l:     ld a,(hl)
        ld (de),a
        inc hl
        inc de
        djnz .l
        ret

; mark the whole screen for a redraw
force_redraw:
        ld hl,o_force
        ld (hl),1
        ld hl,shadow
        ld de,shadow+1
        ld bc,SROWS*SHW-1
        ld (hl),0xFE
        ldir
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
        ld a,(win_n)
        dec a
        jr z,.one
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
