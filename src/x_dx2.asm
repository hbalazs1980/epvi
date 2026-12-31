; =====================================================================
;  big machines only (runs from seg_dx, like diff and sort):
;  command-line history, incsearch, :s///c
;  Page 0 calls these through farDx (nothing happens without seg_dx).
;  Aux variables are reached with rd_aux / wr_aux, aux code with far_a.
; =====================================================================
HN      equ 16                  ; lines kept per history
HW      equ 80                  ; bytes per line (zero-terminated)
HIST    equ 0x10000-2*HN*HW     ; ':' history, then the search history

; the history of the current prompt -> HL.  CF = this prompt has none
hi_tab: ld a,(cmd_prompt)
        ld hl,HIST
        cp ':'
        ret z
        ld hl,HIST+HN*HW
        cp '/'
        ret z
        cp '?'
        ret z
        scf
        ret

; HL = history, A = index -> DE = its line; Z = empty.  A, HL kept
hi_ent: push af
        push hl
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de               ; index * 80
        pop de
        add hl,de
        ex de,hl
        pop af
        ex de,hl
        inc (hl)
        dec (hl)
        ex de,hl
        ret

; Z = line DE starts with the browse prefix.  A, DE, HL kept
hi_pfx: push af
        push de
        push hl
        ld a,(hi_pl)
        ld b,a
        ld hl,hi_pre
        inc b
.l:     dec b
        jr z,.e
        ld a,(de)
        cp (hl)
        inc hl
        inc de
        jr z,.l
.e:     pop hl
        pop de
        pop bc
        ld a,b
        ret

; Z = line DE is the command line.  A, DE, HL kept
hi_eq:  push af
        push de
        push hl
        ld a,(cmd_len)
        ld b,a
        ld hl,cmd_buf
        inc b
.l:     dec b
        jr z,.end
        ld a,(de)
        cp (hl)
        inc hl
        inc de
        jr z,.l
        jr .x
.end:   ld a,(de)               ; the line ends there too
        or a
.x:     pop hl
        pop de
        pop bc
        ld a,b
        ret

; A bytes HL -> DE
hi_cp:  or a
        ret z
        ld c,a
        ld b,0
        ldir
        ret

; ---------------------------------------------------------------------
; A = key read on the command line.  UP / DOWN: the older / newer line
; that starts with what was typed (CF = the key was used)
dx_key: cp K_UP
        jr z,.h
        cp K_DOWN
        jr z,.h
        push af
        ld a,0xFF               ; typing: browsing starts again
        ld (hi_i),a
        pop af
        cp 0x81                 ; ALT + a vowel: an accented letter (X3)
        jr c,.n
        cp 0xA0
        jr nc,.n
        ld c,a
        ld a,(seg_x)
        or a
        ld a,c
        jr z,.n
        ld ix,x3_cacc
        jp far3
.n:     or a
        ret
.h:     ld c,a
        call hi_tab
        jr c,.used
        ld a,(hi_i)
        inc a
        jr nz,.br
        push hl                 ; the first UP: what was typed is the
        push bc                 ; prefix
        ld a,(cmd_len)
        ld (hi_pl),a
        ld hl,cmd_buf
        ld de,hi_pre
        call hi_cp
        pop bc
        pop hl
.br:    ld a,c
        cp K_UP
        ld a,(hi_i)
        jr nz,.dn
.up:    inc a
        cp HN
        jr nc,.used
        call hi_ent
        jr z,.used
        call hi_pfx
        jr nz,.up
        jr .set
.dn:    cp 0xFF
        jr z,.used
.d1:    dec a
        cp 0xFF
        jr z,.typed
        call hi_ent
        call hi_pfx
        jr nz,.d1
.set:   ld (hi_i),a
        ex de,hl
        ld de,cmd_buf
        ld b,0
.c:     ld a,(hl)
        or a
        jr z,.ce
        ld (de),a
        inc hl
        inc de
        inc b
        jr .c
.ce:    ld a,b
        ld (cmd_len),a
.used:  scf
        ret
.typed: ld (hi_i),a
        ld a,(hi_pl)
        ld (cmd_len),a
        ld hl,hi_pre
        ld de,cmd_buf
        call hi_cp
        scf
        ret

; ENTER on the command line: incsearch ends, the line goes into the
; history (as the newest; the same line further back is taken out)
dx_done:
        call is_end
        call hi_tab
        ret c
        ld a,(cmd_len)
        or a
        ret z
        xor a
.f:     call hi_ent
        jr z,.k
        call hi_eq
        jr z,.k
        inc a
        cp HN-1
        jr c,.f
.k:     or a                    ; A = k: lines 0..k-1 move down one
        jr z,.put
        call hi_ent             ; DE = line k
        push hl
        ex de,hl
        push hl
        or a
        sbc hl,de               ; (HL = line k, DE = the history)
        ld b,h
        ld c,l                  ; BC = k*80
        pop hl
        dec hl                  ; the last byte of line k-1
        ld d,h
        ld e,l
        push bc
        ld bc,HW
        ex de,hl
        add hl,bc
        ex de,hl                ; DE = the last byte of line k
        pop bc
        lddr
        pop hl
.put:   ex de,hl                ; DE = line 0
        ld hl,cmd_buf
        ld a,(cmd_len)
        call hi_cp
        xor a
        ld (de),a
        ret

; ---------------------------------------------------------------------
; incsearch: while a / or ? pattern is typed, the cursor shows its next
; match (and hlsearch all of them); ESC puts everything back
dx_pre: ld a,(cmd_prompt)
        cp '/'
        jr z,.s
        cp '?'
        ret nz
.s:     ld a,(is_on)
        or a
        jr nz,.on
        inc a                   ; the start: keep the cursor, the view,
        ld (is_on),a            ; the pattern
        xor a
        ld (is_len),a
        call cur_pos
        ld (is_cur),hl
        ld hl,(top_line)
        ld (is_top),hl
        ld hl,search_pat
        ld de,is_pat
        ld bc,64
        ldir
        ld a,(pat_len)
        ld (is_plen),a
        ld hl,hl_off
        call rd_aux
        ld (is_hlo),a
        ld hl,s_word
        call rd_aux
        ld (is_sw),a
        ret
.on:    ld a,(cmd_len)
        ld hl,is_len
        cp (hl)
        ret z
        ld a,(vbig)             ; (not in big buffers: too slow there)
        or a
        ret nz
        call key_ready          ; (typed ahead: later)
        ret nz
        ld a,(cmd_len)
        ld (hl),a
        call is_back
        ld a,(cmd_len)
        or a
        jr z,is_pat0
        ld (pat_len),a
        ld hl,cmd_buf
        ld de,search_pat
        call hi_cp
        xor a
        ld hl,hl_off
        call wr_aux
        ld ix,x_srch_new
        call far_a
        ld ix,do_search
        call far_a
        jp clear_msg
; the old pattern back
is_pat0:
        ld hl,is_pat
        ld de,search_pat
        ld bc,64
        ldir
        ld a,(is_plen)
        ld (pat_len),a
        ld a,(is_hlo)
        ld hl,hl_off
        jp wr_aux
; the cursor and the view as they were
is_back:
        ld hl,(is_cur)
        call goto_pos
        ld hl,(is_top)
        ld (top_line),hl
        ret
; the end of the command line (ENTER or ESC)
dx_cancel:
is_end: ld a,(is_on)
        or a
        ret z
        xor a
        ld (is_on),a
        call is_back
        call is_pat0
        ld a,(is_sw)
        ld hl,s_word
        jp wr_aux

; ---------------------------------------------------------------------
; :s///c at a match (cursor on it, m_len long): ask.  A = 0: replace,
; else skip.  q and ESC stop, l replaces and stops, a replaces the rest
dx_conf:
        ld hl,s_ic              ; (the redraw looks at the pattern again)
        call rd_aux
        ld (sc_ic),a
        ld ix,redraw
        call far_a
        ld hl,sc_m1
        ld de,msg_buf
        call sc_cpz
        ld hl,sub_rep
        ld a,(rep_len)
        cp 40
        jr c,.r
        ld a,40
.r:     call hi_cp
        ld hl,sc_m2
        call sc_cpz
        xor a
        ld (de),a
        call cur_pos            ; (shown: :s without a change ends here)
        ld (sc_lp),hl
        ld a,1
        ld (sc_sh),a
.k:     ld ix,get_key
        call far_a
        cp 'y'
        jr z,.yes
        cp 'n'
        jr z,.no
        cp 'a'
        jr z,.all
        cp 'l'
        jr z,.last
        cp 'q'
        jr z,.stop
        cp K_ESC
        jr nz,.k
.stop:  call .end
        call cur_pos            ; (the cursor stays at this match)
        ld (sc_pos),hl
        ld a,1
        ld (sc_q),a
        jr .no
.last:  call .end
        jr .yes
.all:   xor a
        ld hl,sub_cn
        call wr_aux
.yes:   xor a
        jr .ret
.no:    ld a,1
.ret:   push af
        call clear_msg
        ld a,(sc_ic)            ; the :s flags, the first characters,
        ld hl,s_ic              ; the match and its groups again
        call wr_aux
        ld ix,hl_prep2
        call far_a
        ld ix,match_cursor
        call far_a
        pop af
        ret
.end:   xor a                   ; no more: this line is the last one
        ld (sub_g),a
        ld hl,(cur_line)
        ld (sub_end),hl
        jp clear_msg
; the end of :s: after q the cursor goes back to where it stopped
dx_send:
        xor a
        ld (sc_sh),a
        ld hl,sc_q
        ld a,(hl)
        ld (hl),0
        or a
        ret z
        ld hl,(sc_pos)
        jp goto_pos
; :s///c that changed nothing (n, q): the cursor stays at the last match
; asked about, no error (vim).  CF = done
dx_snone:
        ld hl,sc_sh
        ld a,(hl)
        ld (hl),0
        or a
        ret z
        xor a
        ld (sc_q),a
        ld hl,(sc_lp)
        call goto_pos
        call set_want
        scf
        ret
sc_cpz: ld a,(hl)
        or a
        ret z
        ld (de),a
        inc hl
        inc de
        jr sc_cpz
sc_m1:  db 'replace with ',0
sc_m2:  db ' (y/n/a/q/l)?',0

; ---------------------------------------------------------------------
hi_i:   db 0xFF                 ; the line shown (FF = what was typed)
hi_pl:  db 0
hi_pre: ds HW
is_on:  db 0
is_len: db 0
is_cur: dw 0
is_top: dw 0
is_plen: db 0
is_hlo: db 0
is_sw:  db 0
sc_ic:  db 0
sc_q:   db 0
sc_pos: dw 0
sc_lp:  dw 0
sc_sh:  db 0
is_pat: ds 64

; ---------------------------------------------------------------------
; the X segment (x_main.asm) is called from here: IX = its routine
; (NC when there is none)
xx_rr:                          ; a text row (fast, then the syntax)
        ld ix,xr_row
dx_x:   push af                 ; (A is kept)
        ld a,(seg_x)
        or a
        jr z,.no
        pop af
        push hl
        ld hl,seg_x
        jp fx
.no:    pop af
        or a
        ret
syn_font:
        ld ix,xsyn_font         ; (at start)
        jr dx_x
xx_ex:  ld ix,xe_cmd            ; a command that is not in ex_tab
        call dx_x
        ret c
        ld a,(seg_x)            ; the window and buffer commands (X3)
        or a
        ret z
        ld ix,xe2_cmd
        jp far3
xx_mg:  ld ix,xm_g              ; g + a key that x_mg does not know
        jr dx_x
xx_ai:  ld ix,xa_nw             ; a new line in a BASIC file: its number
        jr dx_x
xx_idle: ld ix,xi_idle          ; no key for a while: the swap file
        jr dx_x
xx_quit: ld ix,xw_quit          ; the exit: swap files go, EXDOS asks
        jp x2c                  ; again
xx_ne:  ld ix,xr_ne
        jr dx_x
xx_wr:  ld ix,xw_wr             ; :w of a file in parts, :N,Mw
        jp x2c
xx_rxb: ld ix,xr_brc            ; regex \{n,m}
        jr dx_x
xx_vx:  ld ix,xv_exit           ; leaving Visual mode: the size for .
        jr dx_x

