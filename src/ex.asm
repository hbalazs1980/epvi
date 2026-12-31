; =====================================================================
;  command line (:), search (/ ? n N * #), :s, help page
; =====================================================================

; A = prompt.  Read a line into cmd_buf (zero-terminated).  CF = cancelled
read_cmdline:
        ld (cmd_prompt),a
        ld a,0xFF
        ld (tc_end),a           ; (no TAB completion going on)
        xor a
        ld (cmd_len),a
        inc a
        ld (cmd_active),a
.lp:    ld ix,dx_pre            ; (big machines: incsearch,
        call farDx
        call get_key
        ld ix,dx_key            ; the history)
        call farDx
        jr c,.lp
        cp K_ESC
        jr z,.cancel
        cp K_ENTER
        jr z,.done
        cp K_ERASE
        jr z,.bs
        cp 8
        jr z,.bs
        cp K_TAB
        jr nz,.nt
        call x_tabc             ; completion (aux)
        jr .lp
.nt:    cp ' '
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
.done:  ld ix,dx_done
        call farDx
        call dk_close
        xor a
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
        ld ix,dx_cancel
        call farDx
        call dk_close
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
        jp x_ex                 ; ranges and commands (aux)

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
        cp '/'                  ; (EXDOS knows only the backslash)
        jr nz,.s
        ld a,0x5C
.s:     ld (de),a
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
        ld ix,xx_wr             ; (a file in parts: the X segment writes
        call farDx              ; all of it)
        ret c
        ld a,(ex_nr)            ; :2,4w needs the X segment (256 KB)
        or a
        jp nz,x_dx
        push de
        call file_write
        pop de
        or a
        call nz,w_mk            ; (no such folder: make it?)
        jr nz,show_error
        ; "name" NL written
wt_msg: ld hl,msg_buf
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
; A = the error of file_write (NZ).  No such folder (EXDOS AAh):
; X3 asks, makes it (NZ), and the file is written again
w_mk:   ld c,a
        ld ix,xw_mk
        call x2c
        jr z,.n
        push de
        call file_write
        pop de
        or a
        ret
.n:     ld a,c
        or a
        ret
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
not_saved:
        ld hl,m_nowrite
        jp set_msg
ex_qbang:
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
        jr z,no_name
        ld hl,fname
        ld de,argname
        ld c,a
        inc c
        ld b,0
        ldir
.nm:    call set_fname
        jr load_file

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
.ok:    jr loaded_msg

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
        call x_srch_new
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
.go:    call srch_flags
        call buf_len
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
        call x_smatch           ; (skips to the next possible start)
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
        and 0x07                ; (often: EXOS keeps only one key)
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

