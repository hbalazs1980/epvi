; =====================================================================
;  gap buffer.  Text before the cursor: [TB,gs), after it: [ge,tend).
;  The gap is always at the cursor.  cur_line = LFs before the cursor,
;  tot_lf = all LFs.  Lines end with LF; the buffer has no final LF.
; =====================================================================

buf_clear:
        ld a,(vbig)             ; a big buffer: back to 2 segments
        or a
        call nz,big_drop
        ld hl,TB
        ld (gs),hl
        ld hl,(tend)
        ld (ge),hl
        ld hl,0
        ld (cur_line),hl
        ld (tot_lf),hl
        ld (top_line),hl
        ld (leftcol),hl
        ld (want_col),hl
        xor a
        ld (modified),a
        ret

; HL = cursor position (logical)
cur_pos:
        ld hl,(gs)
        ld de,(tbv)
        or a
        sbc hl,de
        ret

; HL = text length
buf_len:
        push de
        ld hl,(tendv)
        ld de,(ge)
        or a
        sbc hl,de
        ex de,hl
        ld hl,(gs)
        add hl,de
        ld de,(tbv)
        or a
        sbc hl,de
        pop de
        ret

; HL = logical position -> A = character, CF = past the end.
; BC, DE kept.  (big buffer: a position outside the window is read by
; mapping its segment in page 2 for a moment)
char_at:
        push de
        push hl
        call cur_pos
        ex de,hl                ; DE = cursor
        pop hl
        or a
        sbc hl,de
        jr c,.bef
        push hl
        ld hl,(tendv)
        ld de,(ge)
        or a
        sbc hl,de               ; text after the gap
        pop de
        or a
        sbc hl,de
        jr c,.end
        jr z,.end
        ld hl,(ge)
        add hl,de
        jr .rd
.bef:   ld de,(gs)
        add hl,de
.rd:    ld a,h
        sub 0x40
        cp 0x80
        jr nc,.far
        ld a,(hl)
        pop de
        or a
        ret
.end:   pop de
        scf
        ret
.far:   push bc
        ld de,(tbv)
        or a
        sbc hl,de               ; V
        call vm_seg
        out (0xB2),a
        ld a,h
        and 0x3F
        or 0x80
        ld h,a
        ld b,(hl)
        ld a,(seg_t+1)
        out (0xB2),a
        ld a,b
        pop bc
        pop de
        or a
        ret

; A = character under the cursor; Z = LF or end of text; CF = end
cur_char:
        push hl
        push de
        ld hl,(ge)
        ld de,(tendv)
        or a
        sbc hl,de
        jr z,.eof
        ld hl,(ge)
        ld a,(hl)
        pop de
        pop hl
        cp LF
        scf
        ccf                     ; CF = 0, Z kept
        ret
.eof:   pop de
        pop hl
        xor a
        scf
        ret

; A = character before the cursor; CF = at the start of the text
prev_char:
        push hl
        push de
        ld hl,(gs)
        ld de,(tbv)
        or a
        sbc hl,de
        jr z,.bof
        ld hl,(gs)
        dec hl
        ld a,(hl)
        pop de
        pop hl
        or a
        ret
.bof:   pop de
        pop hl
        ld a,LF
        scf
        ret

; at_eof: Z = cursor at the end of the text
at_eof:
        push hl
        push de
        ld hl,(ge)
        ld de,(tendv)
        or a
        sbc hl,de
        pop de
        pop hl
        ret

; at_eol: Z = cursor on an LF or at the end
at_eol:
        call at_eof
        ret z
        push hl
        ld hl,(ge)
        ld a,(hl)
        pop hl
        cp LF
        ret

; at_bol: Z = cursor at the start of a line
at_bol:
        call prev_char
        cp LF
        ret

; ---------------------------------------------------------------------
; move the cursor one character.  CF = could not move
left1:
        push hl
        push de
        ld hl,(gs)
        ld de,(tbv)
        or a
        sbc hl,de
        jr z,.no
        ld hl,(gs)
        dec hl
        ld (gs),hl
        ld de,(ge)
        dec de
        ld (ge),de
        ld a,(hl)
        ld (de),a
        cp LF
        jr nz,.ok
        ld hl,(cur_line)
        dec hl
        ld (cur_line),hl
.ok:    call win_fix
        pop de
        pop hl
        or a
        ret
.no:    pop de
        pop hl
        scf
        ret

right1:
        push hl
        push de
        ld hl,(ge)
        ld de,(tendv)
        or a
        sbc hl,de
        jr z,.no
        ld hl,(ge)
        ld de,(gs)
        ld a,(hl)
        ld (de),a
        inc hl
        ld (ge),hl
        inc de
        ld (gs),de
        cp LF
        jr nz,.ok
        ld hl,(cur_line)
        inc hl
        ld (cur_line),hl
.ok:    call win_fix
        pop de
        pop hl
        or a
        ret
.no:    pop de
        pop hl
        scf
        ret

; HL = logical position: move the cursor there (fast block moves)
goto_pos:
        push hl
        call buf_len            ; HL = length
        pop de                  ; DE = target
        or a
        sbc hl,de
        jr nc,.inr
        add hl,de               ; target > length: use the length
        ex de,hl
.inr:   push de
        call cur_pos
        ex de,hl                ; DE = cursor
        pop hl                  ; HL = target
        or a
        sbc hl,de               ; HL = target - cursor
        ret z
        jr c,.left
        ; right by HL characters
        ld b,h
        ld c,l
        jr move_right_n
.left:  ; left by -HL characters
        ex de,hl
        ld hl,0
        or a
        sbc hl,de
        ld b,h
        ld c,l
        jr move_left_n

; move the gap right over BC characters (BC > 0)
move_right_n:
        ld a,(vbig)
        or a
        jp nz,mrn_big
mrn1:   call pk
        push bc
        ld hl,(ge)
        call count_lf
        ld hl,(cur_line)
        add hl,de
        ld (cur_line),hl
        pop bc
        ld hl,(ge)
        ld de,(gs)
        ldir
        ld (ge),hl
        ld (gs),de
        ret

; move the gap left over BC characters (BC > 0)
move_left_n:
        ld a,(vbig)
        or a
        jp nz,mln_big
mln1:   call pk
        push bc
        ld hl,(gs)
        or a
        sbc hl,bc
        call count_lf
        ld hl,(cur_line)
        or a
        sbc hl,de
        ld (cur_line),hl
        pop bc
        ld hl,(gs)
        dec hl
        ld de,(ge)
        dec de
        lddr
        inc hl
        ld (gs),hl
        inc de
        ld (ge),de
        ret

; DE = number of LFs in HL..HL+BC-1
count_lf:
        ld de,0
        ld a,b
        or c
        ret z
        ld a,LF
.lp:    cpir
        ret nz                  ; not found, BC = 0
        inc de
        jp pe,.lp               ; BC <> 0
        ret

; ---------------------------------------------------------------------
; A = character to insert at the cursor (the cursor goes after it).
; CF = buffer full
ins_char:
        push hl
        push de
        ld hl,(gs)
        ld de,(ge)
        or a
        sbc hl,de
        jr z,.full
.go:    call x_ins1             ; marks follow the text
        ld hl,(gs)
        ld (hl),a
        push af
        call log_ins            ; logs the char at the cursor position
        pop af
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
.ok:    ld a,1
        ld (modified),a
        pop de
        pop hl
        or a
        ret
.full:  call grow               ; more room?
        jr nc,.go
        pop de
        pop hl
        ld a,1
        ld (buf_full),a
        scf
        ret

; delete the character under the cursor -> A.  CF = nothing there
del_fwd:
        push hl
        push de
        ld hl,(ge)
        ld de,(tendv)
        or a
        sbc hl,de
        jr z,.no
        call x_del1
        ld hl,(ge)
        ld a,(hl)
        push af
        call log_del
        pop af
        inc hl
        ld (ge),hl
        call gap_chk
        cp LF
        jr nz,.ok
        ld hl,(tot_lf)
        dec hl
        ld (tot_lf),hl
.ok:    push af
        ld a,1
        ld (modified),a
        pop af
        pop de
        pop hl
        or a
        ret
.no:    pop de
        pop hl
        scf
        ret

; delete the character before the cursor -> A.  CF = at the start
del_back:
        call left1
        ret c
        jr del_fwd

; delete BC characters forward
del_n:
        call x_deln             ; marks in one step
        call del_blk            ; one block (CF: char by char)
        call c,del_n2
        jp x_adj_on

; delete BC (> 0) characters at the cursor in one go, as one undo entry.
; CF = no room in the undo log: nothing done
del_blk:
        ld a,b
        or c
        ret z
        ld a,(vbig)
        or a
        jp nz,db_big
db1:    ld a,(log_off)
        or a
        jr nz,.cnt
        call map_log
        push bc
        call log_prep
        pop bc
        ld hl,(ue17)
        ld de,(ulp)
        or a
        sbc hl,de
        jr c,.ov
        sbc hl,bc
        jr nc,.room
.ov:    push bc
        call log_full           ; too long for what is left
        pop bc
        jr c,.cnl
        ld hl,(ue17)
        ld de,(ulp)
        or a
        sbc hl,de
        sbc hl,bc
        jr nc,.room
        call log_brk            ; longer than the whole log: not logged
        jr .cnl
.room:  call cur_pos
        ex de,hl                ; DE = position
        ld hl,(ulp)
        ld (last_ent),hl
        ld (hl),U_DEL
        inc hl
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld (hl),c
        inc hl
        ld (hl),b
        inc hl
        ex de,hl
        ld hl,(ge)
        call t_tolog
        ex de,hl
        ld (hl),c
        inc hl
        ld (hl),b
        inc hl
        ld (hl),U_DEL
        inc hl
        ld (ulp),hl
        ld (ulmax),hl
        ld a,1
        ld (last_ok),a
.cnl:   call map_aux
.cnt:   ld hl,(ge)              ; the LFs in it
        call t_cntlf
        ld hl,(tot_lf)
        or a
        sbc hl,de
        ld (tot_lf),hl
        ld hl,(ge)
        add hl,bc
        ld (ge),hl
        ld a,1
        ld (modified),a
        or a
        ret
del_n2:
        ld a,b
        or c
        ret z
        ld a,c
        or a
        call z,pk
        push bc
        call del_fwd
        pop bc
        ret c
        dec bc
        jr del_n2

; ---------------------------------------------------------------------
; line helpers (cursor moves)
line_start:
        call at_bol
        ret z
        call left1
        jr line_start

line_end:
        ld ix,x2_le             ; (big machines: in blocks)
        call x2c
        ret c                   ; (Z, as below)
.lp:    call at_eol
        ret z
        call right1
        jr .lp

; first non-blank of the line
first_nb:
        call line_start
.lp:    call at_eol
        ret z
        call cur_char
        cp ' '
        jr z,.n
        cp K_TAB
        ret nz
.n:     call right1
        jr .lp

; normal mode: the cursor may not sit on the LF unless the line is empty
clamp_normal:
        call at_eol
        ret nz
        call at_bol
        ret z
        jp left1

; HL = line number (0-based): go to the start of that line
goto_line:
        ld de,(tot_lf)
        ex de,hl
        or a
        sbc hl,de
        ex de,hl
        jr nc,.ok
        ld hl,(tot_lf)          ; clamp to the last line
.ok:    ld (gl_t),hl
        ld a,(vbig)
        or a
        jp nz,gl_big
        ld de,(cur_line)
        or a
        sbc hl,de
        jr z,line_start
        jr c,.up
        ; down by HL lines: find the HL-th LF after the gap
        ex de,hl                ; DE = LFs to find
        ld hl,(tend)
        ld bc,(ge)
        or a
        sbc hl,bc
        ld b,h
        ld c,l                  ; BC = bytes after the gap
        ld hl,(ge)
        ld a,LF
.dn:    cpir                    ; (target <= tot_lf: always found)
        dec de
        ld a,d
        or e
        ld a,LF
        jr nz,.dn
        ld de,(ge)
        or a
        sbc hl,de               ; bytes to move
        call pk
        ld b,h
        ld c,l
        ld hl,(ge)
        ld de,(gs)
        ldir
        ld (ge),hl
        ld (gs),de
        ld hl,(gl_t)
        ld (cur_line),hl
        ret
.up:    ; up: find the (n+1)-th LF before the gap (or the buffer start)
        ld hl,(cur_line)
        ld de,(gl_t)
        or a
        sbc hl,de
        inc hl
        ex de,hl                ; DE = LFs to pass
        ld hl,(gs)
        ld bc,TB
        or a
        sbc hl,bc
        ld b,h
        ld c,l                  ; BC = bytes before the gap
        ld hl,(gs)
        dec hl
        ld a,LF
.ul:    ld a,b
        or c
        jr z,.bof
        ld a,LF
        cpdr
        jr nz,.bof
        dec de
        ld a,d
        or e
        jr nz,.ul
        inc hl                  ; HL = the LF
.bof:   inc hl                  ; line start (or TB)
        ld (gl_p),hl
        ld de,(gs)
        ex de,hl
        or a
        sbc hl,de               ; bytes to move
        call pk
        ld b,h
        ld c,l
        ld a,b
        or c
        jr z,.ue
        ld hl,(gs)
        dec hl
        ld de,(ge)
        dec de
        lddr
        inc de
        ld (ge),de
        ld hl,(gl_p)
        ld (gs),hl
.ue:    ld hl,(gl_t)
        ld (cur_line),hl
        ret

; HL = visual column: move right on the current line to it (from the start)
goto_vcol:
        ld (gv_t),hl
        call line_start
        ld hl,0
.lp:    call at_eol
        ret z
        call cur_char
        ld e,1
        cp K_TAB
        jr nz,.w
        ld a,(ts_m)
        ld e,a
        and l
        neg
        add a,e
        inc a
        ld e,a
.w:     ld d,0
        add hl,de               ; HL = vcol after this character
        push hl
        ex de,hl
        ld hl,(gv_t)
        or a
        sbc hl,de               ; target - next
        pop hl
        ret c                   ; the character spans the target
        call right1
        jr .lp

; set want_col from the cursor
set_want:
        call cursor_vcol
        ld (want_col),hl
        ret
