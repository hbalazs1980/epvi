; ---------------------------------------------------------------------
; the external joysticks (port B6h, rows 0-4 of port B5h: the button,
; up, down, left, right; rows 5-9 the second one) as keys, as in EPBASH:
; the directions are the arrows (they repeat), the button is ENTER when
; it is let go; button + up, down: a page (SHIFT + up, down); button +
; left: ESC, + right: TAB; the second and the third button ESC, TAB
xj_st:  db 0                    ; right left down up, 3 buttons; 80h: a pair
xj_n:   db 0                    ; frames (repeat)
; wait for a key or a joystick move -> A, NC
xj_wait:
.lp:    halt
        call poll_keys
        call fifo_get
        ret nc
        call xj_joy
        or a
        jr z,.lp
        ret
; once in a frame: A = the key or 0
xj_joy: call sys_in
        ld a,(0xBFFF)           ; (EXOS: the last value of B5h)
        call sys_out
        ld h,a
        ld d,0                  ; D = what is pressed
        ld c,0                  ; C = the row
.r:     ld a,h
        and 0xF0
        or c
        di
        out (0xB5),a
        in a,(0xB6)
        ei
        cpl
        ld b,a
        ld a,c
        cp 5
        jr c,.d
        sub 5
.d:     or a
        jr nz,.dir
        ld a,b                  ; the buttons
        and 7
        rlca
        rlca
        rlca
        rlca
        jr .or
.dir:   bit 0,b
        jr z,.nx
        ld b,a
        ld a,0x10
.sh:    rrca                    ; up 8, down 4, left 2, right 1
        djnz .sh
.or:    or d
        ld d,a
.nx:    inc c
        ld a,c
        cp 10
        jr nz,.r
        ld a,h
        out (0xB5),a
        ld a,d                  ; no joystick does both ways: a mouse
        and 3
        cp 3
        jr z,.ms
        ld a,d
        and 12
        cp 12
        jr nz,.go
.ms:    ld d,0
.go:    ld hl,xj_st
        ld e,(hl)               ; E = the old state
        ld a,d
        or a
        jr z,.s
        bit 7,e
        jr z,.s
        set 7,d                 ; the rest of a pair, till all is let go
.s:     ld (hl),d
        inc hl                  ; HL = xj_n
        bit 4,d
        jr z,.up
        bit 4,e                 ; the button is down
        jr z,.z0
        ld a,e
        cpl
        and d
        and 15
        jr z,.p1
        ld a,d                  ; a direction with it: a pair
        or 0x80
        ld (xj_st),a
        ld (hl),0
        jr .pk
.p1:    bit 7,d
        jr z,.z
        ld a,d
        and 12
        jr z,.z
        inc (hl)
        ld a,(hl)
        cp 20
        jr c,.z
        ld (hl),15
.pk:    ld a,0xB1               ; SHIFT + up, down; ESC, TAB
        bit 3,d
        ret nz
        ld a,0xB5
        bit 2,d
        ret nz
        ld a,27
        bit 1,d
        ret nz
        ld a,9
        ret
.z0:    ld (hl),0
.z:     xor a
        ret
.up:    ld a,d
        or e
        rla
        jr c,.z
        bit 4,e
        jr z,.b2
        ld (hl),0
        ld a,13
        ret
.b2:    ld a,e
        cpl
        and d
        ld b,a
        ld a,27
        bit 5,b
        ret nz
        ld a,9
        bit 6,b
        ret nz
        ld a,d
        call xj_dir
        ld b,a
        ld a,e
        call xj_dir
        cp b
        ld a,b
        jr z,.rp
        ld (hl),0
        ret
.rp:    or a
        ret z
        inc (hl)
        ld a,(hl)
        cp 18
        jr nz,.z
        ld (hl),16
        ld a,b
        ret
; A = state -> A = its arrow key or 0
xj_dir: ld c,a
        ld a,0xB0
        bit 3,c
        ret nz
        ld a,0xB4
        bit 2,c
        ret nz
        ld a,0xB8
        bit 1,c
        ret nz
        ld a,0xBC
        bit 0,c
        ret nz
        xor a
        ret
