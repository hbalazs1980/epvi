; =====================================================================
;  start-up code run once from the help segment's yank area (via far3),
;  before the font, the shadow and the registers take that memory
; =====================================================================
; at start (via far3): a big machine gives the registers a segment of
; their own (15 KB), else they share the help segment; then the diff
; and sort code gets one too (copied there from after the help data)
heap_init:
        ld a,(seg_yk)
        ld (seg_hp),a
        ld de,YANK_B
        call .n
        jr c,.sh
        ld (seg_hp),a
        call .n
        jr c,.nd
        ld (seg_dx),a
        out (0xB2),a
        ld hl,aux2_end
        ld de,0x8000
        ld bc,A3N
        ldir
        ld hl,init_end          ; the syntax keyword tables
        ld de,SYN_D-0x4000
        ld bc,SYN_N
        ldir
        ld hl,HIST-0x4000       ; the command-line histories: empty
        ld de,HIST-0x4000+1
        ld bc,2*HN*HW-1
        ld (hl),0
        ldir
        ld hl,FT-0x4000         ; no folds
        ld de,FT-0x4000+1
        ld bc,FN*6-1
        ld (hl),0xFF
        ldir
        call sys_out
.nd:    ld de,0xC000
.sh:    ld hl,heap_end
        ld a,e
        call wr_aux
        inc hl
        ld a,d
        jp wr_aux
; CF = fewer than 6 free segments, else A = one of them
.n:     ld hl,pool_n
        call rd_aux
        cp 6
        ret c
        ld ix,pool_take
        jp far_a

; font_capture: read the cells back from the video page into the font
fc_read:
        ld c,32
.cell:  ld a,c
        sub 32
        ld e,0                  ; row
.div:   cp 80
        jr c,.dv
        sub 80
        inc e
        jr .div
.dv:    ; HL = vbase + row*720 + col
        push bc
        ld l,a
        ld h,0
        ld a,e
        ld de,ROWB
.mul:   or a
        jr z,.md
        add hl,de
        dec a
        jr .mul
.md:    ld de,(vbase)
        add hl,de               ; Nick address of the cell's top line
        pop bc
        ld b,0                  ; plane
        ld de,font
        ld e,c
.pl:    push hl
        call vmap               ; HL -> CPU address in page 3
        ld a,(hl)
        and 0x7E
        ld (de),a
        pop hl
        push bc
        ld bc,COLS
        add hl,bc
        pop bc
        inc d
        inc b
        ld a,b
        cp 9
        jr nz,.pl
        inc c
        jr nz,.cell
        ; control characters: the glyph of c+64
        ld c,0
.ctl:   ld de,font
        ld e,c
        ld hl,font+64
        ld l,c
        ld a,l
        add a,64
        ld l,a
        ld b,9
.cl:    ld a,(hl)
        ld (de),a
        inc h
        inc d
        djnz .cl
        inc c
        ld a,c
        cp 32
        jr nz,.ctl
        ; '~' as vim shows it (the EXOS font has another glyph there)
        ld hl,font+'~'
        ld de,tilde_gl
        ld b,9
.tl:    ld a,(de)
        ld (hl),a
        inc de
        inc h
        djnz .tl
        call scr_done
        ld ix,syn_font          ; (big machines: syntax glyphs)
        jp farDx
tilde_gl:   db 0,0,0,0x32,0x4C,0,0,0,0
