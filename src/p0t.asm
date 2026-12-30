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

; regex helpers (called from the help segment): C = char, Z = it is one
is_sp:  ld a,c
        cp ' '
        ret z
        cp 9
        ret
is_alpha:
        ld a,c
        or 0x20
        cp 'a'
        jr c,.n
        cp 'z'+1
        jr nc,.n
        cp a
        ret
.n:     or 1
        ret
is_word:
        call is_alpha
        ret z
        call is_dig
        ret z
        ld a,c
        cp '_'
        ret


; Ctrl-A / Ctrl-X helpers (x_more3.asm)
; HL += count (or -= with Ctrl-X)
hx_add: ex de,hl
        call count1
        ld a,(inc_neg)
        or a
        call nz,hx_neg
        add hl,de
        ret
hx_neg: xor a
        sub l
        ld l,a
        sbc a,a
        sub h
        ld h,a
        ret
; A = decimal digit?  CF = yes
hx_dec: cp '0'
        ccf
        ret nc
        cp '9'+1
        ret
; A = hex digit?  CF = yes, A = its value
hx_dig: cp '0'
        ccf
        ret nc
        cp '9'+1
        jr nc,.l
        sub '0'
        scf
        ret
.l:     or 0x20
        cp 'a'
        ccf
        ret nc
        cp 'f'+1
        ret nc
        sub 'a'-10
        scf
        ret

; disk name list helpers (x_more3.asm)
dk_rd:  call sys_in
        ld a,CH_DIR
        EXOS 5
        call sys_out
        or a
        scf
        ret nz
        ld a,b
        or a
        ret

; close the list
dk_cl0: ld a,(dk_open)
        or a
        ret z
        xor a
        ld (dk_open),a
        ld a,CH_DIR
        call sys_in
        EXOS 3
        jp sys_out
; B = 0 read / 1 write, C = EXOS variable, D = value -> D
dk_var: call sys_in
        EXOS 16
        jp sys_out

; register A -> register C (C's entry is empty)
rg_mv:  push bc
        call reg_ptrs           ; HL off, DE len, BC line flag
        push hl
        push de
        ld a,(bc)
        pop hl                  ; len
        pop de                  ; off
        pop bc
        push af                 ; line flag
        push hl
        push de
        ld a,c
        call reg_ptrs
        pop ix                  ; off -> (HL)
        ld a,(ix+0)
        ld (hl),a
        inc hl
        ld a,(ix+1)
        ld (hl),a
        pop ix                  ; len -> (DE)
        ld a,(ix+0)
        ld (de),a
        inc de
        ld a,(ix+1)
        ld (de),a
        pop af
        ld (bc),a
        ret

; the delete just stored: Z = to "1 (lines, a big motion or an LF)
rg_big: ld a,(yank_line)
        or a
        jr nz,.y
        ld a,(op_mkey)
        ld hl,big_mot
        call in_list
        ret z
        ld hl,(yk_dst)
        ld bc,(yank_len)
.lf:    ld a,b
        or c
        jr z,.n
        call yk_rd
        cp LF
        ret z
        inc hl
        dec bc
        jr .lf
.n:     or 1
        ret
.y:     xor a
        ret
big_mot: db '%()`/?nN{}',0

; a search as the motion of an operator (aux mot2: A = / ? n N)
s_mkeys: db '/?nN',0
smot:
        ld hl,.sk
        push hl
        cp 'n'
        jp z,c_n
        cp 'N'
        jp z,c_N
        cp '/'
        jp z,c_search_f
        jp c_search_b
.sk:    call cur_pos            ; not found: the operator is not done
        ld de,(op_start)
        or a
        sbc hl,de
        call z,mfailed
        or a
        ret

; HL = position, BC = deleted length (marks follow; aux in page 3)
adj_del:
        push ix
        ld ix,fd_adel           ; (big machines: folds follow too)
        call fdx
        pop ix
        ld (adj_p),hl
        ld (adj_n),bc
        ld a,1
        ld (dot_chg),a
        ld hl,marks
        ld b,NMARK
.lp:    inc hl
        ld a,(hl)               ; FFFF = no mark (positions < FC00)
        inc a
        jr z,.nx
        ld d,(hl)
        dec hl
        ld e,(hl)
        inc hl
        push hl
        ld hl,(adj_p)
        ex de,hl
        or a
        sbc hl,de               ; mark - pos
        jr c,.k
        ld de,(adj_n)
        or a
        sbc hl,de
        jr nc,.s
        ld de,0xFFFF            ; in deleted lines: no mark (as vim)
        ld a,(ln_del)
        or a
        jr nz,.st
        ld hl,0
.s:     ld de,(adj_p)
        add hl,de
        ex de,hl
.st:    pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        inc hl
        jr .nx
.k:     pop hl
.nx:    inc hl
        djnz .lp
        ld hl,(adj_p)
        ld (marks+MK_DOT*2),hl
        ret

; HL -> text up to '/' or the end -> DE (zero-terminated), C = length;
; HL ends after the '/'.  \/ is a slash.
copy_part:                      ; (moved from aux)
        ld c,0
.lp:    ld a,(hl)
        or a
        jr z,.e
        inc hl
        cp 0x5C
        jr nz,.n
        ld a,(hl)
        cp '/'
        jr nz,.bs
        inc hl
        jr .put
.bs:    ld a,0x5C
        jr .put
.n:     cp '/'
        jr z,.e
.put:   ld (de),a
        inc de
        inc c
        ld a,c
        cp 62
        jr c,.lp
.e:     xor a
        ld (de),a
        ret


; :s replacement without & or \: inserted in one piece.  CF = done
sub_ins:
        ld hl,sub_rep
        ld a,(rep_len)
        ld c,a
        ld b,0
        or a
        scf
        ret z
        push bc
        ld b,a
.c:     ld a,(hl)
        inc hl
        cp 0x5C
        jr z,.no
        cp '&'
        jr z,.no
        djnz .c
        pop bc
        ld hl,sub_rep
        call ins_block
        scf
        ret
.no:    pop bc
        or a
        ret

; search: DE = address, HL = bytes (> 0), C / B = the first character
; (both cases) -> Z, DE = where it is; NZ = not in these bytes
sk_scan:
        ld a,c
        cp b
        jr nz,.two
        push bc
        ld b,h
        ld c,l
        ex de,hl
        cpir
        ex de,hl
        pop bc
        ret nz
        dec de
        ret
.two:   ld a,(de)
        cp c
        ret z
        cp b
        ret z
        inc de
        dec hl
        ld a,h
        or l
        jr nz,.two
        inc a
        ret

; HL = position, BC = inserted length
adj_ins:                        ; (moved from aux)
        push ix
        ld ix,fd_ains           ; (big machines: folds follow too)
        call fdx
        pop ix
        ld (adj_p),hl
        ld (adj_n),bc
        ld a,1
        ld (dot_chg),a
        ld hl,marks
        ld b,NMARK
.lp:    inc hl
        ld a,(hl)               ; FFFF = no mark (positions < FC00)
        inc a
        jr z,.nx
        ld d,(hl)
        dec hl
        ld e,(hl)
        inc hl
        push hl
        ld hl,(adj_p)
        ex de,hl
        or a
        sbc hl,de
        jr c,.k                 ; before the change
        add hl,de
        ld de,(adj_n)
        add hl,de
        ex de,hl
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        inc hl
        jr .nx
.k:     pop hl
.nx:    inc hl
        djnz .lp
        ld hl,(adj_p)
        ld (marks+MK_DOT*2),hl
        ret

x1c:    push hl                 ; IX = a routine of the first X segment,
        ld hl,seg_x             ; if there is one (A kept; else Z)
        inc (hl)
        dec (hl)
        jp nz,fx
        pop hl
        ret
; :s from aux: whole lines in the second X segment (x_sfast.asm)
sf_hook:
        xor a                   ; (the old code: when the text is full,
        ld (buf_full),a         ; a match stays)
        ld ix,s2_sf
; IX = a routine of the second X segment, if there is one (else Z; the
; routine returns NZ)
x2c:    ld a,(seg_x)
        or a
        ret z
        push hl
        ld hl,seg_x2
        jp fx
