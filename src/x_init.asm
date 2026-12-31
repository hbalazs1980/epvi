; =====================================================================
;  start-up code run once from the help segment's yank area (via far3),
;  before the font, the shadow and the registers take that memory
; =====================================================================
; at start (via far3): a big machine gives the registers a segment of
; their own (15 KB), else they share the help segment; then the diff
; and sort code gets one too (copied there from after the help data)
heap_init:
        ld a,COLS/2             ; the vertical split: half and half
        ld (vs_c),a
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
        call .n                 ; the X segments: code from the end of
        jr c,.nd                ; EPVI.COM (the second one first: X is
        ld (seg_x2),a           ; only used when both are there)
        call .n
        jr c,.nd
        ld (seg_x),a
        call x_load
        jr nc,.nd
        xor a                   ; (not found: no X; the segment stays
        ld (seg_x),a            ; unused)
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

; ---------------------------------------------------------------------
; read the X segment from EPVI.COM: the path the shell (EPBASH) gave
; EPVI ("#e path" in its store), else EPVI.COM on the current device.
; Its first bytes must equal m_ver (the same build).  CF = not loaded
x_load: in a,(0xB1)
        push af
        call .go
        pop bc
        push af
        ld a,b
        out (0xB1),a
        pop af
        ret
.go:    call xl_bp
        jp c,.cur
        call xl_try
        ret nc
        jp .cur
; iobuf = the path of EPVI.COM that the shell gave ("#e path" in its
; store); CF = none
xl_bp:  in a,(0xB1)
        push af
        call .go
        pop bc
        push af
        ld a,b
        out (0xB1),a
        pop af
        ret
.go:    ld hl,xl_cs             ; the shell's store
        ld de,iobuf
        ld bc,6
        ldir
        ld de,iobuf
        ld bc,0
        call sys_in
        EXOS 26
        call sys_out
        or c
        scf
        ret nz
        ld a,b
        out (0xB1),a            ; the store in page 1
        ld a,d
        and 0x3F
        or 0x40
        ld h,a
        ld l,e
        ld bc,6144-104
        ld de,104
        add hl,de
.f:     ld a,(hl)               ; LF "#e "
        inc hl
        cp LF
        jr nz,.fn
        ld a,(hl)
        cp '#'
        jr nz,.fn
        inc hl
        ld a,(hl)
        dec hl
        cp 'e'
        jr nz,.fn
        inc hl
        inc hl
        ld a,(hl)
        cp ' '
        jr z,.fp
.fn:    dec bc
        ld a,b
        or c
        jr nz,.f
        scf
        ret
.fp:    inc hl
        ld de,iobuf+1
        ld b,0
.cp:    ld a,(hl)
        or a
        jr z,.ce
        cp LF
        jr z,.ce
        cp '/'
        jr nz,.cb
        ld a,0x5C               ; '\'
.cb:    ld (de),a
        inc hl
        inc de
        inc b
        ld a,b
        cp 100
        jr c,.cp
.ce:    ld a,b
        ld (iobuf),a
        or a
        ret
x_load.cur:   ld bc,0x0003            ; on the default device if it is a
        call sys_in             ; disk (DEF_TYPE 1; not the tape)
        EXOS 16
        call sys_out
        dec d
        jr nz,x_load.fio
        ld hl,xl_nm
        call x_load.nm
        ret nc
x_load.fio:
        ld hl,xl_fio            ; the emulator's FILE: device
x_load.nm:
        ld de,iobuf
        ld bc,14
        ldir
        jr xl_try
; iobuf = file name: open it, skip to X_OFF, read X_N bytes into the X
; segment (in page 1), check them
xl_try: call sys_in
        ld a,CH_FILE
        ld de,iobuf
        EXOS 1
        or a
        jp nz,.no
        ld hl,X_OFF             ; the pointer: X_OFF
        ld (iobuf+0x80),hl
        ld hl,0
        ld (iobuf+0x82),hl
        ld a,CH_FILE
        ld de,iobuf+0x80
        ld bc,1
        EXOS 10
        ld c,a
        ld a,(seg_x)
        out (0xB1),a
        ld hl,X_OFF
        ld a,c
        or a                    ; (EXOS 10 refused: read past it)
        jr z,.rd
.sk:    ld bc,0x4000
        sbc hl,bc
        add hl,bc
        jr nc,.s1
        ld b,h
        ld c,l
.s1:    push hl
        push bc
        ld a,CH_FILE
        ld de,0x4000
        EXOS 6
        pop bc
        pop hl
        or a
        jr nz,.cl
        sbc hl,bc
        jr nz,.sk
.rd:    ld a,(seg_x2)           ; (the second one into page 2)
        out (0xB2),a
        ld a,CH_FILE
        ld de,0x4000
        ld bc,X_N
        EXOS 6
        or a
        jr nz,.cl
        ld a,(seg_yk)           ; the third part: the yank area of the help
        out (0xB2),a            ; segment (in page 2 now)
        ld a,CH_FILE
        ld de,x3_img-0x4000
        ld bc,X3_N
        EXOS 6
.cl:
        push af
        ld a,CH_FILE
        EXOS 3
        pop af
        or a
        jr nz,.no
        ld a,(seg_aux)          ; the same build? (m_ver is in the aux
        out (0xB2),a            ; code: read in page 2)
        ld hl,m_ver-0x4000
        ld de,0x4000
.cm:    ld a,(de)
        cp (hl)
        jr nz,.no
        inc hl
        inc de
        or a
        jr nz,.cm
        jp sys_out              ; (NC)
.no:    call sys_out
        scf
        ret
; EPVI.RC (rc_load): in the current directory, else beside EPVI.COM
; (the shell's path), so that EPVI started from anywhere finds it.
; Z = open on CH_RC
rc_open:
        ld ix,xw_exi            ; (EXDOS: disk errors without its question)
        call x2c
        ld bc,0x0003            ; the default device must be a disk
        call sys_in             ; (DEF_TYPE 1), not the tape
        EXOS 16
        call sys_out
        dec d
        ret nz
        ld de,rc_nm
        call .op
        ret z
        call xl_bp
        jr nc,.p
        or 1                    ; (NZ: none)
        ret
.p:     ld hl,iobuf             ; its directory: up to the last \ or :
        ld c,(hl)
        ld b,0
        add hl,bc
.bk:    ld a,(hl)
        cp 0x5C
        jr z,.e
        cp ':'
        jr z,.e
        dec hl
        dec c
        jr nz,.bk
.e:     inc hl
        ex de,hl
        ld a,c
        add a,7
        ld (iobuf),a
        ld hl,rc_nm+1
        ld bc,7
        ldir
        ld de,iobuf
.op:    call sys_in
        ld a,CH_RC              ; (a failed open of EXDOS can leave
        EXOS 3                  ; the channel behind: .CHANX)
        ld a,CH_RC
        EXOS 1
        call sys_out
        or a
        ret
rc_nm:  db 7,'EPVI.RC'
xl_cs:  db 5,'BASHR'
xl_fio: db 13,'FILE:EPVI.COM'
xl_nm:  db 8,'EPVI.COM'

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
        ; ASCII glyphs where national EXOS fonts differ (UK: '#' is a
        ; pound sign; German: umlauts on @ [ \ ] ` { | } ~)
        ld hl,asc_gl
.ag:    ld a,(hl)
        or a
        jr z,.agd
        inc hl
        ld de,font
        ld e,a
        ld b,7
.ar:    ld a,(hl)
        ld (de),a
        inc hl
        inc d
        djnz .ar
        xor a                   ; (scan lines 7, 8: empty)
        ld (de),a
        inc d
        ld (de),a
        jr .ag
.agd:
        call scr_done
        ld ix,syn_font          ; (big machines: syntax glyphs)
        jp farDx
