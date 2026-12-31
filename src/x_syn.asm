; =====================================================================
;  syntax highlighting (big machines, in the diff segment): BASIC (.BAS)
;  and Z80 assembler (.ASM .Z80 .S .INC) sources.  Keywords get bold
;  glyphs, comments the comment colour (palette pair 1, as the '~' rows).
;  Glyphs made by syn_font: 0x80+c = c in that colour (c = 32..126),
;  sy_bm(c) = c in bold (letters, digits, $, _).  The keyword tables
;  (src/syn.inc, tools/mksyn.py) are copied to SYN_D at start.
; =====================================================================

; after render_row: mark the text cells of linebuf
xsyn_row:
        ld a,(rrow)             ; the language: once per window
        or a
        jr nz,.lc
        call sy_lang
        ld (sy_lc),a
.lc:    call xbr_row            ; (the matching bracket)
        ld a,(sy_off)           ; :syntax off
        or a
        ret nz
        ld a,(dm_on)            ; diff mode: its own colours
        ld hl,r_cnt2            ; (the rest of a wrapped line)
        or (hl)
        ld hl,(leftcol)         ; scrolled sideways: the line start is hidden
        or h
        or l
        ret nz
        ld a,(sy_lc)
        or a
        ret z
        ld a,(wx)
        ld hl,ww
        add a,(hl)
        dec a
        ld l,a
        ld h,high linebuf       ; the last cell of the window
        ld a,(txt_w)
        ld b,a
.tr:    ld a,(hl)               ; the blanks at the end need nothing
        cp ' '
        jr nz,.tr1
        dec l
        djnz .tr
        ret
.tr1:   ld a,l
        sub b
        inc a
        ld l,a                  ; HL = first text cell, B = cells
        xor a
        ld (sy_q),a             ; in a string: its quote (1: in /* */)
        ld c,a                  ; C = the previous character
        ld a,(sy_lng)
        cp 3
        call z,sy_cst           ; C: " * ..." goes on a comment
.lp:    ld a,(sy_q)
        or a
        jr z,.out
        dec a
        jr z,.bc
        inc a
        cp (hl)                 ; in a string only its end counts
        jr nz,.esc
        xor a
        ld (sy_q),a
.nx:    ld c,(hl)
        inc hl
        djnz .lp
        ret
.esc:   ld a,(sy_lng)           ; C, shell: \ hides the next character
        cp 3
        jr c,.nx
        ld a,(hl)
        cp 0x5C
        jr nz,.nx
        inc hl
        dec b
        ret z
        jr .nx
.bc:    ld a,(hl)               ; in /* */
        ld c,a
        call sy_c1
        inc hl
        dec b
        ret z
        ld a,c
        cp '*'
        jr nz,.lp
        ld a,(hl)
        cp '/'
        jr nz,.lp
        call sy_c1
        xor a
        ld (sy_q),a
        ld c,'/'
        inc hl
        djnz .lp
        ret
.out:   ld a,(hl)
        cp '"'
        jr z,.q
        ld e,a
        ld a,(sy_lng)
        cp 2
        ld a,e
        jr z,.asm
        jr nc,.csh
        cp '!'                  ; BASIC: ! starts a comment
        jp z,.com
        jr .w
.csh:   cp 0x27
        jr z,.q
        ld e,a
        ld a,(sy_lng)
        cp 4
        ld a,e
        jr z,.sh
        cp '/'                  ; C: // and /*
        jr nz,.w
        ld a,b
        dec a
        jr z,.nx
        inc hl
        ld a,(hl)
        dec hl
        cp '/'
        jp z,.com
        cp '*'
        jr nz,.nx
        ld a,1
        ld (sy_q),a
        jr .bc
.sh:    cp '#'                  ; shell: # after a blank
        jr nz,.w
        ld a,c
        call sy_isw
        jr c,.nx
        jp .com
.asm:   cp ';'
        jr z,.com
        cp 0x27                 ; ' starts a string, but not after AF
        jr nz,.w
        ld a,c
        call sy_isw
        jp c,.nx
        ld a,0x27
.q:     ld (sy_q),a
        jp .nx
.w:     call sy_isw
        jp nc,.nx
        ld a,c
        call sy_isw
        jp c,.nx
        call sy_word            ; D = length, CF = a keyword
        ld e,0
        jr nc,.run
        ld a,(sy_rem)           ; BASIC REM: a comment
        or a
        jr nz,.com
        dec e
.run:   ld a,(hl)               ; the word: bold if a keyword
        ld c,a
        inc e
        dec e
        call nz,sy_bm
        ld (hl),a
        inc hl
        dec b
        ret z
        dec d
        jr nz,.run
        jp .lp
.com:   call sy_c1              ; a comment: to the end of the row
        inc hl
        djnz .com
        ret

; (HL) = its comment glyph (not for the signs whose places hold the
; accented letters: x_utf.asm)
sy_c1:  ld a,(hl)
        cp ' '
        ret c
        cp 0x7F
        ret nc
        or 0x80
        push hl
        push bc
        ld hl,ut_cd1
        ld bc,18
        cpir
        pop bc
        pop hl
        ret z
        ld (hl),a
        ret
; C: a row whose first non-blank is a lone * (" * text", " */") starts
; in a comment.  HL = first cell, B = cells (kept)
sy_cst: push hl
        push bc
.s:     ld a,(hl)
        cp ' '
        jr z,.n
        cp 9
        jr nz,.t
.n:     inc hl
        djnz .s
        jr .x
.t:     cp '*'
        jr nz,.x
        dec b
        jr z,.y
        inc hl
        ld a,(hl)
        cp ' '
        jr z,.y
        cp '/'
        jr nz,.x
.y:     ld a,1
        ld (sy_q),a
.x:     pop bc
        pop hl
        ret

; HL = a word's first cell, B = cells left -> D = its length,
; CF = a keyword of the language (sy_rem not 0: BASIC REM)
sy_word:
        push hl
        push bc
        ld de,sy_buf
        ld c,0
.cp:    ld a,(hl)
        call sy_isw
        jr nc,.e
        cp 'a'
        jr c,.u
        sub 0x20
.u:     ld (de),a
        inc c
        ld a,c
        cp 13
        jr nc,.k
        inc de
.k:     inc hl
        djnz .cp
.e:     xor a
        ld (de),a
        ld (sy_rem),a
        ld a,c
        ld (sy_len),a
        pop bc
        pop hl
        ld d,a
        cp 2
        jr c,.nf
        cp 13
        jr nc,.nf
        push hl
        push bc
        ld a,(sy_buf)
        sub 'A'
        cp 26
        jr nc,.no
        add a,a
        ld hl,(sy_tab)
        add a,l
        ld l,a
        adc a,h
        sub l
        ld h,a
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a                  ; HL = the words of this first letter
.wd:    ld a,(hl)
        or a
        jr z,.no
        ld de,sy_buf+1
        ld c,1
.ch:    ld a,(hl)
        and 0x7F
        ex de,hl
        cp (hl)
        ex de,hl
        jr nz,.ms
        inc c
        bit 7,(hl)
        inc hl
        inc de
        jr z,.ch
        ld a,(sy_len)
        cp c
        jr nz,.wd
        ld a,(sy_lng)           ; found: BASIC REM?
        dec a
        jr nz,.y
        ld hl,(sy_buf)
        ld de,'R'+'E'*256
        or a
        sbc hl,de
        jr nz,.y
        ld a,(sy_buf+2)
        cp 'M'
        jr nz,.y
        ld (sy_rem),a
.y:     pop bc
        pop hl
        ld a,(sy_len)
        ld d,a
        scf
        ret
.ms:    bit 7,(hl)              ; to the next word
        inc hl
        jr z,.ms
        jr .wd
.no:    pop bc
        pop hl
        ld a,(sy_len)
        ld d,a
.nf:    or a
        ret

sy_lc:  db 0                    ; sy_lang for this window (row 0)

; A = a character: CF = it may be in a word (letter, digit, $, _)
sy_isw: cp '$'
        jr z,.y
        cp '_'
        jr z,.y
        cp '0'
        ccf
        ret nc
        cp '9'+1
        ret c
        cp 'A'
        ccf
        ret nc
        cp 'Z'+1
        ret c
        cp 'a'
        ccf
        ret nc
        cp 'z'+1
        ret
.y:     scf
        ret

; A = character -> its bold glyph code (the same if it has none)
sy_bm:  cp 'A'
        jr c,.d
        cp 'Z'+1
        jr nc,.lo
        add a,0x80-'A'          ; A-Z: 0x80..0x99
        ret
.lo:    cp '_'
        jr z,.us
        cp 'a'
        ret c
        cp 'z'+1
        ret nc
        sub 'a'-1               ; a-z: 0x01..0x1A
        ret
.us:    ld a,0xFF
        ret
.d:     cp '$'
        jr z,.dl
        cp '0'
        ret c
        cp '9'+1
        ret nc
        cp '6'
        jr nc,.d6
        add a,0x9A-'0'          ; 0-5: 0x9A..0x9F
        ret
.d6:    sub '6'-0x1B            ; 6-9: 0x1B..0x1E
        ret
.dl:    ld a,0x1F
        ret

; the language of this buffer by its name -> A = 0 none, 1 BASIC,
; 2 assembler (sy_lng, sy_tab: its keywords)
sy_lang:
        ld hl,fname
        ld a,(hl)
        or a
        ret z
        ld b,a
        ld de,0                 ; DE = the last '.'
.f:     inc hl
        ld a,(hl)
        cp '.'
        jr nz,.f1
        ld d,h
        ld e,l
.f1:    cp ':'
        jr z,.f2
        cp 0x5C                 ; '\'
        jr nz,.f3
.f2:    ld de,0
.f3:    djnz .f
        ld a,d
        or e
        ret z
        or a
        sbc hl,de
        ld c,l                  ; C = length of the extension
        ld hl,sy_ext
.x:     ld a,(hl)
        or a
        ret z
        push hl
        push de
        inc hl
        ld b,c
        inc b
        dec b
        jr z,.xn
.xc:    inc de
        ld a,(de)
        cp 'a'
        jr c,.xu
        sub 0x20
.xu:    cp (hl)
        jr nz,.xn
        inc hl
        djnz .xc
        ld a,(hl)
        or a
        jr nz,.xn
        pop de
        pop hl
        ld a,(hl)               ; found
        ld (sy_lng),a
        ld hl,sy_pb-52
        ld de,52
.t:     add hl,de
        dec a
        jr nz,.t
        ld (sy_tab),hl
        ld a,(sy_lng)           ; (not 0)
        ret
.xn:    pop de
        pop hl
.xs:    inc hl                  ; the next entry
        ld a,(hl)
        or a
        jr nz,.xs
        inc hl
        jr .x

sy_ext: db 1,'BAS',0, 2,'ASM',0, 2,'Z80',0, 2,'S',0, 2,'INC',0
        db 3,'C',0, 3,'H',0, 4,'SH',0, 0

; once at start (from fc_read): the colour and bold glyphs.  The font
; is in the help segment, read here in page 2
xsyn_font:
        ld hl,sy_gb             ; where each first letter's words start
        ld de,sy_pb
        call .bld
        ld hl,sy_ga
        call .bld
        ld hl,sy_gc
        call .bld
        ld hl,sy_gs
        call .bld
        in a,(0xB2)
        push af
        ld a,(seg_yk)
        out (0xB2),a
        ld h,high (font-0x4000)
        ld b,9                  ; planes
.pl:    push bc
        ld l,0x20
.c:     ld c,(hl)               ; this scan line of character L
        set 7,l
        ld a,c
        or 0x80
        ld (hl),a               ; in the comment colour
        res 7,l
        inc l
        ld a,l
        cp 0x7F
        jr nz,.c
        inc h
        pop bc
        djnz .pl
        call xu_gl              ; the accented letters
        ; bold: one pixel wider.  A letter whose inside would close up or
        ; get a gap of one pixel (D B O 0 8) keeps its normal shape
        ld l,0x20
.bc:    ld a,l
        call sy_bm
        cp l
        jr z,.bn
        ld e,a                  ; E = its bold code
        ld ixh,0
        ld h,high (font-0x4000)
        ld b,9
.ck:    ld c,(hl)               ; bit x clear, x+1 set, x-1 or x-2 set?
        ld a,c
        add a,a
        ld d,a
        add a,a
        or d
        ld d,a
        ld a,c
        cpl
        and d
        ld d,a
        ld a,c
        srl a
        and d
        and 0x7E
        ld d,a
        ld a,ixh
        or d
        ld ixh,a
        inc h
        djnz .ck
        ld h,high (font-0x4000)
        ld b,9
.wr:    ld c,(hl)
        ld a,ixh
        or a
        ld a,c
        jr nz,.st
        srl a
        or c
        and 0x7E
.st:    ld d,l
        ld l,e
        ld (hl),a
        ld l,d
        inc h
        djnz .wr
.bn:    inc l
        ld a,l
        cp 0x7F
        jr nz,.bc
        pop af
        out (0xB2),a
        ret
.bld:   ld b,26
.g:     ex de,hl
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ex de,hl
.s:     ld a,(hl)
        inc hl
        or a
        jr nz,.s
        djnz .g
        ret

; the accented letters (x_utf.asm): their places, base letters, marks
ut_cd1: db 0xFB,0xFC,0xFD,0xFE,0xE0,0xDE,0xDC,0xDB,0xDD
        db 0xC0,0xAB,0xA6,0xBC,0xBE,0xA5,0xA4,0xDF,0xBD
ut_bs:  db 'aeiooouuuAEIOOOUUU'
ut_mk:  db 0,0,0,0,2,4,0,2,4    ; acute, umlaut, double acute: in ut_top
ut_top: db 0x0C,0x18,0x66,0x00,0x36,0x6C
ut_cut: db 0,0,0,2,3,4,6,7,7    ; a capital: its rows below the mark
xu_b:   db 0
xu_c:   db 0
xu_m:   db 0
; the glyphs of the accented letters (page 2 = the font's segment)
xu_gl:  ld c,0
.i:     ld a,c
        ld hl,ut_bs
        call xu_t
        ld (xu_b),a
        ld a,c
        ld hl,ut_cd1
        call xu_t
        ld (xu_c),a
        ld a,c
        cp 9
        jr c,.m
        sub 9
.m:     ld hl,ut_mk
        call xu_t
        ld (xu_m),a
        ld b,0                  ; the row
.r:     ld a,b
        cp 2
        jr nc,.f
        ld a,(xu_m)             ; the mark
        add a,b
        ld hl,ut_top
        call xu_t
        jr .w
.f:     ld a,c
        cp 9
        ld a,b
        jr c,.lo
        ld hl,ut_cut
        call xu_t
.lo:    add a,high (font-0x4000)
        ld h,a
        ld a,(xu_b)
        ld l,a
        ld a,(hl)
.w:     ld e,a
        ld a,b
        add a,high (font-0x4000)
        ld h,a
        ld a,(xu_c)
        ld l,a
        ld (hl),e
        inc b
        ld a,b
        cp 9
        jr nz,.r
        inc c
        ld a,c
        cp 18
        jr nz,.i
        ret
; A = (HL + A)
xu_t:   add a,l
        ld l,a
        adc a,h
        sub l
        ld h,a
        ld a,(hl)
        ret

sy_off: db 0
sy_lng: db 0
sy_tab: dw 0
sy_q:   db 0
sy_len: db 0
sy_rem: db 0
sy_buf: ds 13

; ---------------------------------------------------------------------
; matching bracket: the cursor is on ( ) [ ] { }: its partner's cell is
; marked like a search match.  Found once per redraw (on its first row),
; at most BR_MAX characters away, not in big buffers or diff mode.
BR_MAX  equ 3000
xbr_row:
        ld a,(rrow)
        or a
        call z,xbr_find
        ld a,(br_ok)
        or a
        ret z
        ld a,(r_cnt2)           ; (the rest of a wrapped line)
        ld hl,(leftcol)
        or h
        or l
        ret nz
        ld hl,(rline)
        ld de,(br_line)
        or a
        sbc hl,de
        ret nz
        ld a,(br_col+1)
        or a
        ret nz
        ld a,(br_col)
        ld hl,txt_w
        cp (hl)
        ret nc                  ; (beyond the window's width)
        ld c,a
        ld a,(wx)
        ld hl,ww
        add a,(hl)
        ld hl,txt_w
        sub (hl)
        add a,c                 ; its column in linebuf
        ld c,a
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

xbr_find:
        xor a
        ld (br_ok),a
        ld a,(r_nocur)          ; (the other window: no cursor)
        ld hl,vbig
        or (hl)
        ld hl,dm_on
        or (hl)
        ret nz
        ld hl,(ge)
        ld de,(tend)
        or a
        sbc hl,de
        ret nc                  ; the cursor is past the end
        ld hl,(cur_line)
        ld (br_line),hl
        ld hl,(ge)
        ld a,(hl)
        ld hl,xbr_tab
        ld bc,6
        cpir
        ret nz
        ld e,a                  ; E = this bracket
        ld a,c                  ; C = 5 - its index
        cp 3
        jr c,.cl
        inc hl
        inc hl
        ld d,(hl)               ; D = its partner
        ld hl,(tend)
        ld bc,(ge)
        or a
        sbc hl,bc
        dec hl                  ; characters after it
        call xbr_lim
        ret z
        ld ixl,1
        ld hl,(ge)
.f:     inc hl
        ld a,(hl)
        cp LF
        jr nz,.f1
        push hl
        ld hl,(br_line)
        inc hl
        ld (br_line),hl
        pop hl
.f1:    cp e
        jr nz,.f2
        inc ixl
.f2:    cp d
        jr nz,.f3
        dec ixl
        jr z,xbr_col
.f3:    dec bc
        ld a,b
        or c
        jr nz,.f
        ret
.cl:    ld bc,-4
        add hl,bc
        ld d,(hl)
        ld hl,(gs)
        ld bc,(tbv)
        or a
        sbc hl,bc               ; characters before it
        call xbr_lim
        ret z
        ld ixl,1
        ld hl,(gs)
.b:     dec hl
        ld a,(hl)
        cp LF
        jr nz,.b1
        push hl
        ld hl,(br_line)
        dec hl
        ld (br_line),hl
        pop hl
.b1:    cp e
        jr nz,.b2
        inc ixl
.b2:    cp d
        jr nz,.b3
        dec ixl
        jr z,xbr_col
.b3:    dec bc
        ld a,b
        or c
        jr nz,.b
        ret
; HL = count -> BC = min(HL, BR_MAX); Z = none
xbr_lim:
        ld b,h
        ld c,l
        push de
        ld de,BR_MAX
        or a
        sbc hl,de
        jr c,.ok
        ld b,d
        ld c,e
.ok:    pop de
        ld a,b
        or c
        ret
; HL = the partner's address: its visual column
xbr_col:
        ld (br_p),hl
.bk:    ld de,(tbv)
        call xbr_eq
        jr z,.fw                ; the text start
        ld de,(ge)
        call xbr_eq
        jr nz,.bk1
        ld hl,(gs)              ; (to the left of the gap)
        ld de,(tbv)
        call xbr_eq
        jr z,.fw
.bk1:   dec hl
        ld a,(hl)
        cp LF
        jr nz,.bk
        inc hl
.fw:    ld bc,0                 ; BC = column
.fl:    ld de,(gs)
        call xbr_eq
        jr nz,.fl1
        ld hl,(ge)
.fl1:   ld de,(br_p)
        call xbr_eq
        jr z,.done
        ld a,(hl)
        inc hl
        inc bc
        cp K_TAB
        jr nz,.fl
        dec bc
        ld a,(ts_m)
        or c
        ld c,a
        inc bc
        jr .fl
.done:  ld (br_col),bc
        ld a,1
        ld (br_ok),a
        ret
xbr_eq: push hl
        or a
        sbc hl,de
        pop hl
        ret

xbr_tab: db '([{)]}'
br_ok:  db 0
br_line: dw 0
br_col: dw 0
br_p:   dw 0

; ---------------------------------------------------------------------
; insert mode, ALT + a vowel (A = its key): an accented letter, as in
; the EPBASH editor.  The same key again: the next letter of the vowel
; (o: ó ö ő, u: ú ü ű), then the capitals
xi_k:   db 0x81,0x85,0x89,0x8F,0x95     ; ALT + a e i o u
xi_f:   db 0,1,2,3,6                    ; its first letter in ut_cd1
xi_m:   db 1,1,1,3,3                    ; how many letters it has
xi_lk:  db 0                            ; the last such key
xi_lp:  dw 0                            ; the cursor after its letter
xi_acc: ld hl,xi_k
        ld bc,5
        cpir
        ret nz                          ; another ALT key: nothing
        ld a,4
        sub c
        ld c,a                          ; C = the vowel
        ld hl,xi_lk
        ld b,(hl)
        ld (hl),a                       ; (remembered: its index)
        ld a,b
        cp c
        jr nz,.new
        call cur_pos
        ld de,(xi_lp)
        or a
        sbc hl,de
        jr nz,.new
        call prev_char                  ; the letter before the cursor:
        ld hl,ut_cd1                    ; one of this vowel's?
        ld b,18
.f:     cp (hl)
        jr z,.fo
        inc hl
        djnz .f
        jr .new
.fo:    ld a,18
        sub b                           ; A = its index (0-17)
        ld e,0
        cp 9
        jr c,.lo
        sub 9
        ld e,9
.lo:    ld b,a
        ld hl,xi_f
        call xu_c2                      ; D = first of the vowel
        ld d,a
        ld a,b
        sub d
        jr c,.new
        ld b,a
        ld hl,xi_m
        call xu_c2
        cp b
        jr z,.new
        jr c,.new
        inc b                           ; the next one (round)
        ld a,b
        cp (hl)
        jr c,.nx
        ld a,e                          ; after the last: the capitals
        xor 9                           ; (and back), as in EPBASH
        ld e,a
        xor a
.nx:    add a,d
        add a,e
        push af
        ld ix,del_back                  ; (the undo log: from the aux code)
        call far_a
        pop af
        jr .put
.new:   ld d,0xFF                       ; (a new letter: R overwrites)
        ld hl,xi_f
        call xu_c2
.put:   ld hl,ut_cd1
        call xu_t
        ld ix,x3_ains                   ; (X3: R mode, then ins_char)
        call far3
        call cur_pos
        ld (xi_lp),hl
        ret
; the case of an accented letter.  xc_tog: A = a byte -> CF and A = its
; other case.  xc_op: B = u (lower), U (upper) or ~ (the other one)
xc_tog: push bc
        ld b,'~'
        call xc_op
        pop bc
        ret
xc_op:  push bc
        ld hl,ut_cd1
        ld bc,18
        cpir
        pop bc
        jr z,.f
.no:    or a                            ; (NC)
        ret
.f:     ld de,ut_cd1+1
        or a
        sbc hl,de
        ld a,l                          ; its index
        cp 9
        ld a,b
        jr nc,.up
        cp 'u'                          ; a lower case one
        jr z,.no
        jr .c
.up:    cp 'U'
        jr z,.no
.c:     ld a,l
        sub 9
        jr nc,.t
        add a,18
.t:     ld hl,ut_cd1
        call xu_t
        scf
        ret
; HL = table, C = index -> A = (HL+C), HL = its place
xu_c2:  ld a,c
        add a,l
        ld l,a
        adc a,h
        sub l
        ld h,a
        ld a,(hl)
        ret
