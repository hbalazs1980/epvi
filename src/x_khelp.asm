; ---------------------------------------------------------------------
; K: help for the word under the cursor (second X segment).  A Z80
; mnemonic, EXOS, or a number: on a line with EXOS the EXOS function,
; else the port.  The text (tools/khelp.txt, packed) is shown over the
; bottom rows until a key comes.
KW_MAX  equ 15

kh_key: call cur_pos            ; the word: back to its start
.bk:    ld a,h
        or l
        jr z,.st
        dec hl
        push hl
        call char_at
        pop hl
        call kh_wc
        jr z,.bk
        inc hl
.st:    ld de,kh_w
        ld b,0
.cp:    push hl
        call char_at
        pop hl
        jr c,.ce
        call kh_wc
        jr nz,.ce
        cp 'a'
        jr c,.up
        cp 'z'+1
        jr nc,.up
        sub 0x20
.up:    ld (de),a
        inc de
        inc hl
        inc b
        ld a,b
        cp KW_MAX
        jr c,.cp
.ce:    ld a,b
        or a
        ld hl,m_noword
        jp z,set_msg
        xor a
        ld (de),a
        call kh_num             ; a number: EXOS n or port nn
        jr nc,.nm
        ld a,h
        or a
        jr nz,.no
        push hl
        call kh_exl             ; Z = EXOS on this line
        pop hl
        ld de,kh_k
        jr nz,.pt
        ld a,'!'                ; "!n" (decimal)
        ld (de),a
        inc de
        ld a,l
        ld bc,100*256+'0'-1
        call .dg
        ld bc,10*256+'0'-1
        call .dg
        add a,'0'
        ld (de),a
        inc de
        jr .key
.pt:    ld a,'#'                ; "#HH"
        ld (de),a
        inc de
        ld a,l
        rrca
        rrca
        rrca
        rrca
        call .hx
        ld a,l
        call .hx
.key:   xor a
        ld (de),a
        ld hl,kh_k
        jr .lk
.nm:    ld hl,kh_w
.lk:    call kh_find            ; HL = the text, CF = none
        jr c,.no
        jp kh_show
.no:    ld hl,m_khno            ; E149: Sorry, no help for WORD
        call set_msg            ; (DE = the end of the message)
        ld hl,kh_w
.nc:    ld a,(hl)
        ld (de),a
        inc hl
        inc de
        or a
        jr nz,.nc
        ret
; A = value: one decimal digit of it (B = its weight; skipped when the
; number and the digits before it are 0) -> DE
.dg:    inc c
        sub b
        jr nc,.dg
        add a,b
        push af
        ld a,c
        cp '0'
        jr nz,.d1
        ld a,e                  ; (a leading 0: not written)
        cp low (kh_k+1)
        jr z,.d2
        ld a,c
.d1:    ld (de),a
        inc de
.d2:    pop af
        ret
.hx:    and 0x0F
        add a,'0'
        cp '9'+1
        jr c,.h1
        add a,7
.h1:    ld (de),a
        inc de
        ret

; A = a character: Z = it belongs to a word (letters, digits, _ $ #)
kh_wc:  cp '_'
        ret z
        cp '$'
        ret z
        cp '#'
        ret z
        cp '0'
        jr c,.n
        cp '9'+1
        jr c,.y
        and 0xDF
        cp 'A'
        jr c,.n
        cp 'Z'+1
        jr nc,.n
.y:     cp a
        ret
.n:     or 1
        ret

; kh_w a number?  #FF $FF 0xFF 0FFh 255  ->  HL = its value, CF = yes
kh_num: ld hl,kh_w
        ld a,(hl)
        cp '#'
        jr z,.hx1
        cp '$'
        jr z,.hx1
        cp '0'
        ccf
        ret nc                  ; (a letter first: a name)
        cp '9'+1
        ret nc
        inc hl
        ld a,(hl)
        dec hl
        cp 'X'
        jr nz,.h
        inc hl
.hx1:   inc hl                  ; hex digits up to the end
        ld de,0
        call .hd
        ret nc
        ld a,(hl)
        or a
        ret nz                  ; (NC: something after them)
        ex de,hl
        scf
        ret
.h:     ld de,0                 ; "...h": hex, else decimal
        push hl
        call .hd
        ld a,(hl)
        pop hl
        cp 'H'
        jr nz,.dec
        ld de,0
        call .hd
        inc hl
        ld a,(hl)
        or a
        ret nz
        ex de,hl
        scf
        ret
.dec:   ld de,0
.dl:    ld a,(hl)
        or a
        jr z,.de
        sub '0'
        cp 10
        ret nc                  ; (NC: not a number)
        push hl
        ld h,d
        ld l,e
        add hl,hl
        add hl,hl
        add hl,de
        add hl,hl
        ld e,a
        ld d,0
        add hl,de
        ex de,hl
        pop hl
        inc hl
        jr .dl
.de:    ex de,hl
        scf
        ret
; hex digits at HL -> DE (HL after them).  CF = at least one
.hd:    ld b,0
.hl:    ld a,(hl)
        sub '0'
        cp 10
        jr c,.hv
        sub 'A'-'0'
        cp 6
        jr nc,.he
        add a,10
.hv:    ex de,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        or l
        ld l,a
        ex de,hl
        inc hl
        inc b
        jr .hl
.he:    ld a,b
        cp 1
        ccf
        ret

; Z = the cursor's line has the word EXOS
kh_exl: call cur_pos
.bk:    ld a,h                  ; back to the line start
        or l
        jr z,.ln
        dec hl
        push hl
        call char_at
        pop hl
        cp LF
        jr nz,.bk
        inc hl
.ln:    xor a                   ; C = the character before (word or not)
        ld c,a
.l:     push hl
        call char_at
        pop hl
        jr c,.no
        cp LF
        jr z,.no
        ld b,a
        ld a,c
        or a
        jr nz,.nx
        ld de,m_khex            ; "EXOS" here, then no word character?
        push hl
.cm:    ld a,(de)
        or a
        jr z,.end
        push hl
        call char_at
        pop hl
        and 0xDF
        ex de,hl
        cp (hl)
        ex de,hl
        jr nz,.cn
        inc hl
        inc de
        jr .cm
.end:   call char_at
        jr c,.yes
        call kh_wc
        jr z,.cn
.yes:   pop hl
        xor a
        ret
.cn:    pop hl
.nx:    ld a,b
        call kh_wc
        ld c,1
        jr z,.n1
        dec c
.n1:    inc hl
        jr .l
.no:    or 1
        ret

; HL = a name (zero-terminated, upper case) -> HL = its text, CF = none
kh_find:
        ex de,hl
        ld hl,kh_idx
.e:     ld a,(hl)
        or a
        scf
        ret z
        ld b,a
        inc hl
        push de
.c:     ld a,(de)
        cp (hl)
        jr nz,.d
        inc hl
        inc de
        djnz .c
        ld a,(de)
        or a
        jr nz,.p2
        pop de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        or a
        ret
.d:     inc hl                  ; the rest of the name, the pointer
        djnz .d
.p2:    inc hl
        inc hl
        pop de
        jr .e

; HL = packed text: unpack it into kh_buf, show its lines over the bottom
; rows (status colour), wait for a key, redraw
kh_show:
        ld de,kh_buf
.u:     ld a,(hl)
        inc hl
        or a
        jr z,.ue
        call kh_put
        jr .u
.ue:    ld (de),a
        ld hl,kh_buf            ; its lines: C
        ld c,1
.lc:    ld a,(hl)
        inc hl
        or a
        jr z,.lr
        cp LF
        jr nz,.lc
        inc c
        jr .lc
.lr:    ld a,TROWS
        sub c
        ld b,a                  ; B = the first row
        ld hl,kh_buf
.row:   push bc
        call kh_blank
        ld de,linebuf+1
.rc:    ld a,(hl)
        or a
        jr z,.re
        inc hl
        cp LF
        jr z,.re
        ld (de),a
        inc de
        jr .rc
.re:    ld a,CM_STAT
        ld (row_mask),a
        pop bc
        push bc
        push hl
        ld a,b
        ld ix,blit_row
        call far_a
        pop hl
        pop bc
        inc b
        ld a,b
        cp TROWS
        jr c,.row
        call kh_blank           ; the bottom row
        ld hl,m_presskey
        ld de,linebuf
.pk:    ld a,(hl)
        or a
        jr z,.pe
        ld (de),a
        inc hl
        inc de
        jr .pk
.pe:    xor a
        ld (row_mask),a
        ld a,TROWS
        ld ix,blit_row
        call far_a
        call wait_key
        ld ix,force_redraw
        jp far_a
kh_blank:
        push hl
        ld hl,linebuf
        ld de,linebuf+1
        ld bc,COLS-1
        ld (hl),' '
        ldir
        ld a,0xFF
        ld (row_curs),a
        pop hl
        ret
; A = a packed byte -> its characters at DE (codes stand for two bytes)
kh_put: cp 0x80
        jr nc,.p
        cp 32
        jr nc,.ch
        cp LF
        jr z,.ch
        add a,0x80-32           ; (1..31: index = the code)
.p:     sub 0x80-32
        push hl
        ld l,a
        ld h,0
        add hl,hl
        ld bc,kh_pairs
        add hl,bc
        ld a,(hl)
        inc hl
        push hl
        call kh_put
        pop hl
        ld a,(hl)
        pop hl
        jr kh_put
.ch:    ld (de),a
        inc de
        ret

m_khno: db 'E149: Sorry, no help for ',0
m_khex: db 'EXOS',0
kh_w:   ds KW_MAX+1
kh_k:   ds 8
kh_buf: ds 6*80+8
        INCLUDE "khelp.inc"
