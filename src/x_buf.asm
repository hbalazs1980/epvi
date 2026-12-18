; =====================================================================
;  aux code: buffers.  Each buffer has 1 or 2 segments of its own in
;  pages 1-2: text TB..tend, undo log ub..hdr, header hdr..+256 (the
;  per-buffer variables while the buffer is not the current one).
; =====================================================================

; the first buffer at start.  CF = no memory
x_buf_first:
        xor a
        ld (cur_buf),a
        call segs_get
        ret c
        ld (bt_s),hl
        jp buf_new_init

; HL = segments from the pool (L = page 1, H = page 2 or FF): 2 if
; possible.  CF = the pool is empty
segs_get:
        ld a,(pool_n)
        or a
        scf
        ret z
        call pool_take
        ld l,a
        ld h,0xFF
        ld a,(pool_n)
        or a
        ret z
        call pool_take
        ld h,a
        or a
        ret
pool_take:
        ld a,(pool_n)
        dec a
        ld (pool_n),a
        push hl
        ld e,a
        ld d,0
        ld hl,pool
        add hl,de
        ld a,(hl)
        pop hl
        ret
; A = segment back to the pool
pool_put:
        push hl
        push de
        ld c,a
        ld a,(pool_n)
        ld e,a
        inc a
        ld (pool_n),a
        ld d,0
        ld hl,pool
        add hl,de
        ld (hl),c
        pop de
        pop hl
        ret

; HL = segments: they become the current buffer (empty)
buf_new_init:
        ld (seg_t),hl
        call buf_layout
        call buf_clear
        xor a
        ld (no_undo),a
        ld (fname),a
        call undo_reset
        ret

; map seg_t into pages 1-2, set hdr, ub, tend and the undo limits
buf_layout:
        ld a,(seg_t)
        out (0xB1),a
        ld a,(seg_t+1)
        out (0xB2),a
        ld hl,0x8000-0x100
        ld de,UNDO1
        inc a
        jr z,.one
        ld hl,0xC000-0x100
        ld de,UNDO2
.one:   ld (hdr),hl
        dec hl
        ld (ue1),hl
        ld bc,-7
        add hl,bc
        ld (ue8),hl
        add hl,bc
        dec hl
        ld (ue16),hl
        dec hl
        ld (ue17),hl
        ld hl,(hdr)
        or a
        sbc hl,de
        ld (ub),hl
        ld (tend),hl
        ret
