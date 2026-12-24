; ---------------------------------------------------------------------
; the assembler's errors: EPBASH's asm (the :run compile) writes them to
; ERRORS.ERR beside the source, a line each: path:line: message.
; :cn :cp :cc [n] :cl :cfirst :clast (as vim's quickfix list)
QF_MAX  equ 20
QF_BUF  equ 1536

xq_cn:  call xq_load
        ret c
        ld a,(qf_cur)
        inc a                   ; (none: the first)
        jr xq_go
xq_cp:  call xq_load
        ret c
        ld a,(qf_cur)
        dec a
        cp 0xFE
        jp nc,xq_none           ; (at the first, or none)
        jr xq_go
xq_cf:  call xq_load
        ret c
        xor a
        jr xq_go
xq_cla: call xq_load
        ret c
        ld a,(qf_n)
        dec a
        jr xq_go
xq_cc:  call xq_load
        ret c
        ld hl,(ex_arg)
        ld a,(hl)
        or a
        jr nz,.n
        ld a,(qf_cur)
        cp 0xFF
        jr nz,xq_go
        xor a
        jr xq_go
.n:     ld e,0
.d:     ld a,(hl)
        sub '0'
        cp 10
        jr nc,.e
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
.e:     ld a,e
        dec a
        cp 0xFF
        jp z,xq_none
; A = index: to that error
xq_go:  ld hl,qf_n
        cp (hl)
        jp nc,xq_none
        ld (qf_cur),a
        call xq_ent             ; IX = the entry
        ld l,(ix+0)             ; its name: / -> \ (EXDOS)
        ld h,(ix+1)
        ld b,(ix+2)
.sl:    ld a,(hl)
        cp '/'
        jr nz,.s2
        ld (hl),0x5C
.s2:    inc hl
        djnz .sl
        call xq_same
        jr z,.ln
        ld l,(ix+0)             ; another file: :e it
        ld h,(ix+1)
        ld c,(ix+2)
        ld b,0
        ld de,cmd_buf
        push de
        ldir
        xor a
        ld (de),a
        pop hl
        ld (ex_arg),hl
        ld (ex_bang),a
        ld ix,x_edit
        call far_a
        ld a,(qf_cur)
        call xq_ent
        call xq_same
        ret nz                  ; (it could not be opened)
.ln:    ld l,(ix+3)
        ld h,(ix+4)
        dec hl
        ld ix,goto_line
        call far_a
        ld ix,first_nb
        call far_a
        ld a,(qf_cur)           ; "(2 of 5) message"
        ld de,msg_buf
        call xq_pos
        ld a,(qf_cur)
        call xq_ent
        ld l,(ix+5)
        ld h,(ix+6)
.m:     ld a,(hl)
        ld (de),a
        or a
        ret z
        inc hl
        inc de
        ld a,e
        cp low (msg_buf+78)
        jr nz,.m
        xor a
        ld (de),a
        ret
xq_none:
        ld hl,m_qnone
        jp set_msg
m_qnone: db 'E553: No more items',0
; DE: "(n of m) " for index A
xq_pos: push af
        ld a,'('
        ld (de),a
        inc de
        pop af
        inc a
        call xq_dec
        ld hl,m_qof
        call xq_cpz
        ld a,(qf_n)
        call xq_dec
        ld a,')'
        ld (de),a
        inc de
        ld a,' '
        ld (de),a
        inc de
        ret
m_qof:  db ' of ',0
xq_cpz: ld a,(hl)
        or a
        ret z
        ld (de),a
        inc hl
        inc de
        jr xq_cpz
; A (0..99) -> decimal at DE
xq_dec: ld b,'0'-1
.t:     inc b
        sub 10
        jr nc,.t
        add a,'0'+10
        ld c,a
        ld a,b
        cp '0'
        jr z,.o
        ld (de),a
        inc de
.o:     ld a,c
        ld (de),a
        inc de
        ret
; A = index -> IX = its entry (path, path length, line, message)
xq_ent: ld ix,qf_ent
        or a
        ret z
        push de
        push bc
        ld b,a
        ld de,7
.l:     add ix,de
        djnz .l
        pop bc
        pop de
        ret
; Z = the entry IX names the current file (or one with its name)
xq_same:
        ld l,(ix+0)
        ld h,(ix+1)
        ld b,(ix+2)
        ld de,fname+1
        ld a,(fname)
        cp b
        jr nz,.base
        call xq_eq
        ret z
.base:  call xq_bn              ; the names after the last \ or :
        push hl
        push bc
        ld hl,fname+1
        ld a,(fname)
        ld b,a
        call xq_bn
        ex de,hl
        ld c,b
        pop af                  ; A = the entry's name length
        pop hl
        cp c
        ret nz
        ld b,a
        or a
        jr nz,xq_eq
        inc a                   ; (empty: NZ)
        ret
; HL, B = path -> after its last \ / or :, B = the rest
xq_bn:  push hl
        ld c,b
.l:     ld a,b
        or a
        jr z,.e
        ld a,(hl)
        inc hl
        dec b
        cp 0x5C
        jr z,.s
        cp '/'
        jr z,.s
        cp ':'
        jr nz,.l
.s:     pop af
        push hl
        ld c,b
        jr .l
.e:     pop hl
        ld b,c
        ret
; HL, DE, B: Z = equal (no case, / = \)
xq_eq:  ld a,(de)
        call xq_nc
        ld c,a
        ld a,(hl)
        call xq_nc
        cp c
        ret nz
        inc hl
        inc de
        djnz xq_eq
        ret
xq_nc:  cp '/'
        jr nz,.u
        ld a,0x5C
.u:     cp 'a'
        ret c
        cp 'z'+1
        ret nc
        sub 0x20
        ret

; :cl : the list
xq_cl:  call xq_load
        ret c
        xor a
.r:     ld (hrow),a
        push af
        ld hl,linebuf
        ld de,linebuf+1
        ld bc,COLS-1
        ld (hl),' '
        ldir
        pop af
        push af
        ld de,linebuf+1
        ld hl,qf_cur
        cp (hl)
        jr nz,.nc
        dec de
        ld a,'>'
        ld (de),a
        inc de
        pop af
        push af
.nc:    inc a
        call xq_dec
        ld a,' '
        ld (de),a
        inc de
        pop af
        push af
        call xq_ent
        ld l,(ix+0)
        ld h,(ix+1)
        ld b,(ix+2)
.p:     ld a,(hl)
        ld (de),a
        inc hl
        inc de
        djnz .p
        ld a,':'
        ld (de),a
        inc de
        ld l,(ix+3)
        ld h,(ix+4)
        call xq_d16
        ld a,':'
        ld (de),a
        inc de
        ld a,' '
        ld (de),a
        inc de
        ld l,(ix+5)
        ld h,(ix+6)
.m:     ld a,(hl)
        or a
        jr z,.b
        ld (de),a
        inc hl
        inc de
        ld a,e
        cp low (linebuf+COLS)
        jr nz,.m
.b:     xor a
        ld (row_mask),a
        dec a
        ld (row_curs),a         ; (no cursor in the list)
        ld a,(hrow)
        ld ix,blit_row
        call far_a
        pop af
        inc a
        ld hl,qf_n
        cp (hl)
        jr c,.r
        ld (hrow),a
        ld ix,x_ls_end          ; the rest blank, press a key
        jp far_a
; HL (line number) -> decimal at DE
xq_d16: push de
        ld de,xq_tmp
        ld bc,-10000
        call .dg
        ld bc,-1000
        call .dg
        ld bc,-100
        call .dg
        ld bc,-10
        call .dg
        ld a,l
        add a,'0'
        ld (de),a
        pop de
        ld hl,xq_tmp            ; without the leading zeros
        ld b,4
.z:     ld a,(hl)
        cp '0'
        jr nz,.c
        inc hl
        djnz .z
.c:     inc b
.cp:    ld a,(hl)
        ld (de),a
        inc hl
        inc de
        djnz .cp
        ret
.dg:    ld a,'0'-1
.l:     inc a
        add hl,bc
        jr c,.l
        sbc hl,bc
        ld (de),a
        inc de
        ret
xq_tmp: ds 5

; read ERRORS.ERR (beside the current file) -> qf_ent, qf_n.  A new
; list: no current error (or the first, if the cursor is on it).  CF =
; no list (message given)
xq_load:
        ld hl,fname             ; the directory of the current file
        ld b,(hl)
        inc hl
        ld de,iobuf+1
        ld c,0                  ; length of the directory part
        push de
.d:     ld a,b
        or a
        jr z,.de
        ld a,(hl)
        ld (de),a
        inc hl
        inc de
        dec b
        cp 0x5C
        jr z,.ds
        cp '/'
        jr z,.ds
        cp ':'
        jr nz,.d
.ds:    ld a,e
        sub low (iobuf+1)
        ld c,a
        jr .d
.de:    pop de
        xor a
        ld (xq_up),a
.try:   ld a,c                  ; C = the directory's length
        add a,e
        ld e,a
        ld hl,xq_nm
        push bc
        ld bc,10
        ldir
        pop bc
        ld a,e
        sub low (iobuf+1)
        ld (iobuf),a
        push bc
        call sys_in
        ld a,CH_FILE
        ld de,iobuf
        EXOS 1
        call sys_out
        pop bc
        or a
        jr z,.op
        push bc
        call sys_in             ; (EXDOS: the channel free again)
        ld a,CH_FILE
        EXOS 3
        call sys_out
        pop bc
        ld a,(xq_up)            ; not there: one directory up (a project)
        or a
        jr nz,.no
        inc a
        ld (xq_up),a
        ld de,iobuf+1
        ld a,c
        or a
        jr nz,.up
        ld hl,xq_dd             ; (no directory: ..\)
        ld c,3
        push de
        ld b,0
        ldir
        pop de
        ld c,3
        jr .try
.up:    ld l,a                  ; HL = its last character (a \ / or :)
        ld h,0
        add hl,de
        dec hl
        ld a,(hl)
        cp ':'
        jr z,.no                ; (a drive: none above)
.ul:    dec c
        jr z,.try               ; (a directory of the current one)
        dec hl
        ld a,(hl)
        cp ':'
        jr z,.no                ; (the root)
        cp 0x5C
        jr z,.try
        cp '/'
        jr nz,.ul
        jr .try
.no:    ld hl,m_qopen
        call set_msg
        scf
        ret
.op:    ld hl,qf_buf
        ld de,0                 ; the check sum
.rd:    push hl
        push de
        call sys_in
        ld a,CH_FILE
        EXOS 5
        call sys_out
        pop de
        pop hl
        or a
        jr nz,.eof
        ld (hl),b
        ld a,e
        add a,b
        ld e,a
        ld a,d
        adc a,0
        rlca
        ld d,a
        inc hl
        push hl
        push de
        ld de,qf_buf+QF_BUF-1
        or a
        sbc hl,de
        pop de
        pop hl
        jr c,.rd
.eof:   ld (hl),0
        push de
        call sys_in
        ld a,CH_FILE
        EXOS 3
        call sys_out
        pop de
        push de
        call xq_parse           ; (the 0s at the line ends again)
        pop de
        ld hl,(qf_ck)
        or a
        sbc hl,de
        jr z,.same
        ld (qf_ck),de
        ld a,0xFF
        ld (qf_cur),a
        ld a,(qf_n)
        or a
        jr z,.same
        xor a                   ; is the cursor on the first one?
        call xq_ent
        call xq_same
        jr nz,.same
        ld l,(ix+3)
        ld h,(ix+4)
        dec hl
        ld de,(cur_line)
        or a
        sbc hl,de
        jr nz,.same
        xor a
        ld (qf_cur),a
.same:  ld a,(qf_n)
        or a
        ret nz
        ld hl,m_qno
        call set_msg
        scf
        ret
xq_nm:  db 'ERRORS.ERR'
xq_up:  db 0
xq_dd:  db '..',0x5C
m_qopen: db "E40: Can't open errorfile ERRORS.ERR",0
m_qno:  db 'E42: No Errors',0
; qf_buf -> qf_ent: path:line: message (lines without a :number: skipped)
xq_parse:
        xor a
        ld (qf_n),a
        ld ix,qf_ent
        ld hl,qf_buf
.ln:    ld a,(hl)
        or a
        ret z
        ld a,(qf_n)
        cp QF_MAX
        ret nc
        ld (ix+0),l             ; the path starts here
        ld (ix+1),h
        ld e,l
        ld d,h
.c:     ld a,(hl)               ; a : followed by digits and a :
        or a
        ret z
        inc hl
        cp LF
        jr z,.ln
        cp ':'
        jr nz,.c
        push hl
        ld bc,0
.dg:    ld a,(hl)
        sub '0'
        cp 10
        jr nc,.de
        push hl
        ld h,b
        ld l,c
        add hl,hl
        add hl,hl
        add hl,bc
        add hl,hl
        ld c,a
        ld b,0
        add hl,bc
        ld b,h
        ld c,l
        pop hl
        inc hl
        jr .dg
.de:    cp ':'-'0'
        jr nz,.no
        ex (sp),hl              ; the first digit's place
        dec hl                  ; the :
        ld a,b
        or c
        jr z,.no0
        push bc
        or a
        sbc hl,de
        ld (ix+2),l             ; the path length
        pop bc
        ld (ix+3),c
        ld (ix+4),b
        pop hl
        inc hl                  ; after the second :
        ld a,(hl)
        cp ' '
        jr nz,.ms
        inc hl
.ms:    ld (ix+5),l
        ld (ix+6),h
.me:    ld a,(hl)               ; the message ends at the LF
        or a
        jr z,.nx
        inc hl
        cp 13
        jr z,.cr
        cp LF
        jr nz,.me
.cr:    dec hl
        ld (hl),0
        inc hl
        ld a,(hl)
        cp LF
        jr nz,.nx
        inc hl
.nx:    ld de,7
        add ix,de
        ld a,(qf_n)
        inc a
        ld (qf_n),a
        jp .ln
.no0:   pop hl
        jp .c
.no:    pop hl
        jp .c

qf_n:   db 0
qf_cur: db 0xFF
qf_ck:  dw 0xFFFF
qf_ent: ds QF_MAX*7
qf_buf: ds QF_BUF
