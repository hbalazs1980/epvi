; =====================================================================
;  :sort [!] [i] [u] [n]  (help segment, big machines; via far3)
;  The lines are copied to a pool segment (page 2) with an index of
;  their starts after them, heap sorted (ties: original order, so the
;  sort is stable), written in order to a second segment (page 1), and
;  that replaces the lines as one undoable change.
; =====================================================================
s_sort: ld a,(seg_hp)
        ld hl,seg_yk
        cp (hl)
        ld hl,so_e1
        jp z,set_msg
        xor a                   ; options
        ld (so_i),a
        ld (so_u),a
        ld (so_n),a
        ld a,(ex_bang)
        ld (so_r),a
        ld hl,(ex_arg)
.op:    ld a,(hl)
        inc hl
        or a
        jr z,.ope
        cp ' '
        jr z,.op
        ld de,so_i
        cp 'i'
        jr z,.set
        ld de,so_u
        cp 'u'
        jr z,.set
        ld de,so_n
        cp 'n'
        jr z,.set
        ld hl,m_badopt
        jp set_msg
.set:   ld a,1
        ld (de),a
        jr .op
.ope:   ld a,(ex_nr)            ; no range: all lines
        or a
        jr nz,.rg
        ld hl,0
        ld (ex_l1),hl
        ld hl,(tot_lf)
        ld (ex_l2),hl
.rg:    ld hl,(ex_l2)
        ld de,(ex_l1)
        or a
        sbc hl,de
        ret z                   ; one line
        inc hl
        ld (so_cnt),hl
        ; the text of the lines: so_p1, so_len, so_nl (no LF at the end)
        ld hl,(ex_l1)
        call goto_line
        call cur_pos
        ld (so_p1),hl
        xor a
        ld (so_nl),a
        ld hl,(ex_l2)
        ld de,(tot_lf)
        or a
        sbc hl,de
        jr c,.mid
        ld a,1
        ld (so_nl),a
        call buf_len
        jr .p2
.mid:   ld hl,(ex_l2)
        inc hl
        call goto_line
        call cur_pos
.p2:    ld de,(so_p1)
        or a
        sbc hl,de
        ld (so_len),hl
        ld de,(so_cnt)          ; text + LF + index must fit 16 KB
        add hl,de
        add hl,de
        inc hl
        inc hl
        ld de,0x4000
        or a
        sbc hl,de
        ld hl,so_e3
        jp nc,set_msg
        ld hl,pool_n            ; take two segments
        call rd_aux
        cp 2
        ld hl,so_e2
        jp c,set_msg
        sub 2
        ld hl,pool_n
        call wr_aux
        ld e,a
        ld d,0
        ld hl,pool
        add hl,de
        call rd_aux
        ld (d_s2),a             ; page 2: text + index
        inc hl
        call rd_aux
        ld (so_s2),a            ; page 1: the result
        ; copy the lines to 0x8000
        ld hl,(so_p1)
        call goto_pos
        call d_p2on
        ld hl,(ge)
        ld bc,(so_len)
        call vp_set
        ld a,LF                 ; (so_val looks before a line)
        ld (0x8000),a
        ld de,0x8001
.pc:    push de
        call vpiece
        pop de
        jr z,.pe
        ldir
        jr .pc
.pe:    ld a,(so_nl)
        or a
        jr z,.pe2
        ld a,LF
        ld (de),a
        inc de
        ld hl,(so_len)
        inc hl
        ld (so_len),hl
.pe2:   ld (so_idx),de          ; the index: line starts
        ld hl,0x8001
        ld bc,(so_len)
.ix:    ex de,hl
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ex de,hl
        ld a,LF
        cpir
        jp pe,.ix
        ; heap sort the index
        call so_heap
        ; write the result to 0x4000 (so_s2 in page 1)
        ld a,(so_s2)
        out (0xB1),a
        ld de,0x4000
        ld hl,(so_idx)
        ld (so_ip),hl
        ld hl,(so_cnt)
        ld (so_k),hl
        ld hl,0
        ld (so_prev),hl
.out:   ld hl,(so_ip)
        ld a,(hl)
        inc hl
        ld b,(hl)
        inc hl
        ld (so_ip),hl
        ld c,a                  ; BC = line
        ld a,(so_u)
        or a
        jr z,.cp
        ld hl,(so_prev)
        ld a,h
        or l
        jr z,.cp
        push de
        push bc
        ld d,b
        ld e,c
        call so_key
        pop bc
        pop de
        jr z,.skp               ; the same as the one before
.cp:    ld (so_prev),bc
        ld h,b
        ld l,c
        push hl
        ld bc,0
        ld a,LF
        cpir                    ; BC = -(length with the LF)
        pop hl
        xor a
        sub c
        ld c,a
        ld a,0
        sbc a,b
        ld b,a
        ldir
.skp:   ld hl,(so_k)
        dec hl
        ld (so_k),hl
        ld a,h
        or l
        jr nz,.out
        ex de,hl
        ld de,0x4000
        or a
        sbc hl,de
        ld (so_olen),hl
        call d_p2off            ; text back in pages 1-2
        ; replace the lines
        call begin_cmd
        ld hl,(so_p1)
        call goto_pos
        ld hl,(so_len)
        ld a,(so_nl)
        ld c,a
        ld b,0
        or a
        sbc hl,bc
        ld b,h
        ld c,l
        ld ix,del_blk
        call far_a
        ld a,(so_s2)
        ld (ib_seg),a
        ld hl,(so_olen)
        ld a,(so_nl)
        ld c,a
        ld b,0
        or a
        sbc hl,bc
        ld b,h
        ld c,l
        ld hl,0xC000
        ld ix,ins_block
        call far_a
        ld a,(seg_aux)
        ld (ib_seg),a
        ld hl,pool_n            ; the segments back
        call rd_aux
        ld e,a
        add a,2
        call wr_aux
        ld d,0
        ld hl,pool
        add hl,de
        ld a,(d_s2)
        call wr_aux
        inc hl
        ld a,(so_s2)
        call wr_aux
        ld hl,(ex_l1)
        call goto_line
        jp first_nb

; compare the lines at DE and HL (so_i, so_n): Z = same key,
; CF = DE's key first (so_r reverses)
so_key: ld a,(so_n)
        or a
        jr nz,.num
        ld a,(so_i)
        or a
        jr nz,.lp
.fs:    ld a,(de)               ; case counts: the fast loop
        cp (hl)
        jr nz,.fn
        cp LF
        ret z
        inc de
        inc hl
        jr .fs
.fn:    ld c,a
        ld a,(hl)
        jr .ne
.lp:    ld a,(de)
        call so_lc
        ld c,a
        ld a,(hl)
        call so_lc
        cp c                    ; CF = (HL) < (DE)
        jr nz,.ne
        cp LF
        ret z
        inc de
        inc hl
        jr .lp
.ne:    cp LF                   ; LF = shortest
        jr z,.hfirst
        ld a,c
        cp LF
        jr z,.dfirst
        ld a,(hl)               ; again, for the order
        call so_lc
        cp c
        jr c,.hfirst
.dfirst:
        ld a,(so_r)
        or a
        jr nz,.h2
.d2:    scf                     ; NZ, CF
        ld a,1
        or a
        scf
        ret
.hfirst:
        ld a,(so_r)
        or a
        jr nz,.d2
.h2:    ld a,1                  ; NZ, NC
        or a
        ret
.num:   push hl
        ex de,hl
        call so_val
        pop hl
        push de                 ; DE's value
        call so_val
        pop hl                  ; HL = DE's value, DE = HL's value
        or a
        sbc hl,de
        ret z
        jr c,.dfirst
        jr .hfirst
so_lc:  ld b,a
        ld a,(so_i)
        or a
        ld a,b
        ret z
        cp 'A'
        ret c
        cp 'Z'+1
        ret nc
        or 0x20
        ret
; HL = line: DE = its first number + 0x8000 (0 = none; -32768..32767)
so_val: ld a,(hl)
        cp LF
        jr z,.none
        sub '0'
        cp 10
        jr c,.dg
        inc hl
        jr so_val
.none:  ld de,0
        ret
.dg:    dec hl                  ; a '-' before it?
        ld a,(hl)
        inc hl
        sub '-'
        push af
        ld de,0
.d1:    ld a,(hl)
        sub '0'
        cp 10
        jr nc,.de
        inc hl
        push hl
        ld h,d
        ld l,e
        add hl,hl
        add hl,hl
        add hl,de
        add hl,hl
        ld e,a
        ld d,0
        add hl,de
        ex de,hl
        pop hl
        jr .d1
.de:    pop af
        jr nz,.pos
        ld hl,0
        or a
        sbc hl,de
        ex de,hl
.pos:   ld hl,0x8000
        add hl,de
        ex de,hl
        ld a,d                  ; never 0 (none)
        or e
        ret nz
        inc de
        ret

; compare entries i and j (index numbers from 1, in HL / DE):
; CF = entry HL goes after entry DE   (key, then the address)
so_gt:  call so_ent
        push bc
        ex de,hl
        call so_ent
        pop hl                  ; HL = line i, BC = line j
        push hl
        push bc
        ld d,b
        ld e,c                  ; DE = j, HL = i
        call so_key             ; CF = j first
        pop de
        pop hl
        ret nz
        ld a,(so_r)             ; same key: the later address goes after
        or a                    ; (reversed with !)
        jr nz,.r
        ex de,hl
.r:     or a
        sbc hl,de               ; j - i: CF = i after j
        ret
; HL = entry number -> BC = its line (HL = its address)
so_ent: dec hl
        add hl,hl
        ld bc,(so_idx)
        add hl,bc
        ld c,(hl)
        inc hl
        ld b,(hl)
        dec hl
        ret
; swap entries HL, DE
so_swp: call so_ent
        push hl
        push bc
        ex de,hl
        call so_ent
        pop de                  ; DE = line of the first
        ld (hl),e
        inc hl
        ld (hl),d
        pop hl
        ld (hl),c
        inc hl
        ld (hl),b
        ret

so_heap:
        ld hl,(so_cnt)          ; build: k = n/2 .. 1
        srl h
        rr l
.b:     call pk
        ld a,h
        or l
        jr z,.s
        ld (so_k),hl
        ld de,(so_cnt)
        call so_sift
        ld hl,(so_k)
        dec hl
        jr .b
.s:     ld hl,(so_cnt)          ; sort: swap 1 and m, sift 1 in m-1
.sl:    call pk
        ld de,1
        or a
        sbc hl,de
        ret z
        add hl,de
        push hl
        call so_swp
        pop hl
        dec hl
        push hl
        ex de,hl
        ld hl,1
        call so_sift
        pop hl
        jr .sl
; sift entry HL down in a heap of DE entries
so_sift:
        ld (so_m),de
.lp:    ld (so_j),hl
        add hl,hl               ; child c = 2j
        ex de,hl
        ld hl,(so_m)
        or a
        sbc hl,de
        ret c                   ; no child
        jr z,.one
        ld h,d                  ; two: the bigger one
        ld l,e
        inc de
        push hl
        push de
        call so_gt              ; CF = 2j after 2j+1
        pop de
        pop hl
        jr c,.one2
        ex de,hl
.one2:  ex de,hl                ; DE = the bigger child
        jr .cmp
.one:
.cmp:   push de
        ld hl,(so_j)
        call so_gt              ; CF = j after child: stop
        pop de
        ret c
        push de
        ld hl,(so_j)
        call so_swp
        pop hl
        jr .lp

so_e1:  db 'E: :sort needs a machine with 256 KB or more',0
so_e2:  db 'E: not enough memory for :sort',0
so_e3:  db 'E: too big for :sort (16 KB)',0
so_i:   db 0
so_u:   db 0
so_n:   db 0
so_r:   db 0
so_nl:  db 0
so_s2:  db 0
so_cnt: dw 0
so_p1:  dw 0
so_len: dw 0
so_olen: dw 0
so_idx: dw 0
so_ip:  dw 0
so_k:   dw 0
so_m:   dw 0
so_j:   dw 0
so_prev: dw 0
