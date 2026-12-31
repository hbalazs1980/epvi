; =====================================================================
;  start-up, EXOS helpers, keyboard, exit
; =====================================================================
start:
        jp pre_start-0x4000     ; (EXOS 2.0: interrupts on again; that
                                ; part of the file is in page 1 now)
start.go:
        in a,(0xB1)             ; EXOS leaves the last loaded segment
        ld (seg_yk),a           ; (help + yank) in page 1
        dec a
        ld c,a                  ; the aux image: usually the one before
        call find_aux
        call map_aux            ; the aux image runs in page 3
        ld hl,vars_start
        ld de,vars_start+1
        ld bc,vars_end-vars_start-1
        ld (hl),0
        ldir
        ld a,(seg_aux)
        ld (ib_seg),a
        ld a,0xFF
        ld (seg_t),a
        ld (seg_t+1),a
        call sys_in
        call video_open         ; (the video page takes its memory first)
        call sys_out
        jp nz,fatal_video
        call pool_alloc         ; then all free segments are ours
        ld ix,heap_init         ; registers, diff code: own segments?
        call far3
        call x_buf_first        ; the first buffer
        jp c,no_memory
        call font_capture
        call park_cursor
        call init_rowtab
        call isr_on
        call force_redraw
        ld hl,m_ver             ; the welcome: version + help hint
        call set_msg
        inc hl
        call set_msg.lp
        call rc_load            ; EPVI.RC
        jp normal_loop

; the segment with the aux magic, searched from C down (it wraps)
find_aux:
        ld e,0                  ; segments tried
.fl:    ld a,c
        out (0xB2),a
        ld hl,0x8000
        push de
        ld de,aux_magic
        ld b,8
.cm:    ld a,(de)
        cp (hl)
        jr nz,.nx
        inc hl
        inc de
        djnz .cm
        pop de
        ld a,c
        ld (seg_aux),a
        ld (fseg),a
        jr sys_in
.nx:    pop de
        dec c
        dec e
        jr nz,.fl
        jp no_memory
aux_magic: db "EPVI-AUX"
; at the exit: no stale magic in freed memory
yk_wipe:
        call map_ax
        xor a
        ld (aux_start),a
        jr sys_in

; ---------------------------------------------------------------------
; EXOS calls need the system segment (FF) in page 2.  sys_in puts it
; there, sys_out puts our second text segment back.  AF is kept.
sys_in:
        push af
        ld a,0xFF
        out (0xB2),a
        pop af
        ret
sys_out:
        push af
        ld a,(seg_t+1)
        out (0xB2),a
        ld a,(cur_p3)           ; EXOS may leave another segment in page 3
        out (0xB3),a
        pop af
        ret

; ---------------------------------------------------------------------
; take all free segments into our pool (a shared one is given back)
pool_alloc:
.lp:    ld a,(pool_n)
        cp POOLMAX
        ret nc
        call sys_in
        EXOS 24
        call sys_out
        or a
        jr nz,.no
        ld a,(pool_n)
        ld e,a
        inc a
        ld (pool_n),a
        ld d,0
        ld hl,pool
        add hl,de
        ld (hl),c
        jr .lp
.no:    cp 0x7F                 ; .SHARE
        call z,.back
        ld a,(pool_n)           ; a big machine: leave one for EXOS
        cp 4
        ret c
        dec a
        ld (pool_n),a
        ld e,a
        ld d,0
        ld hl,pool
        add hl,de
        ld c,(hl)
.back:  call sys_in
        EXOS 25
        jr sys_out

; give every segment back to EXOS (in sys mode)
free_segments:
        call isr_off            ; (EPVI is leaving: no interrupt hook)
        ld hl,pool
        ld a,(pool_n)
        call .list
        xor a
        ld (pool_n),a
        ld hl,bt_u
        ld a,NBUF
        call .list
        ld a,(seg_hp)
        ld hl,seg_yk
        cp (hl)
        ld hl,seg_hp
        ld a,1
        call nz,.list
        ld hl,bt_x
        ld a,NBUF*2
        call .list
        ld a,(seg_aux)
        out (0xB3),a
        ld hl,bt_s
        ld a,NBUF*2
.list:  or a
        ret z
        ld b,a
.lp:    ld c,(hl)
        inc hl
        ld a,c
        or a
        jr z,.nx
        inc a
        jr z,.nx                ; FF = none
        push bc
        push hl
        EXOS 25
        ld a,(seg_aux)          ; the lists are in the aux segment
        out (0xB3),a
        pop hl
        pop bc
.nx:    djnz .lp
        ret

; ---------------------------------------------------------------------
; open the 80 column software text page and the keyboard (in sys mode)
video_open:
        ld bc,0x0116            ; MODE_VID = 2 (software text, 80 columns)
        ld d,2
        EXOS 16
        ld bc,0x0117            ; COLR_VID = 0
        ld d,0
        EXOS 16
        ld bc,0x0118            ; X_SIZ_VID = 40 (x2 = 80 characters)
        ld d,40
        EXOS 16
        ld bc,0x0119            ; Y_SIZ_VID
        ld d,SROWS
        EXOS 16
        ld a,CH_VID
        ld de,s_video
        EXOS 1
        or a
        ret nz
        ld a,CH_KBD
        ld de,s_kbd
        EXOS 1
        or a
        ret nz
        ld a,CH_VID
        ld de,vid_init
        ld bc,vid_init_e-vid_init
        EXOS 8
        ld a,CH_VID
        ld bc,0x0101            ; @@DISP from row 1
        ld de,SROWS*256+1       ; all rows, screen line 1
        EXOS 11
        or a
        ret nz
        ld a,CH_VID
        ld b,3                  ; @@ADDR
        EXOS 11
        ld (vbase),bc
        or a
        ret

; ---------------------------------------------------------------------
; copy the EXOS character set out of the bitmap: print 32..255 on rows
; 1-3, then read the 9 scan lines of every cell.  font = 9 planes of 256
font_capture:
        call sys_in
        ld hl,iobuf             ; 3 x (ESC = row col + the row's codes):
        ld a,32                 ; one EXOS 8 call (224 EXOS 7 calls took
        ld c,0x21               ; about 0.9 s)
.row:   ld (hl),27
        inc hl
        ld (hl),'='
        inc hl
        ld (hl),c
        inc hl
        ld (hl),0x21
        inc hl
        ld b,80
.ch:    ld (hl),a
        inc hl
        inc a
        jr z,.dn
        djnz .ch
        inc c
        jr .row
.dn:    ld de,iobuf
        ld bc,3*4+224
        ld a,CH_VID
        EXOS 8
        call sys_out
        ld ix,fc_read           ; (one-time code in the yank area)
        jp far3

; the (invisible) EXOS cursor goes to the bottom right corner
park_cursor:
        ld a,0x20+SROWS
        ld (esc_pos+2),a
        ld a,0x20+COLS
        ld (esc_pos+3),a
        call sys_in
        ld a,CH_VID
        ld de,esc_pos
        ld bc,4
        EXOS 8
        jp sys_out

; HL = Nick address -> page 3 mapped, HL = CPU address
vmap:                           ; (the video goes to page 2)
        push af
        ld a,h
        rlca
        rlca
        and 3
        or 0xFC
        out (0xB2),a
        ld a,h
        and 0x3F
        or 0x80
        ld h,a
        pop af
        ret
; the screen data segment (font, shadow) in page 3
map_scr:
        push af
        ld a,(seg_yk)
        ld (cur_p3),a
        out (0xB3),a
        pop af
        ret
; page 2 back to the text, page 3 to the aux code
scr_done:
        push af
        ld a,(seg_t+1)
        out (0xB2),a
        pop af
        jp map_aux

; ---------------------------------------------------------------------
; get_key: redraw while nothing is waiting, then read one key -> A.
; EXOS keeps only one key, so keys are also collected into our own
; FIFO (poll_keys) while the screen is drawn.
get_key:
        jp x_get_key            ; replay / recording (aux)
get_key_raw:
        call poll_keys
        call fifo_get
        ret nc
        call redraw
        ld ix,xx_idle           ; (the swap file)
        call farDx
        ; (then as wait_key)

; wait for a key without redrawing -> A
wait_key:
        call poll_keys
        call fifo_get
        ret nc
        ld ix,xj_wait           ; (X: also the external joysticks)
        call x1c
        ret nc
kb5:    call sys_in             ; (B = the key)
        ld a,CH_KBD
        EXOS 5
        call sys_out
        ld a,b
        ret

; move waiting EXOS keys into the FIFO.  NZ = the FIFO has keys
poll_keys:
        push bc
        push de
        push hl
        ld a,(tick)             ; no interrupt since the last look: no new
        ld hl,tick_seen         ; key either (EXOS calls are slow)
        cp (hl)
poll_tj:                        ; (EXOS 2.0: no USER_ISR, pre_start makes
        jr z,.dn                ; this 2 NOPs: the EXOS is asked every time)
        ld (hl),a
.lp:    ld a,(kq_n)
        cp KQ_SIZE
        jr nc,.dn
        call sys_in
        ld a,CH_KBD
        EXOS 9
        call sys_out
        ld a,c
        or a
        jr nz,.dn
        call kb5
        ld a,(kq_n)
        ld e,a
        inc a
        ld (kq_n),a
        ld d,0
        ld hl,kq_buf
        add hl,de
        ld (hl),b
        jr .lp
.dn:    ld a,(kq_n)
        or a
        pop hl
        pop de
        pop bc
        ret

; pk: poll the keyboard from long operations (all registers kept)
; the yank segment in page 3 (no EXOS call until map_aux)
map_yank:
        ld a,(seg_hp)
        out (0xB3),a
        ret
; ins_block from the yank register
ins_yank:
        ld a,(seg_hp)
        ld (ib_seg),a
        call ins_block
        push af
        ld a,(seg_aux)
        ld (ib_seg),a
        pop af
        ret
; (HL) <- A / A <- (HL) with the yank segment in page 3
yk_wr:  push af
        ld a,(seg_hp)
        out (0xB3),a
        pop af
        ld (hl),a
        jp map_aux
yk_rd:  ld a,(seg_hp)
        out (0xB3),a
        ld a,(hl)
        jp map_aux
; copy BC bytes HL -> DE with the yank segment in page 3
yk_move:
        call map_yank
        ldir
        jp map_aux
map_src:
        ld a,(ib_seg)
        ld (cur_p3),a           ; (pk keeps it)
        out (0xB3),a
        ret

pk:     push af
        call poll_keys
        pop af
        ret

; A = oldest key from the FIFO; CF = empty
fifo_get:
        ld a,(kq_n)
        or a
        scf
        ret z
        push bc
        push de
        push hl
        dec a
        ld (kq_n),a
        ld hl,kq_buf
        ld b,(hl)
        jr z,.one
        ld c,a
        ld de,kq_buf
        inc hl
        push bc
        ld b,0
        ldir
        pop bc
.one:   ld a,b
        pop hl
        pop de
        pop bc
        or a
        ret

; key_ready: NZ = a key is waiting (it is moved into the FIFO)
key_ready:
        jp poll_keys

; the interrupt counter: EXOS calls tick_isr at every interrupt
; (USER_ISR in the system segment, FFh)
isr_on: ld hl,tick_isr
        jr isr_set
isr_off:
        ld hl,0
isr_set:
        in a,(0xB2)
        push af
        ld a,0xFF
        out (0xB2),a
isr_adr equ $+1                 ; (EXOS 2.0: pre_start puts tick here)
        ld (0xBFED),hl
        pop af
        out (0xB2),a
        ret
tick_isr:
        ld hl,tick
        inc (hl)
        ret
tick:       db 0
tick_seen:  db 0xFF

; ---------------------------------------------------------------------
; leave the editor and start IS-BASIC
quit_editor:
        call EXH_X              ; (EXDOS asks again; then xx_quit)
        call yk_wipe
        ld a,CH_FILE
        EXOS 3
        ld a,CH_VID
        EXOS 3
        ld a,CH_KBD
        EXOS 3
        call free_segments
        ld de,s_basic
        EXOS 26
        ld c,0x80               ; no BASIC: warm reset
        EXOS 0
        jr $

no_memory:
fatal_video:
        call yk_wipe
        call free_segments
        ld de,s_basic
        EXOS 26
        ld c,0x80
        EXOS 0
        jr $

s_video:    db 6,'VIDEO:'
s_kbd:      db 9,'KEYBOARD:'
s_basic:    db 5,'BASIC'
; palette: 0/1 text, 2/3 '~' rows and comments, 4/5 status line, 6/7 cursor
vid_init:   db 27,'o',27,'s'
            db 27,'C',0x00,0x92,0x00,0x36,0x24,0xFF,0x92,0x00
vid_init_e:

