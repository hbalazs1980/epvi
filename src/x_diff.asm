; =====================================================================
;  diff of the two windows (:diffsplit, :diffthis).  This code is kept
;  in the help segment and runs there in page 3 (far3 / far_a in
;  p0d.asm switch between it and the aux code).  Only on big machines:
;  the register heap has a segment of its own there, so the end of the
;  help segment is free.
;
;  The lines of both buffers become 16 bit hashes (page 2), Myers' O(ND)
;  algorithm runs on them (trace in page 1), the result is a list of
;  hunks: A lines a0..a0+an-1 differ from B lines b0..b0+bn-1.  The
;  first min(an,bn) lines of a hunk are "changed" pairs: for each one
;  the differing middle part of the two lines is found (dtx).
; =====================================================================

DT_T    equ 0x4000              ; trace: slot d = d+1 words (page 1)
DT_E    equ 0x7C00              ; its end; the edits are below DT_EB
DT_EB   equ 0x8000
DH_A    equ 0x8000              ; line hashes, A then B (page 2)
DH_END  equ 0xC000
DS_OFF  equ 0x8000              ; DiffText: where each A line is kept
DS_BEG  equ 0x8200              ;   (after the hashes are not needed)
NP      equ 400                 ; changed lines with exact marks

; ---------------------------------------------------------------------
; :diffthis - the two windows are compared (side by side)
d_this: ld hl,win_n
        call rd_aux
        cp 2
        ld hl,dm_e1
        jp nz,set_msg
        ld a,(seg_hp)
        ld hl,seg_yk
        cp (hl)
        ld hl,dm_e2
        jp z,set_msg
        ld ix,win_save
        call far_a
        ld hl,w_buf
        call rd_aux
        ld (dg_buf),a
        inc hl
        call rd_aux
        ld (dg_buf+1),a
        ld hl,dg_buf
        cp (hl)
        ld hl,dm_e3
        jp z,set_msg
        ld a,1                  ; (the windows stay as they are, as in vim)
        ld (dg_on),a
        call d_compute
        jr d_redr
; :diffoff
d_off:  xor a
        ld (dg_on),a
d_redr: ld ix,force_redraw
        jp far_a
; :diffupdate
d_upd:  ld a,(dg_on)
        or a
        ret z
        call d_compute
        jr d_redr

; before each redraw: is the diff still on, does it need a new run?
d_check:
        ld hl,win_n
        call rd_aux
        cp 2
        jr nz,d_off
        ld hl,win_cur
        call rd_aux
        ld e,a
        ld d,0
        ld hl,dg_buf
        add hl,de
        ld b,(hl)
        push de
        ld hl,cur_buf
        call rd_aux
        pop de
        cp b
        jr nz,d_off             ; the window shows another buffer now
        ld a,(mode)
        or a
        ret nz                  ; inserting: after it
        call key_ready
        ret nz                  ; keys wait: later
        ld hl,dg_sig
        add hl,de
        add hl,de
        add hl,de
        add hl,de
        ld de,(ulp)
        call .cmp
        jr nz,.go
        push hl
        call buf_len
        ex de,hl
        pop hl
        call .cmp
        ret z                   ; the same as at the last run
.go:    call d_compute
        jr d_redr
; Z = the word at HL is DE (HL += 2)
.cmp:   ld a,(hl)
        inc hl
        cp e
        jr z,.c2
        inc hl
        ret
.c2:    ld a,(hl)
        inc hl
        cp d
        jr nz,.c3
        xor a
        ret
.c3:    or 1
        ret

; ---------------------------------------------------------------------
; compare the two buffers: hunks, DiffText
d_compute:
        ld hl,pool_n
        call rd_aux
        cp 2
        jr nc,.mem
        ld hl,dm_e4
        jp .err
.mem:   dec a
        ld e,a
        ld d,0
        ld hl,pool
        add hl,de
        call rd_aux
        ld (d_s1),a
        dec hl
        call rd_aux
        ld (d_s2),a
        ld a,e
        dec a
        ld hl,pool_n
        call wr_aux
        ld ix,win_save
        call far_a
        xor a
        ld (d_ovf),a
        ld hl,DH_A
        ld (d_hp2),hl
        ld a,(dg_buf)
        ld c,0
        call d_visit
        call d_hash
        ld (d_nA),hl
        ld a,(dg_buf+1)
        ld c,1
        call d_visit
        call d_hash
        ld (d_nB),hl
        ld a,(d_ovf)
        or a
        jr nz,.big
        ld a,(d_s1)
        out (0xB1),a
        ld a,(d_s2)
        out (0xB2),a
        call d_myers
        call win_map
        call d_dtext
        jr .fin
.big:   ld hl,0
        ld (d_nh),hl
        ld hl,dm_e5
        call set_msg
        xor a
        ld (dg_on),a
.fin:   ld hl,win_cur
        call rd_aux
        ld ix,win_take
        call far_a
        ld hl,pool_n            ; the two segments back
        call rd_aux
        ld e,a
        add a,2
        call wr_aux
        ld d,0
        ld hl,pool
        add hl,de
        ld a,(d_s1)
        call wr_aux
        inc hl
        ld a,(d_s2)
        jp wr_aux
.err:   call set_msg
        xor a
        ld (dg_on),a
        ret

; A = buffer of side C: it becomes the current one, its signature noted
d_visit:
        push bc
        ld ix,buf_visit
        call far_a
        pop bc
        ld a,c
        ld (hk_side),a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,dg_sig
        add hl,de
        push hl
        call buf_len
        ex de,hl
        pop hl
        ld bc,(ulp)
        ld (hl),c
        inc hl
        ld (hl),b
        inc hl
        ld (hl),e
        inc hl
        ld (hl),d
        ret

; page 2 = d_s2 while the text is read in pieces through page 1 (EXOS
; calls put seg_t+1 back in page 2)
d_p2on: ld a,(seg_t+1)
        ld (d_st1),a
        ld a,(d_s2)
        ld (seg_t+1),a
        out (0xB2),a
        ret
d_p2off:
        ld a,(d_st1)
        ld (seg_t+1),a
        jp win_map

; the lines of the current buffer -> hashes from (d_hp2); HL = lines
d_hash: call d_p2on
        ld hl,0
        ld (d_cnt),hl
        ld de,0                 ; DE = hash of the line
        call d_rng1
        call .rng
        call d_rng2
        call .rng
        call .put               ; the last line (no LF)
        call d_p2off
        ld hl,(d_cnt)
        ret
.rng:   push de
        call vp_set
        pop de
.pc:    push de
        call vpiece             ; HL = piece (page 1), BC = length
        pop de
        ret z
        ld a,c                  ; B = low count, C = high count
        ld c,b
        ld b,a
        or a
        jr z,.b
        inc c
.b:     ld a,(hl)
        inc hl
        cp LF
        jr z,.lf
        add a,e                 ; E = sum, D = mixed with it
        ld e,a
        xor d
        rlca
        ld d,a
.nc:    djnz .b
        dec c
        jr nz,.b
        jr .pc
.lf:    call .put
        ld de,0
        jr .nc
.put:   push hl
        ld hl,(d_cnt)
        inc hl
        ld (d_cnt),hl
        ld hl,(d_hp2)
        ld a,h
        cp high DH_END
        jr nc,.ov
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld (d_hp2),hl
        pop hl
        ret
.ov:    ld a,1
        ld (d_ovf),a
        pop hl
        ret
; HL, BC = the text before the gap / after it
d_rng1: ld hl,(gs)
        ld bc,(tbv)
        or a
        sbc hl,bc
        ld b,h
        ld c,l
        ld hl,(tbv)
        ret
d_rng2: ld hl,(tendv)
        ld bc,(ge)
        or a
        sbc hl,bc
        ld b,h
        ld c,l
        ld hl,(ge)
        ret

; ---------------------------------------------------------------------
; Myers (pages 1-2 = d_s1, d_s2): the hunk list
d_myers:
        ld hl,0
        ld (d_nh),hl
        ld (d_np),hl
        xor a
        ld (d_hv),a
        ld hl,d_h
        ld (d_hp),hl
        ld hl,(d_nA)
        add hl,hl
        ld de,DH_A
        add hl,de
        ld (d_hb),hl
        ld hl,(d_nA)
        ld (d_N),hl
        ld hl,(d_nB)
        ld (d_M),hl
.sf:    ld hl,(d_N)             ; the same last lines are left out
        ld a,h
        or l
        jr z,.sfe
        ld hl,(d_M)
        ld a,h
        or l
        jr z,.sfe
        ld hl,(d_N)
        dec hl
        add hl,hl
        ld de,DH_A
        add hl,de
        ex de,hl
        ld hl,(d_M)
        dec hl
        add hl,hl
        ld bc,(d_hb)
        add hl,bc
        ld a,(de)
        cp (hl)
        jr nz,.sfe
        inc de
        inc hl
        ld a,(de)
        cp (hl)
        jr nz,.sfe
        ld hl,(d_N)
        dec hl
        ld (d_N),hl
        ld hl,(d_M)
        dec hl
        ld (d_M),hl
        jr .sf
.sfe:   ld hl,0
        ld (d_x0),hl
        ld (d_y0),hl
.sub:   call my_run             ; CF = the end reached
        jr nc,.sub
        jp hk_flush

d_neg: ld a,l
        cpl
        ld l,a
        ld a,h
        cpl
        ld h,a
        inc hl
        ret

; one run from (d_x0, d_y0); when the trace is full, the run goes on
; from its furthest point (NC)
my_run: ld hl,(d_N)
        ld de,(d_x0)
        or a
        sbc hl,de
        ld (my_n),hl
        ld hl,(d_M)
        ld de,(d_y0)
        or a
        sbc hl,de
        ld (my_m),hl
        ex de,hl
        ld hl,(my_n)
        or a
        sbc hl,de
        ld (my_dl),hl           ; delta = n - m
        ld hl,(my_n)            ; one side empty: one block
        ld a,h
        or l
        jr z,.one
        ld hl,(my_m)
        ld a,h
        or l
        jr nz,.go
.one:   ld hl,(my_n)
        ld (hk_x),hl
        ld hl,(my_m)
        ld (hk_y),hl
        ld a,h
        or l
        ld hl,(my_n)
        or h
        or l
        scf
        ret z
        ld a,(d_hv)             ; next to the hunk being built?
        or a
        jr z,.o2
        ld hl,(d_cur)
        ld de,(d_cur+2)
        add hl,de
        ld de,(d_x0)
        or a
        sbc hl,de
        jr nz,.o1
        ld hl,(d_cur+4)
        ld de,(d_cur+6)
        add hl,de
        ld de,(d_y0)
        or a
        sbc hl,de
        jr z,.o3
.o1:    call hk_flush
.o2:    ld hl,(d_x0)
        ld (d_cur),hl
        ld hl,(d_y0)
        ld (d_cur+4),hl
        ld hl,0
        ld (d_cur+2),hl
        ld (d_cur+6),hl
        ld a,1
        ld (d_hv),a
.o3:    ld hl,(d_cur+2)
        ld de,(hk_x)
        add hl,de
        ld (d_cur+2),hl
        ld hl,(d_cur+6)
        ld de,(hk_y)
        add hl,de
        ld (d_cur+6),hl
        scf
        ret
.go:
        ld hl,(d_x0)
        add hl,hl
        ld de,DH_A
        add hl,de
        ld (my_pa),hl
        ld hl,(d_y0)
        add hl,hl
        ld de,(d_hb)
        add hl,de
        ld (my_pb),hl
        ld hl,0
        ld (my_d),hl
        ld hl,DT_T
        ld (my_bd),hl
        ld (my_bp),hl
.dl:    ld hl,(my_d)            ; room for slot d?
        inc hl
        add hl,hl
        ld de,(my_bd)
        add hl,de
        ld de,DT_E+1
        or a
        sbc hl,de
        jp nc,my_full
        ld hl,(my_d)
        call d_neg
        ld (my_k),hl
        ld hl,(my_bd)
        ld (my_ep),hl
        ld hl,(my_bp)
        ld (my_q),hl            ; (q) = V[k+1], (q-2) = V[k-1]
        ld hl,0
        ld (my_j),hl
.kl:    ld hl,(my_d)
        ld a,h
        or l
        jr z,.x0
        ld hl,(my_j)
        ld a,h
        or l
        jr z,.down              ; k = -d
        ld de,(my_d)
        or a
        sbc hl,de
        jr z,.right             ; k = d
        ld hl,(my_q)
        dec hl
        ld d,(hl)
        dec hl
        ld e,(hl)
        inc hl
        inc hl
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ex de,hl
        or a
        sbc hl,de               ; V[k-1] < V[k+1]: down
        jr c,.down
.right: ld hl,(my_q)
        dec hl
        ld d,(hl)
        dec hl
        ld e,(hl)
        ex de,hl
        inc hl
        jr .gx
.down:  ld hl,(my_q)
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        jr .gx
.x0:    ld hl,0
.gx:    ld (my_x),hl
        ld de,(my_k)
        or a
        sbc hl,de
        ld (my_y),hl
        ex de,hl                ; snake: as long as the lines match
        ld hl,(my_m)
        or a
        sbc hl,de
        jr c,.ns
        jr z,.ns
        push hl
        ld hl,(my_n)
        ld de,(my_x)
        or a
        sbc hl,de
        pop bc
        jr c,.ns
        jr z,.ns
        push hl
        or a
        sbc hl,bc
        pop hl
        jr nc,.mn
        ld b,h
        ld c,l
.mn:    push bc
        ld hl,(my_y)
        add hl,hl
        ld de,(my_pb)
        add hl,de
        ex de,hl
        ld hl,(my_x)
        add hl,hl
        push de
        ld de,(my_pa)
        add hl,de
        pop de
.sn:    ld a,(de)
        cp (hl)
        jr nz,.se
        inc hl
        inc de
        ld a,(de)
        cp (hl)
        jr nz,.se
        inc hl
        inc de
        dec bc
        ld a,b
        or c
        jr nz,.sn
.se:    pop hl
        or a
        sbc hl,bc
        ld de,(my_x)
        add hl,de
        ld (my_x),hl
.ns:    ld hl,(my_ep)
        ld de,(my_x)
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld (my_ep),hl
        ld hl,(my_k)            ; the end?
        ld de,(my_dl)
        or a
        sbc hl,de
        jr nz,.nx
        ld hl,(my_x)
        ld de,(my_n)
        or a
        sbc hl,de
        jr nc,.found
.nx:    ld hl,(my_k)
        inc hl
        inc hl
        ld (my_k),hl
        ld hl,(my_q)
        inc hl
        inc hl
        ld (my_q),hl
        ld hl,(my_j)
        inc hl
        ld (my_j),hl
        ld de,(my_d)
        or a
        sbc hl,de
        jp z,.kl
        jp c,.kl
        ld hl,(my_bd)
        ld (my_bp),hl
        ld hl,(my_ep)
        ld (my_bd),hl
        ld hl,(my_d)
        inc hl
        ld (my_d),hl
        jp .dl
.found: ld hl,(my_n)
        ld (my_x),hl
        ld hl,(my_m)
        ld (my_y),hl
        call my_back
        scf
        ret

; the trace is full: the furthest point of the last slot
my_full:
        ld hl,(my_d)
        dec hl
        ld (my_d),hl
        ld hl,(my_bp)
        ld (my_bd),hl
        ld hl,(my_d)
        call d_neg
        ld (my_k),hl
        ld hl,(my_bp)
        ld (my_q),hl
        ld hl,0
        ld (bs_s),hl
        ld (bs_x),hl
        ld (bs_y),hl
        ld hl,(my_d)
        inc hl
        ld (my_j),hl
.lp:    ld hl,(my_q)
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld (my_q),hl
        ld hl,(my_n)
        or a
        sbc hl,de
        jr c,.nx                ; x > n
        ex de,hl
        push hl
        ld de,(my_k)
        or a
        sbc hl,de
        ex de,hl                ; DE = y
        ld hl,(my_m)
        or a
        sbc hl,de
        pop hl
        jr c,.nx                ; y > m
        push hl
        add hl,de
        inc hl
        ld bc,(bs_s)
        or a
        sbc hl,bc
        add hl,bc
        pop bc
        jr c,.nx
        jr z,.nx
        ld (bs_s),hl
        ld (bs_x),bc
        ld (bs_y),de
.nx:    ld hl,(my_k)
        inc hl
        inc hl
        ld (my_k),hl
        ld hl,(my_j)
        dec hl
        ld (my_j),hl
        ld a,h
        or l
        jr nz,.lp
        ld hl,(bs_x)
        ld (my_x),hl
        ld hl,(bs_y)
        ld (my_y),hl
        call my_back
        ld hl,(d_x0)
        ld de,(bs_x)
        add hl,de
        ld (d_x0),hl
        ld hl,(d_y0)
        ld de,(bs_y)
        add hl,de
        ld (d_y0),hl
        or a
        ret

; from (my_x, my_y) in slot my_d (at my_bd) back to the start: the
; edits, then into hunks
my_back:
        ld hl,DT_EB
        ld (my_ep),hl
.lp:    ld hl,(my_d)
        ld a,h
        or l
        jp z,.done
        ld hl,(my_x)
        ld de,(my_y)
        or a
        sbc hl,de
        ld (my_k),hl
        ld de,(my_d)
        ld hl,(my_bd)
        or a
        sbc hl,de
        or a
        sbc hl,de
        ld (my_bp),hl
        ld hl,(my_k)
        add hl,de
        ld a,h
        or l
        push af                 ; Z = k is -d
        ld de,(my_bp)
        add hl,de
        ld (my_q),hl
        pop af
        jr z,.down
        ld hl,(my_k)
        ld de,(my_d)
        or a
        sbc hl,de
        jr z,.right
        ld hl,(my_q)
        dec hl
        ld d,(hl)
        dec hl
        ld e,(hl)
        inc hl
        inc hl
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ex de,hl
        or a
        sbc hl,de
        jr c,.down
.right: ld hl,(my_q)
        dec hl
        ld d,(hl)
        dec hl
        ld e,(hl)
        ld hl,(my_k)
        dec hl
        ld b,0                  ; delete A[px]
        jr .pt
.down:  ld hl,(my_q)
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld hl,(my_k)
        inc hl
        ld b,0x80               ; insert B[py]
.pt:    ex de,hl                ; HL = px, DE = previous k
        ld (my_x),hl
        or a
        sbc hl,de
        ld (my_y),hl
        ld de,(my_ep)
        dec de
        ld a,h
        or b
        ld (de),a
        dec de
        ld a,l
        ld (de),a
        dec de
        ld hl,(my_x)
        ld a,h
        ld (de),a
        dec de
        ld a,l
        ld (de),a
        ld (my_ep),de
        ld hl,(my_bp)
        ld (my_bd),hl
        ld hl,(my_d)
        dec hl
        ld (my_d),hl
        jp .lp
.done:  ld hl,(my_ep)
.ed:    ld de,DT_EB
        or a
        sbc hl,de
        add hl,de
        ret nc
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push hl
        ld hl,(d_x0)
        add hl,de
        ld (hk_x),hl
        pop hl
        ld e,(hl)
        inc hl
        ld a,(hl)
        inc hl
        ld (hk_t),a
        and 0x7F
        ld d,a
        push hl
        ld hl,(d_y0)
        add hl,de
        ld (hk_y),hl
        call hk_add
        pop hl
        jr .ed

; an edit at (hk_x, hk_y): it grows the hunk being built or starts one
hk_add: ld a,(d_hv)
        or a
        jr z,.new
        ld hl,(d_cur)
        ld de,(d_cur+2)
        add hl,de
        ld de,(hk_x)
        or a
        sbc hl,de
        jr nz,.emit
        ld hl,(d_cur+4)
        ld de,(d_cur+6)
        add hl,de
        ld de,(hk_y)
        or a
        sbc hl,de
        jr z,.ext
.emit:  call hk_flush
.new:   ld hl,(hk_x)
        ld (d_cur),hl
        ld hl,(hk_y)
        ld (d_cur+4),hl
        ld hl,0
        ld (d_cur+2),hl
        ld (d_cur+6),hl
        ld a,1
        ld (d_hv),a
.ext:   ld a,(hk_t)
        rlca
        ld hl,d_cur+2
        jr nc,.de
        ld hl,d_cur+6
.de:    inc (hl)
        ret nz
        inc hl
        inc (hl)
        ret

; the hunk being built into the list (full: the last one grows)
hk_flush:
        ld a,(d_hv)
        or a
        ret z
        xor a
        ld (d_hv),a
        ld hl,(d_nh)
        ld de,NH
        or a
        sbc hl,de
        jr nc,.full
        ld de,(d_hp)
        ld hl,d_cur
        ld bc,8
        ldir
        ld hl,(d_np)
        ex de,hl
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld (d_hp),hl
        ld hl,(d_nh)
        inc hl
        ld (d_nh),hl
        ld hl,(d_cur+2)
        ld de,(d_cur+6)
        or a
        sbc hl,de
        add hl,de
        jr c,.m
        ex de,hl
.m:     ld de,(d_np)
        add hl,de
        ld (d_np),hl
        ret
.full:  ld ix,(d_hp)
        ld de,-10
        add ix,de
        ld hl,(d_cur)
        ld de,(d_cur+2)
        add hl,de
        ld e,(ix+0)
        ld d,(ix+1)
        or a
        sbc hl,de
        ld (ix+2),l
        ld (ix+3),h
        ld hl,(d_cur+4)
        ld de,(d_cur+6)
        add hl,de
        ld e,(ix+4)
        ld d,(ix+5)
        or a
        sbc hl,de
        ld (ix+6),l
        ld (ix+7),h
        ret

; IX = hunk: hs0, hsn (this side = hk_side), ho0, hon, hp0
hk_ld:  push hl
        push de
        ld a,(hk_side)
        or a
        ld e,(ix+0)
        ld d,(ix+1)
        ld l,(ix+4)
        ld h,(ix+5)
        jr z,.a
        ex de,hl
.a:     ld (hs0),de
        ld (ho0),hl
        ld e,(ix+2)
        ld d,(ix+3)
        ld l,(ix+6)
        ld h,(ix+7)
        jr z,.b
        ex de,hl
.b:     ld (hsn),de
        ld (hon),hl
        ld l,(ix+8)
        ld h,(ix+9)
        ld (hp0),hl
        pop de
        pop hl
        ret
; the first hunk: IX, it_n
hk_first:
        ld ix,d_h
        ld hl,(d_nh)
        ld (it_n),hl
        ret
; the next one; Z = no more
hk_next:
        ld de,10
        add ix,de
        ld hl,(it_n)
        dec hl
        ld (it_n),hl
        ld a,h
        or l
        ret
; HL = hs0 + hsn
hk_end: ld hl,(hs0)
        ld de,(hsn)
        add hl,de
        ret

; ---------------------------------------------------------------------
; DiffText: for each changed pair the part that differs
d_dtext:
        ld hl,(d_np)            ; default: the whole lines
        ld de,NP
        or a
        sbc hl,de
        add hl,de
        jr c,.n
        ex de,hl
.n:     ld a,l
        or a
        jr z,.go
        ld b,a
        ld hl,dtx
.in:    ld (hl),0
        inc hl
        ld (hl),255
        inc hl
        ld (hl),0
        inc hl
        ld (hl),255
        inc hl
        djnz .in
.go:    ld a,(dg_buf)           ; A: its changed lines are kept
        ld c,0
        call d_visit
        call d_p2on
        ld hl,DS_OFF
        ld de,DS_OFF+1
        ld bc,DS_BEG-DS_OFF-1
        ld (hl),0
        ldir
        ld hl,DS_BEG
        ld (st_p),hl
        xor a
        ld (ln_md),a
        call d_strm
        call d_p2off
        ld a,(dg_buf+1)         ; B: compared with them
        ld c,1
        call d_visit
        call d_p2on
        ld a,1
        ld (ln_md),a
        call d_strm
        jp d_p2off

; read the current buffer; changed lines are copied (250 bytes at most)
d_strm: ld hl,0
        ld (ln_L),hl
        call hk_first
        ld (it_ix),ix
        call ln_beg
        call d_rng1
        call .rng
        call d_rng2
        call .rng
        jp ln_end
.rng:   call vp_set
.pc:    call vpiece
        ret z
.b:     ld a,(ln_cap)
        or a
        jr nz,.cp
        ld a,LF                 ; not kept: to the next LF at once
        cpir
        jr nz,.pc
        call .lf
.nx:    ld a,b
        or c
        jr nz,.b
        jr .pc
.cp:    ld a,(hl)
        inc hl
        dec bc
        cp LF
        jr z,.lf1
        ld e,a
        push hl
        ld hl,(ln_n)
        ld a,l
        cp 250
        jr nc,.tr
        inc hl
        ld (ln_n),hl
        ld hl,(ln_dst)
        ld (hl),e
        inc hl
        ld (ln_dst),hl
        pop hl
        jr .nx
.tr:    ld a,1
        ld (ln_tr),a
        pop hl
        jr .nx
.lf1:   call .lf
        jr .nx
.lf:    push hl
        push bc
        call ln_end
        ld hl,(ln_L)
        inc hl
        ld (ln_L),hl
        call ln_beg
        pop bc
        pop hl
        ret

; line ln_L starts: is it a changed pair (ln_cap, ln_p)?
ln_beg: xor a
        ld (ln_cap),a
        ld ix,(it_ix)
.lp:    ld hl,(it_n)
        ld a,h
        or l
        ret z
        call hk_ld
        ld hl,(hsn)             ; the pairs end at hs0 + min(hsn, hon)
        ld de,(hon)
        or a
        sbc hl,de
        add hl,de
        jr c,.m
        ex de,hl
.m:     ld de,(hs0)
        add hl,de
        ex de,hl
        ld hl,(ln_L)
        or a
        sbc hl,de
        jr c,.in
        call hk_next
        ld (it_ix),ix
        jr .lp
.in:    ld hl,(ln_L)
        ld de,(hs0)
        or a
        sbc hl,de
        ret c                   ; before this hunk
        ld de,(hp0)
        add hl,de
        ld de,NP
        or a
        sbc hl,de
        ret nc
        add hl,de
        ld (ln_p),hl
        add hl,hl
        ld de,DS_OFF
        add hl,de               ; HL = its slot
        ld a,(ln_md)
        or a
        jr nz,.b
        ld de,(st_p)            ; A: room for one more line?
        push hl
        ld hl,DH_END-254
        or a
        sbc hl,de
        pop hl
        ret c
        ld (hl),e
        inc hl
        ld (hl),d
        inc de
        inc de
        ld (ln_dst),de
        jr .cap
.b:     ld a,(hl)               ; B: only when A's line is kept
        inc hl
        or (hl)
        ret z
        ld hl,d_lb+2
        ld (ln_dst),hl
.cap:   ld hl,0
        ld (ln_n),hl
        xor a
        ld (ln_tr),a
        inc a
        ld (ln_cap),a
        ret

; line ln_L ends
ln_end: ld a,(ln_cap)
        or a
        ret z
        ld a,(ln_md)
        or a
        jr nz,.b
        ld hl,(st_p)            ; A: length, truncated, then the bytes
        ld a,(ln_n)
        ld (hl),a
        inc hl
        ld a,(ln_tr)
        ld (hl),a
        ld hl,(ln_dst)
        ld (st_p),hl
        ret
.b:     ld hl,(ln_p)            ; B: compare
        add hl,hl
        ld de,DS_OFF
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a                  ; HL = A's line
        ld a,(hl)
        ld (dt_la),a
        inc hl
        ld a,(hl)
        inc hl
        ld (dt_ta),a
        ld de,d_lb+2
        ld a,(ln_n)
        ld (dt_lb),a
        ld c,a                  ; C = min(la, lb)
        ld a,(dt_la)
        cp c
        jr nc,.mn
        ld c,a
.mn:    ld a,c
        ld (dt_mn),a
        ld b,0                  ; B = common start
        push hl
.pre:   ld a,b
        cp c
        jr z,.pe
        ld a,(de)
        cp (hl)
        jr nz,.pe
        inc hl
        inc de
        inc b
        jr .pre
.pe:    pop hl
        ld a,b
        ld (dt_pre),a
        ld a,(dt_ta)
        ld c,a
        ld a,(ln_tr)
        or c
        jr z,.suf
        ld a,255                ; a long line: marked to its end
        ld (dt_ea),a
        ld (dt_eb),a
        jr .fix
.suf:   ld a,(dt_la)            ; common end (not into the common start)
        ld e,a
        ld d,0
        add hl,de               ; after A's last byte
        ld a,(dt_lb)
        ld e,a
        ex de,hl
        ld bc,d_lb+2
        add hl,bc
        ex de,hl                ; DE = after B's last byte
        ld a,(dt_mn)
        ld c,a
        ld a,(dt_pre)
        neg
        add a,c
        ld c,a                  ; C = at most this many
        ld b,0
.sl:    ld a,b
        cp c
        jr z,.se
        dec hl
        dec de
        ld a,(de)
        cp (hl)
        jr nz,.se
        inc b
        jr .sl
.se:    ld a,(dt_la)
        sub b
        ld (dt_ea),a
        ld a,(dt_lb)
        sub b
        ld (dt_eb),a
.fix:   ld a,(dt_pre)           ; nothing differs on one side: one cell
        ld b,a
        ld a,(dt_la)
        ld c,a
        ld a,(dt_ea)
        call .one
        ld (dt_ea),a
        ld a,b
        ld (dt_pa),a
        ld a,(dt_pre)
        ld b,a
        ld a,(dt_lb)
        ld c,a
        ld a,(dt_eb)
        call .one
        ld (dt_eb),a
        ld hl,(ln_p)
        add hl,hl
        add hl,hl
        ld de,dtx
        add hl,de
        ld a,(dt_pa)
        ld (hl),a
        inc hl
        ld a,(dt_ea)
        ld (hl),a
        inc hl
        ld (hl),b
        inc hl
        ld a,(dt_eb)
        ld (hl),a
        ret
; B = start, A = end, C = length: an empty part becomes one cell (B, A)
.one:   cp b
        ret z
        ret nc
.o1:    ld a,c
        or a
        jr nz,.o2
        ld b,0
        xor a
        ret
.o2:    ld a,b
        cp c
        jr c,.o3
        ld b,c
        dec b
.o3:    ld a,b
        inc a
        ret

; ---------------------------------------------------------------------
; drawing.  The rows of the window (side dm_side, top_line, dm_tf
; filler rows first): dm_t = 0 line / 1 added / 2 changed / 3 filler,
; dm_p, dm_e = the part of a changed line to mark
d_rows: ld a,(dm_side)
        ld (hk_side),a
        ld hl,wrows
        call rd_aux
        ld (dr_r),a
        ld hl,dm_t
        ld b,TROWS
.cl:    ld (hl),0
        inc hl
        djnz .cl
        ld c,0                  ; C = row
        ld a,(dm_tf)
        call dr_fill
        ld hl,(top_line)
        ld (dr_l),hl
        call hk_first
        call dr_adv
.ln:    ld a,(dr_r)
        cp c
        ret z
        ret c
        ld hl,(dr_l)            ; filler rows before this line
        ld de,(top_line)
        or a
        sbc hl,de
        jr z,.nf
        call dr_cur
        jr z,.nf
        call hk_end
        ld de,(dr_l)
        or a
        sbc hl,de
        jr nz,.nf
        ld hl,(hon)
        ld de,(hsn)
        or a
        sbc hl,de
        jr c,.nf
        jr z,.nf
        ld a,h
        or a
        ld a,l
        jr z,.f1
        ld a,TROWS
.f1:    call dr_fill
.nf:    ld hl,(tot_lf)          ; past the last line: done
        ld de,(dr_l)
        or a
        sbc hl,de
        ret c
        ld a,(dr_r)
        cp c
        ret z
        ret c
        ld b,0                  ; the line itself
        call dr_cur
        jr z,.put
        ld hl,(dr_l)
        ld de,(hs0)
        or a
        sbc hl,de
        jr c,.put
        ld de,(hsn)
        or a
        sbc hl,de
        add hl,de
        jr nc,.put              ; after the hunk
        ld de,(hon)
        or a
        sbc hl,de
        add hl,de
        ld b,1
        jr nc,.put              ; no line over there: added
        inc b
        ld de,(hp0)             ; changed: pair hp0 + j
        add hl,de
        ld de,(d_np)
        or a
        sbc hl,de
        add hl,de
        jr nc,.whole
        ld de,NP
        or a
        sbc hl,de
        add hl,de
        jr nc,.whole
        add hl,hl
        add hl,hl
        ld de,dtx
        add hl,de
        ld a,(dm_side)
        or a
        jr z,.s0
        inc hl
        inc hl
.s0:    ld d,(hl)
        inc hl
        ld e,(hl)
        jr .pr
.whole: ld de,0x00FF
        jr .pr
.put:   ld de,0x00FF
.pr:    push bc
        ld a,b
        ld b,0
        ld hl,dm_t
        add hl,bc
        ld (hl),a
        ld bc,TROWS
        add hl,bc
        ld (hl),d
        add hl,bc
        ld (hl),e
        pop bc
        inc c
        ld hl,(dr_l)
        inc hl
        ld (dr_l),hl
        call dr_adv
        jp .ln
; A rows of filler (C = row, up to dr_r)
dr_fill:
        or a
        ret z
        ld b,a
.lp:    ld a,(dr_r)
        cp c
        ret z
        ret c
        ld e,c
        ld d,0
        ld hl,dm_t
        add hl,de
        ld (hl),3
        inc c
        djnz .lp
        ret
; the hunks that end before dr_l are skipped
dr_adv: ld hl,(it_n)
        ld a,h
        or l
        ret z
        call hk_ld
        call hk_end
        ld de,(dr_l)
        or a
        sbc hl,de
        ret nc
        call hk_next
        jr dr_adv
; NZ = there is a current hunk (loaded)
dr_cur: ld hl,(it_n)
        ld a,h
        or l
        ret z
        call hk_ld
        or 1
        ret

; the active window: top_line goes down until the cursor row fits
; (filler rows count); dm_tf = filler rows at the top
d_evis: ld a,(dm_side)
        ld (hk_side),a
        ld hl,wrows
        call rd_aux
        ld (dr_r),a
        call d_fill0
        ld (dr_f0),a
.lp:    ld hl,(top_line)
        ld a,h
        or l
        ld a,0
        jr nz,.t
        ld a,(dr_f0)
.t:     ld (dm_tf),a
        ld l,a
        ld h,0
        ld (dr_l),hl            ; rows
        ld hl,(cur_line)
        ld de,(top_line)
        or a
        sbc hl,de
        inc hl
        ld de,(dr_l)
        add hl,de
        ld (dr_l),hl
        call hk_first
.h:     ld hl,(it_n)
        ld a,h
        or l
        jr z,.cmp
        call hk_ld
        call hk_end             ; top < end <= cur, more lines there
        ld de,(top_line)
        or a
        sbc hl,de
        jr z,.nx
        jr c,.nx
        add hl,de
        ex de,hl
        ld hl,(cur_line)
        or a
        sbc hl,de
        jr c,.cmp
        ld hl,(hon)
        ld de,(hsn)
        or a
        sbc hl,de
        jr c,.nx
        ld de,(dr_l)
        add hl,de
        ld (dr_l),hl
.nx:    call hk_next
        jr .h
.cmp:   ld a,(dr_r)
        ld e,a
        ld d,0
        ld hl,(dr_l)
        or a
        sbc hl,de
        ret z
        ret c
        ld hl,(top_line)
        inc hl
        ld (top_line),hl
        jr .lp
; A = filler rows before line 0 of side hk_side
d_fill0:
        call hk_first
        ld a,h
        or l
        ret z
        call hk_ld
        call hk_end
        ld a,h
        or l
        ld a,0
        ret nz
        ld hl,(hon)
        ld a,h
        or a
        ld a,l
        ret z
        ld a,TROWS
        ret

; the other window follows the active one: its top line, filler rows,
; left column; its cursor on the line next to the active cursor
d_osync:
        ld a,(dm_side)
        xor 1
        ld (hk_side),a          ; map from the active side
        ld a,(dm_tf)
        or a
        ld hl,0
        jr nz,.top              ; the active window shows top fillers
        ld hl,(dg_T)
        call d_map
.top:   ld (top_line),hl
        ld (dm_tf),a
        ld hl,(dg_cl)
        call d_map
        ex de,hl
        ld hl,(top_line)
        or a
        sbc hl,de
        add hl,de
        jr c,.c                 ; (not above the top line)
        ex de,hl
.c:     ex de,hl                ; HL = the line
        call goto_line
        ld hl,(dg_lc)
        ld (leftcol),hl
        ld a,(dm_side)
        ld (hk_side),a
        ret

; HL = line of side hk_side -> HL = the line over there, A = filler rows
; above it
d_map:  ld (mp_t),hl
        ld hl,0
        ld (mp_off),hl
        call hk_first
.lp:    ld hl,(it_n)
        ld a,h
        or l
        jr z,.com
        call hk_ld
        ld hl,(mp_t)
        ld de,(hs0)
        or a
        sbc hl,de
        jr c,.com
        ld de,(hsn)
        or a
        sbc hl,de
        add hl,de
        jr nc,.nx
        ld de,(hon)
        or a
        sbc hl,de
        add hl,de
        jr nc,.fil
        ld de,(ho0)
        add hl,de
        xor a
        ret
.fil:   ex de,hl
        ld hl,(hsn)
        or a
        sbc hl,de
        ld a,h
        or a
        ld a,l
        jr z,.f1
        ld a,TROWS
.f1:    push af
        ld hl,(ho0)
        ld de,(hon)
        add hl,de
        pop af
        ret
.nx:    ld hl,(ho0)
        ld de,(hon)
        add hl,de
        call hk_end
        ex de,hl
        ld hl,(ho0)
        ld bc,(hon)
        add hl,bc
        or a
        sbc hl,de
        ld (mp_off),hl
        call hk_next
        jr .lp
.com:   ld hl,(mp_t)
        ld de,(mp_off)
        add hl,de
        xor a
        ret

; ]c (A = 0) / [c (A = 1): the next / previous change
d_jump: ld (dj_b),a
        ld hl,win_cur
        call rd_aux
        ld (hk_side),a
        ld hl,0xFFFF
        ld (dj_t),hl
        call hk_first
.lp:    ld hl,(it_n)
        ld a,h
        or l
        jr z,.go
        call hk_ld
        ld hl,(hs0)             ; target: its first line (the last one)
        ld de,(tot_lf)
        or a
        sbc hl,de
        add hl,de
        jr c,.t
        ex de,hl
.t:     ld de,(cur_line)
        or a
        sbc hl,de
        jr z,.nx
        add hl,de               ; CF = before the cursor
        push af
        ld a,(dj_b)
        or a
        jr nz,.pv
        pop af
        jr c,.nx                ; ]c: the first one after the cursor
        ld (dj_t),hl
        jr .go
.pv:    pop af
        jr nc,.go               ; [c: the last one before it
        ld (dj_t),hl
.nx:    call hk_next
        jr .lp
.go:    ld hl,(dj_t)
        inc hl
        ld a,h
        or l
        ret z
        dec hl
        jp goto_line


; ---------------------------------------------------------------------
; do (A = 'o'): this block from the other window, dp (A = 'p'): to it
d_dop:  ld (dp_k),a
        ld hl,win_cur
        call rd_aux
        ld (dp_w),a
        ld (hk_side),a
        call hk_first
.f:     ld hl,(it_n)
        ld a,h
        or l
        jr z,.no
        call hk_ld
        ld hl,(cur_line)        ; the cursor in the block (or on the
        ld de,(hs0)             ; line below its filler rows)
        or a
        sbc hl,de
        jr c,.f2
        ld de,(hsn)
        ld a,d
        or e
        jr nz,.f1
        inc de
.f1:    or a
        sbc hl,de
        jr c,.hit
        jr .nx
.f2:    ld de,(hsn)             ; fillers at the end: the last line
        ld a,d
        or e
        jr nz,.nx
        inc hl
        ld a,h
        or l
        jr nz,.nx
        ld hl,(hs0)
        ld de,(tot_lf)
        or a
        sbc hl,de
        jr z,.nx
        jr nc,.hit
.nx:    call hk_next
        jr .f
.no:    ld hl,dm_e6
        jp set_msg
.hit:   ld a,(dp_w)
        ld b,a
        ld a,(dp_k)
        cp 'p'
        jr z,.put
        ld a,b                  ; do: from the other side to this one
        ld (dp_ts),a
        xor 1
        ld (dp_ss),a
        ld hl,(ho0)
        ld (dp_a0),hl
        ld hl,(hon)
        ld (dp_an),hl
        ld hl,(hs0)
        ld (dp_b0),hl
        ld hl,(hsn)
        ld (dp_bn),hl
        jr d_xfer
.put:   ld a,b                  ; dp: from this side to the other one
        ld (dp_ss),a
        xor 1
        ld (dp_ts),a
        ld hl,(hs0)
        ld (dp_a0),hl
        ld hl,(hsn)
        ld (dp_an),hl
        ld hl,(ho0)
        ld (dp_b0),hl
        ld hl,(hon)
        ld (dp_bn),hl

; lines dp_a0.. (dp_an) of side dp_ss replace lines dp_b0.. (dp_bn) of
; side dp_ts; the text goes through a segment of the pool
d_xfer: ld hl,pool_n
        call rd_aux
        or a
        jr nz,.sg
        ld hl,dm_e4
        jp set_msg
.sg:    dec a
        call wr_aux
        ld e,a
        ld d,0
        ld hl,pool
        add hl,de
        call rd_aux
        ld (d_s2),a
        ld ix,win_save
        call far_a
        ld a,(dp_ss)            ; the source lines -> page 2 of d_s2
        call dp_buf
        ld hl,0
        ld (dp_len),hl
        ld hl,(dp_an)
        ld a,h
        or l
        jp z,.tgt
        ld hl,(dp_a0)
        call goto_line
        call cur_pos
        ld (dp_p1),hl
        xor a
        ld (dp_nl),a
        ld hl,(dp_a0)
        ld de,(dp_an)
        add hl,de
        ex de,hl
        ld hl,(tot_lf)
        or a
        sbc hl,de
        jr c,.end
        ex de,hl
        call goto_line
        call cur_pos
        jr .p2
.end:   ld a,1                  ; to the end: an LF is added
        ld (dp_nl),a
        call buf_len
.p2:    ld de,(dp_p1)
        or a
        sbc hl,de
        ld (dp_len),hl
        ld de,0x3FFF
        or a
        sbc hl,de
        jr c,.ok
        ld hl,dm_e7
        call set_msg
        jp .fin
.ok:    ld hl,(dp_p1)
        call goto_pos
        call d_p2on
        ld hl,(ge)
        ld bc,(dp_len)
        call vp_set
        ld de,0x8000
.pc:    push de
        call vpiece
        pop de
        jr z,.pe
        ldir
        jr .pc
.pe:    ld a,(dp_nl)
        or a
        jr z,.pe2
        ld a,LF
        ld (de),a
        ld hl,(dp_len)
        inc hl
        ld (dp_len),hl
.pe2:   call d_p2off
.tgt:   ld a,(dp_ts)            ; the target lines
        call dp_buf
        call begin_cmd
        ld a,(d_s2)
        ld (ib_seg),a
        ld hl,(dp_b0)
        ld de,(tot_lf)
        or a
        sbc hl,de
        jr z,.in
        jr c,.in
        ld hl,(dp_len)          ; after the last line: LF + block - LF
        ld a,h
        or l
        jr z,.fin2
        call buf_len
        call goto_pos
        ld hl,dp_lf
        ld bc,1
        call dp_ins
        ld hl,(dp_len)
        dec hl
        ld b,h
        ld c,l
        jr .ins
.in:    ld hl,(dp_b0)
        call goto_line
        call cur_pos
        ld (dp_p1),hl
        ld hl,(dp_b0)
        ld de,(dp_bn)
        add hl,de
        ex de,hl
        ld hl,(tot_lf)
        or a
        sbc hl,de
        jr c,.tend
        ex de,hl
        call goto_line
        call cur_pos
        ld de,(dp_p1)
        or a
        sbc hl,de
        call dp_del
        ld bc,(dp_len)
        jr .ins
.tend:  call buf_len            ; the target goes to the end
        ld de,(dp_p1)
        or a
        sbc hl,de
        ld bc,(dp_len)
        ld a,b
        or c
        jr nz,.te2
        ld a,d                  ; nothing comes: the LF before goes too
        or e
        jr z,.te1
        inc hl
        dec de
        ld (dp_p1),de
.te1:   call dp_del
        jr .fin2
.te2:   call dp_del
        ld bc,(dp_len)
        dec bc
.ins:   ld hl,0xC000
        call dp_ins
.fin2:  ld a,(seg_aux)
        ld (ib_seg),a
.fin:   ld hl,pool_n            ; the segment back
        call rd_aux
        ld e,a
        inc a
        call wr_aux
        ld d,0
        ld hl,pool
        add hl,de
        ld a,(d_s2)
        call wr_aux
        ld hl,win_cur
        call rd_aux
        ld ix,win_take
        call far_a
        call d_compute
        jp d_redr
; A = side: its buffer becomes the current one
dp_buf: ld e,a
        ld d,0
        ld hl,dg_buf
        add hl,de
        ld a,(hl)
        ld ix,buf_visit
        jp far_a
; HL characters at dp_p1 go
dp_del: ld b,h
        ld c,l
        ld a,b
        or c
        ret z
        push bc
        ld hl,(dp_p1)
        call goto_pos
        pop bc
        ld ix,del_blk
        jp far_a
; BC bytes from HL (page 0 / page 3 = ib_seg) at the cursor
dp_ins: ld ix,ins_block
        jp far_a

dm_e1:  db 'E: diff needs two windows (:sp name)',0
dm_e2:  db 'E: diff needs a machine with 256 KB or more',0
dm_e3:  db 'E: diff needs two different buffers',0
dm_e4:  db 'E: not enough memory for diff',0
dm_e5:  db 'E: too many lines for diff (8192 together)',0
dm_e6:  db 'E: no difference here',0
dm_e7:  db 'E: block too big (16 KB)',0

; variables (in the help segment)
d_s1:   db 0
d_s2:   db 0
d_st1:  db 0
d_ovf:  db 0
d_cnt:  dw 0
d_hp2:  dw 0
d_nA:   dw 0
d_nB:   dw 0
d_hb:   dw 0
d_N:    dw 0
d_M:    dw 0
d_x0:   dw 0
d_y0:   dw 0
my_n:   dw 0
my_m:   dw 0
my_pa:  dw 0
my_pb:  dw 0
my_dl:  dw 0
my_d:   dw 0
my_k:   dw 0
my_bd:  dw 0
my_bp:  dw 0
my_j:   dw 0
my_q:   dw 0
my_x:   dw 0
my_y:   dw 0
my_ep:  dw 0
bs_s:   dw 0
bs_x:   dw 0
bs_y:   dw 0
hk_x:   dw 0
hk_y:   dw 0
hk_t:   db 0
d_hv:   db 0
d_cur:  ds 8
d_hp:   dw 0
d_nh:   dw 0
d_np:   dw 0
hk_side: db 0
hs0:    dw 0
hsn:    dw 0
ho0:    dw 0
hon:    dw 0
hp0:    dw 0
it_n:   dw 0
it_ix:  dw 0
ln_L:   dw 0
ln_md:  db 0
ln_cap: db 0
ln_p:   dw 0
ln_n:   dw 0
ln_tr:  db 0
ln_dst: dw 0
st_p:   dw 0
dt_la:  db 0
dt_lb:  db 0
dt_ta:  db 0
dt_mn:  db 0
dt_pre: db 0
dt_pa:  db 0
dt_ea:  db 0
dt_eb:  db 0
dr_r:   db 0
dr_f0:  db 0
dr_l:   dw 0
mp_t:   dw 0
mp_off: dw 0
dj_b:   db 0
dj_t:   dw 0
dp_k:   db 0
dp_w:   db 0
dp_ss:  db 0
dp_ts:  db 0
dp_nl:  db 0
dp_a0:  dw 0
dp_an:  dw 0
dp_b0:  dw 0
dp_bn:  dw 0
dp_p1:  dw 0
dp_len: dw 0
