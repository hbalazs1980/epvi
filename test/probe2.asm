        DEVICE NOSLOT64K
        MACRO EXOS fn
            rst 0x30
            db fn
        ENDM
VID equ 1
KBD equ 2
        ORG 0x00F0
        db 0,5
        dw prog_end-0x0100
        ds 12,0
start:  ld sp,0x3FF0
        in a,(0xB0)
        ld (pg),a
        in a,(0xB1)
        ld (pg+1),a
        in a,(0xB2)
        ld (pg+2),a
        in a,(0xB3)
        ld (pg+3),a
        ld c,0x16
        ld d,2
        call setv
        ld c,0x17
        ld d,0
        call setv
        ld c,0x18
        ld d,40
        call setv
        ld c,0x19
        ld d,24
        call setv
        ld a,VID
        ld de,s_vid
        EXOS 1
        ld (st),a
        ld a,KBD
        ld de,s_kbd
        EXOS 1
        ld (st+1),a
        ld a,VID
        ld bc,0x0101        ; @@DISP, from row 1
        ld de,0x1801        ; 24 rows at line 1
        EXOS 11
        ld (st+2),a
        ld a,VID
        ld de,hello
        ld bc,hello_e-hello
        EXOS 8
        ld a,VID
        ld b,3              ; @@ADDR
        EXOS 11
        ld (st+3),a
        ld (vaddr),bc
        ld (vaddr+2),de
        ld a,VID
        ld b,2              ; @@SIZE
        EXOS 11
        ld (vsize),bc
        ld (vsize+2),de
        ld (vsize+4),a
loop:   ld a,KBD
        EXOS 5
        ld (lastkey),a
        ld a,b
        ld (lastkey+1),a
        ld (lastkey),a
        call hex
        ld a,' '
        call outc
        jr loop
hex:    push af
        rrca
        rrca
        rrca
        rrca
        call nib
        pop af
nib:    and 15
        add a,'0'
        cp '9'+1
        jr c,outc
        add a,7
outc:   ld b,a
        ld a,VID
        EXOS 7
        ret
setv:   ld b,1
        EXOS 16
        ret
s_vid:  db 6,'VIDEO:'
s_kbd:  db 9,'KEYBOARD:'
hello:  db 'HELLO abc <>[]{}|~',27,'=',32+3,32+5,'Row3col5',13,10
hello_e:
        ds 0x20
pg:     ds 4
st:     ds 4
vaddr:  dw 0,0
vsize:  ds 6
lastkey: ds 2
prog_end:
