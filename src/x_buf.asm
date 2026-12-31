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
        jr buf_new_init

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
        xor a                   ; enough memory: the undo log gets a segment
        ld (useg),a
        ld a,(pool_n)
        cp 3
        jr c,.nu
        call pool_take
        ld (useg),a
.nu:    ld a,(cur_buf)
        ld e,a
        ld d,0
        ld hl,bt_u
        add hl,de
        ld a,(useg)
        ld (hl),a
        call buf_layout
        call buf_clear
        xor a
        ld (no_undo),a
        ld (fname),a
        jp undo_reset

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
        ld a,(useg)
        or a
        jr z,.in
        ld (tend),hl            ; the log in its own segment (page 3)
        ld hl,0xC000
        ld (ub),hl
        ld hl,0xFFF0
        jr .ue
.in:    push hl
        or a
        sbc hl,de
        ld (ub),hl
        ld (tend),hl
        pop hl
.ue:    dec hl
        ld (ue1),hl
        ld bc,-7
        add hl,bc
        ld (ue8),hl
        add hl,bc
        dec hl
        ld (ue16),hl
        dec hl
        ld (ue17),hl
        jp lay_fin

; ---------------------------------------------------------------------
; the text is full: a 1 segment buffer gets a second one from the pool.
; All registers kept.  CF = not possible
x_grow: push af
        push bc
        push de
        push hl
        ld a,(seg_t+1)
        inc a
        jp nz,.no
        ld a,(pool_n)
        or a
        jp z,.no
        call pool_take
        ld (seg_t+1),a
        call bt_sync
        ld hl,(ub)
        ld (o_ub),hl
        ld hl,(tend)
        ld (o_tend),hl
        call buf_layout         ; 2 segments: new hdr, ub, tend
        ld hl,(ub)
        ld de,(o_ub)
        or a
        sbc hl,de
        jr z,.nl                ; (the log has a segment of its own)
        ; the undo log to its new place
        ld hl,(ulmax)
        ld de,(o_ub)
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ex de,hl
        ld de,(ub)
        ld a,b
        or c
        jr z,.nl
        ldir
.nl:    ld hl,(ub)
        ld de,(o_ub)
        or a
        sbc hl,de               ; HL = how far it moved
        ex de,hl
        ld hl,(ulp)
        add hl,de
        ld (ulp),hl
        ld hl,(ulmax)
        add hl,de
        ld (ulmax),hl
        ld hl,(last_ent)
        add hl,de
        ld (last_ent),hl
        ; the text after the gap to the new end
        ld hl,(o_tend)
        ld de,(ge)
        or a
        sbc hl,de
        ld b,h
        ld c,l                  ; BC = bytes after the gap
        ld hl,(tend)
        or a
        sbc hl,bc
        ld (ge),hl
        ld a,b
        or c
        jr z,.ok
        ld hl,(o_tend)
        dec hl
        ld de,(tend)
        dec de
        lddr
.ok:    pop hl
        pop de
        pop bc
        pop af
        or a
        ret
.no:    pop hl
        pop de
        pop bc
        pop af
        scf
        ret

; a 2 segment buffer gives its second segment back if the text fits
; into one.  CF = not possible
buf_shrink:
        ld a,(vbig)
        or a
        scf
        ret nz
        ld a,(seg_t+1)
        inc a
        scf
        ret z
        call buf_len
        ld de,0x8000-0x100-UNDO1-TB
        ex de,hl
        or a
        sbc hl,de
        ret c                   ; too long
        call cur_pos
        push hl
        call buf_len
        call goto_pos           ; all the text before the gap
        ld a,(seg_t+1)
        call pool_put
        ld a,0xFF
        ld (seg_t+1),a
        call bt_sync
        call buf_layout
        ld hl,(tend)
        ld (ge),hl
        ld hl,(ub)              ; the undo log starts again
        ld (ulp),hl
        ld (ulmax),hl
        xor a
        ld (last_ok),a
        pop hl
        call goto_pos
        or a
        ret

; ---------------------------------------------------------------------
; buffer switching.  The current buffer's variables go to its header.
buf_save:
        call big_save
        ld hl,bufv_start
        ld de,(hdr)
        ld bc,bufv_end-bufv_start
        ldir
        jp win_fix

; A = buffer slot: map it and load its variables
buf_load:
        ld (cur_buf),a
        call bt_ptr
        ld a,(hl)
        ld (seg_t),a
        out (0xB1),a
        inc hl
        ld a,(hl)
        ld (seg_t+1),a
        out (0xB2),a
        ld hl,0xBF00
        inc a
        jr nz,.two
        ld hl,0x7F00
.two:   ld de,bufv_start
        ld bc,bufv_end-bufv_start
        ldir
        jp win_fix

; the current buffer's segments into its bt_s entry
bt_sync:
        ld a,(cur_buf)
        call bt_ptr
        ld de,(seg_t)
        ld (hl),e
        inc hl
        ld (hl),d
        ret

; A = slot -> HL = its bt_s entry
bt_ptr: add a,a
        ld e,a
        ld d,0
        ld hl,bt_s
        add hl,de
        ret

; A = slot: make it the current buffer (the old one becomes alternate)
buf_switch:
        ld c,a
        ld a,(cur_buf)
        cp c
        ret z
        ld (alt_buf),a
        push bc
        call buf_save
        pop bc
        ld a,c
        call buf_load
        jp force_redraw

; a new empty buffer becomes the current one.  CF = no memory (message)
buf_create:
        ; a free slot
        ld b,NBUF
        xor a
.sl:    push af
        call bt_ptr
        ld a,(hl)
        or a
        jr z,.free
        pop af
        inc a
        djnz .sl
        ld hl,m_nobuf
        jr err_msg
.free:  pop af
        ld (new_slot),a
        ; memory: from the pool, else a 2 segment buffer shrinks
        ld a,(pool_n)
        or a
        jr nz,.mem
        call buf_shrink         ; the current buffer?
        jr nc,.mem
        ld a,(cur_buf)
        ld (shr_back),a
        ld b,NBUF               ; the other buffers
        xor a
.ol:    push bc
        push af
        call bt_ptr
        ld a,(hl)
        or a
        jr z,.on
        inc hl
        ld a,(hl)
        inc a
        jr z,.on
        pop af
        push af
        call buf_visit
        call buf_shrink
        jr nc,.got
.on:    pop af
        pop bc
        inc a
        djnz .ol
        ld a,(shr_back)
        call buf_visit
        ld hl,m_nomem
        jr err_msg
.got:   pop af
        pop bc
        ld a,(shr_back)
        call buf_visit
.mem:   call segs_get
        push hl
        ld a,(new_slot)
        call bt_ptr
        pop de
        ld (hl),e
        inc hl
        ld (hl),d
        push de
        call buf_save
        ld a,(cur_buf)
        ld (alt_buf),a
        ld a,(new_slot)
        ld (cur_buf),a
        pop hl
        call buf_new_init
        call force_redraw
        or a
        ret
err_msg:
        call set_msg
        scf
        ret

; A = slot: delete that buffer (not the current one)
buf_free:
        call btx_free
        push af
        ld e,a                  ; its undo log segment
        ld d,0
        ld hl,bt_u
        add hl,de
        ld a,(hl)
        ld (hl),0
        or a
        call nz,pool_put
        pop af
        call bt_ptr
        ld a,(hl)
        ld (hl),0
        inc hl
        call pool_put
        ld a,(hl)
        ld (hl),0
        inc a
        ret z
        dec a
        jp pool_put

; ---------------------------------------------------------------------
; header fields of another buffer: A = slot -> HL = its header, mapped
; in page 2 (put page 2 back with hdr_done)
hdr_peek:
        call bt_ptr
        inc hl
        ld a,(hl)
        cp 0xFF
        jr nz,.s2
        dec hl
        ld a,(hl)
.s2:    out (0xB2),a
        ld hl,0xBF00
        ret
hdr_done:
        push af
        ld a,(seg_t+1)
        out (0xB2),a
        pop af
        ret

; A = slot: Z = it exists
bt_used:
        call bt_ptr
        ld a,(hl)
        or a
        jr z,.n
        xor a
        ret
.n:     inc a
        ret

; A = slot: Z = that buffer is modified (it may be the current one)
buf_modq:
        ld c,a
        ld a,(cur_buf)
        cp c
        jr nz,.o
        ld a,(modified)
        jr .t
.o:     ld a,c
        call hdr_peek
        ld de,modified-bufv_start
        add hl,de
        ld a,(hl)
        call hdr_done
.t:     or a
        jr z,.n
        xor a
        ret
.n:     inc a
        ret

; argname (length-prefixed) -> A = slot of a buffer with that name.
; CF = none
buf_find:
        ld b,0
.lp:    push bc
        ld a,b
        call bt_used
        jr nz,.nx
        ld a,b
        ld c,a
        ld a,(cur_buf)
        cp c
        ld hl,fname
        jr z,.cmp
        ld a,c
        call hdr_peek
        ld de,fname-bufv_start
        add hl,de
.cmp:   ld de,argname
        ld a,(de)
        or a
        jr z,.ne
        inc a
        ld b,a                  ; length byte + name
.c:     ld a,(de)
        cp (hl)
        jr nz,.ne
        inc hl
        inc de
        djnz .c
        call hdr_done
        pop bc
        ld a,b
        or a
        ret
.ne:    call hdr_done
.nx:    pop bc
        inc b
        ld a,b
        cp NBUF
        jr c,.lp
        scf
        ret

; ---------------------------------------------------------------------
;  :e name : an open buffer with that name, else a new buffer (the
; current one is reused when it is empty and unnamed, or when there is
; no memory and it is not modified)
x_edit: call get_arg_name
        jp z,ex_e               ; :e / :e! : this buffer
        ld a,(ex_bang)
        or a
        jp nz,ex_e              ; :e! name: replace this buffer
        ld hl,(argname)         ; (L = the length, H = the first sign)
        ld a,h
        cp '#'
        jr nz,.n
        dec l
        jp z,x_alt
.n:     call buf_find
        jp nc,buf_switch
        call cur_empty
        jp z,ex_e
        call buf_create
        jp nc,ex_e
        ld a,(modified)         ; no memory: reuse an unmodified buffer
        or a
        ret nz
        call clear_msg
        jp ex_e
; Z = the current buffer is empty, unnamed and not modified
cur_empty:
        ld a,(modified)
        or a
        ret nz
        ld a,(fname)
        or a
        ret nz
        call buf_len
        ld a,h
        or l
        ret

; :enew : a new empty buffer
x_enew: call cur_empty
        ret z
        call buf_create
        ret nc
        ld a,(modified)
        or a
        ret nz
        call clear_msg
        jp ex_new

; ---------------------------------------------------------------------
; quitting.  :q :q! :qa :qa! :wq :x :wqa :xa
x_quit: ld a,(win_n)            ; 2 windows: this one closes
        dec a
        jp nz,win_close
        ld a,(ex_bang)
        or a
        jp nz,quit_editor
        ld a,(modified)
        or a
        jp nz,not_saved
x_qchk: ld a,(win_n)
        dec a
        jp nz,win_close
        call others_saved
        ret nz
        jp quit_editor
x_qa:   ld a,(ex_bang)
        or a
        jp nz,quit_editor
        jr x_quit
x_wq:   call ex_w
        ret nz
        jr x_qchk
x_x:    ld a,(modified)
        or a
        jr z,x_qchk
        jr x_wq
x_wqa:  call x_wa
        ret nz
        jp quit_editor

; :wa : write every modified buffer.  NZ = one failed
x_wa:   ld a,(cur_buf)
        ld (wa_back),a
        xor a
        ld (wa_err),a
        ld b,0
.lp:    push bc
        ld a,b
        call bt_used
        jr nz,.nx
        ld a,b
        call buf_modq
        jr nz,.nx
        pop bc
        push bc
        ld a,b
        call buf_visit
        ld a,(fname)
        or a
        jr z,.noname
        ld hl,(ex_arg)          ; no argument: write to its own name
        ld (hl),0
        call ex_w
        jr z,.nx
.noname:
        ld a,1
        ld (wa_err),a
.nx:    pop bc
        inc b
        ld a,b
        cp NBUF
        jr c,.lp
        ld a,(wa_back)
        call buf_visit
        call force_redraw
        ld a,(wa_err)
        or a
        ret z
        ld hl,m_e141
        call set_msg
        or 1
        ret
; A = slot: make it current without touching the alternate buffer
buf_visit:
        ld c,a
        ld a,(cur_buf)
        cp c
        ret z
        push bc
        call buf_save
        pop bc
        ld a,c
        jp buf_load

; Ctrl-^ / :b# / :e # : the alternate buffer
x_alt:  ld a,(alt_buf)
        ld c,a
        ld a,(cur_buf)
        cp c
        ret z
        ld a,c
        call bt_used
        jr nz,.no
        ld a,c
        jp buf_switch
.no:    ld hl,m_noalt
        jp set_msg

; :b N  :b#  :b name
x_b:    ld hl,(ex_arg)
        ld a,(hl)
        or a
        ret z
        cp '#'
        jr z,x_alt
        cp '0'
        jr c,.name
        cp '9'+1
        jr nc,.name
        call parse_num
        ld a,h
        or a
        jr nz,.bad
        ld a,l
        dec a
        cp NBUF
        jr nc,.bad
        push af
        call bt_used
        pop bc
        jr nz,.bad
        ld a,b
        jp buf_switch
.name:  call get_arg_name
        call buf_find
        jp nc,buf_switch
.bad:   ld hl,m_nobufn
        jp set_msg

; :bn / :bp
x_bn:   ld c,1
        jr bnp
x_bp:   ld c,NBUF-1
bnp:    ld a,(cur_buf)
        ld b,NBUF-1
.lp:    add a,c
        and NBUF-1
        push af
        push bc
        call bt_used
        pop bc
        jr z,.go
        pop af
        djnz .lp
        ret
.go:    pop af
        jp buf_switch

; :bd[!] [N]
x_bd:   ld a,(cur_buf)
        ld (bd_slot),a
        ld hl,(ex_arg)
        ld a,(hl)
        cp '0'
        jr c,.cur
        cp '9'+1
        jr nc,.cur
        call parse_num
        ld a,l
        dec a
        cp NBUF
        jr nc,.bad
        ld (bd_slot),a
        call bt_used
        jr nz,.bad
.cur:   ld a,(ex_bang)
        or a
        jr nz,.go
        ld a,(bd_slot)
        call buf_modq
        jr nz,.go
        ld hl,m_e89
        jp set_msg
.go:    ld a,(bd_slot)
        ld c,a
        ld a,(cur_buf)
        cp c
        jr nz,.other
        ; the current one: go to another buffer first
        call bnp_any
        jr c,.last
        push bc
        call buf_switch
        pop bc
.other: ld a,(bd_slot)
        call win_fixbuf
        ld a,(bd_slot)
        call buf_free
        jp force_redraw
.last:  ; the only buffer: it becomes empty
        call buf_clear
        call undo_reset
        xor a
        ld (fname),a
        ret
.bad:   ld hl,m_nobufn
        jp set_msg
; another buffer than the current -> A.  CF = none
bnp_any:
        ld a,(alt_buf)
        ld c,a
        ld a,(cur_buf)
        cp c
        jr z,.s
        ld a,c
        push af
        call bt_used
        pop bc
        ld a,b
        ret z
.s:     ld a,(cur_buf)
        ld b,NBUF-1
.lp:    inc a
        and NBUF-1
        push af
        push bc
        call bt_used
        pop bc
        jr z,.g
        pop af
        djnz .lp
        scf
        ret
.g:     pop af
        or a
        ret

; A = 0: Z if no other buffer is modified, else HL = message (with !)
; -> Z = all saved (except the current one)
others_saved:
        ld b,0
.lp:    ld a,(cur_buf)
        cp b
        jr z,.nx
        ld a,b
        push bc
        call bt_used
        pop bc
        jr nz,.nx
        ld a,b
        push bc
        call buf_modq
        pop bc
        jr z,.mod
.nx:    inc b
        ld a,b
        cp NBUF
        jr c,.lp
        xor a
        ret
.mod:   ld a,b
        ld (bd_slot),a
        ld hl,m_e162
        call set_msg            ; DE = its end
        ld a,(bd_slot)
        inc a
        ld l,a
        ld h,0
        call fmt_dec
        xor a
        ld (de),a
        or 1
        ret

; :ls / :buffers / :files
x_ls:   xor a
        ld (hrow),a
        ld b,0
.lp:    push bc
        ld a,b
        call bt_used
        jr nz,.nx
        call ls_row
        ld a,(hrow)
        push af
        call blit_row
        pop af
        inc a
        ld (hrow),a
        cp TROWS
        call nc,ls_more         ; the screen is full
.nx:    pop bc
        inc b
        ld a,b
        cp NBUF
        jr c,.lp
        ; the rest of the screen: blank
x_ls_end:
.bl:    ld a,(hrow)
        cp TROWS
        jr nc,.st
        call blank_lb
        ld a,(hrow)
        call blit_row
        ld hl,hrow
        inc (hl)
        jr .bl
.st:    call blank_lb
        ld hl,m_presskey
        ld de,linebuf
        call copy_z
        ld a,CM_STAT
        ld (row_mask),a
        ld a,TROWS
        call blit_row
        call wait_key
        jp force_redraw
ls_more:
        call blank_lb
        ld hl,m_more
        ld de,linebuf
        call copy_z
        ld a,CM_STAT
        ld (row_mask),a
        ld a,TROWS
        call blit_row
        call wait_key
        xor a
        ld (hrow),a
        ret
blank_lb:
        ld hl,linebuf
        ld de,linebuf+1
        ld bc,COLS-1
        ld (hl),' '
        ldir
        ld a,0xFF
        ld (row_curs),a
        xor a
        ld (row_mask),a
        ret
; B = slot: its row in linebuf:  "  2 %a + "name"   line 5"
ls_row: push bc
        call blank_lb
        pop bc
        ld a,b
        ld (bd_slot),a
        ld de,linebuf+1
        cp 9
        jr nc,.w2
        inc de                  ; right aligned
.w2:    ld l,b
        inc l
        ld h,0
        call fmt_dec
        ld de,linebuf+4
        ld a,(cur_buf)
        cp b
        ld a,'%'
        jr z,.f
        ld a,(alt_buf)
        cp b
        ld a,'#'
        jr z,.f
        ld a,' '
.f:     ld (de),a
        inc de
        ld a,(bd_slot)
        push de
        call buf_modq
        pop de
        inc de
        ld a,'+'
        jr z,.m
        ld a,' '
.m:     ld (de),a
        inc de
        inc de
        ld a,'"'
        ld (de),a
        inc de
        ; name and line from the header (or the current variables)
        ld a,(cur_buf)
        ld c,a
        ld a,(bd_slot)
        cp c
        ld hl,bufv_start
        jr z,.h
        push de
        call hdr_peek
        pop de
.h:     push hl
        ld bc,fname-bufv_start
        add hl,bc
        ld a,(hl)
        or a
        jr nz,.nm
        ld hl,m_noname
        call copy_z
        jr .ne
.nm:    ld b,a
.c:     inc hl
        ld a,(hl)
        ld (de),a
        inc de
        djnz .c
.ne:    ld a,'"'
        ld (de),a
        ld de,linebuf+40
        ld hl,m_line
        call copy_z
        pop hl
        ld bc,cur_line-bufv_start
        add hl,bc
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        inc hl
        call fmt_dec
        jp hdr_done

