; =====================================================================
;  aux code: live grep (like Telescope's live_grep).  \g or :grep.
;  Type a pattern: the matching lines of every open buffer are listed
;  while typing.  Up/Down (Ctrl-N/P, Ctrl-J/K) choose, ENTER jumps,
;  ESC goes back.  The pattern is a search pattern (regex, smart case);
;  after ENTER it is the last search pattern, so n / N go on.
; =====================================================================

LG_MAX  equ 36                  ; results kept (7 bytes each, in iobuf)
LG_ENT  equ 7                   ; slot, line(2), line start(2), col, len
LG_ROWS equ TROWS-1             ; result rows; then a title and the prompt

; \ <key>: \g = live grep
x_leader:
        call get_key
        cp 'g'
        jp z,x_grep
        ret

; :grep [pattern]
ex_grep:
        call x_grep_init
        ld hl,(ex_arg)
.cp:    ld a,(hl)
        or a
        jr z,lg_run
        ld e,a
        ld a,(pat_len)
        cp 40
        jr nc,lg_run
        push hl
        ld hl,search_pat
        ld c,a
        ld b,0
        add hl,bc
        ld (hl),e
        inc a
        ld (pat_len),a
        pop hl
        inc hl
        jr .cp

x_grep: call x_grep_init
lg_run: call lg_restart
.lp:    call lg_draw
.wt:    call poll_keys
        jr nz,.key
        ld a,(lg_done)
        or a
        jr nz,.blk
        call lg_step
        jr .lp
.blk:   call wait_key           ; nothing more to do: wait
        jr .k2
.key:   call fifo_get
.k2:    cp K_ESC
        jp z,lg_esc
        cp K_ENTER
        jp z,lg_enter
        cp K_UP
        jr z,.up
        cp 0x10                 ; Ctrl-P
        jr z,.up
        cp 0x0B                 ; Ctrl-K
        jr z,.up
        cp K_DOWN
        jr z,.dn
        cp 0x0E                 ; Ctrl-N
        jr z,.dn
        cp 0x0A                 ; Ctrl-J
        jr z,.dn
        cp K_ERASE
        jr z,.bs
        cp 8
        jr z,.bs
        cp 0x15                 ; Ctrl-U: clear
        jr z,.clr
        cp ' '
        jr c,.lp
        cp 0x7F
        jr nc,.lp
        ld e,a
        ld a,(pat_len)
        cp 40
        jr nc,.lp
        ld c,a
        ld b,0
        ld hl,search_pat
        add hl,bc
        ld (hl),e
        inc a
.np:    ld (pat_len),a
        call lg_restart
        jr .lp
.bs:    ld a,(pat_len)
        or a
        jr z,.lp
        dec a
        jr .np
.clr:   xor a
        jr .np
.up:    ld a,(lg_sel)
        or a
        jr z,.lp
        dec a
.sel:   ld (lg_sel),a
        ld hl,lg_top            ; keep it on the screen
        cp (hl)
        jr nc,.s1
        ld (hl),a
.s1:    sub (hl)
        cp LG_ROWS
        jp c,.lp
        ld a,(lg_sel)
        sub LG_ROWS-1
        ld (hl),a
        jp .lp
.dn:    ld a,(lg_n)
        ld c,a
        ld a,(lg_sel)
        inc a
        cp c
        jp nc,.lp
        jr .sel

; ESC: the old search pattern back, the editor as it was
lg_esc: ld hl,g_pat
        ld de,search_pat
        ld bc,64
        ldir
        ld a,(lg_spl)
        ld (pat_len),a
        ld a,(lg_sw)
        ld (s_word),a
        call lg_home
        jp force_redraw

; ENTER: to the chosen line (in its buffer)
lg_enter:
        call lg_home
        ld a,(lg_n)
        or a
        jp z,force_redraw
        ld a,(lg_sel)
        call lg_ent
        ld a,(hl)
        push hl
        call buf_switch         ; (nothing when it is the current one)
        pop hl
        inc hl
        inc hl
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld l,(hl)
        ld h,0
        add hl,de
        call goto_pos
        call set_want
        xor a
        ld (hl_off),a
        jp force_redraw

; the editor's own buffer back (and its smart case off again)
lg_home:
        ld a,(lg_ic)
        ld (set_ic),a
        ld a,(lg_scs)
        ld (set_scs),a
        ld a,(lg_orig)
        jp buf_visit

; save the search pattern; the new pattern starts empty
x_grep_init:
        ld hl,search_pat
        ld de,g_pat
        ld bc,64
        ldir
        ld a,(pat_len)
        ld (lg_spl),a
        ld a,(s_word)
        ld (lg_sw),a
        xor a
        ld (pat_len),a
        ld (s_word),a
        ld a,(cur_buf)
        ld (lg_orig),a
        ld a,(set_ic)
        ld (lg_ic),a
        ld a,(set_scs)
        ld (lg_scs),a
        ld a,1                  ; smart case, like Telescope
        ld (set_ic),a
        ld (set_scs),a
        ret

; the pattern changed: search again from the first buffer
lg_restart:
        xor a
        ld (lg_n),a
        ld (lg_sel),a
        ld (lg_top),a
        ld (lg_k),a
        inc a
        ld (lg_new),a
        ld a,(pat_len)
        or a
        ld a,1
        jr z,.e                 ; no pattern: nothing to list
        xor a
.e:     ld (lg_done),a
        ret

; search on until the end, a full list or a key
lg_step:
.buf:   ld a,(lg_k)             ; the current buffer first, then the others
        cp NBUF
        jr nc,.end
        ld hl,lg_orig
        add a,(hl)
        cp NBUF
        jr c,.s
        sub NBUF
.s:     ld (lg_slot),a
        call bt_used
        jr nz,.nextb
        ld a,(lg_slot)
        call buf_visit
        ld a,(lg_new)
        or a
        jr z,.cont
        xor a
        ld (lg_new),a
        ld hl,TB
        ld (lg_rp),hl
        ld hl,0
        ld (lg_line),hl
        call hl_prep
        ld a,1
        ld (hl_max),a
        ld (hl_emp),a
.cont:  ld b,16                 ; lines between looks at the keyboard
.ln:    push bc
        xor a
        ld (hl_n),a
        ld hl,(lg_rp)
        call hl_scan
        ld a,(hl_n)
        or a
        call nz,lg_add
        ld hl,(lg_rp)
        call lg_nextl
        pop bc
        jr c,.nextb
        ld (lg_rp),hl
        ld hl,(lg_line)
        inc hl
        ld (lg_line),hl
        ld a,(lg_done)
        or a
        ret nz                  ; the list is full
        djnz .ln
        call poll_keys
        ret nz
        jr .cont
.nextb: ld hl,lg_k
        inc (hl)
        ld a,1
        ld (lg_new),a
        jr .buf
.end:   ld a,1
        ld (lg_done),a
        ret

; A = result index -> HL = its entry
lg_ent: ld l,a
        ld h,0
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,hl
        sbc hl,de               ; (CF = 0) * 7
        ld de,iobuf
        add hl,de
        ret

; the match in hl_r: a new result (slot, line, line start, column, length)
lg_add: ld a,(lg_n)
        cp LG_MAX
        jr c,.ok
        ld a,1
        ld (lg_done),a
        ret
.ok:    inc a
        ld (lg_n),a
        dec a
        call lg_ent
        ld a,(lg_slot)
        ld (hl),a
        inc hl
        ld de,(lg_line)
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld (lg_p),hl
        ld hl,(lg_rp)
        call lg_logi
        ld (lg_t1),hl           ; line start
        ld hl,(hl_r)
        call lg_logi
        ld (lg_t2),hl           ; first
        ld hl,(hl_r+2)
        call lg_logi
        ld de,(lg_t2)
        or a
        sbc hl,de
        inc hl
        call lg_255
        ld b,a                  ; length
        ld hl,(lg_t2)
        ld de,(lg_t1)
        or a
        sbc hl,de
        call lg_255
        ld c,a                  ; column
        ld hl,(lg_p)
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld (hl),c
        inc hl
        ld (hl),b
        ret
; HL -> A = HL, at most 255
lg_255: ld a,h
        or a
        ld a,l
        ret z
        ld a,255
        ret

; HL = gap buffer address -> HL = logical position
lg_logi:
        push de
        push hl
        ld de,(gs)
        or a
        sbc hl,de
        pop hl
        jr c,.b
        jr z,.b
        ld de,(ge)
        or a
        sbc hl,de
        ld de,(gs)
        add hl,de
.b:     ld de,-TB
        add hl,de
        pop de
        ret

; HL = gap buffer address of a line -> HL = the next line, CF = none
lg_nextl:
        call hl_run
.r:     ld a,d
        or e
        jr z,.b
        ld b,d
        ld c,e
        ld a,LF
        or a
        cpir
        ret z
.b:     ld a,(hl_atg)
        or a
        scf
        ret z
        ld hl,(tend)
        ld de,(ge)
        or a
        sbc hl,de
        ex de,hl
        xor a
        ld (hl_atg),a
        ld hl,(ge)
        jr .r

; the picker on the screen
lg_draw:
        xor a
.row:   ld (hrow),a
        call poll_keys          ; (EXOS keeps only one key)
        ret nz                  ; a key: draw after it
        call blank_lb
        ld a,(lg_top)
        ld hl,hrow
        add a,(hl)
        ld hl,lg_n
        cp (hl)
        jr nc,.bl
        push af
        call lg_row
        pop af
        ld hl,lg_sel
        cp (hl)
        jr nz,.bl
        ld a,CM_STAT
        ld (row_mask),a
.bl:    ld a,(hrow)
        call blit_row
        ld a,(hrow)
        inc a
        cp LG_ROWS
        jr c,.row
        ; title: "Live grep  3/12"
        call blank_lb
        ld a,CM_STAT
        ld (row_mask),a
        ld hl,m_lgrep
        ld de,linebuf+1
        call copy_z
        ld a,(lg_n)
        or a
        jr z,.t2
        ld de,linebuf+12
        ld a,(lg_sel)
        inc a
        ld l,a
        ld h,0
        call fmt_dec
        ld a,'/'
        ld (de),a
        inc de
        ld a,(lg_n)
        ld l,a
        ld h,0
        call fmt_dec
        ld a,(lg_n)
        cp LG_MAX
        jr c,.t2
        ld a,'+'
        ld (de),a
.t2:    ld a,(lg_done)
        or a
        jr nz,.t3
        ld hl,m_lgbusy
        ld de,linebuf+COLS-4
        call copy_z
.t3:    ld a,LG_ROWS
        call blit_row
        ; the prompt
        call blank_lb
        ld hl,linebuf
        ld (hl),'>'
        ld de,linebuf+2
        ld hl,search_pat
        ld a,(pat_len)
        ld c,a
        ld b,0
        or a
        jr z,.p0
        ldir
.p0:    ld a,e
        ld (row_curs),a
        ld a,TROWS
        jp blit_row

; A = result index: its row in linebuf "name:line: text"
lg_row: call lg_ent
        ld a,(hl)
        push hl
        call buf_visit
        pop hl
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push de                 ; line - 1
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,(hl)
        ld (lg_col),a
        inc hl
        ld a,(hl)
        ld (lg_len),a
        push de                 ; line start
        ; the name without its device ("file:")
        ld hl,fname
        ld b,(hl)
        inc hl
        push hl
        ld c,b
.dv:    ld a,b
        or a
        jr z,.nod
        ld a,(hl)
        inc hl
        dec b
        cp ':'
        jr nz,.dv
        pop af
        jr .nm
.nod:   pop hl
        ld b,c
.nm:    ld de,linebuf
        ld a,b
        cp 16
        jr c,.n1
        ld b,16
.n1:    ld a,b
        or a
        jr z,.n2
.n3:    ld a,(hl)
        ld (de),a
        inc hl
        inc de
        djnz .n3
.n2:    ld a,':'
        ld (de),a
        inc de
        pop bc                  ; line start
        pop hl
        inc hl
        push bc
        call fmt_dec
        ld a,':'
        ld (de),a
        inc de
        inc de
        ; the match columns are highlighted
        ld a,(lg_col)
        add a,e
        jr c,.tx
        ld c,a                  ; first highlighted cell
        ld a,(lg_len)
        ld b,a
.hb:    ld a,c
        cp COLS
        jr nc,.tx
        push bc
        push de
        call lg_bit
        pop de
        pop bc
        inc c
        djnz .hb
.tx:    pop hl                  ; the line's text
.ch:    ld a,e
        cp COLS
        ret nc
        push hl
        call char_at
        pop hl
        ret c
        cp LF
        ret z
        cp K_TAB
        jr nz,.c2
        ld a,' '
.c2:    ld (de),a
        inc de
        inc hl
        jr .ch

; C = column: its bit in hl_bits
lg_bit: ld a,c
        and 7
        ld b,a
        ld a,c
        rrca
        rrca
        rrca
        and 0x1F
        ld e,a
        ld d,0
        ld hl,hl_bits
        add hl,de
        ld a,1
        inc b
.sh:    dec b
        jr z,.sd
        add a,a
        jr .sh
.sd:    or (hl)
        ld (hl),a
        ret
