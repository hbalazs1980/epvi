; =====================================================================
;  help segment code for every machine (runs in page 3 via far3):
;  the jump list (Ctrl-O / Ctrl-I), :set ts= sw= et
; =====================================================================
JN      equ 10
JLB     equ marks+MK_J*2

; A = entry -> HL = its address (A kept)
jl_ea:  ld c,a
        ld b,0
        ld hl,JLB
        add hl,bc
        add hl,bc
        ret
; HL = the position before a jump: a new entry at the end
jl_add: ex de,hl
        ld a,(jl_n)
        or a
        jr z,.ap
        dec a
        call jl_ea
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        or a
        sbc hl,de
        jr nz,.ap
        ld a,(jl_n)             ; the same as the last one
        ld (jl_i),a
        ret
.ap:    ld a,(jl_n)
        cp JN
        jr c,.ro
        push de                 ; full: the oldest goes
        ld hl,JLB+2
        ld de,JLB
        ld bc,(JN-1)*2
        ldir
        pop de
        ld a,JN-1
.ro:    call jl_ea
        ld (hl),e
        inc hl
        ld (hl),d
        inc a
        ld (jl_n),a
        ld (jl_i),a
        ret
; Ctrl-O
jl_back:
        ld a,(jl_n)
        ld hl,jl_i
        cp (hl)
        jr nz,.go
        call cur_pos            ; at the end: Ctrl-I can come back here
        call jl_add
        ld a,(jl_n)
        dec a
        ld (jl_i),a
.go:    ld a,(jl_i)
        or a
        jp z,mfailed
        dec a
        jr jl_go
; Ctrl-I
jl_fwd: ld a,(jl_i)
        inc a
        ld hl,jl_n
        cp (hl)
        jp nc,mfailed
jl_go:  ld (jl_i),a
        call jl_ea
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        push hl
        call buf_len
        pop de
        or a
        sbc hl,de
        jr nc,.ok
        add hl,de
        ex de,hl
.ok:    ex de,hl
        jp goto_pos

; :set words that ex_set does not know: HL = word, B = 0 after "no".
; CF = unknown, else HL = after it
set_x:  ld de,sx_tab
.lk:    ld a,(de)
        or a
        scf
        ret z
        push hl
        push de
        call sx_cmp
        pop de
        jr z,.hit
        pop hl
.sk:    ld a,(de)
        inc de
        or a
        jr nz,.sk
        inc de
        jr .lk
.hit:   pop af
        ex de,hl
.s2:    ld a,(hl)
        inc hl
        or a
        jr nz,.s2
        ld a,(hl)               ; 0 et, 1 ts, 2 sw
        ex de,hl
        or a
        jr nz,.num
        ld a,b
        ld (et_v),a
        ret
.num:   ld c,a
        ld a,b
        or a
        scf
        ret z
        ld a,(hl)
        cp '='
        scf
        ret nz
        inc hl
        ld ix,sx_dec            ; (aux)
        call far_a
        ret c
        dec c
        jr nz,.sw
        ld b,a                  ; ts: 1 2 4 8 16
        dec a
        and b
        scf
        ret nz
        ld a,b
        dec a
        ld (ts_m),a
        push hl
        ld ix,force_redraw
        call far_a
        pop hl
        or a
        ret
.sw:    ld (sw_v),a
        or a
        ret
; DE = table word: Z = HL has it (ending at 0, ' ' or '=')
sx_cmp: ld a,(de)
        or a
        jr z,.end
        cp (hl)
        ret nz
        inc hl
        inc de
        jr sx_cmp
.end:   ld a,(hl)
        or a
        ret z
        cp '='
        ret z
        cp ' '
        ret
sx_tab: db 'et',0,0,'expandtab',0,0,'ts',0,1,'tabstop',0,1
        db 'sw',0,2,'shiftwidth',0,2,0

; ---------------------------------------------------------------------
; disk file names for TAB on the : line (see dk_get)

LB      equ iobuf+128               ; a line of the list
; HL = the word (page 0), B = its length, C = index -> HL = candidate
; (the word's dir part + NAME.EXT, \ after a directory), CF = no more
dk_get: ld a,c
        or a
        jr nz,.nx
        push bc
        call dk_run             ; index 0: a new list
        pop bc
.nx:    ld a,(dk_open)
        or a
        scf
        ret z
        ld a,(dk_n)
        cp c
        jr z,.rd
        jr c,.sk
        push bc                 ; back: from the start again
        call dk_rew
        pop bc
        jr .nx
.sk:    push bc                 ; forward: skip names
        call dk_ent
        pop bc
        ret c
        jr .nx
.rd:    call dk_ent
        ret c
        ld hl,iobuf
        ret
; the next entry of the list -> iobuf, dk_n + 1.  CF = the end
dk_ent: call dk_line
        ret c
        ld a,b
        cp 13
        jr c,dk_ent
        ld a,(LB)               ; "NAME     EXT ..." lines only
        cp '.'                  ; (not . and ..)
        jr z,dk_ent
        cp ' '+1
        jr c,dk_ent
        ld a,(LB+8)
        cp ' '
        jr nz,dk_ent
        ld hl,LB                ; not our own file
        ld de,dk_tmp
        ld b,8
.tf:    ld a,(de)
        cp (hl)
        jr nz,.ok
        inc hl
        inc de
        djnz .tf
        jr dk_ent
.ok:    ld de,iobuf             ; the dir part
        ld hl,dk_fn+1
        ld a,(dk_dl)
        ld c,a
        ld b,0
        or a
        jr z,.n0
        ldir
.n0:    ld hl,LB
        ld b,8
        call .cpw
        ld a,(LB+9)
        cp ' '
        jr z,.ne
        ld a,'.'
        ld (de),a
        inc de
        ld hl,LB+9
        ld b,3
        call .cpw
.ne:    ld a,(LB+15)            ; <dir>
        cp '<'
        jr nz,.z
        ld a,0x5C
        ld (de),a
        inc de
.z:     xor a
        ld (de),a
        ld hl,dk_n
        inc (hl)
        or a
        ret
.cpw:   ld a,(hl)
        inc hl
        cp ' '
        jr z,.cs
        ld (de),a
        inc de
.cs:    djnz .cpw
        ret
; a line of the list -> LB (B = length).  CF = the end
dk_line:
        ld hl,LB
        ld b,0
.c:     push hl
        push bc
        call dk_rd
        pop bc
        pop hl
        jr c,.eof
        cp LF
        jr z,.e
        cp 13
        jr z,.c
        ld e,a
        ld a,b
        cp 100
        jr nc,.c
        ld (hl),e
        inc hl
        inc b
        jr .c
.eof:   ld a,b
        or a
        scf
        ret z
.e:     ld (hl),0
        or a
        ret

; HL = the word, B = its length: DIR into the list file, open it to read
dk_run: push hl
        push bc
        call dk_close
        pop bc
        pop hl
        ld de,dk_fn+1           ; dk_fn = dir part + EPVI$DIR.TMP
        ld c,0
.dp:    ld a,b                  ; the dir part: up to the last : or \
        or a
        jr z,.dpe
        dec b
        ld a,(hl)
        inc hl
        ld (de),a
        inc de
        cp ':'
        jr z,.dps
        cp 0x5C
        jr nz,.dp
.dps:   ld a,e
        sub low (dk_fn+1)
        ld c,a
        jr .dp
.dpe:   ld a,c
        ld (dk_dl),a
        cp 50
        ret nc
        ld e,a
        ld d,0
        ld hl,dk_fn+1
        add hl,de
        ex de,hl
        ld hl,dk_tmp
        ld bc,12
        ldir
        add a,12
        ld (dk_fn),a
        ld bc,0x0003            ; DEF_TYPE: 1 = disk
        call dk_var
        dec d
        ret nz
        ld a,CH_DIR             ; create the list file
        ld de,dk_fn
        call sys_in
        EXOS 2
        call sys_out
        or a
        ret nz
        ld bc,0x0004            ; DEF_CHAN -> the file
        call dk_var
        ld a,d
        ld (dk_dc),a
        ld bc,0x0104
        ld d,CH_DIR
        call dk_var
        ld hl,dk_dir            ; iobuf = "DIR " + the dir part
        call dk_cmd
        ld a,(dk_dl)
        ld c,a
        ld b,0
        or a
        jr z,.d0
        ld hl,dk_fn+1
        ld de,iobuf+5
        ldir
        dec de                  ; "A:\SUB\": without the last \
        ld a,(de)
        cp 0x5C
        jr nz,.d0
        dec de
        ld a,(de)
        cp ':'
        jr z,.d0
        ld a,c                  ; (C = 0 after ldir)
        ld a,(dk_dl)
        cp 2
        jr c,.d0
        dec a
        jr .d1
.d0:    ld a,(dk_dl)
.d1:    add a,4
        ld (iobuf),a
        ld de,iobuf
        call sys_in
        EXOS 26
        call sys_out
        ld a,(dk_dc)            ; DEF_CHAN back
        ld d,a
        ld bc,0x0104
        call dk_var
        ld a,CH_DIR
        call sys_in
        EXOS 3
        call sys_out
; open the list to read it (again)
dk_rew: call dk_cl0
        xor a
        ld (dk_n),a
        ld a,CH_DIR
        ld de,dk_fn
        call sys_in
        EXOS 1
        call sys_out
        or a
        ret nz
        inc a
        ld (dk_open),a
        ret
; the : line is done: close and delete the list file
dk_close:
        ld a,(dk_open)
        or a
        ret z
        call dk_cl0
        ld hl,dk_era            ; "DEL " + the file name
        call dk_cmd
        ld hl,dk_fn
        ld a,(hl)
        ld c,a
        ld b,0
        inc hl
        ld de,iobuf+5
        ldir
        add a,4
        ld (iobuf),a
        ld de,iobuf
        call sys_in
        EXOS 26
        jp sys_out
dk_cmd: ld de,iobuf+1
        ld bc,4
        ldir
        ret
dk_tmp: db 'EPVI$DIR.TMP'
dk_dir: db 'DIR '
dk_era: db 'DEL '

; ---------------------------------------------------------------------
; Ctrl-A / Ctrl-X (inc_neg = 1): the number at or after the cursor;
; decimal, or hex after 0x (the digits keep their width and case)
; x_incr: a hex number (0x..) at or after the cursor?  NC = done,
; CF = not hex (the cursor is anywhere: x_incr puts it back)
hx_try: call cur_char           ; in a hex number: to its start
        or 0x20
        cp 'x'
        jr nz,.in
        call right1
.in:    call cur_char
        call hx_dig
        jr nc,.f0
.il:    call at_bol
        jr z,.f0
        call prev_char
        call hx_dig
        jr nc,.ix
        call left1
        jr .il
.ix:    call at_bol
        jr z,.f0
        call prev_char
        or 0x20
        cp 'x'
        jr nz,.f0
        call left1
        call at_bol
        jr z,.f0
        call prev_char
        push af
        call right1
        pop af
        cp '0'
        jr z,hx_hex
.f0:    ld hl,(inc_save)
        call goto_pos
.f:     call cur_char           ; a digit at or after the cursor
        ret c
        jr z,.no
        call hx_dec
        jr c,.bk
        call right1
        jr .f
.no:    scf
        ret
.bk:    call at_bol             ; back to the first digit
        jr z,.st
        call prev_char
        call hx_dec
        jr nc,.st
        call left1
        jr .bk
.st:    call at_bol             ; 0x before it?
        jr z,.z0
        call prev_char
        or 0x20
        cp 'x'
        jr nz,.z0
        call left1
        call at_bol
        jr z,.r1
        call prev_char
        push af
        call right1
        pop af
        cp '0'
        jr z,hx_hex
        jr .z0
.r1:    call right1
.z0:    call cur_char           ; 0x at the cursor?
        cp '0'
        scf
        ret nz
        call right1
        call cur_char
        or 0x20
        cp 'x'
        scf
        ret nz
        call right1
        call cur_char
        call hx_dig
        ccf
        ret c
; hex digits at the cursor: read, + count, write back
hx_hex: ld hl,0
        ld bc,0                 ; B = digits, C = 0x20 lower / 0 upper
        ld c,0x20
.rd:    call cur_char
        jr c,.e
        call hx_dig
        jr nc,.e
        push af
        call cur_char
        cp 'A'
        jr c,.cs
        cp 'G'
        jr nc,.cs
        ld c,0
.cs:    push bc
        push hl
        ld ix,del_fwd
        call far_a
        pop hl
        pop bc
        pop af
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        or l
        ld l,a
        inc b
        jr .rd
.e:     push bc
        call hx_add
        pop bc
        ld de,numtmp            ; 4 digits, then the width
        push bc
        ld b,4
.dg:    xor a
        add hl,hl
        rla
        add hl,hl
        rla
        add hl,hl
        rla
        add hl,hl
        rla
        add a,'0'
        cp '9'+1
        jr c,.d2
        add a,'A'-'9'-1
        or c
.d2:    ld (de),a
        inc de
        djnz .dg
        pop bc
        ld hl,numtmp            ; D = significant digits (>= 1)
        ld d,4
.lz:    ld a,(hl)
        cp '0'
        jr nz,.s
        ld a,d
        cp 1
        jr z,.s
        dec d
        inc hl
        jr .lz
.s:     ld a,b                  ; width: max(old width (<= 4), D)
        cp 5
        jr c,.b4
        ld a,4
.b4:    cp d
        jr nc,.ok
        ld a,d
.ok:    ld b,a
        ld e,a
        ld d,0
        ld hl,numtmp+4
        or a
        sbc hl,de
        jr hx_wr
hx_wr:  ld a,(hl)
        push hl
        push bc
        ld ix,ins_char
        call far_a
        pop bc
        pop hl
        inc hl
        djnz hx_wr
        call left1
        or a
        ret

; ---------------------------------------------------------------------
; :g + :normal: the next matching line (lines removed or added count)
gn_next:
        ld hl,(g_tot)
        ld de,(tot_lf)
        or a
        sbc hl,de               ; removed (negative = added)
        ex de,hl
        ld hl,(g_end)
        or a
        sbc hl,de
        ld (g_end),hl
        ld hl,(nm_line)
        bit 7,d
        jr z,.r
        or a
        sbc hl,de
        ld de,0
.r:     ld a,d
        or e
        jr nz,.f
        inc hl
.f:     call gn_find
        jr c,.end
        ld (nm_line),hl
        call goto_line
        ld hl,(tot_lf)
        ld (g_tot),hl
        or a
        ret
.end:   xor a
        ld (gn_on),a
        scf
        ret
; HL = line: the first line from it to g_end that matches (g_inv) -> HL.
; CF = none
gn_find:
.lp:    ld (g_l),hl
        ex de,hl
        ld hl,(g_end)
        or a
        sbc hl,de
        ret c
        ld hl,g_pat             ; the g pattern is the search pattern
        ld de,search_pat
        ld bc,64
        ldir
        ld a,(g_plen)
        ld (pat_len),a
        ld ix,srch_flags        ; (aux)
        call far_a
        ld hl,(g_l)
        ld ix,line_has
        call far_a
        ld a,(g_inv)
        jr z,.m
        xor 1
.m:     or a
        ld hl,(g_l)
        ret z
        inc hl
        jr .lp

