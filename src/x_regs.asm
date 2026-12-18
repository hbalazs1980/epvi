; =====================================================================
;  aux code: registers.  "0 = last yank, "1 = last delete, "a-"z,
;  "_ = black hole.  "" (unnamed) = the register written last.  The
;  texts are packed one after the other in the yank segment
;  (YANK_B..heap_end); the one written moves to the end.
; =====================================================================
NREG    equ 29
R_BH    equ 28

; A = register key -> A = index, C = 1 for append (A-Z).  CF = none
reg_index:
        ld c,0
        cp '0'
        jr nz,.n1
        xor a
        ret
.n1:    cp '1'
        jr z,.del
        cp '-'
        jr nz,.n2
.del:   ld a,1
        or a
        ret
.n2:    cp '_'
        jr nz,.n3
        ld a,R_BH
        or a
        ret
.n3:    cp 'A'
        jr c,.no
        cp 'Z'+1
        jr nc,.lc
        inc c
        add a,0x20
.lc:    cp 'a'
        jr c,.no
        cp 'z'+1
        jr nc,.no
        sub 'a'-2
        or a
        ret
.no:    scf
        ret

; A = index -> HL = r_off entry, DE = r_len entry, BC = r_ln entry
reg_ptrs:
        ld e,a
        ld d,0
        ld hl,r_ln
        add hl,de
        ld b,h
        ld c,l
        ld hl,r_len
        add hl,de
        add hl,de
        push hl
        ld hl,r_off
        add hl,de
        add hl,de
        pop de
        ret

; take register A out of the heap (the rest moves down)
reg_drop:
        call reg_ptrs
        push de
        ld e,(hl)
        inc hl
        ld d,(hl)               ; DE = its start
        ex (sp),hl
        ld c,(hl)
        inc hl
        ld b,(hl)               ; BC = its length
        ld (hl),0
        dec hl
        ld (hl),0
        pop hl
        ld a,b
        or c
        ret z
        ld (rd_off),de
        ld (rd_len),bc
        ; move heap_end-(off+len) bytes from off+len down to off
        ex de,hl
        add hl,bc               ; HL = off+len
        push hl
        ex de,hl
        ld hl,(heap_end)
        or a
        sbc hl,de
        ld b,h
        ld c,l
        pop hl
        ld de,(rd_off)
        ld a,b
        or c
        call nz,yk_move
        ld hl,(heap_end)
        ld bc,(rd_len)
        or a
        sbc hl,bc
        ld (heap_end),hl
        ; registers after it start earlier now
        ld hl,r_off
        ld b,NREG
.lp:    ld e,(hl)
        inc hl
        ld d,(hl)
        push hl
        ld hl,(rd_off)
        or a
        sbc hl,de
        jr nc,.nx               ; at or before it
        ex de,hl
        ld de,(rd_len)
        or a
        sbc hl,de
        ex de,hl
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        inc hl
        push hl
.nx:    pop hl
        inc hl
        djnz .lp
        ret

; A = register, HL = text in the yank segment, BC = length: store it
; (macros).  CF = no room
reg_store:
        ld (rg_tgt),a
        ld (rs_len),bc
        ld (rs_src),hl
        call reg_drop
        call yk_free
        ld bc,(rs_len)
        scf
        sbc hl,bc
        ret c
        ld hl,(rs_src)
        ld de,(heap_end)
        ld a,b
        or c
        call nz,yk_move
        ld a,(rg_tgt)
        call reg_ptrs
        xor a
        ld (bc),a               ; characterwise
        push de
        ld de,(heap_end)
        ld (hl),e
        inc hl
        ld (hl),d
        ld hl,(rs_len)
        add hl,de
        ld (heap_end),hl
        pop hl
        ld de,(rs_len)
        ld (hl),e
        inc hl
        ld (hl),d
        or a
        ret

; yank_range: BC = length.  The target register goes to the end of the
; heap, yk_dst = where the new text goes.  CF = no room (BC+1 bytes)
x_rg_begin:
        push bc
        ld a,(reg_sel)
        or a
        jr z,.dflt
        call reg_index
        jr nc,.got
.dflt:  ld c,0
        ld a,(op_key)
        cp 'y'
        ld a,0                  ; "0 yank
        jr z,.got
        inc a                   ; "1 delete
.got:   ld (rg_tgt),a
        ld a,c
        ld (rg_app),a
        or a
        jr z,.new
        ; append: copy the old text to the end, then drop the old place
        ld a,(rg_tgt)
        call reg_ptrs
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ex de,hl
        ld c,(hl)
        inc hl
        ld b,(hl)
        ld (rg_old),bc
        ex de,hl                ; HL = old start
        push hl
        call yk_free
        ld de,(rg_old)
        or a
        sbc hl,de
        pop hl
        jr c,.full
        ld de,(heap_end)
        ld a,b
        or c
        call nz,yk_move
        ld hl,(heap_end)        ; the copy is part of the heap now
        ld de,(rg_old)
        add hl,de
        ld (heap_end),hl
        ld a,(rg_tgt)
        call reg_drop           ; the old place goes, the copy moves down
        ld hl,(heap_end)
        ld (yk_dst),hl
        ld de,(rg_old)
        or a
        sbc hl,de
        ld (rg_start),hl
        jr .room
.new:   ld a,(rg_tgt)
        call reg_drop
        ld hl,0
        ld (rg_old),hl
        ld hl,(heap_end)
        ld (rg_start),hl
        ld (yk_dst),hl
.room:  call yk_free
        pop bc
        scf
        sbc hl,bc               ; room for BC + LF?
        ret
.full:  pop bc
        scf
        ret
; HL = free bytes in the heap
yk_free:
        ld hl,YANK_E
        ld de,(heap_end)
        or a
        sbc hl,de
        ret

; yank_range done: yank_len bytes at yk_dst, yank_line
x_rg_end:
        ld a,(rg_tgt)
        call reg_ptrs
        push bc
        push de
        ld de,(rg_start)
        ld (hl),e
        inc hl
        ld (hl),d
        ld hl,(yank_len)
        ld de,(rg_old)
        add hl,de
        ex de,hl
        pop hl
        ld (hl),e
        inc hl
        ld (hl),d
        ld hl,(rg_start)
        add hl,de
        ld (heap_end),hl
        pop hl                  ; line flag (kept on append)
        ld a,(rg_app)
        or a
        ld a,(yank_line)
        jr z,.l
        or (hl)
.l:     ld (hl),a
        ld a,(rg_tgt)
        cp R_BH
        jr nz,.u
        jp reg_drop             ; black hole: gone again
.u:     ld (unn),a
        ret

; p P Ctrl-R :pu: the selected register (or "") -> yank_len,
; yank_line, yk_src
x_rg_get:
        ld a,(reg_sel)
        or a
        jr z,.unn
        cp '"'
        jr z,.unn
        call reg_index
        jr nc,.got
.unn:   ld a,(unn)
.got:   call reg_ptrs
        ld a,(bc)
        ld (yank_line),a
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld (yk_src),hl
        ex de,hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld (yank_len),de
        ret

; :y x  :d x  :pu x  - a register name as the argument
ex_regarg:
        ld hl,(ex_arg)
        ld a,(hl)
        call reg_index
        ret c
        ld a,(hl)
        ld (reg_sel),a
        ret

; :reg / :di - the registers
x_regs: xor a
        ld (hrow),a
        ld a,'"'
        ld (rl_key),a
        ld a,(unn)
        call rl_row
        xor a
.lp:    ld (rl_i),a
        call rl_key_of
        ld (rl_key),a
        ld a,(rl_i)
        call reg_ptrs
        ex de,hl
        ld a,(hl)
        inc hl
        or (hl)
        ld a,(rl_i)
        call nz,rl_row
        ld a,(rl_i)
        inc a
        cp R_BH
        jr c,.lp
        jp x_ls_end
; A = index -> its name
rl_key_of:
        cp 2
        jr nc,.l
        add a,'0'
        ret
.l:     add a,'a'-2
        ret
; one row: "x  text (^J for LF), A = index
rl_row: push af
        call blank_lb
        ld a,'"'
        ld (linebuf+1),a
        ld a,(rl_key)
        ld (linebuf+2),a
        pop af
        call reg_ptrs
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a                  ; HL = start
        ex de,hl
        ld c,(hl)
        inc hl
        ld b,(hl)               ; BC = length
        ex de,hl
        ld a,b                  ; at most 70 bytes
        or a
        jr nz,.cut
        ld a,c
        cp 70
        jr c,.n
.cut:   ld bc,70
.n:     ld a,b
        or c
        jr z,.e
        push bc
        ld de,iobuf
        call yk_move
        pop bc
        ld hl,iobuf
        ld de,linebuf+5
.c:     ld a,(hl)
        inc hl
        cp ' '
        jr nc,.p
        push af                 ; control: ^ + letter
        ld a,'^'
        ld (de),a
        inc de
        pop af
        add a,'@'
.p:     ld (de),a
        inc de
        ld a,e
        cp low (linebuf+COLS-1)
        jr nc,.e
        dec bc
        ld a,b
        or c
        jr nz,.c
.e:     ld a,(hrow)
        push af
        call blit_row
        pop af
        inc a
        ld (hrow),a
        cp TROWS
        call nc,ls_more
        ret
