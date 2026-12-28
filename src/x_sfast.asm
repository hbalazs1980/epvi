; ---------------------------------------------------------------------
; :s on whole lines (big machines).  The old code edits at each match,
; which is slow in a big buffer.  Here the cursor stays at the start of
; the part of the line that is being collected (sf_ls); the matches are
; looked for by position (rx_at reads the text after the gap), and the
; new text of sf_ls..sf_cp is built in sf_buf (the text between the
; matches is copied).  Then one insert and one delete change the line.
; Called from subst_again (sf_hook) with the cursor at the start of the
; first line; it does the lines before the last one of the range and
; leaves the cursor at the start of the first line it did not do (the
; old code goes on from there).  Not for :s///c, ///n, nor \0-\9.
SF_N    equ 240                 ; the buffer

sf_ls:  dw 0                    ; the start of the part (= the cursor)
sf_cp:  dw 0                    ; the end of it (after the last match)
sf_p:   dw 0                    ; where the next match is looked for
sf_eol: dw 0                    ; the position of the line's end
sf_nb:  db 0                    ; bytes in sf_buf
sf_amp: db 0                    ; & in the replacement
sf_any: db 0                    ; hl_any (no known first character)
sf_lit: db 0                    ; a plain string, exact case: compared here
sf_cb:  dw 0                    ; hl_cb (the first character, both cases)
sf_ol:  dw 0
sf_mkn: db 0                    ; a mark in the part (saved)
sf_buf  equ kh_buf              ; (K help's buffer: free while :s runs)
sf_mk   equ kh_buf+SF_N+64
        ASSERT SF_N+64+NMARK*2 <= 6*80+8
sf_mc:  db '.','*','[',0x5C,'^','$','~'
sf_sp:  dw 0                    ; the stack at s2_sf
sf_ph:  dw 0                    ; matches in sf_buf, not in the text yet

s2_sf:  ld (sf_sp),sp
        ld hl,sub_cn            ; c, n: the old way
        call rd_aux
        or a
        ret nz
        ld hl,sub_rep           ; \0-\9: the old way; count the &
        ld a,(rep_len)
        ld b,a
        ld c,0
        or a
        jr z,.rd
.rl:    ld a,(hl)
        inc hl
        cp 0x5C
        jr nz,.ra
        dec b
        jr z,.rd
        ld a,(hl)
        inc hl
        sub '0'
        cp 10
        ret c
        jr .rn
.ra:    cp '&'
        jr nz,.rn
        inc c
.rn:    djnz .rl
.rd:    ld a,c
        ld (sf_amp),a
        ld hl,hl_any
        call rd_aux
        ld (sf_any),a
        ld hl,hl_cb
        call rd_aux
        ld (sf_cb),a
        ld hl,hl_cb+1
        call rd_aux
        ld (sf_cb+1),a
        xor a                   ; a plain string?
        ld (sf_lit),a
        ld hl,s_ic
        call rd_aux
        or a
        jr nz,sf_line
        ld hl,search_pat
        ld a,(pat_len)
        or a
        jr z,sf_line
        ld b,a
.pl:    ld a,(hl)
        inc hl
        push hl
        push bc
        ld hl,sf_mc
        ld bc,7
        cpir
        pop bc
        pop hl
        jr z,sf_line            ; a special character
        djnz .pl
        ld a,1
        ld (sf_lit),a
; a line (the cursor at its start)
sf_line:
        ld hl,(cur_line)
        ld de,(sub_end)
        or a
        sbc hl,de
        ret nc                  ; the last line: the old code
        call pk
        call sf_end             ; the whole line in the window?
        ret c
        ld a,(sf_amp)           ; with &: only lines shorter than 120
        or a
        jr z,.go
        call cur_pos
        ex de,hl
        ld hl,(sf_eol)
        or a
        sbc hl,de
        ld de,120
        or a
        sbc hl,de
        ret nc
.go:    ld hl,0
        ld (sf_ph),hl
        call cur_pos
        ld (sf_ls),hl
        ld (sf_cp),hl
        ld (sf_p),hl
        xor a
        ld (sf_nb),a
; look for a match from sf_p
sf_scan:
        ld a,(sf_any)           ; a known first character: skip to it
        or a
        jr nz,sf_try
        ld hl,(sf_eol)
        ld de,(sf_p)
        or a
        sbc hl,de               ; bytes to the line end
        jr z,sf_try             ; (at the end: $ may match)
        ld b,h
        ld c,l
        ex de,hl
        call sf_adr             ; HL = its address
        ld de,(sf_cb)
        ld a,e
        cp d
        jr nz,.fs
        cpir                    ; (one character: cpir)
        jr nz,sf_done
        dec hl
        jr .fe
.fs:    ld a,(hl)
        cp e
        jr z,.fe
        cp d
        jr z,.fe
        cpi
        jp pe,.fs
        jr sf_done              ; none in the line
.fe:    call sf_pos
        ld (sf_p),hl
sf_try: ld a,(sf_lit)
        or a
        jr z,.rx
        ld hl,(sf_eol)          ; a plain string: here
        ld de,(sf_p)
        or a
        sbc hl,de
        ld a,(pat_len)
        ld c,a
        ld b,0
        sbc hl,bc
        jr c,sf_next            ; (past the line end)
        ex de,hl
        call sf_adr
        ld de,search_pat
        ld b,c
.lc:    ld a,(de)
        cp (hl)
        jr nz,sf_next
        inc hl
        inc de
        djnz .lc
        ld b,0                  ; (C = the length)
        ld (m_len),bc
        jr sf_hit
.rx:    ld hl,(sf_p)
        ld (s_p),hl
        ld ix,rx_at             ; (help segment)
        call far3
        jr z,sf_hit
sf_next:
        ld hl,(sf_p)            ; one character on
        ld de,(sf_eol)
        or a
        sbc hl,de
        jr nc,sf_done
        add hl,de
        inc hl
        ld (sf_p),hl
        jp sf_scan
; the end of the line: the collected part goes in, then the next line
sf_done:
        call sf_flush
        ld hl,(cur_line)
        inc hl
        call goto_line
        jp sf_line

; a match at sf_p, m_len long
sf_hit: call sf_xlen            ; C = the replacement's length
        ld hl,(sf_p)
        ld de,(sf_cp)
        or a
        sbc hl,de               ; the text before it (since the last)
        ld a,h
        or a
        jr nz,.fl
        ld a,l
        add a,c
        jr c,.fl
        ld b,a
        ld a,(sf_nb)
        add a,b
        jr c,.fl
        cp SF_N
        jr c,.cp                ; it fits
.fl:    ld a,(sf_nb)            ; full: the part goes in first
        or a
        jr nz,.f2
        ld hl,(sf_cp)           ; (nothing collected and nothing to
        ld de,(sf_ls)           ; delete: the part starts at the match)
        or a
        sbc hl,de
        jr nz,.f2
        ld hl,(sf_p)
        or a
        sbc hl,de
        ld b,h
        ld c,l
        call move_right_n
        ld hl,(sf_p)
        ld (sf_ls),hl
        ld (sf_cp),hl
        jr sf_hit
.f2:    call sf_flush
        jr sf_hit
.cp:    ld a,l                  ; the text between: copied
        or a
        jr z,.rep
        ld c,a
        ld b,0
        ld hl,(sf_cp)
        call sf_adr
        call sf_cpy
.rep:   ld hl,sub_rep
        ld a,(rep_len)
        or a
        jr z,.over
        ld b,a
.r1:    ld a,(hl)
        cp 0x5C
        jr nz,.r2
        dec b
        jr z,.over
        inc hl
        ld a,(hl)
        jr .r3
.r2:    cp '&'
        jr nz,.r3
        push hl
        push bc
        ld hl,(sf_p)
        call sf_adr
        ld bc,(m_len)
        call sf_cpy
        pop bc
        pop hl
        jr .r6
.r3:    call sf_put
.r6:    inc hl
        djnz .r1
.over:  ld hl,(sf_p)            ; over the match
        ld de,(m_len)
        add hl,de
        ld (sf_cp),hl
        ld (sub_pe),hl
        ld hl,(sub_n)
        inc hl
        ld (sub_n),hl
        ld hl,(sf_ph)
        inc hl
        ld (sf_ph),hl
        ld hl,(cur_line)
        ld (sub_last),hl
        ld a,(sub_g)
        or a
        jp z,sf_done
        ld a,d                  ; an empty match: a character on
        or e
        jp z,sf_next
        ld hl,(sf_cp)
        ld (sf_p),hl
        jp sf_scan

; HL = a position from sf_ls on -> HL = its address (after the gap)
sf_adr: ld de,(sf_ls)
        or a
        sbc hl,de
        ld de,(ge)
        add hl,de
        ret
; HL = an address after the gap -> HL = its position
sf_pos: ld de,(ge)
        or a
        sbc hl,de
        ld de,(sf_ls)
        add hl,de
        ret
; sf_eol = the position of the LF.  CF = not in the window
sf_end: ld hl,(tend)
        ld de,(ge)
        or a
        sbc hl,de
        scf
        ret z
        ld b,h
        ld c,l
        ex de,hl
        ld a,LF
        cpir
        scf
        ret nz                  ; (the window ends first)
        dec hl
        ld de,(ge)
        or a
        sbc hl,de
        push hl
        call cur_pos
        pop de
        add hl,de
        ld (sf_eol),hl
        or a
        ret

; A -> sf_buf.  BC, DE, HL kept
sf_put: push hl
        push de
        ld e,a
        ld a,(sf_nb)
        ld l,a
        inc a
        ld (sf_nb),a
        ld h,0
        ld a,e
        ld de,sf_buf
        add hl,de
        ld (hl),a
        pop de
        pop hl
        ret
; BC (< 256) bytes from HL -> sf_buf
sf_cpy: ld a,b
        or c
        ret z
        push bc
        ld a,(sf_nb)
        ld e,a
        add a,c
        ld (sf_nb),a
        ld d,0
        push hl
        ld hl,sf_buf
        add hl,de
        ex de,hl
        pop hl
        pop bc
        ldir
        ret

; C = the length of the replacement for this match (& = m_len)
sf_xlen:
        ld hl,sub_rep
        ld a,(rep_len)
        ld c,0
        or a
        ret z
        ld b,a
.l:     ld a,(hl)
        inc hl
        cp 0x5C
        jr nz,.n
        dec b
        ret z
        inc hl
        jr .one
.n:     cp '&'
        jr nz,.one
        ld a,(m_len)
        add a,c
        ld c,a
        jr .nx
.one:   inc c
.nx:    djnz .l
        ret

; sf_ls..sf_cp is replaced by sf_buf (the cursor is at sf_ls); then
; sf_ls = sf_cp = the end of the new text, and sf_p, sf_eol move with
; the change.  The marks in the part keep their places, the ones after
; it move (adj_ins, adj_del).
sf_flush:
        ld hl,(sf_cp)
        ld de,(sf_ls)
        or a
        sbc hl,de
        ld (sf_ol),hl           ; the old length
        ld a,h
        or l
        jr nz,.do
        ld a,(sf_nb)
        or a
        ret z                   ; nothing to do
.do:    ld hl,marks             ; any mark in the part?
        ld b,NMARK
        xor a
        ld (sf_mkn),a
.k:     ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,d
        inc a
        jr z,.kx                ; no mark
        push hl
        ld hl,(sf_cp)
        dec hl
        or a
        sbc hl,de
        jr c,.kn                ; after it
        ld hl,(sf_ls)
        ex de,hl
        sbc hl,de
        jr c,.kn                ; before it
        ld a,1
        ld (sf_mkn),a
.kn:    pop hl
.kx:    djnz .k
        ld a,(sf_mkn)
        or a
        jr z,.ins
        ld hl,marks
        ld de,sf_mk
        ld bc,NMARK*2
        ldir
.ins:   ld a,(sf_nb)            ; the new text first (when it does not
        or a                    ; fit, the old one stays)
        jr z,.del
        ld c,a
        ld b,0
        ld a,(seg_x2)           ; ins_block reads it in page 3
        ld (ib_seg),a
        ld hl,sf_buf
        ld ix,ins_block
        call far_a
        ld a,(seg_aux)
        ld (ib_seg),a
        jp c,sf_full
.del:   ld bc,(sf_ol)
        ld a,b
        or c
        jr z,.mk
        ld ix,del_n
        call far_a
.mk:    ld a,(sf_mkn)
        or a
        jr z,.nw
        ld hl,sf_mk             ; the marks that were in the part: back
        ld de,marks
        ld b,NMARK
.m1:    ld c,(hl)
        inc hl
        ld a,(hl)
        inc hl
        push hl
        ld h,a
        ld l,c
        push de
        ld de,(sf_cp)
        or a
        sbc hl,de
        add hl,de
        jr nc,.m3               ; after the part: as adj made it
        ld de,(sf_ls)
        or a
        sbc hl,de
        add hl,de
        jr c,.m3                ; before it
        pop de
        ex de,hl
        ld (hl),e
        inc hl
        ld (hl),d
        dec hl
        ex de,hl
        jr .m2
.m3:    pop de
.m2:    inc de
        inc de
        pop hl
        djnz .m1
.nw:    call cur_pos            ; the end of the new text
        ld (marks+MK_DOT*2),hl
        ld de,(sf_cp)
        ld (sf_ls),hl
        ld (sf_cp),hl
        ld (sub_pe),hl
        or a
        sbc hl,de               ; new - old
        ex de,hl
        ld hl,(sf_p)
        add hl,de
        ld (sf_p),hl
        ld hl,(sf_eol)
        add hl,de
        ld (sf_eol),hl
        xor a
        ld (sf_nb),a
        ld h,a
        ld l,a
        ld (sf_ph),hl
        ret

; the text is full: the old text of the part stays, its matches are not
; counted, and the old code stops at once (on the last line, it finds
; nothing: hl_cb = LF)
sf_full:
        ld sp,(sf_sp)
        ld hl,(sub_n)
        ld de,(sf_ph)
        or a
        sbc hl,de
        ld (sub_n),hl
        ld hl,(sub_end)
        call goto_line
        xor a
        ld hl,hl_any
        call wr_aux
        ld a,LF
        ld hl,hl_cb
        call wr_aux
        inc hl
        jp wr_aux

; line_end in blocks (buf.asm): the cursor to the LF of its line or the
; end of the text.  Z and CF; BC, DE, HL kept
x2_le:  push bc
        push de
        push hl
        call .go
        pop hl
        pop de
        pop bc
        xor a
        scf
        ret
.go:    ld hl,(tend)
        ld de,(ge)
        or a
        sbc hl,de
        jr z,.edge              ; the end of the text or of the window
        ld b,h
        ld c,l
        ex de,hl
        ld a,LF
        cpir
        jr nz,.all
        dec hl                  ; the LF
        ld de,(ge)
        or a
        sbc hl,de
        jr z,.y
        ld b,h
        ld c,l
        jp move_right_n
.y:     ret
.all:   ld hl,(tend)            ; no LF in the window: all of it
        ld de,(ge)
        or a
        sbc hl,de
        ld b,h
        ld c,l
        call move_right_n
        jr .go
.edge:  call at_eof
        ret z
        call right1             ; (the window moves on)
        jr .go

; / ? n N on a big buffer (x_smatch): the next place of character D or E
; outside the window, read from its segments without moving the gap.
; (sk_p, sk_n, hl_cb of aux).  CF: HL = the place found; NC: HL = where
; the window (or the limit) begins
sk2_c:  dw 0
sk2_n:  dw 0
sk2_lit: db 0
x2_skf: xor a                   ; plain text, case counts: the whole
        ld (sk2_lit),a          ; pattern is compared here too
        ld a,(s_ic)
        or a
        jr nz,.l0
        ld hl,hl_lit
        call rd_aux
        ld (sk2_lit),a
.l0:    ld hl,hl_cb
        call sk2_w
        ld (sk2_c),de
        ld hl,sk_n
        call sk2_w
        push de
        ld hl,sk_p
        call sk2_w
        ex de,hl
        pop bc
.lp:    ld a,b
        or c
        jp z,.ret
        push hl
        call v_addrw
        pop hl
        jp nc,.ret              ; in the window: the normal scan goes on
        ld (sk2_n),bc
        push hl                 ; [pos]
        call v_addr
        ld de,(tbv)
        or a
        sbc hl,de               ; HL = V
        push hl
        call vm_fw              ; HL = bytes to the segment's end
        pop de
        call vm_min             ; BC = this run
        push bc                 ; [pos, run]
        ex de,hl
        call vm_p1              ; HL = it in page 1
        ld de,(sk2_c)
.sc:    ld a,b
        or c
        jr z,.none
        ld a,d
        cp e
        jr nz,.two
        cpir
        jr nz,.none
        dec hl
        inc bc                  ; HL = the place, BC = the rest from it
        jr .cand
.two:   ld a,(hl)
        cp d
        jr z,.cand
        cp e
        jr z,.cand
        cpi
        jp pe,.two
        jr .none
.cand:  ld a,(sk2_lit)
        or a
        jr z,.hit
        push hl
        push bc
        push de
        ld a,(pat_len)
        ld e,a
        ld d,0
        push hl
        ld h,b
        ld l,c
        or a
        sbc hl,de
        pop hl
        jr c,.hitp              ; past this run: match_at looks at it
        ld b,a
        ld de,search_pat
.cl:    ld a,(de)
        cp (hl)
        jr nz,.miss
        inc hl
        inc de
        djnz .cl
.hitp:  pop de
        pop bc
        pop hl
        jr .hit
.miss:  pop de
        pop bc
        pop hl
        cpi                     ; on after it
        jr .sc
.none:  pop bc                  ; run
        ld hl,(sk2_n)
        or a
        sbc hl,bc
        ex (sp),hl              ; [rest] HL = pos
        add hl,bc               ; the next run
        pop bc
        jp .lp
.hit:   pop hl                  ; run
        or a
        sbc hl,bc
        pop de
        add hl,de
        call win_map
        scf
        ret
.ret:   call win_map
        or a
        ret
; DE = the word at HL in aux
sk2_w:  call rd_aux
        ld e,a
        inc hl
        call rd_aux
        ld d,a
        ret
