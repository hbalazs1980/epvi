; =====================================================================
;  UTF-8 (big machines): the Hungarian accented letters of a file are
;  one byte each in the buffer and one cell on the screen, like in the
;  EPBASH editor.  Their codes are glyph places that were the comment
;  colour of rarely used signs (x_syn.asm: sy_c1 leaves those signs in
;  the normal colour).
;  A file with control bytes or other bytes from 80h up is kept as it is
;  (ut_raw of its buffer): nothing is changed when it is written.
; =====================================================================
UT_N    equ 18
; the codes in the buffer: aeiooouuu, then the capitals (acute, acute,
; acute, acute, umlaut, double acute, acute, umlaut, double acute)
ut_cod: db 0xFB,0xFC,0xFD,0xFE,0xE0,0xDE,0xDC,0xDB,0xDD
        db 0xC0,0xAB,0xA6,0xBC,0xBE,0xA5,0xA4,0xDF,0xBD
; their second UTF-8 byte (the first is C3, for o" u" C5)
ut_2nd: db 0xA1,0xA9,0xAD,0xB3,0xB6,0x91,0xBA,0xBC,0xB1
        db 0x81,0x89,0x8D,0x93,0x96,0x90,0x9A,0x9C,0xB0
ut_raw: ds NBUF                 ; 1: this buffer is kept as it is
ut_pend: db 0                   ; a first byte from the end of the last block
ut_bad: db 0

; file_insert's block read (instead of EXOS 6 into iobuf): A = EXOS
; status, BC = IOBUF_N - bytes in iobuf.  CF = done here
xf_rd:  ld a,(fi_opened)
        dec a
        jr nz,.go
        ld a,2                  ; the first block of a load
        ld (fi_opened),a
        xor a
        ld (ut_pend),a
        ld (ut_bad),a
        ld hl,(fi_start)        ; the buffer was empty: a new file
        ld a,h
        or l
        jr nz,.go
        call ut_slot
        ld (hl),a
.go:    ld de,iobuf
        ld bc,IOBUF_N
        ld a,(ut_pend)
        or a
        jr z,.rd
        ld (de),a               ; the held byte first
        inc de
        dec bc
.rd:    call sys_in
        ld a,CH_FILE
        EXOS 6
        call sys_out
        ld (fi_st),a
        ; DE = the end of what is in iobuf
        ld hl,iobuf+IOBUF_N
        or a
        sbc hl,bc
        ex de,hl                ; DE = end
        xor a
        ld (ut_pend),a
        ld hl,iobuf             ; HL = read, IX = write
        ld ix,iobuf
.lp:    call ut_eob
        jr z,.end
        ld a,(hl)
        inc hl
        ld c,a
        ld a,(ut_bad)
        or a
        jr nz,.put
        ld a,c
        cp 9                    ; below TAB: a binary file
        jr nc,.hi
.bad:   push hl
        call ut_slot
        inc a
        ld (hl),a
        ld (ut_bad),a
        pop hl
        jr .put
.hi:    cp 0x80
        jr c,.put
        cp 0xC3
        jr z,.lead
        cp 0xC5
        jr nz,.bad
.lead:  call ut_eob               ; the second byte: in the next block?
        jr nz,.two
        ld a,(fi_st)
        or a
        jr nz,.bad             ; (the end of the file)
        ld a,c
        ld (ut_pend),a
        jr .end
.two:   ld b,(hl)
        call ut_dec             ; C, B -> A = code, NZ = none
        jr nz,.bad
        inc hl
        ld c,a
        jr .put
.put:   ld (ix+0),c
        inc ix
        jr .lp
.end:   push ix                 ; BC = IOBUF_N - bytes
        pop de
        ld hl,iobuf+IOBUF_N
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ld a,(fi_st)
        scf
        ret

; Z = HL is at DE
ut_eob: ld a,l
        cp e
        ret nz
        ld a,h
        cp d
        ret

; C = first byte, B = second -> A = its code, Z; NZ = not one of ours
ut_dec: push hl
        push de
        ld hl,ut_2nd
        ld e,0
.f:     ld a,(hl)
        cp b
        jr nz,.n
        call ut_lead
        cp c
        jr z,.y
.n:     inc hl
        inc e
        ld a,e
        cp UT_N
        jr nz,.f
        or a                    ; (NZ)
        jr .x
.y:     ld hl,ut_cod
        ld d,0
        add hl,de
        ld a,(hl)
        cp a                    ; Z
.x:     pop de
        pop hl
        ret
; E = index -> A = its first byte
ut_lead: ld a,e
        cp 9
        jr c,.s
        sub 9
.s:     cp 5
        jr z,.c5
        cp 8
        ld a,0xC3
        ret nz
.c5:    ld a,0xC5
        ret

; HL = ut_raw of the current buffer, A = 0
ut_slot: ld hl,cur_buf            ; (an aux variable)
        call rd_aux
        ld hl,ut_raw
        add a,l
        ld l,a
        ld a,0
        adc a,h
        ld h,a
        xor a
        ret

; wr_char for A = 80h and up: the UTF-8 bytes back.  Z = ok
xw_hi:  push hl                  ; (C = the byte: x2c took A)
        call ut_slot
        or (hl)
        pop hl
        ld a,c
        jp nz,wr_char.put       ; a file kept as it is
        push hl
        ld hl,ut_cod
        ld b,UT_N
.f:     cp (hl)
        jr z,.y
        inc hl
        djnz .f
        pop hl
        jp wr_char.put          ; another byte: as it is
.y:     ld a,UT_N               ; E = index
        sub b
        push de
        ld e,a
        ld d,0
        ld hl,ut_2nd
        add hl,de
        ld b,(hl)
        call ut_lead
        pop de
        pop hl
.two:   push bc
        call wr_char.put
        pop bc
        ret nz
        ld a,b
        jp wr_char.put
