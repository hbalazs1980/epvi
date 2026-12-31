; =====================================================================
;  motions run from the help segment (via far3): f F t T ; ,  and %
; =====================================================================
; A = f/F/t/T, last_fch = character, CF = a repeat (; ,): then
; t / T skip a match right next to the cursor (as vim)
h_find:
        ld (fc_cmd),a
        push af
        sbc a,a
        ld (fc_rep),a
        call cur_pos
        ld (fc_start),hl
        call count1
        ld b,h
        ld c,l
        pop af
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
        call .eq
        jr nc,.bl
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
        call .eq
        jr nc,.fl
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
.eq:    ld hl,last_fch          ; CF = the letter looked for (ALT + a
        cp (hl)                 ; vowel: any accented one of it, X3)
        scf
        ret z
        ld a,(hl)               ; (only for an ALT key: the far call is
        rla                     ; slow)
        ret nc
        ld ix,xw_feq
        jp x2c
.rpf:   ld a,(fc_rep)           ; t repeated: one step first
        or a
        ret z
        call right1
        jr c,.fail
        call cur_char
        ret nz
        jr .fail
.rpb:   ld a,(fc_rep)
        or a
        ret z
        call at_bol
        jp nz,left1             ; (else: as .fail, the return address)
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
        jr z,.fail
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
RSN     equ 64
rs_init:
        push af
        xor a
        ld (rs_n),a
        pop af
        ret
rs_nl:  push bc                 ; ENTER: a line break added
        ld c,0
        jr rs_ovr.p
rs_ovm: ld a,(mode)             ; (only in Replace mode)
        cp 2
        ret nz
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
        jr z,.l                 ; before the start: only moves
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
.l:     jp left1                ; (over a line break too, as vim)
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
        ld a,(mtype)            ; an inclusive end on a line break (d$
        cp MT_INCL              ; on an empty line): without it
        jr nz,.x
        ld hl,(rb)
        ld de,(ra)
        or a
        sbc hl,de
        jr z,.x
        add hl,de
        dec hl
        call .ca
        cp LF
        jr nz,.x
        ld (rb),hl
.x:     ld a,(mtype)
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

; ---------------------------------------------------------------------
; the cursor after gu gU g~: the start of the range; with a linewise
; motion (g~j) where the motion started or ended, as vim
h_csend:
        ld hl,(ra)
        ld a,(mtype)
        cp MT_LINE
        jr nz,.g
        ld a,(op_mode)
        or a
        jr z,.v
        dec a
        jr z,.mo
        ld hl,(op_end)          ; g~~ 3gUU: the end is the first
        call goto_pos           ; non-blank of the last line
        call first_nb
        call cur_pos
        ld (op_end),hl
.mo:    ld hl,(op_start)        ; the earlier of the two
        ld de,(op_end)
        or a
        sbc hl,de
        add hl,de
        jr c,.g
        ex de,hl
.g:     jp goto_pos
.v:     ld hl,(op_start)        ; Visual: selected upwards: the cursor
        ld de,(vstart)          ; stays, else the start of the lines
        or a
        sbc hl,de
        ld hl,(ra)
        jr z,.g
        ld hl,(op_start)
        jr .g

; ---------------------------------------------------------------------
; a text object with a count (A = i / a, C = its key): 3aw 2ip are the
; next ones too, 2i( is the bracket pair around the first one.  CF = no
h_tobjn:
        ld (tn_a),a
        ld a,c
        ld (tn_c),a
        call cur_pos
        push hl
        call .go
        pop hl
        ret nc
        call goto_pos           ; none: the cursor back
        scf
        ret
.go:    ld a,(tn_a)
        ld ix,tobj
        call far_a
        ret c
        ld hl,(count)
        dec hl
        ld a,h
        or a
        ret nz                  ; (no count)
        or l
        ret z
        ld b,a                  ; B = how many more
        ld a,(tn_c)
        ld hl,tn_br
        ld c,a
.f:     ld a,(hl)
        or a
        jr z,.rep
        inc hl
        cp c
        jr nz,.f
        ; brackets: the pairs around, inside ones as a(
        push bc
        ld a,(tn_c)
        ld c,a
        ld a,'a'
        ld ix,tobj
        call far_a
        pop bc
        ret c
        ld a,1
        ld (tb_fl),a            ; (no next block)
.bl:    ld a,b
        dec a
        ld a,'a'
        jr nz,.b2
        ld a,(tn_a)             ; the last one: i or a
.b2:    ld (to_ia),a
        ld hl,(to_s)
        ld a,h
        or l
        scf
        jr z,.bx
        dec hl
        push bc
        ld bc,0
        ld ix,to_brk.b1
        call far_a
        pop bc
        jr c,.bx
        djnz .bl
.bx:    ld a,0
        ld (tb_fl),a
        ret
.rep:   ld hl,(to_s)            ; words, paragraphs: the next ones too
        ld (tn_s),hl
.rl:    push bc
        ld hl,(to_e)
        call goto_pos
        ld a,(to_type)
        cp MT_LINE
        jr nz,.r1
        call line_end
        call right1
        jr c,.rx
        ld a,(tn_a)             ; (paragraphs: the next line as it is)
        ld (tn_x),a
        jr .r2
.r1:    ld a,(tn_a)
        ld (tn_x),a
        xor a                   ; line breaks passed
        ld (tn_n),a
.lf:    call cur_char           ; aw at the end of a line: on over the
        jr c,.r2                ; line breaks; after an empty line
        cp LF                   ; blank + word, or only the word (as
        jr nz,.r2               ; vim counts)
        call cur_pos
        inc hl
        call goto_pos
        ld hl,tn_n
        inc (hl)
        ld a,(hl)
        dec a
        jr z,.lf
        ld a,(tn_a)
        cp 'a'
        jr nz,.lf
        call cur_char
        cp ' '                  ; (a blank: a, else i)
        jr z,.l1
        cp K_TAB
.l1:    ld a,'a'
        jr z,.l2
        ld a,'i'
.l2:    ld (tn_x),a
        jr .lf
.r2:    ld a,(tn_c)
        ld c,a
        ld a,(tn_x)
        ld ix,tobj
        call far_a
.rx:    pop bc
        ret c
        djnz .rl
        ld hl,(tn_s)
        ld (to_s),hl
        ret
tn_br:  db '()bB{}[]<>',0
tn_a:   db 0
tn_x:   db 0
tn_n:   db 0
tn_c:   db 0
tn_s:   dw 0

; ---------------------------------------------------------------------
; * #  (A = 0 forward, 1 backward): the keyword under or after the
; cursor in its line as a whole word; without one the non-blank text
; there (special characters escaped), as vim.  The search starts at its
; first character.
h_word: ld (search_dir),a
        xor a
        ld (bigword),a
        call cur_pos
.f:     call .ca                ; a keyword at or after the cursor?
        cp 1
        jr z,.kb
        cp 3
        jr z,.str
        inc hl
        jr .f
.kb:    ld a,h                  ; back to its start
        or l
        jr z,.ks
        dec hl
        call .ca
        cp 1
        jr z,.kb
        inc hl
.ks:    ld a,1
        jr .go
.str:   call cur_pos            ; the other non-blank text there
.sf:    call .ca
        cp 3
        jr z,.no
        or a
        jr nz,.sb
        inc hl
        jr .sf
.sb:    ld a,h
        or l
        jr z,.ss
        dec hl
        call .ca
        cp 2
        jr z,.sb
        inc hl
.ss:    xor a
.go:    ld (s_word),a
        ld (hw_k),a
        push hl
        call goto_pos
        pop hl
        ld de,search_pat
        ld b,0
.cp:    call .ca
        ld c,a
        ld a,(hw_k)
        or a
        ld a,c
        jr z,.c2
        cp 1                    ; a keyword: its characters
        jr nz,.e
        jr .c3
.c2:    cp 2                    ; text: up to a blank or a keyword
        jr nz,.e
        ld a,(ix_ch)
        push hl
        push bc
        ld hl,rx_spc
        ld bc,7
        cpir
        pop bc
        pop hl
        jr nz,.c3
        ld a,0x5C
        ld (de),a
        inc de
        inc b
.c3:    ld a,(ix_ch)
        ld (de),a
        inc de
        inc hl
        inc b
        ld a,b
        cp 60
        jr c,.cp
.e:     ld a,b
        ld (pat_len),a
        ld ix,do_search
        jp far_a
.no:    ld hl,m_noword
        jp set_msg
.ca:    push hl                 ; HL -> A = class (3: a line break),
        push bc                 ; ix_ch = the character
        call char_at
        jr nc,.c
        ld a,LF
.c:     ld (ix_ch),a
        call char_class
        pop bc
        pop hl
        ret
hw_k:   db 0
ix_ch:  db 0

; ---------------------------------------------------------------------
; w W e E b B (moved from page 0; A = 1: WORDs)
h_w:    ld (bigword),a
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
        call cur_pos
        push hl
        ld hl,(w_line)
        call goto_line
        call at_eol             ; (an empty line: on to the next one)
        pop hl
        jp z,goto_pos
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

h_e:    ld (bigword),a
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

h_b:    ld (bigword),a
        call cur_pos
        push hl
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
        call cur_pos            ; at the start of the text: failed
        pop de
        or a
        sbc hl,de
        ret nz
        jp mfailed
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
; charwise p P: a text with line breaks leaves the cursor at its start,
; else on its last character (as vim)
h_putc: ld hl,(cur_line)
        push hl
        call cur_pos
        push hl
        ld ix,put_text
        call far_a
        pop de
        pop bc
        ld hl,(cur_line)
        or a
        sbc hl,bc
        ex de,hl
        jp nz,goto_pos
        jp left1

; ---------------------------------------------------------------------
; :run : save the file and let EPBASH run it in IS-BASIC.  The shell's
; resident part answers the command string BASHR with B = segment,
; DE = address of its store; byte 0 <> 0 = it waits for our exit.  At +4
; go: 0, "RUNB", the file name, 0, the keys typed when EPVI comes back, 0.
h_run:  ld hl,.db               ; (CF: :debug, the shell starts EPZ80)
        jr c,.r
        ld l,low .rb
        ld a,(seg_x)            ; :run! on a .BAS: compiled first
        or a                    ; (basc; x3_rc in the yank area)
        call nz,x3_rc
.r:     ld (.p+1),hl
        ld a,(fname)
        or a
        jp z,no_name
        cp 64
        jr nc,.nosh
        ld hl,.cs                ; the command string must be in page 0
        ld de,linebuf           ; (the shell first: no save without it)
        push de
        ld bc,6
        ldir
        pop de
        ld bc,0
        EXOS 26
        or c
        jr nz,.nosh
        push bc
        push de
        ld a,(modified)
        or a
        jr z,.sv
        ld ix,ex_w
        call far_a
        jr nz,.pp
.sv:    ld ix,others_saved
        call far_a
.pp:    pop de
        pop bc
        ret nz
        ld a,b
        out (0xB2),a
        ld a,d
        and 0x3F
        or 0x80
        ld d,a
        ld a,(de)
        or a
        jr z,.nos2
        ld hl,4
        add hl,de
        ex de,hl
.p:     ld hl,.rb
        ld bc,5
        ldir                    ; 0 "RUNB" / "DBUG"
        ld hl,fname
        ld c,(hl)
        inc hl
        ldir                    ; B = 0
        xor a
        ld (de),a
        inc de
        ld hl,(cur_line)
        inc hl
        ld ix,fmt_dec
        call far_a
        ld a,'G'
        ld (de),a
        inc de
        xor a
        ld (de),a
        jp quit_editor
.nos2:  ld a,(seg_t+1)
        out (0xB2),a
.nosh:  ld hl,.ms
        jp set_msg
.cs:    db 5,'BASHR'
.rb:    db 0,'RUNB'
.db:    db 0,'DBUG'
.rc:    db 0,'RUNC'
        ASSERT high .rb == high .db
.ms:    db 'E: needs EPBASH',0
