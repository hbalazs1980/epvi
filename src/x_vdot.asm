; ---------------------------------------------------------------------
; . after a Visual operator (as vim): the same amount of text again.
; V: the same number of lines; v in one line: the same number of
; characters; v over lines: the same number of lines, to the same column
; of the last one.  At vis_exit the size is noted; at the start of the
; next command, if the operator was a change (DOT_B is new), DOT_B
; becomes  v/V [N-1 j] [C-1 l | C |]  + the operator keys.
; (Not for blocks and big buffers: there the keys are replayed.)

; from vis_exit (after vis_range; BC DE kept)
xv_exit:
        push bc
        push de
        call .go
        pop de
        pop bc
        ret
.go:    xor a
        ld (xv_m),a
        ld hl,dot_on            ; (only while a change is recorded)
        call rd_aux
        or a
        ret z
        ld a,(vbig)
        or a
        ret nz
        ld hl,vis
        call rd_aux
        cp 3
        ret nc
        ld (xv_k),a
        ld hl,dot_len
        call rd_aux
        ld (xv_dl),a
        call xv_ck
        ld (xv_c),hl
        ; the selection is on one side of the gap: count its LFs
        ld hl,(op_end)
        ld de,(op_start)
        or a
        sbc hl,de
        ld (xv_n1),hl           ; (op_end - op_start)
        ld b,h
        ld c,l
        ex de,hl
        call xv_phys            ; HL = the first byte
        ld de,0                 ; DE = LFs
        ld (xv_ls),bc           ; (bytes left after the last LF)
        ld a,b
        or c
        jr z,.cn
.lp:    ld a,LF
        cpir
        jr nz,.cn
        inc de
        ld (xv_ls),bc
        ld a,b
        or c
        jr nz,.lp
.cn:    ld (xv_nl),de
        ld hl,(xv_ls)           ; op_end's byte in its line (lines > 1)
        ld (xv_col),hl
        ld hl,(op_end)          ; ends on the LF ($): to the line end
        call char_at
        sub LF
        ld (xv_eol),a
        ld a,1
        ld (xv_m),a
        ret

; logical HL (not past the cursor's side) -> its address
xv_phys:
        push de
        push hl
        call cur_pos
        ex de,hl
        pop hl
        or a
        sbc hl,de
        jr c,.bef
        ld de,(ge)
        add hl,de
        pop de
        ret
.bef:   add hl,de
        ld de,(tbv)
        add hl,de
        pop de
        ret

; HL = a checksum of DOT_B (with its length)
xv_ck:  ld hl,dot_blen
        call rd_aux
        ld b,a
        ld c,a
        ld de,DOT_B
        ld l,a
        ld h,0
        or a
        ret z
.l:     ex de,hl
        call yk_rd
        ex de,hl
        inc de
        add a,l
        ld l,a
        ld a,h
        rlca
        xor l
        ld h,a
        djnz .l
        ret

; at the start of a normal command (from fd_pre; BC DE kept)
xv_pre: push bc
        push de
        push af
        call .go
        pop af
        ld ix,tr_key            ; (ENTER in the file tree, K: second
        call fx2                ; X segment)
        pop de
        pop bc
        ret
.go:    ld a,(xv_m)
        or a
        ret z
        call xv_ck
        ld de,(xv_c)
        or a
        sbc hl,de
        ret z                   ; DOT_B not new (yet): wait
        xor a
        ld (xv_m),a
        ld hl,DOT_B
        call yk_rd
        ld c,a
        ld a,(xv_k)
        cp 2
        ld a,'V'
        jr z,.k
        ld a,'v'
.k:     cp c
        ret nz                  ; (begun another way: gv ...)
        ld de,xv_buf
        ld (de),a
        inc de
        ld hl,(xv_nl)
        ld a,h
        or l
        jr z,.one
        call xv_num             ; N-1 j
        ld a,'j'
        ld (de),a
        inc de
        ld a,(xv_k)
        cp 2
        jr z,.ops
        ld a,(xv_eol)
        or a
        jr z,.dl
.col:   ld hl,(xv_col)          ; v: the column of the last line
        inc hl
        call xv_num
        ld a,'|'
        jr .put
.one:   ld a,(xv_k)
        cp 2
        jr z,.ops
        ld a,(xv_eol)
        or a
        jr nz,.n1
.dl:    ld a,'$'
        jr .put
.n1:    ld hl,(xv_n1)           ; v in a line: C-1 l
        ld a,h
        or l
        jr z,.ops
        call xv_num
        ld a,'l'
.put:   ld (de),a
        inc de
.ops:   ld a,(xv_dl)            ; the operator's keys
        dec a
        ld c,a
        cp 2
        jr c,.cp
        ld l,a                  ; r x: from the r (not after f F t T)
        ld h,high DOT_B
        dec l
        call yk_rd
        cp 'r'
        jr nz,.cp
        dec l
        call yk_rd
        call xv_ft
        jr z,.cp
        dec c
.cp:    ld hl,dot_blen
        call rd_aux
        sub c
        jr c,.no
        jr z,.no
        cp 240
        jr nc,.no               ; (too long)
        ld b,a                  ; B = keys to copy from DOT_B + C
        ld l,c
        ld h,high DOT_B
.c:     call yk_rd
        ld (de),a
        inc de
        inc l
        djnz .c
        ex de,hl                ; the new DOT_B
        ld de,xv_buf
        or a
        sbc hl,de
        ld a,l
        ld hl,dot_blen
        call wr_aux
        ld b,a
        ld hl,DOT_B
        ld de,xv_buf
.w:     ld a,(de)
        call yk_wr
        inc de
        inc l
        djnz .w
        xor a                   ; (no count of its own)
        ld hl,dot_cnt
        call wr_aux
        inc hl
        jp wr_aux
.no:    ret
xv_ft:  cp 'f'
        ret z
        cp 'F'
        ret z
        cp 't'
        ret z
        cp 'T'
        ret
; HL -> decimal at DE (DE moves on)
xv_num  equ xb_d16

xv_m:   db 0                    ; a size noted
xv_k:   db 0                    ; 1 v, 2 V
xv_dl:  db 0                    ; DOT_T keys at vis_exit (the operator last)
xv_c:   dw 0                    ; DOT_B's checksum then
xv_n1:  dw 0                    ; op_end - op_start
xv_nl:  dw 0                    ; LFs in the selection
xv_ls:  dw 0
xv_col: dw 0
xv_eol: db 0                    ; 0: the selection ends on a LF
xv_buf: ds 256
