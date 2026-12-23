; =====================================================================
;  page 0: calls between the aux code and the diff code (help segment,
;  x_diff.asm), and the diff hooks of the drawing
; =====================================================================

; IX = a routine of the help segment (far3) or of the diff segment
; (farD): run it with that segment in page 3 (nested calls keep fseg)
farD:   push hl
        ld hl,seg_dx
        jr fx
; IX = aux routine, called from the help or diff code
; IX = fold routine (diff segment), only when there are folds (else NC)
fdx:    push af
        ld a,(nfold)
        or a
        jr nz,farDx.y
        pop af
        or a
        ret
; IX = diff-segment routine if there is one (CF cleared when not)
farDx:  push af
        ld a,(seg_dx)
        or a
        jr z,.no
.y:     pop af
        jr farD
.no:    pop af
        or a
        ret
far_a:  push hl
        ld hl,seg_aux
        jr fx
far3:   push hl
        ld hl,seg_yk
fx:     push af
        ld a,(fseg)
        push af                 ; the caller's fseg
        ld a,(hl)
        ld (fseg),a
        call map_aux
        pop hl                  ; H = old fseg
        pop af
        ex (sp),hl              ; HL back; the old fseg on the stack
        call .j
        ex (sp),hl
        push af
        ld a,h
        ld (fseg),a
        pop af
        pop hl
        jp map_aux
.j:     jp (ix)
; A = byte at HL in the aux segment / byte A there (from that code)
rd_aux: call map_ax
        ld a,(hl)
        jp map_aux
wr_aux: call map_ax
        ld (hl),a
        jp map_aux
map_ax: push af
        ld a,(seg_aux)
        out (0xB3),a
        pop af
        ret

; IX = diff / sort routine (from the aux code): needs its segment
x_dx:   ld c,a
        ld a,(seg_dx)
        or a
        ld a,c
        jp nz,farD
        ld hl,m_256
        jp set_msg
m_256:  db 'E: needs 256 KB or more',0

; x_redraw: the active window (is the diff still right?)
wg_act: ld a,(dg_on)
        or a
        ld ix,d_check
        call nz,farD
        ld a,(win_cur)
        call win_geom
        ld a,(win_cur)
        ld (dm_side),a
        ld a,(dg_on)
        ld (dm_on),a
        ret
; other_render: the active window's view, then win_save
dg_wsave:
        ld hl,(top_line)
        ld (dg_T),hl
        ld hl,(leftcol)
        ld (dg_lc),hl
        ld hl,(cur_line)
        ld (dg_cl),hl
        jp win_save
; other_render: the other window follows the active one
dg_osync:
        ld a,(dg_on)
        ld (dm_on),a
        or a
        ret z
        ld a,(o_win)
        ld (dm_side),a
        ld a,1
        ld (ev_lock),a
        ld ix,d_osync
        jp farD
; ensure_visible: filler rows take room too
ev_dhook:
        ld a,(dm_on)
        or a
        ret z
        ld a,(ev_lock)
        or a
        ret nz
        ld ix,d_evis
        jp farD
; render_text: the rows of the window
dm_rows:
        ld a,(dm_on)
        or a
        ret z
        ld ix,d_rows
        jp farD
; A = dm_t of this row, HL = its entry
dm_row: ld a,(rrow)
        ld e,a
        ld d,0
        ld hl,dm_t
        add hl,de
        ld a,(hl)
        ret
; render_text: CF = this row is a filler row (drawn into linebuf)
dm_fill:
        ld ix,fd_row            ; (a closed fold: one row)
        call fdx
        ret c
        ld a,(dm_on)
        or a
        ret z
        call dm_row
        cp 3
        scf
        ccf
        ret nz
        ld hl,linebuf
        ld de,linebuf+1
        ld bc,COLS-1
        ld (hl),' '
        ldir
        ld a,(wx)
        ld l,a
        ld h,high linebuf
        ld a,(ww)
        ld b,a
.f:     ld (hl),'-'
        inc hl
        djnz .f
        ld a,CM_TILDE
        ld (row_mask),a
        ld a,0xFF
        ld (row_curs),a
        scf
        ret
; render_row: an added line is coloured, a changed one gets its
; differing part marked (as a search match)
dm_line:
        ld a,(dm_on)
        or a
        ret z
        call dm_row
        cp 1
        jr nz,.c
        ld a,CM_TILDE
        ld (row_mask),a
        ret
.c:     cp 2
        ret nz
        ld de,TROWS
        add hl,de
        ld c,(hl)               ; first byte
        add hl,de
        ld b,(hl)               ; end (255: the end of the line)
        ld a,c
        cp b
        ret nc
        push bc
        ld l,c
        ld h,0
        call dm_adr
        ld (hl_r),hl
        ld (hl_nx),hl
        pop bc
        ld a,b
        inc a
        ld hl,0xFFFE
        jr z,.e
        ld l,b
        ld h,0
        dec hl
        call dm_adr
.e:     ld (hl_r+2),hl
        ld hl,hl_r
        ld (hl_ip),hl
        ld a,1
        ld (hl_k),a
        ret
; HL = offset in the line at rp -> its address (over the gap)
dm_adr: ld de,(rp)
        add hl,de
        ex de,hl                ; DE = rp + offset
        ld bc,(gs)
        or a
        sbc hl,bc
        jr z,.g
        jr c,.g
        ex de,hl                ; the line is after the gap
        ret
.g:     ex de,hl
        or a
        sbc hl,bc
        jr c,.b
        ld bc,(ge)
.b:     add hl,bc
        ret

; do_operator: do / dp in diff mode.  CF = done
dop_chk:
        ld b,a
        ld a,(dg_on)
        or a
        jr z,.n
        ld a,(op_key)
        cp 'd'
        jr nz,.n
        ld a,b
        cp 'o'
        jr z,.y
        cp 'p'
        jr nz,.n
.y:     ld ix,d_dop
        call farD
        scf
        ret
.n:     ld a,b
        or a
        ret
dp_lf:  db LF
