; =====================================================================
;  aux code: TAB on the : command line completes the word before the
;  cursor: a command name, a :set option or the name of an open buffer.
;  More TABs give the next candidate.
; =====================================================================

x_tabc: call tabc2
        jp hdr_done             ; (the command table was in page 2)
tabc2:  ld a,(cmd_prompt)
        cp ':'
        ret nz
        ld a,(cmd_len)
        ld hl,tc_end
        cp (hl)
        jr z,.go                ; TAB again: the next candidate
        ld c,a                  ; a new word: after the last blank
.ws:    ld a,c
        or a
        jr z,.w0
        ld hl,cmd_buf-1
        ld e,c
        ld d,0
        add hl,de
        ld a,(hl)
        cp ' '
        jr z,.w0
        dec c
        jr .ws
.w0:    ld a,c
        ld (tc_ws),a
        ld a,(cmd_len)
        sub c
        ld (tc_pl),a
        xor a
        ld (tc_i),a
        ld (tc_wrap),a
.go:    ld a,(tc_i)
        call tc_get
        jr nc,.cand
        ld a,(tc_wrap)          ; the end: from the first one again
        or a
        ret nz
        inc a
        ld (tc_wrap),a
        xor a
        ld (tc_i),a
        jr .go
.cand:  ld a,(tc_i)
        inc a
        ld (tc_i),a
        ; HL = candidate (zero-terminated): does it start with the prefix?
        push hl
        ld a,(tc_ws)
        ld e,a
        ld d,0
        ld ix,cmd_buf
        add ix,de
        ld a,(tc_pl)
        ld b,a
        or a
        jr z,.ok
.cmp:   ld a,(hl)
        xor (ix+0)
        jr z,.cm1
        cp 0x20                 ; only the case differs?
        jr nz,.no
        ld a,(hl)
        or 0x20
        cp 'a'
        jr c,.no
        cp 'z'+1
        jr nc,.no
.cm1:
        inc hl
        inc ix
        djnz .cmp
.ok:    pop hl
        xor a
        ld (tc_wrap),a
        ld a,(tc_ws)            ; it replaces the word
        ld e,a
        ld d,0
        push hl
        ld hl,cmd_buf
        add hl,de
        ex de,hl
        pop hl
        ld c,a
.cp:    ld a,(hl)
        or a
        jr z,.e
        ld (de),a
        inc hl
        inc de
        inc c
        ld a,c
        cp COLS-2
        jr c,.cp
.e:     ld a,c
        ld (cmd_len),a
        ld (tc_end),a
        ret
.no:    pop hl
        jr .go

; A = index -> HL = that candidate, CF = no more
tc_get: ld c,a
        ld a,(tc_ws)
        or a
        jr nz,.nc
        ld a,(seg_yk)           ; the first word: commands (help segment)
        out (0xB2),a
        ld hl,ex_tab-0x4000
        jr tc_tab
.nc:
        ld a,(cmd_buf)
        cp 's'
        jr nz,tc_buf
        ld a,(cmd_buf+1)
        cp 'e'
        jr nz,tc_buf
        ld hl,set_tab           ; :se / :set
; HL = table of (word, 0, address), C = index
tc_tab: ld a,(hl)
        or a
        scf
        ret z
        ld a,c
        or a
        ret z
        dec c
.sk:    ld a,(hl)
        inc hl
        or a
        jr nz,.sk
        inc hl
        inc hl
        jr tc_tab
; C = index: the name of the C-th open buffer (in g_cbuf)
tc_buf: ld b,0
.lp:    ld a,b
        cp NBUF
        jr nc,tc_dsk
        push bc
        call bt_used
        pop bc
        jr nz,.nx
        ld a,c
        or a
        jr z,.got
        dec c
.nx:    inc b
        jr .lp
.got:   ld a,(cur_buf)
        cp b
        ld hl,fname
        jr z,.h
        ld a,b
        call hdr_peek
        ld de,fname-bufv_start
        add hl,de
.h:     ld de,g_cbuf
        ld a,(hl)
        cp 64
        jr c,.l
        ld a,63
.l:     ld c,a
        ld b,0
        inc hl
        or a
        jr z,.z
        ldir
.z:     xor a
        ld (de),a
        call hdr_done
        ld hl,g_cbuf
        or a
        ret
; C = index: disk names (help segment)
tc_dsk: ld a,(tc_ws)
        ld e,a
        ld d,0
        ld hl,cmd_buf
        add hl,de
        ld a,(tc_pl)
        ld b,a
        ld ix,dk_get
        jp far3
