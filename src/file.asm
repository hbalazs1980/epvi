; =====================================================================
;  files: load (insert at the cursor) and write
;  CR LF files keep their CR LF; the last line's LF is not kept in
;  the buffer and is written back on save.
; =====================================================================
IOBUF_N equ 256

; DE = length-prefixed name: insert the file at the cursor.
; A = 0 ok, else the EXOS error.  Sets file_crlf, counts in ld_lines/ld_bytes.
file_insert:
        ld (fi_name),de
        call cur_pos
        ld (fi_start),hl
        xor a
        ld (file_crlf),a
        ld (fi_opened),a
        ld (buf_full),a
        call sys_in
        ld a,CH_FILE
        ld de,(fi_name)
        EXOS 1
        call sys_out
        or a
        jp nz,file_close        ; (no file: the channel must not stay)
        ld a,1
        ld (fi_opened),a
.blk:   call pk
        ld ix,xf_rd             ; (big machines: UTF-8 letters)
        call x2c
        jr c,.got
        call sys_in
        ld a,CH_FILE
        ld de,iobuf
        ld bc,IOBUF_N
        EXOS 6
        call sys_out
.got:   ld (fi_st),a
        ; bytes read = IOBUF_N - BC
        ld hl,IOBUF_N
        or a
        sbc hl,bc
        ld b,h
        ld c,l
        ld a,b
        or c
        jr z,.endblk
        ; fast path: no undo log and room for the whole block
        ld a,(log_off)
        or a
        jr z,.slow
        ld hl,(ge)
        ld de,(gs)
        or a
        sbc hl,de
        or a
        sbc hl,bc
        jr c,.slow
        ld hl,iobuf
.fl:    ld a,(hl)
        inc hl
        cp 13
        jr z,.fcr
        ld (de),a
        inc de
        cp LF
        jr z,.flf
.fn:    dec bc
        ld a,b
        or c
        jr nz,.fl
        ld (gs),de
        jr .endblk
.fcr:   ld a,1
        ld (file_crlf),a
        jr .fn
.flf:   push hl
        ld hl,(tot_lf)
        inc hl
        ld (tot_lf),hl
        ld hl,(cur_line)
        inc hl
        ld (cur_line),hl
        pop hl
        jr .fn
.slow:  ld hl,iobuf
.sl:    ld a,(hl)
        inc hl
        cp 13
        jr nz,.snc
        ld a,1
        ld (file_crlf),a
        jr .sn
.snc:   call fins
        jr c,.full
.sn:    dec bc
        ld a,b
        or c
        jr nz,.sl
.endblk:
        ld a,(fi_st)
        or a
        jp z,.blk
        cp 0xE4                 ; .EOF
        jr z,.eof
        push af
        call file_close
        call .drop_lf
        pop af
        ret
.full:  call file_close
        call .drop_lf
        ld a,0xFF               ; our own code: buffer full
        ret
.eof:   call file_close
        call .drop_lf
        xor a
        ret
; the file's last LF is not kept; ld_bytes = characters inserted
.drop_lf:
        call cur_pos
        ld de,(fi_start)
        or a
        sbc hl,de
        ld (ld_bytes),hl
        ret z
        ld hl,(gs)
        dec hl
        ld a,(hl)
        cp LF
        ret nz
        call del_back
        ld hl,(ld_bytes)
        dec hl
        ld (ld_bytes),hl
        ret

; insert A while loading: fast without the undo log.  CF = full
fins:
        ld d,a
        ld a,(log_off)
        or a
        ld a,d
        jp z,ins_char
        push hl
        push de
        ld hl,(gs)
        ld de,(ge)
        or a
        sbc hl,de
        pop de
        jr z,.full
.go:    ld hl,(gs)
        ld (hl),a
        inc hl
        ld (gs),hl
        cp LF
        jr nz,.ok
        ld hl,(cur_line)
        inc hl
        ld (cur_line),hl
        ld hl,(tot_lf)
        inc hl
        ld (tot_lf),hl
.ok:    pop hl
        or a
        ret
.full:  call grow
        jr nc,.go
        pop hl
        ld a,1
        ld (buf_full),a
        scf
        ret

; empty buffer after a load: move all the text after the gap (cursor 0)
gap_to_start:
        ld a,(vbig)
        or a
        jr z,.s
        ld hl,0
        jp goto_pos
.s:     ld hl,(gs)
        ld de,TB
        or a
        sbc hl,de
        ret z
        ld b,h
        ld c,l
        ld hl,(gs)
        dec hl
        ld de,(tend)
        dec de
        lddr
        inc de
        ld (ge),de
        ld hl,TB
        ld (gs),hl
        ld hl,0
        ld (cur_line),hl
        ret

file_close:
        push af
        call sys_in
        ld a,CH_FILE
        EXOS 3
        call sys_out
        pop af
        ret

; write the whole buffer to the file named at DE (length-prefixed).
; A = 0 ok, else the EXOS error
file_write:
        ld (fi_name),de
        ; an old file of that name is deleted first (create may refuse)
        call sys_in
        ld a,CH_FILE
        EXOS 1
        or a
        jr nz,.cl               ; (EXDOS: a failed open can leave the
        ld a,CH_FILE            ; channel behind: close it anyway)
        EXOS 4                  ; destroy = close + delete
        or a
        jr z,.cr
.cl:    ld a,CH_FILE
        EXOS 3
.cr:    ld a,CH_FILE
        ld de,(fi_name)
        EXOS 2
        call sys_out
        or a
        ret nz
        ld hl,0
        ld (wr_bytes),hl
        ld de,iobuf
        ld a,(vbig)
        or a
        jr z,.sm
        call fw_big
        push af
        call win_map
        pop af
        jr nz,.err
        jr .end
.sm:    ld ix,xw_t2             ; (X: all at once)
        call x2c
        jr nc,.sm0
        jr nz,.err
        jr .end
.sm0:   ld hl,TB
.lp:    ; HL = phys pointer
        push de
        ld de,(gs)
        or a
        sbc hl,de
        add hl,de
        jr nz,.ng
        ld hl,(ge)
.ng:    ld de,(tend)
        or a
        sbc hl,de
        add hl,de
        pop de
        jr z,.end
        ld a,(hl)
        inc hl
        call wr_char
        jr nz,.err
        jr .lp
.end:   call buf_len            ; (an empty text: an empty file)
        ld a,h
        or l
        jr z,.fl
        ld a,LF                 ; the last line's LF
        call wr_char
        jr nz,.err
.fl:    call wr_flush
        jr nz,.err
        call file_close
        xor a
        ld (modified),a
        ret
.err:   jp file_close

; A = character -> iobuf (DE), LF -> CR LF if the file had CR LF.
; NZ = write error (A)
wr_char:
        cp 0x80
        jr nc,wr_hi
        cp LF
        jr nz,.put
        ld a,(file_crlf)
        or a
        ld a,LF
        jr z,.put
        ld a,13
        call .put
        ret nz
        ld a,LF
.put:   ld (de),a
        inc de
        push hl
        ld hl,(wr_bytes)
        inc hl
        ld (wr_bytes),hl
        ld hl,iobuf+IOBUF_N
        or a
        sbc hl,de
        pop hl
        jr z,wr_flush
        xor a                   ; Z = ok
        ret
wr_hi:  ld c,a                  ; 80h and up: UTF-8 (big machines)
        ld a,(seg_x)
        or a
        ld a,c
        jr z,wr_char.put
        ld ix,xw_hi
        jp x2c
wr_flush:
        push hl
        ld h,d
        ld l,e
        ld de,iobuf
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ld a,b
        or c
        jr z,.ok
        call sys_in
        ld a,CH_FILE
        EXOS 8
        call sys_out
        or a
        jr nz,.er
.ok:    ld de,iobuf
        pop hl
        xor a
        ret
.er:    ld de,iobuf
        pop hl
        or a
        ret
