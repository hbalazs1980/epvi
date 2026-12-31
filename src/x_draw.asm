; =====================================================================
;  aux code: moved from page 0 (cursor on screen, status line)
; =====================================================================
; ---------------------------------------------------------------------
; scroll so that the cursor line is on screen; derive top_pos from
; top_line by scanning back from the cursor; horizontal scroll
ensure_visible:
        ld a,(set_nu)
        or a
        ld a,(ww)
        jr z,.w
        sub 6
.w:     ld (txt_w),a
        ld a,(ev_lock)          ; (the diff partner: its view is set)
        or a
        jr nz,.lk
        ld ix,xw_ev             ; (X: a far jump puts the line in the
        call x2c                ; middle, as in vim)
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
.vok:   ld a,(set_wrap)
        or a
        call nz,ev_wrap
        call ev_dhook
        call scroll_page
.lk:    ld hl,(cur_line)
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
        ld a,(set_wrap)
        ld hl,ev_lock
        or (hl)
        ret nz                  ; (wrap: leftcol stays 0)
        ld hl,(cur_vcol)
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

; :set wrap - top_line goes down until the lines up to the cursor fit
ev_wrap:
        ld hl,0
        ld (leftcol),hl
.lp:    ld hl,(cur_line)
        ld de,(top_line)
        or a
        sbc hl,de
        ret z                   ; the cursor line is the top line
        ld a,l
        ld (ev_n),a
        ld b,l
        call line_back          ; HL = start of the top line
        ld c,0                  ; rows
.ln:    call ev_h
        add a,c
        ld c,a
        ld a,(ev_n)
        dec a
        ld (ev_n),a
        jr nz,.ln
        push bc                 ; the cursor line up to the cursor
        call cursor_vcol
        call ev_div
        pop bc
        add a,c
        ld hl,wrows
        cp (hl)
        ret c
        ret z
        ld hl,(top_line)
        inc hl
        ld (top_line),hl
        jr .lp
; HL = start of a line before the gap -> A = its rows, HL = the next line
ev_h:   push bc
        ld bc,0
.c:     ld a,(hl)
        inc hl
        cp LF
        jr z,.e
        inc bc
        cp K_TAB
        jr nz,.c
        dec bc
        ld a,(ts_m)
        or c
        ld c,a
        inc bc
        jr .c
.e:     push hl
        ld h,b
        ld l,c
        ld a,h
        or l
        jr z,.z
        dec hl
.z:     call ev_div
        pop hl
        pop bc
        ret
; HL = column -> A = HL / txt_w + 1
ev_div: ld a,(txt_w)
        ld e,a
        ld d,0
        ld b,0
.d:     inc b
        or a
        sbc hl,de
        jr nc,.d
        ld a,b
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
.ruler2: ; file name, [+], line,col at column 46 (window: its columns)
        ld a,(ww)
        cp COLS
        ld a,46
        jr z,.r46
        ld a,(wx)
.r46:   ld e,a
        ld d,high linebuf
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
.nm:    ld a,(wx)
        ld e,a
        ld a,(ww)
        add a,e
        sub 12
        ld e,a
        ld d,high linebuf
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
        ld hl,m_vblock
        cp 3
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
m_vblock:   db '-- VISUAL BLOCK --',0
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
        jp shadow_clr

