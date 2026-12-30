; =====================================================================
;  big buffers: the text in 3-4 segments (up to ~63 KB).
;  The text lives in a "virtual" space V = 0 .. vbig*16K: text [0,vgs),
;  gap [vgs,vge), text [vge,vend), free [vend,cap), cap = vbig*16K-256
;  (the header is at the end of the last segment).  Pages 1-2 show the
;  window of segments wseg, wseg+1; gs, ge, tend are CPU addresses in
;  it, tbv = the CPU address of V 0 (mod 64K), tendv = that of vend.
;  The gap is kept <= 4K and wseg = clamp((vgs-6K)/16K), so at least
;  6K of text is mapped on both sides of the cursor.
;  For a 1-2 segment buffer vbig = 0, tbv = TB and tendv = tend.
; =====================================================================

; buf_layout's end (aux): a 1-2 segment buffer
lay_fin:
        ld hl,(seg_t)           ; (the piece readers use vsegs too)
        ld (vsegs),hl
        xor a
        ld (vbig),a
        ld (wseg),a
        ld hl,TB
        ld (tbv),hl
        ld hl,(tend)
        ld (tendv),hl
        ret

; map the window segments into pages 1-2 (seg_t).  A changed
win_map:
        push hl
        push de
        ld a,(wseg)
        ld e,a
        ld d,0
        ld hl,vsegs
        add hl,de
        ld a,(hl)
        ld (seg_t),a
        out (0xB1),a
        inc hl
        ld a,(hl)
        ld (seg_t+1),a
        out (0xB2),a
        pop de
        pop hl
        ret

; tend = tendv, or the window end when the text goes on after it
win_tend:
        push hl
        push de
        ld hl,(tendv)
        ld de,(tbv)
        or a
        sbc hl,de               ; vend
        ld a,(wseg)
        rrca
        rrca
        ld d,a
        ld e,0                  ; DE = window start (V)
        or a
        sbc hl,de
        ld de,0x8000
        or a
        sbc hl,de
        ld hl,(tendv)
        jr c,.s
        ld hl,0xC000
.s:     ld (tend),hl
        pop de
        pop hl
        ret

; A = the window the cursor wants.  HL, DE changed
win_want:
        ld hl,(gs)
        ld de,(tbv)
        or a
        sbc hl,de               ; vgs
        ld de,-0x1800
        add hl,de
        jr nc,.z                ; vgs < 6K
        ld a,h
        rlca
        rlca
        and 3
        ld e,a
        ld a,(vbig)
        sub 2
        cp e
        ret c
        ld a,e
        ret
.z:     xor a
        ret

; big buffer: the window follows the cursor.  All registers kept
win_fix:
        push af
        ld a,(vbig)
        or a
        jr z,.r
        push hl
        push de
        call win_want
        ld hl,wseg
        cp (hl)
        call nz,win_set
        pop de
        pop hl
.r:     pop af
        ret

; A = the new window: the CPU addresses move, the segments are mapped
win_set:
        push bc
        ld hl,wseg
        ld b,(hl)
        ld (hl),a
        ld c,a
        ld a,b
        sub c
        and 3
        rrca
        rrca
        ld d,a
        ld e,0                  ; DE = (old - new) * 16K
        ld hl,(gs)
        add hl,de
        ld (gs),hl
        ld hl,(ge)
        add hl,de
        ld (ge),hl
        ld hl,(tbv)
        add hl,de
        ld (tbv),hl
        ld hl,(tendv)
        add hl,de
        ld (tendv),hl
        call win_map
        call win_tend
        pop bc
        ret

; HL = position -> HL = its CPU address (mod 64K; not checked).
; BC, DE kept
v_addr: push de
        push hl
        call cur_pos
        ex de,hl
        pop hl
        or a
        sbc hl,de               ; position - cursor
        jr c,.b
        ld de,(ge)
        add hl,de
        pop de
        ret
.b:     ld de,(gs)
        add hl,de
        pop de
        ret
; the same, CF = not in the window (pages 1-2)
v_addrw:
        call v_addr
        ld a,h
        sub 0x40
        cp 0x80
        ccf
        ret

; HL = CPU address in the window (text) -> HL = logical position
a_logi: push de
        push hl
        ld de,(gs)
        or a
        sbc hl,de
        pop hl
        jr c,.b
        jr z,.b
        ld de,(ge)
        or a
        sbc hl,de
        ld de,(gs)
        add hl,de
.b:     ld de,(tbv)
        or a
        sbc hl,de
        pop de
        ret

; HL = position (search): a big buffer moves the gap there when it is
; outside the window or near its edge (the search puts the cursor back)
srch_win:                       ; (x_smatch, sk_bw: s_p)
pos_win:
        ld hl,(s_p)
        ld a,(vbig)
        or a
        ret z
        push hl
        call v_addr
        ld a,h
        pop hl
        sub 0x44
        cp 0x78
        ret c                   ; well inside
        add a,4
        cp 0x80
        jr nc,.go               ; outside
        cp 4
        jr nc,.hi
        ld a,(wseg)             ; near the start of the window
        or a
        ret z
        jr .go
.hi:    ld a,(vbig)
        sub 2
        ld b,a
        ld a,(wseg)
        cp b
        ret z                   ; (the end of the text)
.go:    push hl
        call buf_len
        pop de
        or a
        sbc hl,de
        ret c
        ret z
        ex de,hl
        jp goto_pos

; ---------------------------------------------------------------------
; copy between virtual addresses (pages 1-2 are used, the window is
; mapped again at the end)

; A = the segment of V address HL
vm_seg: push hl
        ld a,h
        rlca
        rlca
        and 3
        add a,low vsegs
        ld l,a
        ld a,high vsegs
        adc a,0
        ld h,a
        ld a,(hl)
        pop hl
        ret
; BC = min(BC, HL)
vm_min: push hl
        or a
        sbc hl,bc
        pop hl
        ret nc
        ld b,h
        ld c,l
        ret
; HL = V address -> HL = bytes from it to its segment's end
vm_fw:  ld a,h
        and 0x3F
        ld h,a
        xor a
        sub l
        ld l,a
        ld a,0x40
        sbc a,h
        ld h,a
        ret
; HL = V -> HL = CPU address in page 1 (A = segment, mapped)
vm_p1:  call vm_seg
        out (0xB1),a
        ld a,h
        and 0x3F
        or 0x40
        ld h,a
        ret
; HL = V -> DE = CPU address in page 2 (mapped)
vm_p2:  call vm_seg
        out (0xB2),a
        ld a,h
        and 0x3F
        or 0x80
        ld d,a
        ld e,l
        ret

; BC bytes from V HL to V DE, forwards (DE < HL)
vmove_dn:
        ld (vm_s),hl
        ld (vm_d),de
.lp:    ld a,b
        or c
        jp z,win_map
        ld (vm_n),bc
        call pk                 ; (keys: page 2 is mapped again below)
        ld hl,0x800
        call vm_min
        ld hl,(vm_s)
        call vm_fw
        call vm_min
        ld hl,(vm_d)
        call vm_fw
        call vm_min
        ld hl,(vm_d)
        call vm_p2
        ld hl,(vm_s)
        call vm_p1
        push bc
        ldir
        pop bc
        ld hl,(vm_s)
        add hl,bc
        ld (vm_s),hl
        ld hl,(vm_d)
        add hl,bc
        ld (vm_d),hl
        ld hl,(vm_n)
        or a
        sbc hl,bc
        ld b,h
        ld c,l
        jr .lp

; BC bytes ending at V HL to end at V DE, backwards (DE > HL)
vmove_up:
        ld (vm_s),hl
        ld (vm_d),de
.lp:    ld a,b
        or c
        jp z,win_map
        ld (vm_n),bc
        call pk
        ld hl,0x800
        call vm_min
        ld hl,(vm_s)
        dec hl
        ld a,h
        and 0x3F
        ld h,a
        inc hl
        call vm_min
        ld hl,(vm_d)
        dec hl
        ld a,h
        and 0x3F
        ld h,a
        inc hl
        call vm_min
        ld hl,(vm_d)
        dec hl
        call vm_p2
        ld hl,(vm_s)
        dec hl
        call vm_p1
        push bc
        lddr
        pop bc
        ld hl,(vm_s)
        or a
        sbc hl,bc
        ld (vm_s),hl
        ld hl,(vm_d)
        or a
        sbc hl,bc
        ld (vm_d),hl
        ld hl,(vm_n)
        or a
        sbc hl,bc
        ld b,h
        ld c,l
        jr .lp

; HL = vge, DE = vend (V), BC = vend - vge
v_after:
        ld de,(tbv)
        ld hl,(ge)
        or a
        sbc hl,de
        push hl                 ; vge
        ld hl,(tendv)
        or a
        sbc hl,de               ; vend
        pop de
        push hl
        or a
        sbc hl,de
        ld b,h
        ld c,l
        pop hl
        ex de,hl
        ret

; ---------------------------------------------------------------------
; the gap is full (ins_char, fins) or too small (ins_block): make room.
; A, BC, DE, HL kept.  CF = no room
grow:   push hl
        push de
        push bc
        push af
        ld a,(vbig)
        or a
        jr nz,.open
        ld a,(seg_t+1)
        inc a
        jr nz,.big
        call x_grow             ; 1 segment -> 2
        jr .e
.big:   call to_big             ; 2 segments -> 3
        jr c,.e
.open:  call gap_open
.e:     pop bc                  ; (B = A)
        ld a,b
        pop bc
        pop de
        pop hl
        ret

; a 2 segment buffer (the undo log in its own segment) gets a third
; one.  CF = not possible
to_big: ld a,(useg)
        or a
        scf
        ret z
        ld a,(pool_n)
        or a
        scf
        ret z
        call pool_take
        ld (vsegs+2),a
        ld hl,(seg_t)
        ld (vsegs),hl
        ld a,3
        ld (vbig),a
        xor a
        ld (wseg),a
        ld hl,TB
        ld (tbv),hl
        ld hl,0xBF00
        ld (tendv),hl
        ld (tend),hl
        ld (hdr),hl
        call big_sync
        call gap_chk            ; a gap over 4K: smaller
        or a
        ret

; bt_s = the last two segments, bt_x = the others (for freeing)
big_sync:
        ld a,(cur_buf)
        add a,a
        ld e,a
        ld d,0
        ld hl,bt_s
        add hl,de
        push hl
        ld hl,bt_x
        add hl,de
        ex de,hl
        ld hl,vsegs
        ld a,(hl)
        ld (de),a
        inc de
        inc hl
        ld a,(vbig)
        cp 4
        ld a,0
        jr nz,.x
        ld a,(hl)
        inc hl
.x:     ld (de),a
        pop de
        ldi
        ldi
        ret

; big buffer: the gap becomes 4K (the text after it moves up; another
; segment if needed).  CF = full
gap_open:
        ld hl,(g_need)          ; the gap wanted: max(4K, need + 2K)
        ld de,0x800
        add hl,de
        ld a,h
        cp 0x10
        jr nc,.t
        ld hl,0x1000
.t:     push hl
        ld hl,(ge)
        ld de,(gs)
        or a
        sbc hl,de
        ex de,hl                ; DE = gap
        pop hl
        or a
        sbc hl,de
        jr c,.big
        jr z,.big
        ld (vm_k),hl
.room:  ld a,(vbig)
        rrca
        rrca
        and 0xC0
        dec a
        ld h,a
        ld l,0                  ; HL = cap
        push hl
        call v_after            ; DE = vend
        pop hl
        or a
        sbc hl,de               ; HL = free
        ld de,(vm_k)
        push hl
        or a
        sbc hl,de
        pop hl
        jr nc,.go
        ld a,(vbig)             ; another segment?
        cp 4
        jr nc,.part
        ld a,(pool_n)
        or a
        jr z,.part
        call pool_take
        ld hl,vbig
        ld e,(hl)
        inc (hl)
        ld d,0
        ld hl,vsegs
        add hl,de
        ld (hl),a
        call big_sync
        jr .room
.part:  ld (vm_k),hl            ; what is left: enough?
        ld de,(ge)
        add hl,de
        ld de,(gs)
        or a
        sbc hl,de               ; gap + free
        ld de,(g_need)
        ld a,d
        or e
        jr nz,.pn
        inc de
.pn:    or a
        sbc hl,de
        ret c                   ; (CF: full)
        ld hl,(vm_k)            ; open what is left
        ld a,h
        or l
        jr nz,.go
.big:   or a                    ; (already big enough)
        ret
.go:    call v_after            ; HL = vge, DE = vend, BC = length
        ex de,hl                ; HL = source end
        push hl
        ld de,(vm_k)
        add hl,de
        ex de,hl                ; DE = destination end
        pop hl
        call vmove_up
        ld de,(vm_k)
        ld hl,(ge)
        add hl,de
        ld (ge),hl
        ld hl,(tendv)
        add hl,de
        ld (tendv),hl
        call win_tend
        call win_fix
        or a
        ret

; big buffer: a gap over 4K becomes 2K.  All registers kept
gap_chk:
        push af
        ld a,(vbig)
        or a
        jr z,.r
        push hl
        push de
        push bc
        ld hl,(ge)
        ld de,(gs)
        or a
        sbc hl,de
        ld de,0x1001
        or a
        sbc hl,de
        call nc,gap_cmp
        pop bc
        pop de
        pop hl
.r:     pop af
        ret
gap_cmp:
        ld hl,(ge)
        ld de,(gs)
        or a
        sbc hl,de
        ld de,0x800
        or a
        sbc hl,de
        ld (vm_k),hl            ; K = gap - 2K
        call v_after            ; HL = vge, BC = length
        push hl
        ld de,(vm_k)
        or a
        sbc hl,de
        ex de,hl                ; DE = vge - K
        pop hl
        call vmove_dn
        ld de,(vm_k)
        ld hl,(ge)
        or a
        sbc hl,de
        ld (ge),hl
        ld hl,(tendv)
        or a
        sbc hl,de
        ld (tendv),hl
        call win_tend
        jp win_fix

; buf_clear: a big buffer goes back to 2 segments (the others are freed)
big_drop:
        ld hl,vsegs+2
        ld a,(vbig)
        sub 2
        ld b,a
.f:     ld a,(hl)
        inc hl
        push hl
        push bc
        call pool_put
        pop bc
        pop hl
        djnz .f
        ld a,(cur_buf)
        call btx_ptr
        ld (hl),0
        inc hl
        ld (hl),0
        ld hl,(vsegs)
        ld (seg_t),hl
        call bt_sync
        jp buf_layout           ; (vbig = 0)

; A = slot -> HL = its bt_x entry
btx_ptr:
        add a,a
        ld e,a
        ld d,0
        ld hl,bt_x
        add hl,de
        ret
; buf_free: A = slot, its extra segments back to the pool.  A kept
btx_free:
        push af
        call btx_ptr
        ld b,2
.lp:    ld a,(hl)
        ld (hl),0
        or a
        call nz,pool_put
        inc hl
        djnz .lp
        pop af
        ret

; buf_save: the header is at the end of the last segment (window
; vbig-2) while it is copied
big_save:
        ld a,(vbig)
        or a
        ret z
        sub 2
        jp win_set

; ---------------------------------------------------------------------
; primitives for big buffers

; move the gap right over BC (> 0) characters, window by window
mrn_big:
.lp:    ld (mv_n),bc
        ld a,b
        or c
        ret z
        ld hl,(tend)
        ld de,(ge)
        or a
        sbc hl,de               ; mapped after the gap
        ret z
        call max4k
        ex de,hl
        ld hl,(mv_n)
        or a
        sbc hl,de
        jr nc,.part
        ld hl,0                 ; all of it
        jr .go
.part:  ld b,d
        ld c,e
.go:    ld (mv_n),hl
        call mrn1
        call win_fix
        ld bc,(mv_n)
        jr .lp

; move the gap left over BC (> 0) characters
mln_big:
.lp:    ld (mv_n),bc
        ld a,b
        or c
        ret z
        ld hl,(gs)
        ld de,0x4000
        or a
        sbc hl,de               ; mapped before the gap
        ret z
        call max4k
        ex de,hl
        ld hl,(mv_n)
        or a
        sbc hl,de
        jr nc,.part
        ld hl,0
        jr .go
.part:  ld b,d
        ld c,e
.go:    ld (mv_n),hl
        call mln1
        call win_fix
        ld bc,(mv_n)
        jr .lp

; HL = min(HL, 4K)
max4k:  ld a,h
        cp 0x10
        ret c
        ld hl,0x1000
        ret

; move the gap over BC (> 0) characters with DE LFs in them (counted)
mrn_nc: ld hl,(cur_line)
        add hl,de
        ld (cur_line),hl
        call pk
        ld hl,(ge)
        ld de,(gs)
        ldir
        ld (ge),hl
        ld (gs),de
        jp win_fix
mln_nc: ld hl,(cur_line)
        or a
        sbc hl,de
        ld (cur_line),hl
        call pk
        ld hl,(gs)
        dec hl
        ld de,(ge)
        dec de
        lddr
        inc hl
        ld (gs),hl
        inc de
        ld (ge),de
        jp win_fix

; goto_line for big buffers (gl_t = the line, clamped): 4K at a time
gl_big:
.lp:    ld hl,(gl_t)
        ld de,(cur_line)
        or a
        sbc hl,de
        jp z,line_start
        jr c,.up
        ld (gl_n),hl            ; LFs to pass
        ex de,hl
        ld hl,(tend)
        ld bc,(ge)
        or a
        sbc hl,bc
        ret z
        call max4k
        ld (gl_c),hl            ; bytes looked at
        ld b,h
        ld c,l
        ld hl,(ge)
.dn:    ld a,LF
        cpir
        jr nz,.dall
        dec de
        ld a,d
        or e
        jr z,.dfnd
        ld a,b
        or c
        jr nz,.dn
.dall:  ld hl,(gl_n)            ; DE = LFs not found
        or a
        sbc hl,de
        ex de,hl                ; DE = LFs passed
        ld bc,(gl_c)
        call mrn_nc
        jr .lp
.dfnd:  ld de,(ge)              ; after the LF: the line start
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ld de,(gl_n)
        jp mrn_nc
.up:    ld hl,(cur_line)
        ld de,(gl_t)
        or a
        sbc hl,de
        inc hl
        ld (gl_n),hl            ; LFs to pass (the last one stays)
        ex de,hl
        ld hl,(gs)
        ld bc,0x4000
        or a
        sbc hl,bc
        jr z,.top
        call max4k
        ld (gl_c),hl
        ld b,h
        ld c,l
        ld hl,(gs)
        dec hl
.ul:    ld a,LF
        cpdr
        jr nz,.uall
        dec de
        ld a,d
        or e
        jr z,.ufnd
        ld a,b
        or c
        jr nz,.ul
.uall:  ld hl,(gl_n)
        or a
        sbc hl,de
        ex de,hl                ; DE = LFs passed
        ld bc,(gl_c)
        call mln_nc
        jp .lp
.ufnd:  inc hl
        inc hl                  ; after the LF
        ex de,hl
        ld hl,(gs)
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ld de,(gl_n)
        dec de                  ; (that LF is not passed)
        ld a,b
        or c
        jp nz,mln_nc
        ret
.top:   ld a,(wseg)             ; nothing mapped before: the text start
        or a
        ret z
        call win_fix
        jp .lp

; del_blk for big buffers: in one go (the reads go through page 1),
; then the gap is made small
db_big: call db1
        jp gap_chk

; ---------------------------------------------------------------------
; text access by pieces through page 1 (big buffers)

; next piece of V vp_v (vp_n left): HL = its address in page 1 (mapped),
; BC = its length, NZ; Z = nothing left.  DE kept
vpiece: ld bc,(vp_n)
        ld a,b
        or c
        ret z
        call pk                 ; (keys: 4K pieces)
        ld hl,0x1000
        call vm_min
        ld hl,(vp_v)
        call vm_fw
        call vm_min
        ld hl,(vp_n)
        or a
        sbc hl,bc
        ld (vp_n),hl
        ld hl,(vp_v)
        push hl
        add hl,bc
        ld (vp_v),hl
        pop hl
        jp vm_p1                ; (NZ)
; HL = CPU address of text, BC = length -> vp_v, vp_n
vp_set: ld (vp_n),bc
        push de
        ld de,(tbv)
        or a
        sbc hl,de
        pop de
        ld (vp_v),hl
        ret

; BC bytes from HL (page 0 / page 3) to the text at DE (CPU address);
; DE -> after them
t_copy: ld a,(vbig)
        or a
        jr nz,.b
        ldir
        ret
.b:     push bc
        push hl
        ex de,hl
        call vp_set
        pop de                  ; DE = source
.l:     call vpiece
        jr z,.e
        ex de,hl
        ldir
        ex de,hl
        jr .l
.e:     call win_map
        pop bc
        ld hl,(vp_v)
        ld de,(tbv)
        add hl,de
        ex de,hl
        ret

; DE = the LFs in BC bytes of text at HL (CPU address).  BC kept
t_cntlf:
        push bc
        ld a,(vbig)
        or a
        jr nz,.b
        call count_lf
        pop bc
        ret
.b:     call vp_set
        ld de,0
.l:     call vpiece
        jr z,.e
.c:     ld a,LF
        cpir
        jr nz,.l
        inc de
        ld a,b
        or c
        jr nz,.c
        jr .l
.e:     call win_map
        pop bc
        ret

; BC bytes of text at HL (CPU address) to DE (the undo log, page 3);
; DE -> after them.  BC kept
t_tolog:
        push bc
        ld a,(vbig)
        or a
        jr nz,.b
        ldir
        pop bc
        ret
.b:     call vp_set
.l:     call vpiece
        jr z,.e
        ldir
        jr .l
.e:     call win_map
        pop bc
        ret

; yank: copy BC (> 0) bytes of text from the cursor to DE (the register
; heap); the cursor stays
yk_text:
        ld a,(vbig)
        or a
        jr nz,.big
        ld hl,(ge)
        jp yk_move
.big:   ld (yt_d),de
        ld (yt_n),bc
        call cur_pos
        ld (yt_p),hl
.lp:    ld hl,(tend)
        ld de,(ge)
        or a
        sbc hl,de
        ld bc,(yt_n)
        call vm_min             ; BC = this piece
        ld hl,(ge)
        ld de,(yt_d)
        push bc
        call yk_move
        ld (yt_d),de
        pop bc
        ld hl,(yt_n)
        or a
        sbc hl,bc
        ld (yt_n),hl
        jr z,.e
        call mrn_big
        jr .lp
.e:     ld hl,(yt_p)
        jp goto_pos

; :t / :co for big buffers: copy tm_s..tm_e (positions) to the cursor
; in 256 byte pieces through iobuf.  CF = no room
tm_big: ld hl,(tm_e)             ; no room for all of it: nothing
        ld de,(tm_s)            ; (no half copy)
        or a
        sbc hl,de
        ex de,hl
        call buf_len
        add hl,de
        ret c
        inc h
        scf
        ret z                   ; (0xFF00 and more)
        call cur_pos
        ld (tb_d),hl
        ld hl,0
        ld (tb_i),hl
        ld hl,(tm_s)
        ld (tb_x),hl
.lp:    ld hl,(tm_e)
        ld de,(tb_x)
        or a
        sbc hl,de               ; left
        ret z
        ld bc,IOBUF_N
        call vm_min
        ld (tb_n),bc
        ld de,iobuf
.ch:    push bc
        push de
        ld hl,(tb_x)            ; (after the cursor: moved by tb_i)
        ld de,(tb_d)
        or a
        sbc hl,de
        add hl,de
        jr c,.r
        ld de,(tb_i)
        add hl,de
.r:     call char_at
        pop de
        ld (de),a
        inc de
        ld hl,(tb_x)
        inc hl
        ld (tb_x),hl
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.ch
        ld hl,iobuf
        ld bc,(tb_n)
        call ins_block
        ret c
        ld hl,(tb_i)
        ld bc,(tb_n)
        add hl,bc
        ld (tb_i),hl
        jr .lp

; file_write for big buffers: DE = iobuf.  Z = ok, else A = error
fw_big: ld hl,0
        ld (fw_v),hl
        push de
        call cur_pos
        pop de
        ld (fw_e),hl
        call .run
        ret nz
        push de
        call v_after
        ld (fw_v),hl
        ld (fw_e),de
        pop de
.run:   ld hl,(fw_e)
        ld bc,(fw_v)
        or a
        sbc hl,bc
        ret z
        push hl
        ld h,b
        ld l,c
        call vm_fw
        ld b,h
        ld c,l
        pop hl
        call vm_min             ; BC = this piece
        ld (fw_n),bc
        ld hl,(fw_v)
        push hl
        add hl,bc
        ld (fw_v),hl
        pop hl
        call vm_p1
        ld ix,xw_t1             ; (X: the whole piece at once)
        call x2c
        jr nc,.ch
        ret nz
        jr .run
.ch:    ld a,(hl)
        inc hl
        call wr_char
        ret nz
        push hl
        ld hl,(fw_n)
        dec hl
        ld (fw_n),hl
        ld a,h
        or l
        pop hl
        jr nz,.ch
        jr .run

; ---------------------------------------------------------------------
; live grep: lg_rl = the logical start of the line to look at next.
; HL -> lg_rp (its address); a big buffer moves the gap to the line
; when it is outside the window or near its end
lg_map: ld hl,(lg_rl)
        call v_addr
        ld (lg_rp),hl
lg_win: ld a,(vbig)
        or a
        ret z
        ld hl,(lg_rp)
        ld a,h
        sub 0x40
        cp 0x80
        jr nc,.go               ; outside
        ld hl,(tend)
        ld de,(tendv)
        or a
        sbc hl,de
        ret z                   ; the text ends in the window
        ld hl,(tend)
        ld de,(lg_rp)
        or a
        sbc hl,de
        jr c,.go
        ld de,0x1000
        sbc hl,de
        ret nc
.go:    ld hl,(lg_rp)
        ld a,h
        sub 0x40
        cp 0x80
        jr nc,.lg
        call a_logi
        ld (lg_rl),hl
.lg:    ld hl,(lg_rl)
        call goto_pos
        ld hl,(ge)
        ld (lg_rp),hl
        ret

; live grep (moved from the aux code): search on until the end, a full
; list or a key.  A big buffer's cursor is put back when it is left.
lg_step:
.buf:   ld a,(lg_k)             ; the current buffer first, then the others
        cp NBUF
        jp nc,.end
        ld hl,lg_orig
        add a,(hl)
        cp NBUF
        jr c,.s
        sub NBUF
.s:     ld (lg_slot),a
        call bt_used
        jr nz,.nextb
        ld a,(lg_slot)
        call buf_visit
        call cur_pos
        ld (lg_cp),hl
        ld a,(lg_new)
        or a
        jr z,.cont
        xor a
        ld (lg_new),a
        ld hl,0
        ld (lg_rl),hl
        ld (lg_line),hl
        call hl_prep
        ld a,1
        ld (hl_max),a
        ld (hl_emp),a
.cont:  call lg_map
.c2:    ld b,16                 ; lines between looks at the keyboard
.ln:    push bc
        call lg_win
        xor a
        ld (hl_n),a
        ld hl,(lg_rp)
        call hl_scan
        ld a,(hl_n)
        or a
        call nz,lg_add
        ld hl,(lg_rp)
        call lg_nextl
        pop bc
        jr c,.nextb
        ld (lg_rp),hl
        ld hl,(lg_line)
        inc hl
        ld (lg_line),hl
        ld a,(lg_done)
        or a
        jr nz,.out              ; the list is full
        djnz .ln
        call poll_keys
        jr z,.c2
.out:   ld hl,(lg_rp)
        call a_logi
        ld (lg_rl),hl
        jr lg_back
.nextb: call lg_back
        ld hl,lg_k
        inc (hl)
        ld a,1
        ld (lg_new),a
        jp .buf
.end:   ld a,1
        ld (lg_done),a
        ret
lg_back:
        ld a,(vbig)
        or a
        ret z
        ld hl,(lg_cp)
        jp goto_pos

; x_smatch backwards (? N): BC = the two forms of the first character,
; s_p was tested.  s_p moves to just after the previous position with
; that character (s_step steps onto it), not past the limit.  NZ
sk_bw:  push bc                  ; (big buffer: the window there)
        call srch_win
        pop bc
sk_back:
        ld a,(s_wrap)
        or a
        ld hl,0
        jr z,.l
        ld hl,(s_start)         ; (wrapped: stop at the start)
        inc hl
.l:     ld (kb_l),hl
.run:   ld hl,(s_p)
        ld de,(kb_l)
        or a
        sbc hl,de
        jr c,.e
        jr z,.e
        ld (kb_n),hl            ; positions left
        ld hl,(s_p)
        dec hl
        ld (kb_p),hl
        call cur_pos
        ex de,hl
        ld hl,(kb_p)
        or a
        sbc hl,de
        jr c,.bef
        inc hl                  ; after the gap: down to the cursor
        call .min
        ld hl,(kb_p)
        call v_addrw
        jr c,.e
        jr .scan
.bef:   ld hl,(kb_p)            ; before it: down to the window start
        call v_addrw
        jr c,.e
        push hl
        ld de,0x3FFF
        or a
        sbc hl,de
        call .min
        pop hl
.scan:  ld de,(kb_n)
.sl:    ld a,(hl)
        cp c
        jr z,.f
        cp b
        jr z,.f
        dec hl
        dec de
        ld a,d
        or e
        jr nz,.sl
        ld hl,(s_p)             ; none in this run
        ld de,(kb_n)
        or a
        sbc hl,de
        ld (s_p),hl
        call pk
        jr .run
.f:     ld hl,(kb_n)
        or a
        sbc hl,de
        ex de,hl
        ld hl,(s_p)
        or a
        sbc hl,de
        ld (s_p),hl
.e:     or 1
        ret
.min:   ld de,(kb_n)
        push hl
        or a
        sbc hl,de
        pop hl
        ret nc
        ld (kb_n),hl
        ret

; ---------------------------------------------------------------------
; line ends found by pieces through page 1 (fast also for text outside
; the window).  pos_bol / pos_eol of the aux code.

; HL = position -> the start of its line.  BC, DE kept
f_bol:  push bc
        push de
        ld a,h
        or l
        jr z,.r
        dec hl
        call lf_back            ; (none: -1)
        inc hl
.r:     pop de
        pop bc
        ret
; HL = position -> HL = the position of the LF at or after it (Z, A = LF)
; or of the end (CF).  BC, DE kept
f_eol:  push bc
        push de
        call lf_fwd
        pop de
        pop bc
        ret

lb_set: ld (lb_q),hl
        call cur_pos
        ld (lb_c),hl
        ld hl,(ge)
        ld de,(gs)
        or a
        sbc hl,de
        ld (lb_g),hl
        ret

; HL = position q -> HL = the position of the last LF at or before q,
; -1 if none
lf_back:
        call lb_set
        ld hl,(lb_q)
        ld de,(lb_c)
        or a
        sbc hl,de
        jr c,.bef
        inc hl                  ; after the gap: q - cursor + 1 bytes
        ld b,h
        ld c,l
        ld hl,(lb_q)
        ld de,(lb_g)
        add hl,de
        call vback
        jr nc,.fa
        ld hl,(lb_c)
        ld a,h
        or l
        jr z,.none
        dec hl
        ld (lb_q),hl
.bef:   ld hl,(lb_q)
        ld b,h
        ld c,l
        inc bc
        call vback
        jr nc,.e
.none:  ld hl,0xFFFF
        jr .e
.fa:    ld de,(lb_g)
        or a
        sbc hl,de
.e:     jp win_map

; HL = position q -> the next LF at or after q (Z, NC) or the end (CF)
lf_fwd: call lb_set
        ld hl,(lb_q)
        ld de,(lb_c)
        or a
        sbc hl,de
        jr nc,.aft
        ex de,hl                ; before the gap: cursor - q bytes
        ld hl,0
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ld hl,(lb_q)
        call vfwd
        jr nc,.e
        ld hl,(lb_c)
        ld (lb_q),hl
.aft:   call buf_len
        ld de,(lb_q)
        or a
        sbc hl,de
        jr c,.end
        ld b,h
        ld c,l
        ld hl,(lb_q)
        ld de,(lb_g)
        add hl,de
        call vfwd
        jr c,.end
        ld de,(lb_g)
        or a
        sbc hl,de
.e:     call win_map
        ld a,LF
        cp a
        ret
.end:   call win_map
        call buf_len
        scf
        ret

; HL = V of the last byte, BC = bytes: scan down for an LF -> HL = its
; V (NC), CF = none (page 1 changed)
vback:  ld (vb_n),bc
.lp:    ld bc,(vb_n)
        ld a,b
        or c
        scf
        ret z
        ld (vb_v),hl
        ld a,h
        and 0x3F
        ld h,a
        inc hl
        call vm_min
        ld (vb_p),bc
        ld hl,(vb_n)
        or a
        sbc hl,bc
        ld (vb_n),hl
        ld hl,(vb_v)
        call vm_p1
        ld (vb_a),hl
        ld a,LF
        cpdr
        jr z,.f
        ld hl,(vb_v)
        ld de,(vb_p)
        or a
        sbc hl,de
        jr .lp
.f:     inc hl
        ex de,hl
        ld hl,(vb_a)
        or a
        sbc hl,de
        ex de,hl
        ld hl,(vb_v)
        or a
        sbc hl,de
        ret
; HL = V, BC = bytes: scan up for an LF -> HL = its V (NC), CF = none
vfwd:   ld (vb_n),bc
.lp:    ld bc,(vb_n)
        ld a,b
        or c
        scf
        ret z
        ld (vb_v),hl
        call vm_fw
        call vm_min
        ld (vb_p),bc
        ld hl,(vb_n)
        or a
        sbc hl,bc
        ld (vb_n),hl
        ld hl,(vb_v)
        call vm_p1
        ld (vb_a),hl
        ld a,LF
        cpir
        jr z,.f
        ld hl,(vb_v)
        ld de,(vb_p)
        add hl,de
        jr .lp
.f:     dec hl
        ld de,(vb_a)
        or a
        sbc hl,de
        ld de,(vb_v)
        add hl,de
        or a
        ret
