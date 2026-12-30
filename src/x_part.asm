; ---------------------------------------------------------------------
; files in parts: a file that does not fit in a buffer (load stopped with
; "Text buffer full") is read again into parts of about 24 KB, split at
; line ends, kept in segments of the pool (the store).  The buffer holds
; one part; :part [N | + | -] changes it (the old one, if changed, goes
; back into the store).  :w writes all the parts.  One such file at a
; time.  Part entry: length, LFs in it, newline after it, 4 segments.
PM_MAX  equ 60
PE      equ 9
PART_T  equ 24576               ; a part ends at the first LF after this
PART_H  equ 32000               ; (or here, a line that long: no newline)

pm_on:  db 0                    ; a file in parts is open
pm_buf: db 0                    ; its buffer (cur_buf)
pm_n:   db 0                    ; parts
pm_cur: db 0                    ; the one in the buffer
pm_drt: db 0                    ; the store differs from the file
pm_crl: db 0                    ; CR LF
pm_nm:  ds 65                   ; the name (length first)
pm_ow:  ds 65                   ; the name last written
pm_tab: ds PM_MAX*PE
pm_ix:  dw 0                    ; the entry being filled
pm_ln:  dw 0                    ; lines (16 bits) / bytes written
pm_by:  ds 3                    ; (24 bits)

; from xi_idle: CF = the buffer is the file in parts (no swap file)
pm_idle:
        ld ix,tr_vs             ; the split column (file tree)
        call fx2
        call tr_is1             ; the file tree: never changed, no swap
        jr nz,.nt
        xor a
        ld (modified),a
        scf
        ret
.nt:    ld a,(pm_on)            ; its buffer has another file now: the end
        or a
        jr z,.c
        ld hl,cur_buf
        call rd_aux
        ld hl,pm_buf
        cp (hl)
        jr nz,.c
        call pm_same
        jr z,.ow
        ld de,pm_ow             ; :saveas: the parts go on with that name
        call pm_same2r
        jr nz,.e
        ld hl,fname
        ld de,pm_nm
        ld bc,65
        ldir
.ow:    ld a,0xFF               ; (only just after that write)
        ld (pm_ow),a
        jr .c
.e:     call pm_end
.c:     call pm_chk
        call pm_is
        scf
        ret z
        or a
        ret
; Z = the current buffer is the file in parts
pm_is:  ld a,(pm_on)
        or a
        jr z,.n
        push hl
        push de
        push bc
        ld hl,cur_buf
        call rd_aux
        ld hl,pm_buf            ; (another file in it: pm_idle ends the
        cp (hl)                 ; parts before the next key; :saveas
.x:     pop bc                  ; renames it before writing)
        pop de
        pop hl
        ret
.n:     inc a                   ; (NZ)
        ret
; Z = fname is pm_nm
pm_same:
        ld hl,fname
        ld de,pm_nm
        ld a,(de)
        ld b,a
        inc b
.l:     ld a,(de)
        cp (hl)
        ret nz
        inc hl
        inc de
        djnz .l
        ret

; IX = entry -> its segments back to the pool, length 0
pm_free:
        ld b,4
        push ix
.l:     ld a,(ix+5)
        or a
        jr z,.n
        ld (ix+5),0
        push bc
        push ix
        ld ix,pool_put
        call far_a
        pop ix
        pop bc
.n:     inc ix
        djnz .l
        pop ix
        xor a
        ld (ix+0),a
        ld (ix+1),a
        ld (ix+2),a
        ld (ix+3),a
        ret
; all of the store goes
pm_end: ld a,(pm_n)
        or a
        jr z,.e
        ld b,a
        ld ix,pm_tab
.l:     push bc
        call pm_free
        ld de,PE
        add ix,de
        pop bc
        djnz .l
.e:     xor a
        ld (pm_on),a
        ld (pm_n),a
        ret
; A = part -> IX = its entry
pm_ent: ld ix,pm_tab
        or a
        ret z
        push de
        push bc
        ld b,a
        ld de,PE
.l:     add ix,de
        djnz .l
        pop bc
        pop de
        ret

; A = byte to the end of the part (IX).  CF = no memory / too long
pm_put: push hl
        push de
        push bc
        ld c,a
        ld l,(ix+0)
        ld h,(ix+1)
        ld a,h
        cp 0xFE
        ccf
        jr c,.e                 ; (64 KB: no)
        rlca
        rlca
        and 3                   ; its segment
        ld e,a
        ld d,0
        push ix
        add ix,de
        ld a,(ix+5)
        or a
        jr nz,.m
        push hl                 ; a new segment (3 stay for the buffers)
        ld hl,pool_n
        call rd_aux
        pop hl
        cp 3
        jr c,.e2
        push hl
        push bc
        push ix
        ld ix,pool_take
        call far_a
        pop ix
        pop bc
        pop hl
        ld (ix+5),a
.m:     pop ix
        out (0xB2),a
        ld a,h
        and 0x3F
        or 0x80
        ld d,a
        ld e,l
        ld a,c
        ld (de),a
        ld a,(seg_t+1)
        out (0xB2),a
        inc hl
        ld (ix+0),l
        ld (ix+1),h
        or a
.e:     pop bc
        pop de
        pop hl
        ret
.e2:    pop ix
        scf
        jr .e
; HL = offset in the part (IX) -> A = its byte
pm_get: push de
        push hl
        ld a,h
        rlca
        rlca
        and 3
        ld e,a
        ld d,0
        push ix
        add ix,de
        ld a,(ix+5)
        pop ix
        out (0xB2),a
        ld a,h
        and 0x3F
        or 0x80
        ld h,a
        ld d,(hl)
        ld a,(seg_t+1)
        out (0xB2),a
        ld a,d
        pop hl
        pop de
        ret

; ---------------------------------------------------------------------
; from xi_idle: a load that stopped with "Text buffer full" -> parts
pm_chk: ld a,(buf_full)
        or a
        ret z
        ld a,(modified)
        or a
        ret nz
        ld hl,msg_buf
        ld de,m_full
.c:     ld a,(de)
        cp (hl)
        ret nz
        inc hl
        inc de
        or a
        jr nz,.c
        xor a
        ld (buf_full),a
        call pm_end
        ld hl,fname
        ld de,pm_nm
        ld bc,65
        ldir
        ld hl,cur_buf
        call rd_aux
        ld (pm_buf),a
        ld a,(file_crlf)
        ld (pm_crl),a
        call sys_in
        ld a,CH_FILE
        ld de,fname
        EXOS 1
        call sys_out
        or a
        jp nz,.cl
        ld a,1
        ld (pm_n),a
        ld ix,pm_tab
        call pm_clr
.blk:   call poll_keys
        push ix
        call sys_in
        ld a,CH_FILE
        ld de,iobuf
        ld bc,256
        EXOS 6
        call sys_out
        pop ix
        push af
        ld hl,256
        or a
        sbc hl,bc
        ld b,h
        ld c,l
        ld hl,iobuf
        push ix                 ; (big machines: the accented letters,
        ld ix,x3_pdec           ; one byte each as in a buffer)
        call far3
        pop ix
.by:    ld a,b
        or c
        jr z,.be
        ld a,(hl)
        inc hl
        dec bc
        cp 13
        jr z,.by
        cp LF
        jr z,.lf
        call pm_put
        jp c,.full
        ld a,(ix+1)             ; a line too long: a part of its own
        cp high PART_H
        jr c,.by
        ld (ix+4),0
        call pm_new
        jr c,.full
        jr .by
.lf:    ld a,(ix+1)
        cp high PART_T
        jr nc,.sep
        ld a,LF
        call pm_put
        jr c,.full
        call pm_lf
        jr .by
.sep:   call pm_new             ; the LF between two parts
        jr c,.full
        jr .by
.be:    pop af
        or a
        jr z,.blk
        call .cl0
        ld a,(ix+0)             ; the end: an empty last part goes
        or (ix+1)
        jr nz,.dl
        ld a,(pm_n)
        dec a
        jr z,.dl
        ld (pm_n),a
        ld de,-PE
        add ix,de
        jr .ok
.dl:    ld l,(ix+0)             ; the last LF is not kept
        ld h,(ix+1)
        ld a,h
        or l
        jr z,.ok
        dec hl
        call pm_get
        cp LF
        jr nz,.ok
        ld (ix+0),l
        ld (ix+1),h
        ld l,(ix+2)
        ld h,(ix+3)
        dec hl
        ld (ix+2),l
        ld (ix+3),h
.ok:    ld (ix+4),1
        ld a,1
        ld (pm_on),a
        xor a
        call pm_load
        call pm_msg
        ld ix,redraw
        jp far_a
.full:  pop af
        call .cl0
        call pm_end
        xor a                   ; (the beginning only: :w must not write it
        ld (fname),a            ; over the file)
        ld hl,m_pmem2
        call set_msg
        ld ix,redraw
        jp far_a
.cl0:   push ix
        call sys_in
        ld a,CH_FILE
        EXOS 3
        call sys_out
        pop ix
        ret
.cl:    call .cl0
        ret
; IX: one more LF in the part
pm_lf:  inc (ix+2)
        ret nz
        inc (ix+3)
        ret
; IX = a new entry after the current one (newline after the old)
pm_new: ld a,(pm_n)
        cp PM_MAX
        ccf
        ret c
        inc a
        ld (pm_n),a
        ld (ix+4),1
        push de
        ld de,PE
        add ix,de
        pop de
pm_clr: push ix
        push bc
        ld b,PE
.l:     ld (ix+0),0
        inc ix
        djnz .l
        pop bc
        pop ix
        or a
        ret

; A = part -> into the (now cleared) buffer; modified = pm_drt
pm_load:
        ld (pm_cur),a
        ld ix,buf_clear
        call far_a
        ld ix,undo_reset
        call far_a
        ld a,1
        ld (log_off),a
        ld a,(pm_cur)
        call pm_ent
        ld hl,0
.l:     ld a,(ix+0)
        cp l
        jr nz,.go
        ld a,(ix+1)
        cp h
        jr z,.e
.go:    call pm_get
        push hl
        push ix
        ld ix,fins
        call far_a
        pop ix
        pop hl
        jr c,.e
        inc hl
        ld a,l
        or a
        call z,poll_keys
        jr .l
.e:     xor a
        ld (log_off),a
        ld (buf_full),a
        ld a,(pm_crl)
        ld (file_crlf),a
        ld ix,gap_to_start
        call far_a
        ld hl,0
        ld (top_line),hl
        ld ix,set_want
        call far_a
        ld a,(pm_drt)
        ld (modified),a
        ret

; the buffer (changed) back into its part.  CF = no memory (the part
; is lost then: say so)
pm_back:
        ld a,(modified)
        or a
        ret z
        ld a,(pm_cur)
        call pm_ent
        call pm_free
        ld a,1
        ld (pm_drt),a
        ld hl,(tot_lf)
        ld (ix+2),l
        ld (ix+3),h
        call buf_len
        ld b,h
        ld c,l
        ld hl,0
.l:     ld a,b
        or c
        ret z
        push hl
        push bc
        call char_at
        call pm_put
        pop bc
        pop hl
        ret c
        inc hl
        dec bc
        ld a,l
        or a
        call z,poll_keys
        jr .l

; first line of part A (1-based) -> HL
pm_first:
        ld hl,1
        or a
        ret z
        ld b,a
        ld ix,pm_tab
.l:     ld e,(ix+2)
        ld d,(ix+3)
        add hl,de
        ld e,(ix+4)
        ld d,0
        add hl,de
        ld de,PE
        add ix,de
        djnz .l
        ret

; "name" part 2/5, lines 24001-48000 of 120000
pm_msg: ld de,msg_buf
        ld a,'"'
        ld (de),a
        inc de
        ld hl,pm_nm
        ld c,(hl)
        ld b,0
        inc hl
        ldir
        ld hl,m_pm1
        call xf_cpz
        ld a,(pm_cur)
        inc a
        call pm_dec8
        ld a,'/'
        ld (de),a
        inc de
        ld a,(pm_n)
        call pm_dec8
        ld hl,m_pm2
        call xf_cpz
        push de
        ld a,(pm_cur)
        call pm_first
        pop de
        push hl
        call pm_dec
        ld a,'-'
        ld (de),a
        inc de
        pop hl
        push de
        ld de,(tot_lf)
        add hl,de
        pop de
        call pm_dec
        ld hl,m_pm3
        call xf_cpz
        push de
        ld a,(pm_cur)           ; the total: the current part as it is now
        call pm_ent
        ld l,(ix+2)
        ld h,(ix+3)
        push hl
        ld hl,(tot_lf)
        ld (ix+2),l
        ld (ix+3),h
        push ix
        ld a,(pm_n)
        call pm_first
        pop ix
        dec hl
        pop de
        ld (ix+2),e
        ld (ix+3),d
        pop de
        call pm_dec
        xor a
        ld (de),a
        ret
pm_dec8:
        ld l,a
        ld h,0
pm_dec: push ix
        ld ix,fmt_dec
        call far_a
        pop ix
        ret

; ---------------------------------------------------------------------
; :part [N | + | -]
pm_cmd: call pm_is
        jr z,.ok
        ld hl,m_pnot
        jp set_msg
.ok:    ld hl,(ex_arg)
        ld a,(hl)
        or a
        jp z,pm_msg
        ld b,a
        ld a,(pm_cur)
        inc b
        dec b
        ld c,a
        ld a,b
        cp '+'
        jr nz,.m
        ld a,c
        inc a
        jr .go
.m:     cp '-'
        jr nz,.n
        ld a,c
        dec a
        jr .go
.n:     ld e,0
.d:     ld a,(hl)
        sub '0'
        cp 10
        jr nc,.de
        ld d,a
        ld a,e
        add a,a
        add a,a
        add a,e
        add a,a
        add a,d
        ld e,a
        inc hl
        jr .d
.de:    ld a,e
        dec a
.go:    ld hl,pm_n
        cp (hl)
        jr c,.in
        ld hl,m_prng
        jp set_msg
.in:    ld hl,pm_cur
        cp (hl)
        jp z,pm_msg
        push af
        call pm_back
        jr nc,.ld
        pop af
        ld hl,m_pmem
        jp set_msg
.ld:    pop af
        call pm_load
        call pm_msg
        ld ix,redraw
        jp far_a

; ---------------------------------------------------------------------
; write_to (DE = name): the file in parts as a whole.  NC = not ours
; (DE kept); CF: Z = written (message), NZ = error (message)
pm_wr:  push hl                  ; the tree is not written
        push de
        call tr_is1
        pop de
        pop hl
        jr nz,.nt
        ld hl,m_trw
        call set_msg
        ld a,1
        or a
        scf
        ret
.nt:    call pm_is
        jr z,.me
        or a
        ret
.me:
        push de
        call pm_back            ; the buffer into the store first
        pop de
        jr nc,.go
        ld hl,m_pmem
        call set_msg
        or 1
        scf
        ret
.go:    push de
        call sys_in
        ld a,CH_FILE
        EXOS 1                  ; (EXDOS: a failed open leaves the channel)
        ld a,CH_FILE
        EXOS 3
        pop de
        push de
        ld a,CH_FILE
        EXOS 2
        call sys_out
        pop de
        or a
        jp nz,.err
        push de
        ld hl,0
        ld (pm_ln),hl
        ld (pm_by),hl
        ld (pm_by+1),hl
        ld de,iobuf
        ld ix,pm_tab
        ld a,(pm_n)
        ld b,a
.pt:    push bc
        ld hl,0
.by:    ld a,(ix+0)
        cp l
        jr nz,.b1
        ld a,(ix+1)
        cp h
        jr z,.pe
.b1:    call pm_get
        call pm_wc
        jr nz,.er2
        inc hl
        jr .by
.pe:    ld a,(ix+4)
        or a
        jr z,.pn
        ld a,LF
        call pm_wc
        jr nz,.er2
.pn:    ld bc,PE
        add ix,bc
        pop bc
        djnz .pt
        call pm_fl
        jr nz,.er3
        call .close
        pop de                  ; DE = the name
        push de
        ex de,hl                ; (kept for :saveas)
        ld de,pm_ow
        ld bc,65
        ldir
        pop de
        push de
        call pm_same2
        jr nz,.oth
        xor a
        ld (modified),a
        ld (pm_drt),a
.oth:   pop de                  ; "name" NL, NB written
        ld hl,msg_buf
        ld (hl),'"'
        inc hl
        ex de,hl
        ld c,(hl)
        ld b,0
        inc hl
        ldir
        ex de,hl
        ld (hl),'"'
        inc hl
        ld (hl),' '
        inc hl
        ex de,hl
        ld hl,(pm_ln)
        call pm_dec
        ld hl,m_linesw
        call xf_cpz
        call pm_d24
        ld hl,m_byteswr
        call xf_cpz
        xor a
        ld (de),a
        scf                     ; Z, CF
        ret
.er2:   pop bc
.er3:   pop de
        push af
        call .close
        pop af
.err:   ld ix,show_error        ; (NZ: message)
        call far_a
        or 1
        scf
        ret
.close: push af
        call sys_in
        ld a,CH_FILE
        EXOS 3
        call sys_out
        pop af
        ret
; Z = fname is the name at DE
pm_same2r:
        ld hl,fname
        jr pm_same2.c
; Z = the name at DE is pm_nm
pm_same2:
        ld hl,pm_nm
.c:
        ld a,(de)
        ld b,a
        inc b
.l:     ld a,(de)
        call xq_nc
        ld c,a
        ld a,(hl)
        call xq_nc
        cp c
        ret nz
        inc hl
        inc de
        djnz .l
        ret
; A = character to iobuf (DE), LF -> CR LF, an accented letter -> its
; UTF-8 bytes.  NZ = error
pm_wc:  cp LF
        jr nz,.hc
        push hl
        ld hl,(pm_ln)
        inc hl
        ld (pm_ln),hl
        pop hl
        ld a,(pm_crl)
        or a
        ld a,LF
        jr z,.p
        ld a,13
        call .p
        ret nz
        ld a,LF
        jr .p
.hc:    cp 0x80
        jr c,.p
        push bc
        ld c,a
        push ix
        ld ix,x3_penc
        call far3
        pop ix
        ld a,c
        jr nz,.one
        call .p
        ld a,b
.one:   pop bc
.p:     ld (de),a
        inc de
        push hl
        ld hl,(pm_by)
        inc hl
        ld (pm_by),hl
        ld a,h
        or l
        jr nz,.nc
        ld hl,pm_by+2
        inc (hl)
.nc:    pop hl
        ld a,e
        cp low (iobuf+255)      ; (iobuf: 0x3C7E, 256 bytes: no carry)
        jr nz,.ok
pm_fl:  push hl
        push bc
        ld h,d
        ld l,e
        ld de,iobuf
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ld a,b
        or c
        jr z,.z
        call sys_in
        ld a,CH_FILE
        EXOS 8
        call sys_out
.z:     ld de,iobuf
        pop bc
        pop hl
        or a
        ret
pm_wc.ok:
        xor a
        ret

; pm_by (24 bits) -> decimal at DE
pm_d24: ld hl,xq_tmp+7          ; digits backwards (xq_tmp: 5 + room)
        push de
        ld de,pm_t8+8
        xor a
        ld (de),a
.dg:    push de
        ld hl,pm_by+2           ; divide by 10
        ld b,3
        xor a
.dv:    ld e,(hl)               ; A:E / 10
        ld c,8
.bt:    sla e
        rla
        cp 10
        jr c,.s
        sub 10
        inc e
.s:     dec c
        jr nz,.bt
        ld (hl),e
        dec hl
        djnz .dv
        pop de
        dec de
        add a,'0'
        ld (de),a
        ld hl,(pm_by)
        ld a,(pm_by+2)
        or h
        or l
        jr nz,.dg
        ex de,hl
        pop de
.cp:    ld a,(hl)
        or a
        ret z
        ld (de),a
        inc hl
        inc de
        jr .cp
pm_t8:  ds 9
m_pm1:  db '" part ',0
m_pm2:  db ', lines ',0
m_pm3:  db ' of ',0
m_pmem: db 'E: Not enough memory for the parts',0
m_pmem2: db 'E: Not enough memory: the buffer has no name now',0
m_pnot: db 'E: Not a file in parts',0
m_prng: db 'E: No such part',0

; ---------------------------------------------------------------------
; the second X segment (file tree, K help): IX = its routine
fx2:    push hl
        ld hl,seg_x2
        jp fx
tr_cmdx:
        ld ix,tr_cmd            ; :tree
        jr fx2
; Z = the current buffer is the file tree (as tr_is over there)
tr_is1: ld hl,fname
        ld de,tr_nm1
        ld b,7
.l:     ld a,(de)
        cp (hl)
        ret nz
        inc hl
        inc de
        djnz .l
        ret
tr_nm1: db 6,'[tree]'
m_trw:  db 'E: The tree is not a file',0
