; =====================================================================
;  UTF-8 (big machines): the Hungarian accented letters of a file are
;  one byte each in the buffer and one cell on the screen, like in the
;  EPBASH editor.  Their codes are glyph places that were the comment
;  colour of rarely used signs (x_syn.asm: sy_c1 leaves those signs in
;  the normal colour).
;  A file with control bytes or other bytes from 80h up is kept as it is
;  (ut_raw of its buffer): nothing is changed when it is written.
;  Here also the fast loops of loading and writing (X3, help segment)
; =====================================================================
UT_N    equ 18
IO_END  equ iobuf+IOBUF_N
; the codes in the buffer: aeiooouuu, then the capitals (acute, acute,
; acute, acute, umlaut, double acute, acute, umlaut, double acute)
ut_cod: db 0xFB,0xFC,0xFD,0xFE,0xE0,0xDE,0xDC,0xDB,0xDD
        db 0xC0,0xAB,0xA6,0xBC,0xBE,0xA5,0xA4,0xDF,0xBD
; their second UTF-8 byte (the first is C3, for o" u" C5)
ut_2nd: db 0xA1,0xA9,0xAD,0xB3,0xB6,0x91,0xBA,0xBC,0xB1
        db 0x81,0x89,0x8D,0x93,0x96,0x90,0x9A,0x9C,0xB0
; the tables: (first byte & 4) * 16 + second byte - 80h -> the code
; (0: none), and code - 80h -> the second byte (C5 ones: (b & DE) = 90)
        ALIGN 128
ut_dt:
        db 0x00,0xC0,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0xAB,0x00,0x00,0x00,0xA6,0x00,0x00
        db 0x00,0x00,0x00,0xBC,0x00,0x00,0xBE,0x00,0x00,0x00,0xA4,0x00,0xDF,0x00,0x00,0x00
        db 0x00,0xFB,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0xFC,0x00,0x00,0x00,0xFD,0x00,0x00
        db 0x00,0x00,0x00,0xFE,0x00,0x00,0xE0,0x00,0x00,0x00,0xDC,0x00,0xDB,0x00,0x00,0x00
        db 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00
        db 0xA5,0xDE,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00
        db 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00
        db 0xBD,0xDD,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00
        ALIGN 128
ut_et:
        db 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00
        db 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00
        db 0x00,0x00,0x00,0x00,0x9A,0x90,0x8D,0x00,0x00,0x00,0x00,0x89,0x00,0x00,0x00,0x00
        db 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x93,0xB0,0x96,0x00
        db 0x81,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00
        db 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0xBC,0xBA,0xB1,0x91,0x9C
        db 0xB6,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00
        db 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0xA1,0xA9,0xAD,0xB3,0x00
ut_raw: ds NBUF                 ; 1: this buffer is kept as it is
ut_pend: db 0                   ; a first byte from the end of the last block
ut_bad: db 0
ut_any: db 0                    ; letters decoded in this load
xw_n:   dw 0                    ; write: bytes of the piece left
xw_f:   db 0                    ; bit 0: CR LF, bit 1: kept as it is
xw_r:   db 0                    ; the run
xw_s:   dw 0                    ; its start in iobuf

; file_insert's block read (instead of EXOS 6 into iobuf): A = EXOS
; status, BC = IOBUF_N - bytes in iobuf.  CF = done here.  Without the
; undo log and with room in the gap the block goes straight into the
; text (then BC = IOBUF_N: nothing is left for file_insert)
x3_rd:  ld a,(fi_opened)
        dec a
        jr nz,.go
        ld a,2                  ; the first block of a load
        ld (fi_opened),a
        xor a
        ld (ut_pend),a
        ld (ut_bad),a
        ld (ut_any),a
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
        ld hl,IO_END
        or a
        sbc hl,bc
        ex de,hl                ; DE = the end of what is in iobuf
        xor a
        ld (ut_pend),a
        ld a,(log_off)          ; the fast way?
        or a
        jr z,.cmp
        ld hl,(ge)
        ld bc,(gs)
        or a
        sbc hl,bc
        ld a,h                  ; a whole block fits
        or a
        jp nz,xl_fast
; the slow way: the letters in iobuf itself (HL reads, IX writes)
.cmp:   ld hl,iobuf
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
.bad:   call ut_mkbad
        jr .put
.hi:    cp 0x80
        jr c,.put
        call ut_eob             ; the second byte: in the next block?
        jr nz,.two
        ld a,(fi_st)
        or a
        jr nz,.bad              ; (the end of the file)
        ld a,c
        call ut_isl
        jr nz,.bad
        ld (ut_pend),a
        jr .end
.two:   ld b,(hl)
        call ut_dec             ; C, B -> A = code, NZ = none
        jr nz,.bad
        inc hl
        ld c,a
.put:   ld (ix+0),c
        inc ix
        jr .lp
.end:   push ix                 ; BC = IOBUF_N - bytes
        pop de
        ld hl,IO_END
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ld a,(fi_st)
        scf
        ret

; the fast way: iobuf (up to DE) straight into the gap, as file_insert
; does (CR dropped, LFs counted), the letters decoded on the way
xl_fast:
        ex de,hl
        ld bc,iobuf
        or a
        sbc hl,bc               ; HL = bytes (0-256)
        ld a,h
        or l
        jr z,.dn
        ld b,l                  ; (256: B = 0)
        ld hl,iobuf
        ld de,(gs)
.f:     ld a,(hl)
        inc hl
        cp 14
        jr c,.ctl
        cp 0x80
        jr nc,.hi
.s:     ld (de),a
        inc de
.n:     djnz .f
.e:     ld (gs),de
.dn:    ld bc,IOBUF_N
        ld a,(fi_st)
        scf
        ret
.ctl:   cp LF
        jr z,.lf
        cp 13
        jr z,.cr
        cp 9
        jr nc,.s
.bad:   ld c,a                  ; a binary file: from here as it is
        call ut_mkbad
        ld a,c
        jr .s
.cr:    ld a,1
        ld (file_crlf),a
        jr .n
.lf:    ld (de),a
        inc de
        push hl
        ld hl,(tot_lf)
        inc hl
        ld (tot_lf),hl
        ld hl,(cur_line)
        inc hl
        ld (cur_line),hl
        pop hl
        jr .n
.hi:    cp 0xC3
        jr z,.ld
        cp 0xC5
        jr nz,.bad
.ld:    ld c,a
        ld a,(ut_bad)
        or a
        ld a,c
        jr nz,.s                ; (kept as it is)
        dec b                   ; the second byte
        jr z,.last
        and 4                   ; C3: 0, C5: 64
        add a,a
        add a,a
        add a,a
        add a,a
        ld c,a
        ld a,(hl)
        sub 0x80
        cp 0x40
        jr nc,.nd
        or c
        push hl
        ld hl,ut_dt
        or l
        ld l,a
        ld a,(hl)
        pop hl
        or a
        jr z,.nd
        ld (ut_any),a
        inc hl
        jp .s                   ; (djnz counts the first byte)
.nd:    inc b
        dec hl
        ld a,(hl)
        inc hl
        jp .bad
.last:  ld a,(fi_st)            ; the last byte of the block
        or a
        ld a,c
        jr z,.hold
        call ut_mkbad           ; (and of the file)
        ld (de),a
        inc de
        jp .e
.hold:  ld (ut_pend),a          ; the next block decodes it
        jp .e

; Z = A is a first byte (C3, C5)
ut_isl: cp 0xC3
        ret z
        cp 0xC5
        ret

; this buffer is kept as it is from now (all registers kept but F).
; Not after letters were decoded: those must go back as UTF-8, the odd
; bytes then stay as they are one by one
ut_mkbad:
        push af
        ld a,(ut_any)
        or a
        jr nz,.x
        push hl
        call ut_slot
        inc a
        ld (hl),a
        ld (ut_bad),a
        pop hl
.x:     pop af
        ret

; Z = HL is at DE
ut_eob: ld a,l
        cp e
        ret nz
        ld a,h
        cp d
        ret

; C = first byte, B = second -> A = its code, Z; NZ = not one of ours
ut_dec: ld a,c
        call ut_isl
        ret nz
        and 4
        add a,a
        add a,a
        add a,a
        add a,a
        ld (ut_t),a
        ld a,b
        sub 0x80
        cp 0x40
        jr nc,.no
        push hl
        ld hl,ut_t
        or (hl)
        ld hl,ut_dt
        or l
        ld l,a
        ld a,(hl)
        pop hl
        or a
        jr z,.no
        ld (ut_any),a
        cp a                    ; Z
        ret
.no:    or 1                    ; NZ
        ret
ut_t:   db 0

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

; wr_char for C = 80h and up: the UTF-8 bytes back.  Z = ok
x3_whi: push hl
        call ut_slot
        or (hl)
        pop hl
        ld a,c
        jp nz,wr_char.put       ; a file kept as it is
        call ut_enc             ; -> C, B
        ld a,c
        jp nz,wr_char.put       ; another byte: as it is
        push bc
        call wr_char.put
        pop bc
        ret nz
        ld a,b
        jp wr_char.put
; C = a byte -> C = the first UTF-8 byte, B = the second, Z; NZ = not ours
ut_enc: push hl
        push de
        ld a,c
        ld hl,ut_cod
        ld bc,UT_N
        cpir
        jr nz,.no
        ld a,UT_N-1
        sub c                   ; (cpir: C = the ones after it)
        ld e,a
        ld d,0
        ld hl,ut_2nd
        add hl,de
        ld b,(hl)
        call ut_lead
        ld c,a
        cp a
        jr .x
.no:    ld c,a                  ; (NZ)
.x:     pop de
        pop hl
        ret

; ---------------------------------------------------------------------
; the fast write.  x3_wbig: big buffers, the piece fw_n bytes at HL;
; x3_wsm: a 1-2 segment buffer, all its text.  DE = the place in iobuf.
; CF; Z = ok, else NZ and A = error
x3_wsm: ld hl,(gs)
        ld bc,TB
        or a
        sbc hl,bc
        ld b,h
        ld c,l
        ld hl,TB
        call xw_pc
        jr nz,.e
        ld hl,(tend)
        ld bc,(ge)
        or a
        sbc hl,bc
        ld b,h
        ld c,l
        ld hl,(ge)
        call xw_pc
.e:     scf
        ret
x3_wbig: ld bc,(fw_n)
        call xw_pc
        scf
        ret
; HL = text, BC = bytes: into iobuf (DE), flushed when full.  Z = ok.
; A run is at most half the room in iobuf: a byte becomes two at most
xw_pc:  ld (xw_n),bc
        push hl
        call ut_slot
        or (hl)
        add a,a                 ; bit 1: kept as it is
        ld c,a
        ld a,(file_crlf)
        or a
        jr z,.c0
        set 0,c
.c0:    ld a,c
        ld (xw_f),a
        pop hl
.ch:    ld bc,(xw_n)
        ld a,b
        or c
        ret z
        push hl
        ld hl,IO_END
        or a
        sbc hl,de               ; the room (1-256)
        srl h
        rr l
        ld a,l                  ; half of it (0-128)
        pop hl
        or a
        jr nz,.r0
        call .fl                ; (one byte of room: write it out)
        ret nz
        jr .ch
.r0:    inc b
        dec b
        jr nz,.r2               ; (256 bytes or more left)
        cp c
        jr c,.r2
        ld a,c
.r2:    ld (xw_r),a
        ld b,a
        ld (xw_s),de
        ld a,(xw_f)
        ld c,a
.l:     ld a,(hl)
        inc hl
        cp LF
        jr z,.lf
        cp 0x80
        jr nc,.hi
.s:     ld (de),a
        inc de
        djnz .l
        push hl                 ; the run done: off the count of the
        ld hl,(xw_n)            ; piece, onto wr_bytes
        ld a,(xw_r)
        ld c,a
        ld b,0
        or a
        sbc hl,bc
        ld (xw_n),hl
        ld h,d
        ld l,e
        ld bc,(xw_s)
        or a
        sbc hl,bc
        ld bc,(wr_bytes)
        add hl,bc
        ld (wr_bytes),hl
        pop hl
        jr .ch
.lf:    bit 0,c
        jr z,.s
        ld a,13
        ld (de),a
        inc de
        ld a,LF
        jr .s
.hi:    bit 1,c
        jr nz,.s
        push hl
        ld hl,ut_et
        sub 0x80
        or l
        ld l,a
        ld a,(hl)
        pop hl
        or a
        jr z,.raw
        push af
        and 0xDE
        cp 0x90
        ld a,0xC5
        jr z,.c5
        ld a,0xC3
.c5:    ld (de),a
        inc de
        pop af
        jr .s
.raw:   dec hl
        ld a,(hl)
        inc hl
        jr .s
.fl:    push bc
        call wr_flush
        pop bc
        ret

; ---------------------------------------------------------------------
; the command line (:, /, ?): A = ALT + a vowel -> an accented letter at
; its end (cmd_buf).  When the last letter is already one of this vowel's,
; the next one of them takes its place, after them the capitals.  CF = used
xc_k:   db 0x81,0x85,0x89,0x8F,0x95     ; ALT + a e i o u
xc_f:   db 0,1,2,3,6                    ; its first letter in ut_cod
xc_m:   db 1,1,1,3,3                    ; how many letters it has
x3_cacc:
        ld hl,xc_k
        ld bc,5
        cpir
        ret nz                          ; (NC: another key)
        ld a,4
        sub c
        ld c,a                          ; C = the vowel
        ld hl,xc_f
        call xc_ix
        ld d,a                          ; D = its first letter
        ld a,(cmd_len)
        or a
        jr z,.new
        ld e,a
        push de
        ld d,0
        ld hl,cmd_buf-1
        add hl,de
        pop de
        ld a,(hl)                       ; the last letter
        push hl
        ld hl,ut_cod
        ld b,UT_N
.f:     cp (hl)
        jr z,.fo
        inc hl
        djnz .f
        pop hl
        jr .new
.fo:    ld a,UT_N
        sub b                           ; its index
        ld e,0
        cp 9
        jr c,.lo
        sub 9
        ld e,9
.lo:    sub d                           ; its place among the vowel's
        jr c,.nf
        ld b,a
        ld hl,xc_m
        call xc_ix
        cp b
        jr z,.nf
        jr c,.nf
        inc b                           ; the next one
        ld a,b
        cp (hl)
        jr c,.nx
        ld a,e
        xor 9
        ld e,a
        xor a
.nx:    add a,d
        add a,e
        pop hl
        ld hl,ut_cod
        call xc_ix2
        ld b,a
        ld a,(cmd_len)
        dec a
        jr .put
.nf:    pop hl
.new:   ld a,d
        ld hl,ut_cod
        call xc_ix2
        ld b,a
        ld a,(cmd_len)
        cp COLS-2
        ccf
        ret c                           ; (full: the key is used)
.put:   ld e,a
        ld d,0
        ld hl,cmd_buf
        add hl,de
        ld (hl),b
        inc a
        ld (cmd_len),a
        scf
        ret
; HL = table: A = (HL+C) / (HL+A), HL = its place
xc_ix:  ld a,c
xc_ix2: add a,l
        ld l,a
        adc a,h
        sub l
        ld h,a
        ld a,(hl)
        ret

; ---------------------------------------------------------------------
; a file in parts (x_part.asm) is read into its store a block at a time:
; the letters there one byte each too, unless its buffer is kept as it
; is.  HL = iobuf, BC = bytes read (256, less at the end of the file)
; -> BC = bytes now (HL kept)
px_pend: db 0                   ; a first byte from the end of the last block
pm3_utf: db 0                   ; the file in parts has letters decoded
x3_pdec:
        push hl
        push bc
        call ut_slot
        or (hl)
        pop bc
        pop hl
        ld a,0
        jr nz,.r
        inc a
.r:     ld (pm3_utf),a
        or a
        ret z                   ; (kept as it is)
        push hl
        push bc
        ld d,h
        ld e,l                  ; DE writes
.lp:    ld a,b
        or c
        jr z,.end
        ld a,(px_pend)
        or a
        jr nz,.sec
        ld a,(hl)
        call ut_isl
        jr nz,.one
        ld (px_pend),a          ; a first byte: wait for the second
        jr .nx
.sec:   push bc
        ld c,a
        ld b,(hl)
        call ut_dec
        pop bc
        jr nz,.nd
        push af
        xor a
        ld (px_pend),a
        pop af
.one:   ld (de),a
        inc de
.nx:    inc hl
        dec bc
        jr .lp
.nd:    ld a,(px_pend)          ; not ours: both bytes as they are
        ld (de),a
        inc de
        xor a
        ld (px_pend),a
        jr .lp
.end:   pop bc
        ld a,b                  ; the end of the file: a held byte too
        dec a
        or c
        jr z,.x
        ld a,(px_pend)
        or a
        jr z,.x
        ld (de),a
        inc de
        xor a
        ld (px_pend),a
.x:     pop hl
        ex de,hl
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ex de,hl
        ret
; :w of a file in parts: C = a byte from 80h up -> C, B = its UTF-8
; bytes, Z; NZ = as it is
x3_penc:
        ld a,(pm3_utf)
        or a
        jp nz,ut_enc
        inc a                   ; (NZ)
        ret

; :run! (h_run, the same segment): on a .BAS file HL = h_run.rc, the
; request that the shell compiles it with basc and runs the .COM
x3_rc:  ld a,(ex_bang)
        or a
        ret z
        push hl
        ld hl,fname
        ld e,(hl)
        ld d,0
        add hl,de               ; its last letter
        ld de,.ext+3
        ld b,4
.x:     ld a,(hl)
        or 0x20
        ex de,hl
        cp (hl)
        ex de,hl
        dec hl
        dec de
        jr nz,.nb
        djnz .x
.nb:    pop hl
        ret nz
        ld hl,h_run.rc
        ret
.ext:   db '.bas'

; :w into a folder that does not exist (w_mk, EXDOS error AAh): DE = the
; name.  Asks; y makes every missing level (EXDOS MKDIR through EXOS 26,
; a level that is there already only fails).  C = the error, DE kept.
; NZ = made: write again
x3_mk:  ld a,c
        cp 0xAA
        jr z,.go
        xor a
        ret
.go:    push bc
        push de
        call mk_go
        pop de
        pop bc
        ret
mk_go:  ld hl,mk_b              ; the name, / -> \\
        ex de,hl
        ld c,(hl)
        ld b,c
        inc hl
.cp:    ld a,(hl)
        cp '/'
        jr nz,.c1
        ld a,0x5C
.c1:    ld (de),a
        inc hl
        inc de
        djnz .cp
        ld hl,mk_b              ; C = the length of its folder (the last \\)
        ld b,0
        add hl,bc
.bk:    dec hl
        dec c
        jp z,.no
        ld a,(hl)
        cp 0x5C
        jr nz,.bk
        dec hl
        ld a,(hl)
        cp ':'                  ; (the root: it is there)
        jp z,.no
        ld a,c
        ld (mk_n),a
        push bc
        ld ix,redraw
        call far_a
        pop bc
        ld de,msg_buf           ; "No such folder: F:\\UJ. Create it? (y/n)"
        ld hl,mk_m1
        call mk_cpz
        ld a,c
        cp 60
        jr c,.l
        ld c,60
.l:     ld hl,mk_b
        ldir
        ld hl,mk_m2
        call mk_cpz
        xor a
        ld (de),a
        ld ix,get_key
        call far_a
        push af
        call clear_msg
        pop af
        or 0x20
        cp 'y'
        jp nz,.no
        ld b,0                  ; every \\ up to the folder's end: MKDIR
.lv:    inc b
        ld a,(mk_n)
        cp b
        jr c,.ok
        ld hl,mk_b
        ld e,b
        ld d,0
        add hl,de
        jr z,.md
        ld a,(hl)
        cp 0x5C
        jr nz,.lv
.md:    dec hl
        ld a,(hl)
        cp ':'
        jr z,.lv
        push bc
        ld hl,mk_md+1          ; "MKDIR " + its first B letters
        ld de,iobuf+1
        ld bc,6
        ldir
        pop bc
        push bc
        ld c,b
        ld b,0
        ld hl,mk_b
        ldir
        pop bc
        ld a,b
        add a,6
        ld (iobuf),a
        push bc
        ld de,iobuf
        call sys_in
        EXOS 26
        call sys_out
        pop bc
        jr .lv
.ok:    or 1
        ret
.no:    xor a
        ret
mk_cpz: ld a,(hl)
        or a
        ret z
        ld (de),a
        inc hl
        inc de
        jr mk_cpz
mk_m1:  db 'No such folder: ',0
mk_m2:  db '. Create it? (y/n)',0
mk_md: db 6,'MKDIR '
mk_n:   db 0
mk_b:   ds 128
