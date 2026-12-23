; =====================================================================
;  undo / redo log in the aux segment (page 3, UNDO_B..UNDO_E)
;  entry: [type][pos:2][len:2] data[len] [len:2][type]
;  type 1 = inserted text, 2 = deleted text, 3 = group mark (len 0)
; =====================================================================
U_INS   equ 1
U_DEL   equ 2
U_MARK  equ 3

; (page 3: the segment of the code that runs now: aux, or help / diff
; code in a far3 / farD call)
map_aux:
        push af
        ld a,(fseg)
        ld (cur_p3),a
        out (0xB3),a
        pop af
        ret

; the undo log in page 3 when it has a segment of its own (useg)
map_log:
        push af
        ld a,(useg)
        or a
        jr z,.t
        ld (cur_p3),a
        out (0xB3),a
.t:     pop af
        ret
undo_reset:
        ld hl,(ub)
        ld (ulp),hl
        ld (ulmax),hl
        xor a
        ld (last_ok),a
        jp x_marks_reset

; start of a normal mode command: the next change opens a new group
begin_cmd:
        ld a,(log_off)          ; a command that could not be logged ended
        cp 2
        jr nz,.b
        xor a
        ld (log_off),a
.b:     call cur_pos
        ld (mark_pos),hl
        ld a,1
        ld (mark_pending),a
        ret

; A = inserted character (at the cursor position, before gs moves)
log_ins:
        ld (lg_ch),a
        ld a,(log_off)
        or a
        ret nz
        push hl
        push de
        push bc
        call map_log
        call log_prep
        call cur_pos
        ld (lg_pos),hl
        ; merge: last entry is an insert that ends here
        ld a,(last_ok)
        or a
        jr z,.new
        ld ix,(last_ent)
        ld a,(ix+0)
        cp U_INS
        jr nz,.new
        ld l,(ix+1)
        ld h,(ix+2)
        ld e,(ix+3)
        ld d,(ix+4)
        add hl,de
        ld de,(lg_pos)
        or a
        sbc hl,de
        jr nz,.new
        call log_grow
        jr c,.new
        jr .done
.new:   ld a,U_INS
        call log_new
.done:  call map_aux
        pop bc
        pop de
        pop hl
        ret

; A = deleted character (the one under the cursor)
log_del:
        ld (lg_ch),a
        ld a,(log_off)
        or a
        ret nz
        push hl
        push de
        push bc
        call map_log
        call log_prep
        call cur_pos
        ld (lg_pos),hl
        ld a,(last_ok)
        or a
        jr z,.new
        ld ix,(last_ent)
        ld a,(ix+0)
        cp U_DEL
        jr nz,.ins
        ; a delete at the same position: append
        ld l,(ix+1)
        ld h,(ix+2)
        ld de,(lg_pos)
        or a
        sbc hl,de
        jr nz,.new
        call log_grow
        jr c,.new
        jr .done
.ins:   cp U_INS
        jr nz,.new
        ; deleting the last typed character: shrink the insert
        ld l,(ix+1)
        ld h,(ix+2)
        ld e,(ix+3)
        ld d,(ix+4)
        add hl,de
        dec hl
        ld de,(lg_pos)
        or a
        sbc hl,de
        jr nz,.new
        ld hl,(ulp)
        ld de,-4
        add hl,de               ; last data byte
        ld a,(lg_ch)
        cp (hl)
        jr nz,.new
        call log_shrink
        jr .done
.new:   ld a,U_DEL
        call log_new
.done:  call map_aux
        pop bc
        pop de
        pop hl
        ret

; before a logged change: drop the redo part, push a pending mark
log_prep:
        ld hl,(ulp)
        ld (ulmax),hl
        ld a,(mark_pending)
        or a
        ret z
        xor a
        ld (mark_pending),a
        ld hl,(ulp)
        ld de,(ue8)
        or a
        sbc hl,de
        call nc,log_overflow
        ld hl,(ulp)
        ld (hl),U_MARK
        inc hl
        ld de,(mark_pos)
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        xor a
        ld b,4
.z:     ld (hl),a
        inc hl
        djnz .z
        ld (hl),U_MARK
        inc hl
        ld (ulp),hl
        ld (ulmax),hl
        ld (grp_st),hl
        xor a
        ld (last_ok),a
        ret

; no room for the next entry.  Nothing logged yet in this command: the
; log starts again with it (CF = 0).  Else the command cannot be undone
; as a whole: the log is emptied and the rest of it is not logged (CF)
log_full:
        ld hl,(ulp)
        ld de,(grp_st)
        or a
        sbc hl,de
        jr z,.re
        call log_overflow
        ld a,2
        ld (log_off),a          ; (begin_cmd clears it)
        scf
        ret
.re:    call log_overflow
        ld a,1
        ld (mark_pending),a
        call log_prep
        or a
        ret
; the log is full: start it again (older changes cannot be undone)
log_overflow:
        ld hl,(ub)
        ld (ulp),hl
        ld (ulmax),hl
        xor a
        ld (last_ok),a
        ld a,1
        ld (undo_lost),a
        ret

; A = type: new entry with lg_pos, len 1, data lg_ch
log_new:
        ld c,a
        ld hl,(ulp)
        ld de,(ue17)
        or a
        sbc hl,de
        jr c,.room
        push bc
        call log_full
        pop bc
        ret c
.room:  ld hl,(ulp)
        ld (last_ent),hl
        ld (hl),c
        inc hl
        ld de,(lg_pos)
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld (hl),1
        inc hl
        ld (hl),0
        inc hl
        ld a,(lg_ch)
        ld (hl),a
        inc hl
        ld (hl),1
        inc hl
        ld (hl),0
        inc hl
        ld (hl),c
        inc hl
        ld (ulp),hl
        ld (ulmax),hl
        ld a,1
        ld (last_ok),a
        ret

; append lg_ch to the last entry (IX).  CF = no room
log_grow:
        ld hl,(ulp)
        ld de,(ue1)
        or a
        sbc hl,de
        ccf
        ret c
        ld hl,(ulp)
        dec hl
        ld b,(hl)               ; type
        dec hl
        dec hl
        ld a,(lg_ch)
        ld (hl),a               ; data byte over the old trailer
        inc hl
        ld e,(ix+3)
        ld d,(ix+4)
        inc de
        ld (ix+3),e
        ld (ix+4),d
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld (hl),b
        inc hl
        ld (ulp),hl
        ld (ulmax),hl
        or a
        ret

; remove the last data byte of the last entry (IX); drop it if empty
log_shrink:
        ld e,(ix+3)
        ld d,(ix+4)
        dec de
        ld a,d
        or e
        jr z,.drop
        ld (ix+3),e
        ld (ix+4),d
        ld hl,(ulp)
        dec hl
        ld b,(hl)               ; type
        ld hl,(ulp)
        ld bc,-4
        add hl,bc
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld a,(ix+0)
        ld (hl),a
        inc hl
        ld (ulp),hl
        ld (ulmax),hl
        ret
.drop:  ld hl,(last_ent)
        ld (ulp),hl
        ld (ulmax),hl
        xor a
        ld (last_ok),a
        ret

; ---------------------------------------------------------------------
; u: undo one group.  CF = nothing to undo
do_undo:
        call pk
        call map_aux
        ld hl,(ulp)
        ld de,(ub)
        or a
        sbc hl,de
        scf
        ret z
        ld a,1
        ld (log_off),a
.lp:    call map_log
        ld hl,(ulp)
        dec hl
        ld a,(hl)               ; type
        dec hl
        ld d,(hl)
        dec hl
        ld e,(hl)               ; DE = len
        or a
        sbc hl,de
        ld bc,-5
        add hl,bc               ; HL = entry start
        ld (ulp),hl
        ld (ue_len),de
        cp U_MARK
        jr z,.mark
        push af
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        inc hl
        inc hl
        ld (ue_data),hl
        ex de,hl
        ld (ue_pos),hl
        call map_aux
        call goto_pos
        pop af
        cp U_INS
        jr nz,.redel
        ld bc,(ue_len)          ; undo an insert: delete it
        call del_n
        jr .lp
.redel: call ue_insert          ; undo a delete: insert the text again
        jr .lp
.mark:  inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        ld ix,u_cur             ; the cursor (help segment)
        call far3
        jr undo_end

; Ctrl-R: redo one group.  CF = nothing to redo
do_redo:
        call map_aux
        ld hl,(ulp)
        ld de,(ulmax)
        or a
        sbc hl,de
        scf
        ret z
        ld a,1
        ld (log_off),a
        ld hl,(ulp)
        ld de,8                 ; skip the group mark
        add hl,de
.lp:    ld (ulp),hl
        ld de,(ulmax)
        or a
        sbc hl,de
        jr z,.end
        call map_log
        ld hl,(ulp)
        ld a,(hl)
        cp U_MARK
        jr z,.end
        push af
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld c,(hl)
        inc hl
        ld b,(hl)
        inc hl
        ld (ue_data),hl
        ld (ue_len),bc
        add hl,bc
        inc hl
        inc hl
        inc hl
        ld (ue_next),hl
        ex de,hl
        ld (ue_pos),hl
        call map_aux
        call goto_pos
        pop af
        cp U_INS
        jr nz,.del
        call ue_insert
        jr .nx
.del:   ld bc,(ue_len)
        call del_n
.nx:    ld hl,(ue_pos)
        call goto_pos
        ld hl,(ue_next)
        jr .lp
.end:
undo_end:
        call map_aux
        xor a
        ld (log_off),a
        ld (last_ok),a
        inc a
        ld (modified),a
        call clamp_normal
        call set_want
        or a
        ret

; insert ue_len bytes from ue_data at the cursor, cursor back to ue_pos
ue_insert:
        ld a,(useg)             ; the text comes from the log
        or a
        jr nz,.s
        ld a,(seg_aux)
.s:     ld (ib_seg),a
        ld hl,(ue_data)
        ld bc,(ue_len)
        call ins_block
        ld a,(seg_aux)
        ld (ib_seg),a
        ld hl,(ue_pos)
        jp goto_pos

; ---------------------------------------------------------------------
; insert BC bytes from HL (page 0 or the aux segment) at the cursor in
; one go; logged as one entry.  CF = no room (nothing inserted)
ins_block:
        ld a,b
        or c
        ret z
ib1:    ld (ib_src),hl
        ld (ib_len),bc
        ld hl,(ge)
        ld de,(gs)
        or a
        sbc hl,de
        sbc hl,bc
        jr nc,.room
        ld (g_need),bc          ; (a big buffer: a gap that big)
        call grow
        ld hl,1
        ld (g_need),hl
        ld hl,(ib_src)
        ld bc,(ib_len)
        jr nc,ib1
.full:
        ld a,1
        ld (buf_full),a
        scf
        ret
.room:  call map_aux
        call cur_pos
        ld (lg_pos),hl
        call pk
        call x_insb
        ld hl,(ib_src)
        ld de,(gs)
        ld bc,(ib_len)
        call map_src
        call t_copy
        call map_aux
        ld hl,(gs)
        ld (gs),de
        ld bc,(ib_len)
        call t_cntlf
        call win_fix
        ld hl,(cur_line)
        add hl,de
        ld (cur_line),hl
        ld hl,(tot_lf)
        add hl,de
        ld (tot_lf),hl
        ld a,1
        ld (modified),a
        ld a,(log_off)
        or a
        jr nz,.e
        ; log it: the inserted text is now just before the gap
        call map_log
        call log_prep
        ld hl,(ue16)            ; room for 5 + len + 3 bytes?
        ld de,(ulp)
        or a
        sbc hl,de
        jr c,.ov
        ld bc,(ib_len)
        sbc hl,bc
        jr nc,.log
.ov:    call log_full
        jr c,.nl
        ld hl,(ue16)
        ld de,(ulp)
        or a
        sbc hl,de
        ld bc,(ib_len)
        sbc hl,bc
        jr nc,.log
        call log_brk            ; too big to undo
        jr .nl
.log:   ld hl,(ulp)
        ld (hl),U_INS
        inc hl
        ld de,(lg_pos)
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld bc,(ib_len)
        ld (hl),c
        inc hl
        ld (hl),b
        inc hl
        ex de,hl                ; DE = log
        ld hl,(gs)
        or a
        sbc hl,bc               ; HL = the inserted text
        call t_tolog
        ex de,hl
        ld bc,(ib_len)
        ld (hl),c
        inc hl
        ld (hl),b
        inc hl
        ld (hl),U_INS
        inc hl
        ld (ulp),hl
        ld (ulmax),hl
        xor a
        ld (last_ok),a
.nl:    call map_aux
.e:     or a
        ret

; this command is not logged any more (the log is emptied)
log_brk:
        call log_overflow
        ld a,2
        ld (log_off),a
        ret
