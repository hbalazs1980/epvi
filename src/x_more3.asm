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
        call dk_rew
        pop bc
        jr .nx
.sk:    push bc                 ; forward: skip names
        call dk_ent
        pop bc
        ret c
        jr .nx
.rd:    call dk_ent
        ret c
        ld hl,iobuf
        ret
; the next entry of the list -> iobuf, dk_n + 1.  CF = the end
dk_ent: call dk_line
        ret c
        ld a,b
        cp 13
        jr c,dk_ent
        ld a,(LB)               ; "NAME     EXT ..." lines only
        cp '.'                  ; (not . and ..)
        jr z,dk_ent
        cp ' '+1
        jr c,dk_ent
        ld a,(LB+8)
        cp ' '
        jr nz,dk_ent
        ld hl,LB                ; not our own file
        ld de,dk_tmp
        ld b,8
.tf:    ld a,(de)
        cp (hl)
        jr nz,.ok
        inc hl
        inc de
        djnz .tf
        jr dk_ent
.ok:    ld de,iobuf             ; the dir part
        ld hl,dk_fn+1
        ld a,(dk_dl)
        ld c,a
        ld b,0
        or a
        jr z,.n0
        ldir
.n0:    ld hl,LB
        ld b,8
        call .cpw
        ld a,(LB+9)
        cp ' '
        jr z,.ne
        ld a,'.'
        ld (de),a
        inc de
        ld hl,LB+9
        ld b,3
        call .cpw
.ne:    ld a,(LB+15)            ; <dir>
        cp '<'
        jr nz,.z
        ld a,0x5C
        ld (de),a
        inc de
.z:     xor a
        ld (de),a
        ld hl,dk_n
        inc (hl)
        or a
        ret
.cpw:   ld a,(hl)
        inc hl
        cp ' '
        jr z,.cs
        ld (de),a
        inc de
.cs:    djnz .cpw
        ret
; a line of the list -> LB (B = length).  CF = the end
dk_line:
        ld hl,LB
        ld b,0
.c:     push hl
        push bc
        call dk_rd
        pop bc
        pop hl
        jr c,.eof
        cp LF
        jr z,.e
        cp 13
        jr z,.c
        ld e,a
        ld a,b
        cp 100
        jr nc,.c
        ld (hl),e
        inc hl
        inc b
        jr .c
.eof:   ld a,b
        or a
        scf
        ret z
.e:     ld (hl),0
        or a
        ret

; HL = the word, B = its length: DIR into the list file, open it to read
dk_run: push hl
        push bc
        call dk_close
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
; open the list to read it (again)
dk_rew: call dk_cl0
        xor a
        ld (dk_n),a
        ld a,CH_DIR
        ld de,dk_fn
        call sys_in
        EXOS 1
        call sys_out
        or a
        ret nz
        inc a
        ld (dk_open),a
        ret
; the : line is done: close and delete the list file
dk_close:
        ld a,(dk_open)
        or a
        ret z
        call dk_cl0
        ld hl,dk_era            ; "DEL " + the file name
        call dk_cmd
        ld hl,dk_fn
        ld a,(hl)
        ld c,a
        ld b,0
        inc hl
        ld de,iobuf+5
        ldir
        add a,4
        ld (iobuf),a
        ld de,iobuf
        call sys_in
        EXOS 26
        jp sys_out
dk_cmd: ld de,iobuf+1
        ld bc,4
        ldir
        ret
dk_tmp: db 'EPVI$DIR.TMP'
dk_dir: db 'DIR '
dk_era: db 'DEL '

; ---------------------------------------------------------------------
