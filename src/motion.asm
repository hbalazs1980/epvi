; =====================================================================
;  motions.  do_motion: A = key.  CF = not a motion key.
;  Sets mtype (0 exclusive, 1 inclusive, 2 linewise), mfail, keep_want.
;  op_mode = 1 while an operator waits for its motion.
; =====================================================================
MT_EXCL equ 0
MT_INCL equ 1
MT_LINE equ 2

do_motion:
        ld (mkey),a
        xor a
        ld (mtype),a
        ld (mfail),a
        ld (keep_want),a
        ld a,(mkey)
        ld hl,motion_tab
.find:  ld c,(hl)
        inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld b,a
        ld a,c
        or a
        ld a,b
        jp z,x_motion2          ; end of the table: more motions (aux)
        cp c
        jr nz,.find
        ex de,hl
        call jp_hl
        or a
        ret
jp_hl:  jp (hl)

motion_tab:
        db 'h' : dw m_left
        db K_LEFT : dw m_left
        db K_ERASE : dw m_left
        db 8 : dw m_left
        db 'l' : dw m_right
        db K_RIGHT : dw m_right
        db ' ' : dw m_right
        db 'j' : dw m_down
        db K_DOWN : dw m_down
        db 14 : dw m_down
        db 'k' : dw m_up
        db K_UP : dw m_up
        db 16 : dw m_up
        db K_ENTER : dw m_down_nb
        db '+' : dw m_down_nb
        db '-' : dw m_up_nb
        db '0' : dw m_bol
        db K_LEFT+1 : dw m_bol          ; SHIFT+left
        db '^' : dw m_fnb
        db '$' : dw m_eol
        db K_RIGHT+1 : dw m_eol         ; SHIFT+right
        db 'w' : dw m_w
        db 'W' : dw m_bw
        db K_RIGHT+2 : dw m_w           ; CTRL+right
        db 'b' : dw m_b
        db 'B' : dw m_bb
        db K_LEFT+2 : dw m_b            ; CTRL+left
        db 'e' : dw m_e
        db 'E' : dw m_be
        db 'G' : dw m_G
        db 'g' : dw m_g
        db 'H' : dw m_H
        db 'L' : dw m_L
        db 'M' : dw m_M
        db 'f' : dw m_f
        db 'F' : dw m_F
        db 't' : dw m_t
        db 'T' : dw m_T
        db ';' : dw m_semi
        db ',' : dw m_comma
        db '}' : dw m_para_f
        db '{' : dw m_para_b
        db '%' : dw m_percent
        db 0

; HL = count (at least 1)
count1:
        ld hl,(count)
        ld a,h
        or l
        ret nz
        inc hl
        ret

; ---------------------------------------------------------------------
m_left:
        call count1
        ld b,h
        ld c,l
        ld d,0                  ; moved?
.lp:    call at_bol
        jr z,.dn
        call left1
        ld d,1
        dec bc
        ld a,b
        or c
        jr nz,.lp
.dn:    ld a,d
        or a
        ret nz
mfailed:
        ld a,1
        ld (mfail),a
        ret

m_right:
        call count1
        ld b,h
        ld c,l
        ld d,0
.lp:    call at_eol
        jr z,.dn
        ld a,(op_mode)
        or a
        jr nz,.go
        ; normal mode: not onto the LF
        call right1
        call at_eol
        jr nz,.mv
        call left1
        jr .dn
.go:    call right1
.mv:    ld d,1
        dec bc
        ld a,b
        or c
        jr nz,.lp
.dn:    ld a,d
        or a
        ret nz
        jr mfailed

; vertical moves keep want_col
m_down:
        call count1
        ex de,hl
        ld hl,(cur_line)
        add hl,de
        jr vert_to
m_up:
        call count1
        ex de,hl
        ld hl,(cur_line)
        or a
        sbc hl,de
        jr nc,vert_to
        ld hl,0
vert_to:                        ; HL = target line
        ld a,MT_LINE
        ld (mtype),a
        ld a,1
        ld (keep_want),a
        ld de,(tot_lf)
        ex de,hl
        or a
        sbc hl,de
        ex de,hl
        jr nc,.ok
        ld hl,(tot_lf)
.ok:    ld de,(cur_line)
        or a
        sbc hl,de
        add hl,de
        jr z,mfailed
        call goto_line
        ld hl,(want_col)
        ld a,h
        and l
        inc a
        jr z,.end
        jp goto_vcol
.end:   call line_end
        ld a,(op_mode)
        or a
        ret nz
        jp clamp_normal

m_down_nb:
        call m_down
        jp first_nb
m_up_nb:
        call m_up
        jp first_nb

m_bol:  jp line_start
m_fnb:  jp first_nb

m_eol:
        call count1
        dec hl
        ld a,h
        or l
        jr z,.here
        ld de,(cur_line)
        add hl,de
        call goto_line
.here:  call line_end
        ld hl,0xFFFF
        ld (want_col),hl
        ld a,1
        ld (keep_want),a
        ld a,MT_INCL
        ld (mtype),a
        call at_bol
        ret z
        jp left1

m_G:
        ld hl,(count)
        ld a,h
        or l
        ld hl,(tot_lf)
        jr z,goto_ln_nb
        ld hl,(count)
        dec hl
goto_ln_nb:
        ld a,MT_LINE
        ld (mtype),a
        call goto_line
        jp first_nb

m_g:
        call x_gkey
        cp 'g'
        jp nz,x_mg
        ld hl,(count)
        ld a,h
        or l
        jr z,goto_ln_nb
        dec hl
        jr goto_ln_nb

m_H:
        call count1
        dec hl
        ld de,(top_line)
        add hl,de
        call clamp_bottom
        jr goto_ln_nb
m_L:
        call screen_bottom
        push hl
        call count1
        dec hl
        ex de,hl
        pop hl
        or a
        sbc hl,de
        ld de,(top_line)
        jr c,.top
        push hl
        sbc hl,de
        pop hl
        jr nc,goto_ln_nb
.top:   ex de,hl
        jr goto_ln_nb
m_M:
        call screen_bottom
        ld de,(top_line)
        or a
        sbc hl,de
        srl h
        rr l
        add hl,de
        jr goto_ln_nb

; HL = last line on the screen
screen_bottom:
        ld hl,(top_line)
        call wr1
        add hl,de
clamp_bottom:
        ld de,(tot_lf)
        push hl
        or a
        sbc hl,de
        pop hl
        ret c
        ex de,hl
        ret

; ---------------------------------------------------------------------
; word motions.  class: 0 blank, 1 word char, 2 punctuation, 3 LF/end
; (big words: everything non-blank is 1)
char_class:
        cp LF
        jr z,.lf
        cp ' '
        jr z,.bl
        cp K_TAB
        jr z,.bl
        ld c,a
        ld a,(bigword)
        or a
        ld a,c
        jr nz,.w
        cp '_'
        jr z,.w
        cp '0'
        jr c,.p
        cp '9'+1
        jr c,.w
        cp 'A'
        jr c,.p
        cp 'Z'+1
        jr c,.w
        cp 'a'
        jr c,.p
        cp 'z'+1
        jr c,.w
        cp 0x80
        jr nc,.w
.p:     ld a,2
        ret
.w:     ld a,1
        ret
.bl:    xor a
        ret
.lf:    ld a,3
        ret

; class of the character under the cursor (3 at the end)
cur_class:
        call cur_char
        jr nc,char_class
        ld a,3
        ret

m_bw:   ld a,1
        jr m_w2
m_w:    xor a
m_w2:   ld (bigword),a
        call count1
        ld b,h
        ld c,l
.cnt:   push bc
        ld hl,(cur_line)        ; (the line where the last word starts)
        ld (w_line),hl
        call at_eof
        jr z,.stop
        call w_once
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.cnt
        jr .fix
.stop:  pop bc
.fix:   ld a,(op_mode)
        or a
        ret z
        ; with an operator: the last word moved over ends its line:
        ; the end of that line (as vim)
        ld hl,(cur_line)
        ld de,(w_line)
        or a
        sbc hl,de
        ret z
        ld hl,(w_line)
        call goto_line
        jp line_end

w_once:
        call cur_class
        cp 3
        jr z,.blank
        or a
        jr z,.blank
        ld (w_cls),a
.skip:  call right1
        call cur_class
        ld b,a
        ld a,(w_cls)
        cp b
        jr z,.skip
.blank: ; skip blanks and line ends; stop at an empty line
        call at_eof
        ret z
        call cur_char
        cp LF
        jr z,.lf
        cp ' '
        jr z,.r
        cp K_TAB
        ret nz
.r:     call right1
        jr .blank
.lf:    call right1
        call at_eof
        ret z
        call cur_char
        cp LF
        ret z                   ; empty line
        jr .blank

m_be:   ld a,1
        jr m_e2
m_e:    xor a
m_e2:   ld (bigword),a
        ld a,MT_INCL
        ld (mtype),a
        call count1
        ld b,h
        ld c,l
.cnt:   push bc
        call e_once
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.cnt
        ret
e_once:
        call right1
        ret c
.bl:    call cur_class
        cp 3
        jr z,.nx
        or a
        jr nz,.word
.nx:    call right1
        ret c
        jr .bl
.word:  ld (w_cls),a
.lp:    call right1
        jr c,.back
        call cur_class
        ld b,a
        ld a,(w_cls)
        cp b
        jr z,.lp
.back:  jp left1

m_bb:   ld a,1
        jr m_b2
m_b:    xor a
m_b2:   ld (bigword),a
        call count1
        ld b,h
        ld c,l
.cnt:   push bc
        call b_once
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.cnt
        ret
b_once:
        call left1
        ret c
.bl:    ; skip blanks backwards; an empty line stops
        call cur_class
        cp 3
        jr nz,.nl
        call at_bol
        ret z                   ; empty line
        jr .mv
.nl:    or a
        jr nz,.word
.mv:    call left1
        ret c
        jr .bl
.word:  ld (w_cls),a
.lp:    call prev_char
        ret c
        call char_class
        ld b,a
        ld a,(w_cls)
        cp b
        ret nz
        call left1
        jr .lp

; ---------------------------------------------------------------------
; f F t T ; ,
m_f:    ld a,'f'
        jr fchar
m_F:    ld a,'F'
        jr fchar
m_t:    ld a,'t'
        jr fchar
m_T:    ld a,'T'
fchar:  ld (last_fcmd),a
        call get_key
        cp K_ESC
        jp z,mfailed
        ld (last_fch),a
        ld a,(last_fcmd)
        jr find_char
m_semi:
        ld a,(last_fcmd)
        or a
        jp z,mfailed
        jr find_char
m_comma:
        ld a,(last_fcmd)
        or a
        jp z,mfailed
        xor 0x20                ; f <-> F, t <-> T
; A = f/F/t/T, last_fch = character
find_char:
        ld (fc_cmd),a
        call cur_pos
        ld (fc_start),hl
        call count1
        ld b,h
        ld c,l
        ld a,(fc_cmd)
        cp 'f'
        jr z,.fwd
        cp 't'
        jr z,.fwd
        ; backwards
.bk:    push bc
.bl:    call at_bol
        jr z,.fail
        call left1
        call cur_char
        ld hl,last_fch
        cp (hl)
        jr nz,.bl
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.bk
        ld a,(fc_cmd)
        cp 'T'
        ret nz
        jp right1
.fwd:
.fw:    push bc
.fl:    call right1
        jr c,.fail
        call cur_char
        jr z,.fail
        ld hl,last_fch
        cp (hl)
        jr nz,.fl
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.fw
        ld a,MT_INCL
        ld (mtype),a
        ld a,(fc_cmd)
        cp 't'
        ret nz
        jp left1
.fail:  pop bc
.fail0: ld hl,(fc_start)
        call goto_pos
        jp mfailed

; ---------------------------------------------------------------------
; } {: next / previous empty line
m_para_f:
        call count1
        ld b,h
        ld c,l
.cnt:   push bc
        call cur_pos
.lp:    inc hl                  ; an LF after an LF, after the cursor
        call f_eol
        jr c,.end               ; none: the end of the text
        push hl
        dec hl
        call char_at
        pop hl
        cp LF
        jr nz,.lp
.end:   call goto_pos
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.cnt
        ret
m_para_b:
        call count1
        ld b,h
        ld c,l
.cnt:   push bc
        call cur_pos
.lp:    ld a,h                  ; an LF at a line start, before the cursor
        or l
        jr z,.end
        dec hl
        call lf_back
        inc hl
        ld a,h
        or l
        jr z,.end               ; none: the start of the text
        dec hl
        ld a,h
        or l
        jr z,.end
        push hl
        dec hl
        call char_at
        pop hl
        cp LF
        jr nz,.lp
.end:   push hl
        call win_map
        pop hl
        call goto_pos
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.cnt
        ret

; % : matching bracket
m_percent:
        ld a,MT_INCL
        ld (mtype),a
        call cur_pos
        ld (fc_start),hl
.find:  call cur_char           ; find a bracket on the line
        jp z,.fail
        ld hl,br_tab
        ld b,6
.tb:    cp (hl)
        jr z,.got
        inc hl
        djnz .tb
        call right1
        jr .find
.got:   ld c,a                  ; this bracket
        ld a,b
        dec a
        xor 1                   ; partner index
        ld e,a
        ld d,0
        push hl
        ld hl,br_tab+5
        or a
        sbc hl,de
        ld a,(hl)
        pop hl
        ld (pm_other),a
        ld a,c
        ld (pm_this),a
        ld a,b                  ; 6,4,2 = opening (forward)
        and 1
        ld hl,1
        ld (pm_depth),hl
        jr nz,.back
.fwd:   call right1
        jr c,.fail
        call cur_char
        call pm_count
        jr nz,.fwd
        ret
.back:  call left1
        jr c,.fail
        call cur_char
        call pm_count
        jr nz,.back
        ret
.fail:  ld hl,(fc_start)
        call goto_pos
        jp mfailed
pm_count:                       ; A = char: depth +-; Z = depth 0
        ld hl,pm_this
        cp (hl)
        jr nz,.o
        ld hl,(pm_depth)
        inc hl
        ld (pm_depth),hl
        ld a,1
        or a
        ret
.o:     ld hl,pm_other
        cp (hl)
        ret nz
        ld hl,(pm_depth)
        dec hl
        ld (pm_depth),hl
        ld a,h
        or l
        ret
br_tab: db '()[]{}'
