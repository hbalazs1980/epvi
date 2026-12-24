; =====================================================================
;  big machines only (seg_dx): manual folds  zf zo zc za zR zM zd zE
;  A fold is two text positions of its buffer: the start of its first
;  line and the line break of its last line.  Edits move them (fd_ains,
;  fd_adel from the marks code; fd_nchk puts them on line starts / line
;  breaks again).  A closed fold is drawn as one row, j k step over it,
;  an operator takes it whole, and the commands that open folds in vim
;  ('foldopen': h l w / n % ` i a ...) open it.
; =====================================================================
FN      equ 40                  ; folds (all buffers)
FT      equ HIST-FN*6           ; buffer (FF: free), closed, start, end

; DE = routine called for each fold of this buffer with IX = the fold
; (BC, DE kept for it; CF from it stops: CF out)
fd_each:
        ld hl,cur_buf
        call rd_aux
        ld c,a
        ld ix,FT
        ld b,FN
.lp:    ld a,(ix+0)
        cp c
        jr nz,.nx
        push bc
        push de
        call .cl
        pop de
        pop bc
        ret c
.nx:    push de
        ld de,6
        add ix,de
        pop de
        djnz .lp
        or a
        ret
.cl:    push de
        ret

; HL = position -> IX = the closed fold around it (CF = none)
fd_at:  call fd_nchk
        ld (fd_p),hl
        ld de,.t
        call fd_each
        ccf
        ret
.t:     ld a,(ix+1)
        or a
        ret z
; (IX = fold) CF = fd_p is in it
fd_in:  ld hl,(fd_p)
        ld e,(ix+2)
        ld d,(ix+3)
        or a
        sbc hl,de
        ccf
        ret nc                  ; before it
        ld hl,(fd_p)
        ld e,(ix+4)
        ld d,(ix+5)
        ex de,hl
        or a
        sbc hl,de
        ccf                     ; CF = fd_p <= end
        ret
; HL = position -> IX = any fold around it (CF = none)
fd_any: call fd_nchk
        ld (fd_p),hl
        ld de,fd_in
        call fd_each
        ccf
        ret

; ---------------------------------------------------------------------
; the folds back on their lines after edits (only char_at: this may run
; while drawing).  A fold that has nothing left goes
fd_nchk:
        push hl
        ld a,(fd_dirty)
        or a
        jr z,.x
        xor a
        ld (fd_dirty),a
        push ix
        ld de,.f
        call fd_each
        pop ix
.x:     pop hl
        ret
.f:     ld l,(ix+2)
        ld h,(ix+3)
        call fd_bol
        ld (ix+2),l
        ld (ix+3),h
        ld l,(ix+4)
        ld h,(ix+5)
        call fd_eol
        ld (ix+4),l
        ld (ix+5),h
        ld e,(ix+2)
        ld d,(ix+3)
        or a
        sbc hl,de
        jp c,fd_del
        or a
        ret
; HL = position -> the start of its line
fd_bol: ld a,h
        or l
        ret z
        dec hl
        push hl
        call char_at
        pop hl
        jr c,fd_bol
        cp LF
        jr nz,fd_bol
        inc hl
        ret
; HL = position -> its line break (or the text end)
fd_eol: push hl
        call char_at
        pop hl
        ret c
        cp LF
        ret z
        inc hl
        jr fd_eol

; ---------------------------------------------------------------------
; render_text: a closed fold at the row's line is drawn as one row:
; "+--  5 lines: text-----".  CF = drawn (rp, rline: after it)
fd_row: ld hl,(rp)
        ld de,(gs)              ; (rp: before or after the gap)
        or a
        sbc hl,de
        add hl,de
        jr c,.bg
        ld de,(ge)
        or a
        sbc hl,de
        add hl,de
        jr c,.bg
        ld de,(ge)
        or a
        sbc hl,de
        ld de,(gs)
        add hl,de
.bg:    ld de,(tbv)
        or a
        sbc hl,de
        call fd_at
        ccf
        ret nc
        ld l,(ix+2)
        ld h,(ix+3)
        ld (fd_s),hl
        ld e,(ix+4)
        ld d,(ix+5)
        inc de
        call fd_lfs
        ld (fd_n),bc
        ld hl,linebuf
        ld de,linebuf+1
        ld bc,COLS-1
        ld (hl),' '
        ldir
        ld a,(wx)
        ld l,a
        ld h,high linebuf
        ld (hl),'+'
        inc l
        ld (hl),'-'
        inc l
        ld (hl),'-'
        inc l
        ex de,hl
        ld hl,(fd_n)            ; the number, right-aligned in 4
        push ix
        call fd_dec
        pop ix
        ex de,hl
        ld de,fd_m1
        call .str
        ld de,(fd_s)            ; the first line, without its indent
.sk:    call .ch
        jr c,.fill
        cp ' '
        jr z,.s1
        cp K_TAB
        jr nz,.cp
.s1:    inc de
        jr .sk
.cp:    call .room
        jr nc,.fill
        call .ch
        jr c,.fill
        cp LF
        jr z,.fill
        cp K_TAB
        jr nz,.c1
        ld a,' '
.c1:    ld (hl),a
        inc l
        inc de
        jr .cp
.fill:  call .room
        jr nc,.done
        ld (hl),'-'
        inc l
        jr .fill
.done:  ld a,CM_TILDE
        ld (row_mask),a
        ld a,0xFF
        ld (row_curs),a
        call cur_pos            ; the cursor in it: shown at its start
        ld (fd_p),hl
        call fd_in
        jr nc,.nc
        ld a,(wx)
        ld (row_curs),a
.nc:    ld l,(ix+4)             ; the next row: after the fold
        ld h,(ix+5)
        inc hl
        push hl
        call buf_len
        pop de
        or a
        sbc hl,de
        ex de,hl
        jr z,.eof
        jr nc,.more
.eof:   ld a,1                  ; it was the last line
        ld (r_eof),a
.more:  call v_addr
        ld (rp),hl
        ld hl,(rline)
        ld de,(fd_n)
        add hl,de
        ld (rline),hl
        scf
        ret
.ch:    push hl                 ; A = the character at DE (CF: none)
        push de
        ex de,hl
        call char_at
        pop de
        pop hl
        ret
.str:   ld a,(de)               ; DE = text -> linebuf at L
        or a
        ret z
        ld (hl),a
        inc de
        inc l
        jr .str
.room:  ld a,(wx)               ; CF = L is still in the window
        ld b,a
        ld a,(ww)
        add a,b
        ld b,a
        ld a,l
        cp b
        ret

; HL = number -> DE (linebuf at E), right-aligned in 4 columns (5)
fd_dec: push de
        ld de,fd_nb
        ld ix,fd_pw
        ld c,' '                ; (a blank until the first digit)
.p:     ld a,(ix+0)
        or (ix+1)
        jr z,.e
        ld b,'0'-1
.s:     inc b
        ld a,l
        sub (ix+0)
        ld l,a
        ld a,h
        sbc a,(ix+1)
        ld h,a
        jr nc,.s
        ld a,l
        add a,(ix+0)
        ld l,a
        ld a,h
        adc a,(ix+1)
        ld h,a
        ld a,b
        cp '0'
        jr nz,.d
        ld a,c
        jr .w
.d:     ld c,'0'
.w:     ld (de),a
        inc de
        inc ix
        inc ix
        jr .p
.e:     ld a,l
        add a,'0'
        ld (de),a
        pop de
        ld hl,fd_nb
        ld b,5
        ld a,(hl)
        cp ' '
        jr nz,.c
        inc hl
        dec b
.c:     ld a,(hl)
        ld (de),a
        inc hl
        inc e
        djnz .c
        ret
fd_pw:  dw 10000,1000,100,10,0
fd_nb:  ds 5

; HL = from, DE = to (positions) -> BC = line breaks in from..to-1
fd_lfs: ld bc,0
.lp:    push hl
        or a
        sbc hl,de
        pop hl
        ret nc
        push hl
        push de
        push bc
        call char_at
        pop bc
        pop de
        pop hl
        ret c
        inc hl
        cp LF
        jr nz,.lp
        inc bc
        jr .lp

; ---------------------------------------------------------------------
; j k with folds: HL = the target line as without folds -> HL.  A closed
; fold counts as one line; the cursor lands on the first line of a fold
; (the cursor itself does not move)
fd_vt:  push hl
        call cur_pos
        ld (fd_c),hl
        pop hl
        call .go
        push hl
        ld hl,(fd_c)
        call goto_pos
        pop hl
        ret
.go:    ld de,(cur_line)
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ld hl,(cur_line)
        ret z
        jr c,.up
.dn:    push bc                 ; down: from the last line of a fold
        call fd_lend
        inc hl
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.dn
        jr fd_lst
.up:    xor a                   ; BC = -count
        sub c
        ld c,a
        sbc a,a
        sub b
        ld b,a
.ul:    push bc
        call fd_lst
        pop bc
        ld a,h
        or l
        ret z
        dec hl
        dec bc
        ld a,b
        or c
        jr nz,.ul
; HL = line -> HL = the first line of the closed fold around it (or HL)
fd_lst: push hl
        call fd_lpos
        call fd_at
        pop hl
        ret c
        ld l,(ix+2)
        ld h,(ix+3)
        jr fd_pl
; HL = line -> HL = the last line of the closed fold around it (or HL)
fd_lend:
        push hl
        call fd_lpos
        call fd_at
        pop hl
        ret c
        ld l,(ix+4)
        ld h,(ix+5)
; HL = position -> HL = its line (the cursor goes there)
fd_pl:  call goto_pos
        ld hl,(cur_line)
        ret
; HL = line -> HL = its start position (the cursor goes there)
fd_lpos:
        ld de,(tot_lf)          ; (past the last line: the end)
        ex de,hl
        or a
        sbc hl,de
        ex de,hl
        jp c,buf_len
        call goto_line
        jp cur_pos

; op_lines (3dd): HL = lines after this one -> HL = the last line (CF)
fd_cnt: ld de,(cur_line)
        add hl,de
        call fd_vt
        push hl
        call cur_pos
        ex (sp),hl
        call fd_lend
        ex (sp),hl
        call goto_pos
        pop hl
        scf
        ret

fd_rt:  ret
; ex_dflt: HL, DE = the line -> the first and last line of its fold
fd_exr: push de
        push hl
        call cur_pos
        ld (fd_c),hl
        pop hl
        call fd_lst
        pop de
        push hl
        ex de,hl
        call fd_lend
        push hl
        ld hl,(fd_c)
        call goto_pos
        pop de
        pop hl
        ret

; op_apply: a range that touches a closed fold takes it whole (linewise)
fd_ext: ld hl,(ra)
        call fd_at
        jr c,.b
        ld l,(ix+2)
        ld h,(ix+3)
        ld (ra),hl
        call .lw
.b:     ld hl,(rb)
        ld a,(mtype)
        cp MT_LINE
        jr z,.b1
        ld de,(ra)              ; exclusive end: its last character
        or a
        sbc hl,de
        add hl,de
        jr z,.b1
        dec hl
.b1:    call fd_at
        ret c
        ld l,(ix+4)
        ld h,(ix+5)
        ld (rb),hl
.lw:    ld a,MT_LINE
        ld (mtype),a
        ret

; ---------------------------------------------------------------------
; before a normal command (A = key, kept): i a ... open a closed fold
; under the cursor, o goes below it
fd_pre: ld ix,xv_pre            ; (. after a Visual operator; ENTER in
        call dx_x               ; the tree: A = 0 then)
        push af
        ld a,(nfold)
        or a
        jr z,.x
        call cur_pos
        call fd_at
        jr c,.x
        pop af
        push af
        ld hl,fd_ko
        call fd_key
        jr nz,.o
        ld (ix+1),0
        jr .x
.o:     ld hl,fd_kw             ; o w W e E: from its end
        call fd_key
        jr nz,.x
        ld l,(ix+4)
        ld h,(ix+5)
        call goto_pos
.x:     pop af
        ret
; after a normal command: in a closed fold, h l w / n ... open it, the
; others (j k G ...) show the cursor in its first line
fd_post:
        call cur_pos
        call fd_at
        ret c
        ld a,(nkey)
        ld hl,fd_kh
        call fd_key
        jr nz,fd_first
        ld (ix+1),0
        ret
; IX = fold: the cursor to its first line (at want_col)
fd_first:
        ld l,(ix+2)
        ld h,(ix+3)
        call goto_pos
        ld hl,(want_col)
        ld a,h
        and l
        inc a
        jp nz,goto_vcol
        jp line_end
; Z = A is in the list at HL (zero-terminated)
fd_key: cp (hl)
        ret z
        inc hl
        inc (hl)
        dec (hl)
        jr nz,fd_key
        cp 0                    ; (NZ: no key is 0)
        ret
fd_ko:  db 'iaIARJ',0
fd_kw:  db 'owWeE',0
fd_kh:  db 'hl0^$wbeWBE|fFtT;,/?nN*#%`',0x27,'{}()u',0x12,'iaIAsSRC'
        db K_LEFT,K_RIGHT,0

; ---------------------------------------------------------------------
; zf (operator: ra..rb), Visual zf (op_start..op_end): a new closed fold
; over their lines (the folds it overlaps go)
fd_mk:  ld hl,(rb)
        ld a,(mtype)
        cp MT_LINE
        jr z,.l
        ld de,(ra)
        or a
        sbc hl,de
        add hl,de
        jr z,.l
        dec hl
.l:     ld de,(ra)
        jr fd_new
fd_mkv: ld hl,(op_end)
        ld de,(op_start)
; DE (the cursor goes there) .. HL: the fold of their lines
fd_new: ld (fd_c),de
        push hl
        ex de,hl
        call goto_pos
        call line_start
        call cur_pos
        ld (fd_s),hl
        pop hl
        call goto_pos
        call line_end
        call cur_pos
        ld (fd_e),hl
        ld de,.ov               ; the overlapping ones go
        call fd_each
        ld ix,FT                ; a free entry
        ld b,FN
        ld de,6
.f:     ld a,(ix+0)
        inc a
        jr z,.got
        add ix,de
        djnz .f
        ld hl,fd_full
        jp set_msg
.got:   ld hl,cur_buf
        call rd_aux
        ld (ix+0),a
        ld (ix+1),1
        ld hl,(fd_s)
        ld (ix+2),l
        ld (ix+3),h
        ld hl,(fd_e)
        ld (ix+4),l
        ld (ix+5),h
        ld hl,nfold
        inc (hl)
        ld hl,(fd_c)
        jp goto_pos
.ov:    ld l,(ix+4)             ; end < fd_s or start > fd_e: kept
        ld h,(ix+5)
        ld de,(fd_s)
        or a
        sbc hl,de
        jr c,.k
        ld hl,(fd_e)
        ld e,(ix+2)
        ld d,(ix+3)
        or a
        sbc hl,de
        jr nc,fd_del
.k:     or a
        ret
; IX = fold: it goes
fd_del: ld (ix+0),0xFF
        ld hl,nfold
        dec (hl)
        or a
        ret

; zo zc za zR zM zd zE (A = key).  CF = it was one of them
fd_z:   ld hl,fd_zk
        call fd_key
        scf
        ccf
        ret nz
        cp 'R'
        jr z,.all
        cp 'M'
        jr z,.all
        cp 'E'
        jr z,.all
        ld c,a
        push bc
        call cur_pos
        call fd_any
        pop bc
        jr c,.no
        ld a,c
        cp 'd'
        jr z,.del
        cp 'o'
        ld a,0
        jr z,.set
        ld a,c
        cp 'c'
        ld a,1
        jr z,.set
        ld a,(ix+1)             ; za
        xor 1
.set:   ld (ix+1),a
        or a
        call nz,fd_first        ; closed: the cursor in its first line
        scf
        ret
.del:   call fd_del
        scf
        ret
.no:    ld hl,fd_none
        call set_msg
        scf
        ret
.all:   ld (fd_k),a
        ld de,.a1
        call fd_each
        scf
        ret
.a1:    ld a,(fd_k)
        cp 'E'
        jr z,fd_del
        cp 'M'
        ld a,0
        jr nz,.a2
        inc a
.a2:    ld (ix+1),a
        or a
        ret
fd_zk:  db 'ocaRMdE',0

; ---------------------------------------------------------------------
; the text is about to change (HL = position, BC = length; all kept):
; the folds follow.  Inserted text at a fold's start goes before it, at
; its last line break into its last line (fd_nchk sorts out the rest)
fd_ains:
        push hl
        push bc
        ld (fd_ap),hl
        ld (fd_an),bc
        ld a,1
        ld (fd_dirty),a
        ld de,.f
        call fd_each
        pop bc
        pop hl
        ret
.f:     ld de,(fd_ap)
        ld l,(ix+2)
        ld h,(ix+3)
        or a
        sbc hl,de
        jr c,.e                 ; start < p
        ld l,(ix+2)
        ld h,(ix+3)
        call .add
        ld (ix+2),l
        ld (ix+3),h
.e:     ld l,(ix+4)
        ld h,(ix+5)
        or a
        sbc hl,de
        jr c,.k                 ; end < p
        jr z,.k                 ; end = p
        ld l,(ix+4)
        ld h,(ix+5)
        call .add
        ld (ix+4),l
        ld (ix+5),h
.k:     or a
        ret
.add:   push de
        ld de,(fd_an)
        add hl,de
        pop de
        ret
; deleted: after the part - n, in it: p.  All of a fold deleted: it goes
fd_adel:
        push hl
        push bc
        ld (fd_ap),hl
        ld (fd_an),bc
        ld a,1
        ld (fd_dirty),a
        ld de,.f
        call fd_each
        pop bc
        pop hl
        ret
.f:     ld l,(ix+2)
        ld h,(ix+3)
        call .one
        ld (ix+2),l
        ld (ix+3),h
        sbc a,a                 ; (A = FF: it was in the deleted part)
        ld c,a
        ld l,(ix+4)
        ld h,(ix+5)
        call .one
        ld (ix+4),l
        ld (ix+5),h
        jr nc,.ok
        inc c
        jp z,fd_del
.ok:    or a
        ret
.one:   ld de,(fd_ap)
        or a
        sbc hl,de
        jr c,.bef
        ld de,(fd_an)
        or a
        sbc hl,de
        jr c,.in
        ld de,(fd_ap)
        add hl,de
        or a
        ret
.in:    ld hl,(fd_ap)
        scf
        ret
.bef:   add hl,de
        or a
        ret

fd_m1:  db ' lines: ',0
fd_full: db 'E: too many folds',0
fd_none: db 'E490: No fold found',0
fd_p:   dw 0
fd_s:   dw 0
fd_e:   dw 0
fd_c:   dw 0
fd_n:   dw 0
fd_ap:  dw 0
fd_an:  dw 0
fd_k:   db 0
fd_dirty: db 0

; ---------------------------------------------------------------------
; the cursor after a linewise yank in Visual mode: the earlier end; on
; the line where the selection started: that line's start (vim).  CF = done
dx_yl:  ld a,(op_mode)
        or a
        ret nz
        ld hl,(vstart)
        call goto_pos
        ld de,(cur_line)
        push de
        ld hl,(op_start)        ; the earlier end
        call goto_pos
        pop de
        ld hl,(cur_line)
        or a
        sbc hl,de
        call z,line_start       ; on the start line: its start
        scf
        ret
