; =====================================================================
;  command line (:), search (/ ? n N * #), :s, help page
; =====================================================================

; A = prompt.  Read a line into cmd_buf (zero-terminated).  CF = cancelled
read_cmdline:
        ld (cmd_prompt),a
        xor a
        ld (cmd_len),a
        inc a
        ld (cmd_active),a
.lp:    call get_key
        cp K_ESC
        jr z,.cancel
        cp K_ENTER
        jr z,.done
        cp K_ERASE
        jr z,.bs
        cp 8
        jr z,.bs
        cp ' '
        jr c,.lp
        cp 0xA0
        jr c,.add
        cp 0xC0
        jr c,.lp
.add:   ld b,a
        ld a,(cmd_len)
        cp COLS-2
        jr nc,.lp
        ld e,a
        ld d,0
        ld hl,cmd_buf
        add hl,de
        ld (hl),b
        inc a
        ld (cmd_len),a
        jr .lp
.bs:    ld a,(cmd_len)
        or a
        jr z,.cancel
        dec a
        ld (cmd_len),a
        jr .lp
.done:  xor a
        ld (cmd_active),a
        ld a,(cmd_len)
        ld e,a
        ld d,0
        ld hl,cmd_buf
        add hl,de
        ld (hl),0
        or a
        ret
.cancel:
        xor a
        ld (cmd_active),a
        scf
        ret

; skip blanks at HL
skip_bl:
        ld a,(hl)
        cp ' '
        ret nz
        inc hl
        jr skip_bl

; ---------------------------------------------------------------------
ex_command:
        ld a,':'
        call read_cmdline
        ret c
        ld hl,cmd_buf
        call skip_bl
        ld a,(hl)
        or a
        ret z
        ; :N  :$
        cp '$'
        jr nz,.num
        ld hl,(tot_lf)
        jr .gol
.num:   cp '0'
        jr c,.word
        cp '9'+1
        jr nc,.word
        call parse_num
        ld a,h
        or l
        jr z,.gol
        dec hl
.gol:   call goto_line
        call first_nb
        jp set_want
.word:  ; :s and :%s
        cp '%'
        jr nz,.ns
        inc hl
        ld a,(hl)
        cp 's'
        jp nz,ex_unknown
        ld a,1
        jp ex_subst
.ns:    cp 's'
        jr nz,.cmd
        inc hl
        ld a,(hl)
        dec hl
        cp '/'
        jr nz,.cmd
        xor a
        jp ex_subst
.cmd:   ; command word -> ex_word (up to 7 letters), bang flag, argument
        ld de,ex_word
        ld b,7
.cw:    ld a,(hl)
        cp 'a'
        jr c,.cwe
        cp 'z'+1
        jr nc,.cwe
        ld (de),a
        inc hl
        inc de
        djnz .cw
.cwe:   xor a
        ld (de),a
        ld (ex_bang),a
        ld a,(hl)
        cp '!'
        jr nz,.nb
        ld a,1
        ld (ex_bang),a
        inc hl
.nb:    call skip_bl
        ld (ex_arg),hl
        ; look the word up
        ld hl,ex_tab
.lk:    ld a,(hl)
        or a
        jp z,ex_unknown
        ld de,ex_word
        push hl
.cmp:   ld a,(de)
        cp (hl)
        jr nz,.nx
        or a
        jr z,.hit
        inc hl
        inc de
        jr .cmp
.nx:    pop hl
.skp:   ld a,(hl)               ; next entry
        inc hl
        or a
        jr nz,.skp
        inc hl
        inc hl
        jr .lk
.hit:   inc hl
        ld e,(hl)
        inc hl
        ld d,(hl)
        pop hl
        ex de,hl
        jp (hl)

ex_tab:
        db 'w',0 : dw ex_w
        db 'write',0 : dw ex_w
        db 'q',0 : dw ex_q
        db 'quit',0 : dw ex_q
        db 'wq',0 : dw ex_wq
        db 'x',0 : dw ex_xc
        db 'xit',0 : dw ex_xc
        db 'e',0 : dw ex_e
        db 'edit',0 : dw ex_e
        db 'r',0 : dw ex_r
        db 'read',0 : dw ex_r
        db 'set',0 : dw ex_set
        db 'se',0 : dw ex_set
        db 'h',0 : dw ex_help
        db 'help',0 : dw ex_help
        db 'f',0 : dw ex_file
        db 'file',0 : dw ex_file
        db 'new',0 : dw ex_new
        db 'enew',0 : dw ex_new
        db 'noh',0 : dw ex_nop
        db 0

ex_unknown:
        ld hl,m_notcmd
        jp set_msg
ex_nop: ret

; HL = decimal number text -> HL value (HL' points after it in DE)
parse_num:
        ex de,hl
        ld hl,0
.lp:    ld a,(de)
        sub '0'
        ret c
        cp 10
        ret nc
        push de
        add hl,hl
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de
        ld e,a
        ld d,0
        add hl,de
        pop de
        inc de
        jr .lp

; ex_arg -> length-prefixed name in argname.  Z = no argument
get_arg_name:
        ld hl,(ex_arg)
        ld de,argname+1
        ld b,0
.lp:    ld a,(hl)
        or a
        jr z,.e
        cp ' '
        jr z,.e
        ld (de),a
        inc hl
        inc de
        inc b
        ld a,b
        cp 62
        jr c,.lp
.e:     ld a,b
        ld (argname),a
        or a
        ret

; argname -> fname
set_fname:
        ld hl,argname
        ld de,fname
        ld a,(hl)
        inc a
        ld c,a
        ld b,0
        ldir
        ret

; :w [name]
ex_w:
        call get_arg_name
        jr z,.cur
        ld a,(fname)            ; no name yet: this becomes the name
        or a
        jr nz,.other
        call set_fname
        ld de,fname
        jr write_to
.other: ld a,(modified)         ; another file: the buffer stays modified
        push af
        ld de,argname
        call write_to
        pop bc
        ret nz
        ld a,b
        ld (modified),a
        xor a
        ret
.cur:   ld a,(fname)
        or a
        jr z,no_name
        ld de,fname
write_to:
        push de
        call file_write
        pop de
        or a
        jr nz,show_error
        ; "name" NL written
        ld hl,msg_buf
        ld (hl),'"'
        inc hl
        ex de,hl
        ld c,(hl)
        ld b,0
        inc hl
        ldir
        ex de,hl
        ld (hl),'"'
        inc hl
        ld (hl),' '
        inc hl
        ex de,hl
        ld hl,(tot_lf)
        inc hl
        call fmt_dec
        ld hl,m_linesw
        call copy_z
        push de
        ld hl,(wr_bytes)
        pop de
        call fmt_dec
        ld hl,m_byteswr
        call copy_z
        xor a
        ld (de),a
        ret                     ; Z = ok
no_name:
        ld hl,m_noname_e
        call set_msg
        or 1
        ret

; A = EXOS error code -> "E: explanation"
show_error:
        push af
        cp 0xFF
        jr nz,.exos
        pop af
        ld hl,m_full
        call set_msg
        or 1
        ret
.exos:  pop af
        call sys_in
        ld de,iobuf
        EXOS 28
        call sys_out
        ld de,msg_buf
        ld hl,m_err
        call copy_z
        ld hl,iobuf
        ld a,(hl)
        inc hl
        or a
        jr z,.e
        cp 60
        jr c,.c
        ld a,60
.c:     ld c,a
        ld b,0
        ldir
.e:     xor a
        ld (de),a
        or 1
        ret

; :q
ex_q:
        ld a,(ex_bang)
        or a
        jp nz,quit_editor
        ld a,(modified)
        or a
        jp z,quit_editor
not_saved:
        ld hl,m_nowrite
        jp set_msg
ex_qbang:
        jp quit_editor

; :wq
ex_wq:
        call ex_w
        ret nz
        jp quit_editor
; :x / ZZ: write if changed
ex_xc:
ex_x:
        ld a,(modified)
        or a
        jp z,quit_editor
        call ex_w
        ret nz
        jp quit_editor

; :e[!] [name]
ex_e:
        ld a,(ex_bang)
        or a
        jr nz,.go
        ld a,(modified)
        or a
        jr nz,not_saved
.go:    call get_arg_name
        jr nz,.nm
        ld a,(fname)            ; :e! with no name: reload
        or a
        jp z,no_name
        ld hl,fname
        ld de,argname
        ld c,a
        inc c
        ld b,0
        ldir
.nm:    call set_fname
        jp load_file

; load fname into an empty buffer
load_file:
        call buf_clear
        call undo_reset
        ld a,1
        ld (log_off),a
        ld de,fname
        call file_insert
        push af
        xor a
        ld (log_off),a
        ld (modified),a
        call gap_to_start
        call set_want
        pop af
        or a
        jr z,.ok
        ld b,a
        ld a,(fi_opened)
        or a
        ld a,b
        jp nz,show_error
        ; it could not be opened: a new file
        ld hl,m_newfile
        jp set_msg
.ok:    jp loaded_msg

; "name" N lines, M bytes
loaded_msg:
        ld de,msg_buf
        ld a,'"'
        ld (de),a
        inc de
        ld hl,fname+1
        ld a,(fname)
        ld c,a
        ld b,0
        ldir
        ld a,'"'
        ld (de),a
        inc de
        ld a,(file_crlf)
        or a
        jr z,.n
        ld hl,m_dos
        call copy_z
.n:     ld a,' '
        ld (de),a
        inc de
        ld hl,(tot_lf)
        inc hl
        call fmt_dec
        ld hl,m_lines
        call copy_z
        push de
        ld hl,(ld_bytes)
        pop de
        call fmt_dec
        ld hl,m_chars
        call copy_z
        xor a
        ld (de),a
        ret

; :r name: insert the file below the current line
ex_r:
        call get_arg_name
        jp z,no_name
        call line_end
        ld a,LF
        call ins_char
        call cur_pos
        ld (put_at),hl
        ld de,argname
        call file_insert
        or a
        jr z,.ok
        push af
        ld hl,(put_at)          ; nothing read: remove the LF
        call goto_pos
        call del_back
        pop af
        jp show_error
.ok:    ld hl,(put_at)
        call goto_pos
        jp first_nb

; :new / :enew
ex_new:
        ld a,(ex_bang)
        or a
        jr nz,.go
        ld a,(modified)
        or a
        jp nz,not_saved
.go:    call buf_clear
        call undo_reset
        xor a
        ld (fname),a
        ret

; :f[ile] [name]
ex_file:
        call get_arg_name
        call nz,set_fname
        jp c_info

; :set nu / nonu / number / nonumber
ex_set:
        ld hl,(ex_arg)
        ld a,(hl)
        cp 'n'
        jr nz,.bad
        inc hl
        ld a,(hl)
        cp 'u'
        jr z,.nu
        cp 'o'
        jr nz,.bad
        xor a
        jr .set
.nu:    ld a,1
.set:   ld (set_nu),a
        ret
.bad:   ld hl,m_badopt
        jp set_msg

; ---------------------------------------------------------------------
; :[%]s/pat/rep/[g]   (A = 1 for all lines).  Plain text, no regex.
ex_subst:
        ld (sub_all),a
        ld hl,(ex_arg)
        ld hl,cmd_buf
        call skip_bl
        ld a,(hl)
        cp '%'
        jr nz,.s
        inc hl
.s:     inc hl                  ; 's'
        ld a,(hl)
        cp '/'
        jp nz,ex_unknown
        inc hl
        ld de,search_pat        ; the pattern becomes the search pattern
        call copy_part
        ld a,c
        or a
        jr nz,.pok
        ld a,(pat_len)          ; :s//x/ uses the last pattern
        or a
        jp z,ex_unknown
        jr .rep
.pok:   ld a,c
        ld (pat_len),a
.rep:   ld de,sub_rep
        call copy_part
        ld a,c
        ld (rep_len),a
        xor a
        ld (sub_g),a
        ld a,(hl)
        cp 'g'
        jr nz,.ng
        ld a,1
        ld (sub_g),a
.ng:    ld hl,0
        ld (sub_n),hl
        ld a,(sub_all)
        or a
        jr z,.cur
        ld hl,0
        ld (sub_last),hl
        ld hl,(tot_lf)
        ld (sub_end),hl
        ld hl,0
        jr .go
.cur:   ld hl,(cur_line)
        ld (sub_end),hl
        ld (sub_last),hl
.go:    call goto_line
.line:  call pk
        call line_start
.scan:  call at_eol
        jr z,.nextl
        call match_cursor
        jr nz,.adv
        ; replace
        ld a,(pat_len)
        ld c,a
        ld b,0
        call del_n
        ld hl,sub_rep
        ld a,(rep_len)
        ld b,a
.ins:   ld a,b
        or a
        jr z,.idone
        ld a,(hl)
        call ins_char
        inc hl
        dec b
        jr .ins
.idone: ld hl,(sub_n)
        inc hl
        ld (sub_n),hl
        ld hl,(cur_line)
        ld (sub_last),hl
        ld a,(sub_g)
        or a
        jr nz,.scan
        jr .nextl
.adv:   call right1
        jr .scan
.nextl: ld hl,(cur_line)
        ld de,(sub_end)
        or a
        sbc hl,de
        jr nc,.end
        call right1             ; over the LF
        jr .line
.end:   ld hl,(sub_n)
        ld a,h
        or l
        jr z,.none
        ld hl,(sub_last)
        call goto_line
        call first_nb
        call set_want
        ld de,msg_buf
        ld hl,(sub_n)
        call fmt_dec
        ld hl,m_subst
        call copy_z
        xor a
        ld (de),a
        ret
.none:  ld hl,(mark_pos)
        call goto_pos
        jp pat_not_found

; HL -> text up to '/' or the end -> DE (zero-terminated), C = length;
; HL ends after the '/'
copy_part:
        ld c,0
.lp:    ld a,(hl)
        or a
        jr z,.e
        inc hl
        cp '/'
        jr z,.e
        ld (de),a
        inc de
        inc c
        ld a,c
        cp 60
        jr c,.lp
.e:     xor a
        ld (de),a
        ret

; Z = search_pat matches at the cursor (text after the gap)
match_cursor:
        ld a,(pat_len)
        ld b,a
        ld hl,(ge)
        ld de,search_pat
.lp:    push hl
        push de
        ld de,(tend)
        or a
        sbc hl,de
        pop de
        pop hl
        jr z,.no
        ld a,(de)
        cp (hl)
        ret nz
        inc hl
        inc de
        djnz .lp
        xor a
        ret
.no:    or 1
        ret

; ---------------------------------------------------------------------
; search
c_search_f:
        xor a
        jr c_search
c_search_b:
        ld a,1
c_search:
        ld (search_dir),a
        add a,a
        add a,a
        add a,a
        add a,a
        add a,'/'               ; 0 -> '/', 1 -> '?'
        call read_cmdline
        ret c
        ld a,(cmd_len)
        or a
        jr z,do_search          ; empty: the last pattern
        ld (pat_len),a
        ld hl,cmd_buf
        ld de,search_pat
        ld c,a
        ld b,0
        ldir
        jr do_search
c_n:    ld a,(search_dir)
        jr search_dir_a
c_N:    ld a,(search_dir)
        xor 1
search_dir_a:
        ld (s_dir),a
        jr do_search2
do_search:
        ld a,(search_dir)
        ld (s_dir),a
do_search2:
        ld a,(pat_len)
        or a
        jr nz,.go
        ld hl,m_nopat
        jp set_msg
.go:    call buf_len
        ld (s_len),hl
        call cur_pos
        ld (s_start),hl
        ld (s_p),hl
        xor a
        ld (s_wrap),a
        call count1
        ld (s_cnt),hl
.next:  call s_step
        jr c,.fail
        call match_at
        jr nz,.next
        ld hl,(s_cnt)
        dec hl
        ld (s_cnt),hl
        ld a,h
        or l
        jr nz,.next
        ld hl,(s_p)
        call goto_pos
        call set_want
        ld a,(s_wrap)
        or a
        ret z
        ld hl,m_wrapb
        ld a,(s_dir)
        or a
        jr z,.m
        ld hl,m_wrapt
.m:     jp set_msg
.fail:  ld hl,(s_start)
        call goto_pos
pat_not_found:
        ld de,msg_buf
        ld hl,m_notfound
        call copy_z
        ld hl,search_pat
        ld a,(pat_len)
        ld c,a
        ld b,0
        ldir
        xor a
        ld (de),a
        ret

; next position in s_dir (with wrap).  CF = back at the start
s_step:
        ld hl,(s_p)
        ld a,l
        or a
        call z,pk
        ld a,(s_dir)
        or a
        jr nz,.back
        inc hl
        ld de,(s_len)
        or a
        sbc hl,de
        add hl,de
        jr c,.f1
        ld hl,0
        ld a,1
        ld (s_wrap),a
.f1:    jr .chk
.back:  ld a,h
        or l
        jr nz,.b1
        ld hl,(s_len)
        ld a,1
        ld (s_wrap),a
.b1:    dec hl
.chk:   ld (s_p),hl
        ld de,(s_start)
        or a
        sbc hl,de
        scf
        ret z
        or a
        ret

; Z = search_pat at logical position s_p
match_at:
        ld hl,(s_p)
        ld de,search_pat
        ld a,(pat_len)
        ld b,a
.lp:    push hl
        call char_at
        pop hl
        jr c,.no
        ex de,hl
        cp (hl)
        ex de,hl
        jr nz,.no
        inc hl
        inc de
        djnz .lp
        xor a
        ret
.no:    or 1
        ret

; * and #: the word under the cursor
c_star: xor a
        jr c_word
c_hash: ld a,1
c_word: ld (search_dir),a
        xor a
        ld (bigword),a
        ; to the start of the word
        call cur_class
        cp 1
        jr nz,.no
.bk:    call prev_char
        jr c,.st
        call char_class
        cp 1
        jr nz,.st
        call left1
        jr .bk
.st:    ld hl,(ge)
        ld de,search_pat
        ld c,0
.cp:    push hl
        push de
        ld de,(tend)
        or a
        sbc hl,de
        pop de
        pop hl
        jr z,.e
        ld a,(hl)
        push bc
        call char_class
        pop bc
        cp 1
        jr nz,.e
        ld a,(hl)
        ld (de),a
        inc hl
        inc de
        inc c
        ld a,c
        cp 60
        jr c,.cp
.e:     ld a,c
        ld (pat_len),a
        jp do_search
.no:    ld hl,m_noword
        jp set_msg

; ---------------------------------------------------------------------
; :help - a page of keys, any key returns
ex_help:
        ld hl,HELP_B
        xor a
.row:   ld (hrow),a
        push hl
        ld hl,linebuf
        ld de,linebuf+1
        ld bc,COLS-1
        ld (hl),' '
        ldir
        pop hl
        call map_aux
        ld de,linebuf
.ch:    ld a,(hl)
        inc hl
        or a
        jr z,.eol
        ld (de),a
        inc de
        jr .ch
.eol:   ld a,0xFF
        ld (row_curs),a
        ld a,(hrow)
        cp TROWS
        ld a,CM_TEXT
        jr nz,.m
        ld a,CM_STAT
.m:     ld (row_mask),a
        push hl
        ld a,(hrow)
        call blit_row
        pop hl
        ld a,(hrow)
        inc a
        cp SROWS
        jr nz,.row
        call poll_keys
        call fifo_get
        ret nc
        call sys_in
        ld a,CH_KBD
        EXOS 5
        jp sys_out
