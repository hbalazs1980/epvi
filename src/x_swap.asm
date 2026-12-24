; ---------------------------------------------------------------------
; swap files: a modified buffer with a name is written to NAME._EX (the
; first two letters of the extension after a _) when no key came for
; about 4 seconds.  Deleted once the buffer is saved and at the exit.
; :recover reads it back, :swapfile on|off.  (Names in page 0: EXOS.)
SW_N    equ 6                   ; swap files of this run
SW_E    equ 68                  ; entry: name (length-prefixed, 64), ulp, length
SW_NM   equ iobuf+0x80          ; the swap name for EXOS

; from get_key_raw, after the redraw (no key waiting)
xi_idle:
        ld hl,0xFFFF            ; (a :s is over)
        ld (sub_pe),hl
        ld a,(cmd_active)       ; (the command line uses iobuf)
        or a
        ret nz
        call pm_idle            ; (a file in parts: loaded, no swap file)
        ret c
        ld a,(fname)
        or a
        ret z
        call sw_name
        ret c
        call sw_note            ; a swap file left from before: say so once
        ld a,(sw_off)           ; (off; a big buffer: none)
        ld hl,vbig
        or (hl)
        ret nz
        call sw_find            ; HL = its entry, CF = none
        ld a,(modified)
        jr c,.nf
        or a
        jr nz,.mod
        ld (hl),0               ; saved: the swap file goes
        jp sw_del
.nf:    or a
        ret z
        jr .new
.mod:   push hl
        ld de,64
        add hl,de
        call sw_sig             ; changed since it was written?
        pop hl
        ret z
        jr .wr
.new:   call sw_free            ; HL = a free entry
        ret c
.wr:    push hl
        call sw_wait            ; CF = a key came
        pop hl
        ret c
        ex de,hl                ; the entry: name and signature
        ld hl,SW_NM
        ld bc,64
        ldir
        ld hl,(ulp)
        ex de,hl
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        push hl
        call buf_len
        ex de,hl
        pop hl
        ld (hl),e
        inc hl
        ld (hl),d
        jp sw_write

;  write the text to SW_NM through iobuf, 256 bytes at a time, reading
;  the keyboard in between (typed keys are kept).  CR LF if the file had it
sw_write:
        call sys_in
        ld a,CH_FILE
        ld de,SW_NM
        EXOS 2
        call sys_out
        or a
        jr nz,.cl
        xor a
        ld (sw_n),a
        ld de,iobuf
        ld hl,TB
.lp:    push de
        ld de,(gs)
        call xbr_eq
        jr nz,.ng
        ld hl,(ge)
.ng:    ld de,(tend)
        call xbr_eq
        pop de
        jr z,.end
        ld a,(hl)
        inc hl
        cp LF
        jr nz,.pt
        ld a,(file_crlf)
        or a
        ld a,LF
        jr z,.pt
        ld a,13
        call sw_put
        jr nz,.cl
        ld a,LF
.pt:    call sw_put
        jr nz,.cl
        jr .lp
.end:   call buf_len            ; the last line's LF
        ld a,h
        or l
        ld a,LF
        call nz,sw_put
        jr nz,.cl
        ld a,(sw_n)
        ld c,a
        ld b,0
        call sw_fl
.cl:    call sys_in
        ld a,CH_FILE
        EXOS 3
        jp sys_out
; A -> iobuf (DE); every 256 bytes written.  NZ = error (Z = fine)
sw_put: ld (de),a
        inc de
        ld a,(sw_n)
        inc a
        ld (sw_n),a
        jr z,.f
        xor a                   ; (Z: fine)
        ret
.f:     ld bc,256
; BC bytes of iobuf to the file, the keys read first.  NZ = error
sw_fl:  push hl
        call poll_keys
        call sys_in
        ld a,CH_FILE
        ld de,iobuf
        EXOS 8
        call sys_out
        ld de,iobuf
        pop hl
        or a
        ret

; HL = the signature in an entry: Z = it is the buffer's now
sw_sig: ld de,(ulp)
        ld a,(hl)
        cp e
        ret nz
        inc hl
        ld a,(hl)
        cp d
        ret nz
        inc hl
        push hl
        call buf_len
        ex de,hl
        pop hl
        ld a,(hl)
        cp e
        ret nz
        inc hl
        ld a,(hl)
        cp d
        ret

; wait about 4 seconds: CF = a key came meanwhile
sw_wait:
        ld b,200
.l:     push bc
        call poll_keys
        pop bc
        scf
        ret nz
        halt
        djnz .l
        or a
        ret

; fname -> SW_NM (length-prefixed), CF = too long
sw_name:
        ld hl,fname
        ld a,(hl)
        cp 60
        ccf
        ret c
        ld c,a                  ; C = length
        ld b,a
        ld e,a
        ld d,0
        add hl,de               ; from the last character back
.f:     ld a,(hl)
        cp '.'
        jr z,.dot
        cp ':'
        jr z,.nod
        cp 0x5C
        jr z,.nod
        cp '/'
        jr z,.nod
        dec hl
        djnz .f
.nod:   call .cp                ; NAME -> NAME._
        ld a,'.'
        ld (de),a
        inc de
        jr .dl
.dot:   ld a,c                  ; NAME.EXT -> NAME._EX  (B = the '.')
        sub b
        ld (sw_t),a             ; the extension's length
        ld c,b
        call .cp
        ld a,'_'
        ld (de),a
        inc de
        ld a,(sw_t)
        cp 3
        jr c,.k
        ld a,2
.k:     or a
        jr z,.end
        ld c,a
        ldir
        jr .end
.dl:    ld a,'_'
        ld (de),a
        inc de
.end:   ex de,hl
        ld de,SW_NM+1
        or a
        sbc hl,de
        ld a,l
        ld (SW_NM),a
        or a
        ret
.cp:    ld hl,fname+1
        ld de,SW_NM+1
        ld b,0
        ldir
        ret

; SW_NM in the table: HL = its entry, CF = none
sw_find:
        ld hl,sw_tab
        ld b,SW_N
.l:     push hl
        push bc
        ld de,SW_NM
        ld a,(de)
        ld c,a
        inc c
.c:     ld a,(de)
        cp (hl)
        jr nz,.n
        inc hl
        inc de
        dec c
        jr nz,.c
        pop bc
        pop hl
        or a
        ret
.n:     pop bc
        pop hl
        ld de,SW_E
        add hl,de
        djnz .l
        scf
        ret

; HL = a free entry, CF = none
sw_free:
        ld hl,sw_tab
        ld b,SW_N
        ld de,SW_E
.l:     ld a,(hl)
        or a
        ret z
        add hl,de
        djnz .l
        scf
        ret

; delete the file SW_NM (quietly).  EXDOS ignores the delete of EXOS 4
; (destroy channel): its ERASE command through EXOS 26 does it
SW_CM   equ iobuf                ; "ERASE name" for EXOS 26
sw_del: ld hl,SW_NM
        ld de,SW_CM+1
        ld bc,6
        push hl
        ld hl,m_era
        ldir
        pop hl
        ld c,(hl)
        inc hl
        ld a,c
        ldir
        add a,6
        ld (SW_CM),a
        call sys_in
        ld de,SW_CM
        EXOS 26
        or a
        jp z,sys_out
        ld a,CH_FILE            ; (no EXDOS: the device may delete)
        ld de,SW_NM
        EXOS 1
        or a
        ld a,CH_FILE
        jr nz,.cl
        EXOS 4
        jp sys_out
.cl:    EXOS 3
        jp sys_out
m_era:  db 'ERASE '

; SW_NM exists? Z = yes
sw_exist:
        call sys_in
        ld a,CH_FILE
        ld de,SW_NM
        EXOS 1
        push af
        ld a,CH_FILE
        EXOS 3
        pop af
        or a
        jp sys_out

; a swap file not of this run, for a name not looked at yet: a message
sw_note:
        ld hl,fname             ; a checksum of the name
        ld b,(hl)
        ld de,0
.s:     inc hl
        ld a,(hl)
        add a,e
        ld e,a
        ld a,d
        rlca
        xor e
        ld d,a
        djnz .s
        ld hl,(sw_ck)
        or a
        sbc hl,de
        ret z
        ld (sw_ck),de
        call sw_find
        ret nc                  ; (ours)
        call sw_exist
        ret nz
        ld hl,m_swf
        call set_msg
        ld hl,SW_NM             ; "W: <swap> found: :recover"
        ld de,msg_buf+3
        ld c,(hl)
        ld b,0
        inc hl
        ldir
        ld hl,m_swf2
.m:     ld a,(hl)
        ld (de),a
        inc hl
        inc de
        or a
        jr nz,.m
        ld ix,redraw            ; (an aux routine)
        jp far_a

; :recover  the buffer from its swap file
xs_rec: ld a,(fname)
        or a
        jr z,.no
        call sw_name
        jr c,.no
        call sw_exist
        jr nz,.no
        ld ix,buf_clear         ; (page-0 routines that may map the
        call far_a              ;  aux segment: through far_a)
        ld ix,undo_reset
        call far_a
        ld a,1
        ld (log_off),a
        ld de,SW_NM
        ld ix,file_insert
        call far_a
        push af
        xor a
        ld (log_off),a
        inc a
        ld (modified),a
        ld ix,gap_to_start
        call far_a
        ld ix,set_want
        call far_a
        pop af
        or a
        ld hl,m_swe
        jp nz,set_msg
        call sw_find            ; it is ours now: goes once saved
        jr nc,.m
        call sw_free
        jr c,.m
        ex de,hl
        ld hl,SW_NM
        ld bc,64
        ldir
        ld a,0xFF               ; (signature: written again when idle)
        ld (de),a
.m:     ld hl,m_swr
        jp set_msg
.no:    ld hl,m_swn
        jp set_msg

; :swapfile on | off
xs_cmd: ld hl,(ex_arg)
        ld a,(hl)
        cp 'o'
        jr nz,.bad
        inc hl
        ld a,(hl)
        ld b,0
        cp 'n'
        jr z,.s
        inc b
        cp 'f'
        jr nz,.bad
.s:     ld a,b
        ld (sw_off),a
        ret
.bad:   ld hl,m_xinv
        jp set_msg

; at the exit: the swap files of this run go
xs_quit:
        ld hl,sw_tab
        ld b,SW_N
.l:     push bc
        push hl
        ld a,(hl)
        or a
        jr z,.n
        ld de,SW_NM
        ld bc,64
        ldir
        call sw_del
.n:     pop hl
        pop bc
        ld de,SW_E
        add hl,de
        djnz .l
        ret

m_swf:  db 'W: ',0
m_swf2: db ' found: :recover',0
m_swr:  db 'Recovered from the swap file',0
m_swn:  db 'E305: No swap file found',0
m_swe:  db 'E306: Cannot open the swap file',0
sw_off: db 0
sw_t:   db 0
sw_n:   db 0
sw_ck:  dw 0
sw_tab: ds SW_N*SW_E
