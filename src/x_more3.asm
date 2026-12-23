; =====================================================================
;  help segment code for every machine (runs in page 3 via far3):
;  disk names for TAB completion, regular expressions (x_rx.asm)
; =====================================================================

LB      equ iobuf+128               ; a line of the list
; HL = the word (page 0), B = its length, C = index -> HL = candidate
; (the word's dir part + NAME.EXT, \ after a directory), CF = no more
dk_get: ld a,c
        or a
        jr nz,.nx
        push bc
        call dk_run             ; index 0: a new list
        pop bc
.nx:    ld a,(dk_open)
        or a
        scf
        ret z
        ld a,(dk_n)
        cp c
        jr z,.rd
        jr c,.sk
        push bc                 ; back: from the start again
        ld ix,dk_rew            ; (aux)
        call far_a
        pop bc
        jr .nx
.sk:    push bc                 ; forward: skip names
        ld ix,dk_ent            ; (aux)
        call far_a
        pop bc
        ret c
        jr .nx
.rd:    ld ix,dk_ent            ; (aux)
        call far_a
        ret c
        ld hl,iobuf
        ret
; HL = the word, B = its length: DIR into the list file, open it to read
dk_run: push hl
        push bc
        ld ix,dk_close          ; (aux)
        call far_a
        pop bc
        pop hl
        ld de,dk_fn+1           ; dk_fn = dir part + EPVI$DIR.TMP
        ld c,0
.dp:    ld a,b                  ; the dir part: up to the last : or \
        or a
        jr z,.dpe
        dec b
        ld a,(hl)
        inc hl
        ld (de),a
        inc de
        cp ':'
        jr z,.dps
        cp 0x5C
        jr nz,.dp
.dps:   ld a,e
        sub low (dk_fn+1)
        ld c,a
        jr .dp
.dpe:   ld a,c
        ld (dk_dl),a
        cp 50
        ret nc
        ld e,a
        ld d,0
        ld hl,dk_fn+1
        add hl,de
        ex de,hl
        ld hl,dk_tmp
        ld bc,12
        ldir
        add a,12
        ld (dk_fn),a
        ld bc,0x0003            ; DEF_TYPE: 1 = disk
        call dk_var
        dec d
        ret nz
        ld a,CH_DIR             ; create the list file
        ld de,dk_fn
        call sys_in
        EXOS 2
        call sys_out
        or a
        ret nz
        ld bc,0x0004            ; DEF_CHAN -> the file
        call dk_var
        ld a,d
        ld (dk_dc),a
        ld bc,0x0104
        ld d,CH_DIR
        call dk_var
        ld hl,dk_dir            ; iobuf = "DIR " + the dir part
        call dk_cmd
        ld a,(dk_dl)
        ld c,a
        ld b,0
        or a
        jr z,.d0
        ld hl,dk_fn+1
        ld de,iobuf+5
        ldir
        dec de                  ; "A:\SUB\": without the last \
        ld a,(de)
        cp 0x5C
        jr nz,.d0
        dec de
        ld a,(de)
        cp ':'
        jr z,.d0
        ld a,c                  ; (C = 0 after ldir)
        ld a,(dk_dl)
        cp 2
        jr c,.d0
        dec a
        jr .d1
.d0:    ld a,(dk_dl)
.d1:    add a,4
        ld (iobuf),a
        ld de,iobuf
        call sys_in
        EXOS 26
        call sys_out
        ld a,(dk_dc)            ; DEF_CHAN back
        ld d,a
        ld bc,0x0104
        call dk_var
        ld a,CH_DIR
        call sys_in
        EXOS 3
        call sys_out
        ld ix,dk_rew            ; open the list to read it (aux)
        jp far_a
dk_cmd: ld de,iobuf+1
        ld bc,4
        ldir
        ret
dk_tmp: db 'EPVI$DIR.TMP'
dk_dir: db 'DIR '

; ---------------------------------------------------------------------

; ---------------------------------------------------------------------
; after u: HL = the cursor before the command, the cursor is at the
; oldest change.  The same line: back to the old cursor, else the
; first non-blank of the changed line (as vim)
u_cur:  push hl
        call at_eol             ; on an LF before the old cursor: the
        jr nz,.go               ; change starts on the next line
        call cur_pos            ; (CF = 0)
        pop de
        push de
        sbc hl,de
        call c,right1
.go:    call line_end
        call cur_pos
        pop de
        push de
        or a
        sbc hl,de
        jr c,.far               ; it was after this line
        call line_start
        call cur_pos
        pop de
        push de
        ex de,hl
        or a
        sbc hl,de
        jr c,.far               ; before it
        pop hl
        jp goto_pos
.far:   pop hl
        jp first_nb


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
