; =====================================================================
;  motions run from the help segment (via far3): f F t T ; ,  and %
; =====================================================================
; A = f/F/t/T, last_fch = character, CF = a repeat (; ,): then
; t / T skip a match right next to the cursor (as vim)
h_find:
        ld (fc_cmd),a
        sbc a,a
        ld (fc_rep),a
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
        cp 'T'
        call z,.rpb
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
.fwd:   cp 't'
        call z,.rpf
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
.rpf:   ld a,(fc_rep)           ; t repeated: one step first
        or a
        ret z
        call right1
        jr c,.rpx
        call cur_char
        ret nz
        jr .rpx
.rpb:   ld a,(fc_rep)
        or a
        ret z
        call at_bol
        jp nz,left1
.rpx:   pop af
        jr .fail0
.fail:  pop bc
.fail0: ld hl,(fc_start)
        call goto_pos
        jp mfailed

fc_rep: db 0

h_perc:                         ; N%: line N percent down (as vim)
        ld hl,(count)
        ld a,h
        or l
        jr z,.br
        ld de,101
        sbc hl,de               ; (CF = 0)
        jp nc,mfailed
        ld hl,(tot_lf)          ; lines = 100 q + r
        inc hl
        call .d100
        push hl
        ld h,b
        ld l,c
        ld de,(count)
        call mul16              ; q N
        ex (sp),hl
        ld de,(count)
        call mul16              ; r N
        ld de,99
        add hl,de
        call .d100
        pop hl
        add hl,bc               ; q N + (r N + 99) / 100
        dec hl
        jp goto_ln_nb
.d100:  ld bc,0                 ; HL / 100 -> BC, rest HL
        ld de,100
.dl:    or a
        sbc hl,de
        jr c,.dr
        inc bc
        jr .dl
.dr:    add hl,de
        ret
.br:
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

; ---------------------------------------------------------------------
; Replace mode (R): the overwritten characters are kept, so BS can put
; them back (0 = the character was added at the end of the line)
RSN     equ 80
rs_init:
        push af
        xor a
        ld (rs_n),a
        pop af
        ret
rs_nl:  push bc                 ; ENTER: a line break added
        ld c,0
        jr rs_ovr.p
rs_ovr: push bc                 ; (B kept)
        ld c,0
        call at_eol
        jr z,.p
        call cur_char
        ld c,a
        ld ix,del_fwd           ; (edits call aux code: run as aux)
        call far_a
.p:     ld hl,rs_n
        ld a,(hl)
        cp RSN
        jr c,.r
        push bc                 ; full: the oldest one goes
        ld hl,rs_b+1
        ld de,rs_b
        ld bc,RSN-1
        ldir
        pop bc
        ld hl,rs_n
        dec (hl)
.r:     ld a,(hl)
        inc (hl)
        call rs_at
        ld (hl),c
        pop bc
        ret
rs_bs:  ld hl,rs_n
        ld a,(hl)
        or a
        jr z,.l                 ; before the start: only to the left
        dec (hl)
        dec a
        call rs_at
        ld a,(hl)
        push af
        ld ix,del_back           ; (edits call aux code: run as aux)
        call far_a
        pop af
        or a
        ret z                   ; it was added: deleted
        ld ix,ins_char           ; (edits call aux code: run as aux)
        call far_a
        jp left1
.l:     call at_bol
        ret z
        jp left1
rs_at:  ld e,a
        ld d,0
        ld hl,rs_b
        add hl,de
        ret
rs_n:   db 0
rs_b:   ds RSN

; ---------------------------------------------------------------------
; op_apply (an operator with a motion, not Visual), as vim:
; - an exclusive motion that ends in column 1 of a later line ends at
;   the end of the line before, and is linewise when only blanks are
;   before its start (d}  y/pat ...)
; - d with a characterwise motion over more than one line is linewise
;   when only blanks are before the start and after the end (2D ...)
h_dlr:  ld a,(op_mode)
        dec a
        ret nz
        ld a,(mtype)
        cp MT_EXCL
        jr nz,.d
        ld hl,(ra)
        ld de,(rb)
        or a
        sbc hl,de
        jr nc,.d
        ex de,hl
        dec hl
        call .ca
        cp LF
        jr nz,.d
        ld (rb),hl              ; the end of the line before
        call .ind
        jr z,.lin
.d:     ld a,(op_key)
        cp 'd'
        ret nz
        ld a,(mtype)
        cp MT_LINE
        ret z
        ld hl,(rb)              ; the rest of the end line
        dec hl
        call .ca                ; (an inclusive end on the line break:
        cp LF                   ; that line break)
        jr z,.e
        inc hl
.e:     call .ca
        jr c,.s0
        cp LF
        jr z,.s0
        call .bl
        ret nz
        inc hl
        jr .e
.s0:    call .ind
        ret nz
        ld hl,(ra)              ; a line break in the range?
.ml:    ld de,(rb)
        or a
        sbc hl,de
        ret nc
        add hl,de
        call .ca
        inc hl
        cp LF
        jr nz,.ml
.lin:   ld a,MT_LINE
        ld (mtype),a
        ret
; Z = only blanks before ra in its line
.ind:   ld hl,(ra)
.s:     ld a,h
        or l
        ret z
        dec hl
        call .ca
        cp LF
        ret z
        call .bl
        ret nz
        jr .s
.ca:    push hl
        call char_at
        pop hl
        ret
.bl:    cp ' '
        ret z
        cp K_TAB
        ret

; ---------------------------------------------------------------------
; to_brk (aux) found no block around the cursor: the next open bracket
; after it is used, as vim 9.1 does (once).  CF = none
h_tbn:  ld a,(tb_fl)
        or a
        scf
        ret nz
        ld hl,(to_c)
.lp:    inc hl
        push hl
        call char_at
        pop hl
        ret c
        ld d,a
        ld a,(pm_this)
        cp d
        jr nz,.lp
        ld a,1
        ld (tb_fl),a
        ld de,(to_c)
        push de
        call goto_pos
        ld ix,to_brk
        call far_a
        pop hl
        ld a,0
        ld (tb_fl),a
        ret nc
        call goto_pos
        scf
        ret
tb_fl:  db 0
