; =====================================================================
;  page 0: shiftwidth / expandtab, the start-up file EPVI.RC
; =====================================================================

; one indent at the cursor (> and Ctrl-T): C = characters inserted
ind_one:
        ld a,(sw_v)
        ld c,a
        ld a,(et_v)
        or a
        jr nz,.sp
        ld a,(ts_m)
        inc a
        cp c
        jr nz,.sp
        ld c,1
        ld a,K_TAB
        jp ins_char
.sp:    ld b,c
        jr sp_n
; insert mode TAB with expandtab: spaces to the next tab stop
ins_sp: call cursor_vcol
        ld a,(ts_m)
        ld b,a
        and l
        neg
        add a,b
        inc a
        ld b,a
sp_n:   push bc
        ld a,' '
        call ins_char
        pop bc
        djnz sp_n
        ret

; run the lines of EPVI.RC as : commands (" = comment)
rc_load:
        ld bc,0x0003            ; the default device must be a disk
        call sys_in             ; (DEF_TYPE 1), not the tape
        EXOS 16
        call sys_out
        dec d
        ret nz
        call sys_in
        ld a,CH_RC
        ld de,rc_nm
        EXOS 1
        call sys_out
        or a
        ret nz
.ln:    ld de,cmd_buf
.ch:    push de
        call sys_in
        ld a,CH_RC
        EXOS 5
        call sys_out
        pop de
        or a
        jr nz,.eof
        ld a,b
        cp 13
        jr z,.ch
        cp LF
        jr z,.run
        ld (de),a
        ld a,e
        cp low (cmd_buf+COLS)
        jr z,.ch
        inc de
        jr .ch
.run:   call rc_ex
        jr .ln
.eof:   call rc_ex
        call sys_in
        ld a,CH_RC
        EXOS 3
        jp sys_out
rc_ex:  xor a
        ld (de),a
        ld hl,cmd_buf
        ld a,(hl)
        cp '"'
        ret z
        jp x_ex_go
rc_nm:  db 7,'EPVI.RC'

; the : line is done: the disk name list file goes (help segment)
dk_end: ld a,(dk_open)
        or a
        ret z
        ld ix,dk_close
        jp far3
