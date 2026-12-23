; =====================================================================
;  start-up code run once from the help segment's yank area (via far3),
;  before the font, the shadow and the registers take that memory
; =====================================================================
; at start (via far3): a big machine gives the registers a segment of
; their own (15 KB), else they share the help segment; then the diff
; and sort code gets one too (copied there from after the help data)
heap_init:
        ld a,(seg_yk)
        ld (seg_hp),a
        ld de,YANK_B
        call .n
        jr c,.sh
        ld (seg_hp),a
        call .n
        jr c,.nd
        ld (seg_dx),a
        out (0xB2),a
        ld hl,aux2_end
        ld de,0x8000
        ld bc,A3N
        ldir
        call sys_out
.nd:    ld de,0xC000
.sh:    ld hl,heap_end
        ld a,e
        call wr_aux
        inc hl
        ld a,d
        jp wr_aux
; CF = fewer than 6 free segments, else A = one of them
.n:     ld hl,pool_n
        call rd_aux
        cp 6
        ret c
        ld ix,pool_take
        jp far_a
