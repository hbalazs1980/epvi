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
        call sy_lang
        or a
        ret z
        ld a,(txt_w)
        ld b,a
        ld a,(wx)
        ld hl,ww
        add a,(hl)
        ld hl,txt_w
        sub (hl)
        ld l,a
        ld h,high linebuf       ; HL = first text cell, B = cells
        xor a
        ld (sy_q),a             ; in a string: its quote
        ld c,a                  ; C = the previous character
.lp:    ld a,(sy_q)
        or a
        jr z,.out
        cp (hl)                 ; in a string only its end counts
        jr nz,.nx
        xor a
        ld (sy_q),a
.nx:    ld c,(hl)
        inc hl
        djnz .lp
        ret
.out:   ld a,(hl)
        cp '"'
        jr z,.q
        ld e,a
        ld a,(sy_lng)
        dec a
        ld a,e
        jr nz,.asm
        cp '!'                  ; BASIC: ! starts a comment
        jr z,.com
        jr .w
.asm:   cp ';'
        jr z,.com
        cp 0x27                 ; ' starts a string, but not after AF
        jr nz,.w
        ld a,c
        call sy_isw
        jr c,.nx
        ld a,0x27
.q:     ld (sy_q),a
        jr .nx
.w:     call sy_isw
        jr nc,.nx
        ld a,c
        call sy_isw
        jr c,.nx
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
        jr .lp
.com:   ld a,(hl)               ; a comment: to the end of the row
        cp ' '
        jr c,.c1
        cp 0x7F
        jr nc,.c1
        or 0x80
        ld (hl),a
.c1:    inc hl
        djnz .com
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
        ld hl,sy_pb
        dec a
        jr z,.t
        ld hl,sy_pa
.t:     ld (sy_tab),hl
        inc a                   ; (not 0)
        ret
.xn:    pop de
        pop hl
.xs:    inc hl                  ; the next entry
        ld a,(hl)
        or a
        jr nz,.xs
        inc hl
        jr .x

sy_ext: db 1,'BAS',0, 2,'ASM',0, 2,'Z80',0, 2,'S',0, 2,'INC',0, 0

; once at start (from fc_read): the colour and bold glyphs.  The font
; is in the help segment, read here in page 2
xsyn_font:
        ld hl,sy_gb             ; where each first letter's words start
        ld de,sy_pb
        call .bld
        ld hl,sy_ga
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
        ld a,l
        call sy_bm
        cp l
        jr z,.nb
        ld e,l
        ld l,a
        ld a,c
        srl a
        or c
        and 0x7E
        ld (hl),a               ; bold: one pixel wider
        ld l,e
.nb:    inc l
        ld a,l
        cp 0x7F
        jr nz,.c
        inc h
        pop bc
        djnz .pl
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

sy_off: db 0
sy_lng: db 0
sy_tab: dw 0
sy_q:   db 0
sy_len: db 0
sy_rem: db 0
sy_buf: ds 13
