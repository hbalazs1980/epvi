; =====================================================================
;  aux code: command line (ranges, commands), :s, :g, :set, matching,
;  help pages
; =====================================================================

; ex_command: HL = cmd_buf (after reading the line)
x_ex:   ld de,last_ex           ; @: repeats it
        push hl
        ld bc,COLS
        ldir
        pop hl
x_ex_go:
        call skip_bl
        ld a,(hl)
        cp ':'
        jr nz,.r
        inc hl
        jr x_ex_go
.r:     call ex_range
        ret c
        ld a,(vis_rng)          ; from visual mode: '<,'>
        or a
        jr z,x_ex_cmd
        xor a
        ld (vis_rng),a
        ld a,(ex_nr)
        or a
        jr nz,x_ex_cmd
        push hl
        ld a,MK_LT
        call mark_line
        ld (ex_l1),hl
        ld a,MK_GT
        call mark_line
        ld (ex_l2),hl
        ld a,2
        ld (ex_nr),a
        pop hl
; HL = the command after the range
x_ex_cmd:
        call skip_bl
        ld a,(hl)
        or a
        jr nz,.w
        ld a,(ex_nr)            ; only a range: go to the line
        or a
        ret z
        ld hl,(ex_l2)
        call goto_line
        call first_nb
        jp set_want
.w:     ld a,(ex_ovr)           ; :1,99d past the end (vim: E16)
        or a
        jp nz,ex_range.bad
        ld a,(hl)
        cp '&'
        jr nz,.s
        inc hl
        ld a,(hl)
        cp '&'
        jr z,.aa
        xor a
        ld (sub_g),a
.aa:    call ex_dflt
        jp subst_again
.s:     cp '>'
        jr z,.ind
        cp '<'
        jr z,.ind
        ; command word -> ex_word (up to 10 letters), bang flag, argument
        ld de,ex_word
        ld b,10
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
.nb:    ld (ex_raw),hl
        call skip_bl
        ld (ex_arg),hl
        ld ix,ex_find           ; (help segment)
        call far3
        jr c,ex_unknown
        ex de,hl
        jp (hl)
.ind:   ld (op_key),a
        call ex_dflt
        jp ex_lines_op


ex_unknown:
        ld ix,xx_ex             ; (big machines: the commands of the X
        call farDx              ; segment)
        ret c
        ld hl,ex_word           ; :eptest: the start check of the EPSUITE
        ld de,m_ept+1           ; installer: EXOS 26 "EPTEST", then quit
.ec:    ld a,(de)
        xor (hl)
        and 0xDF
        jr nz,.no
        or (hl)                 ; (A = 0: Z at the end of both)
        inc hl
        inc de
        jr nz,.ec
        ld hl,m_ept
        ld de,linebuf           ; (page 0: the EXOS reads it there)
        push de
        ld bc,7                 ; (BC = 0 after it, as EXOS 26 wants)
        ldir
        pop de
        EXOS 26
        jp quit_editor
.no:    ld hl,m_notcmd
        jp set_msg

; no range given: the current line
ex_dflt:
        ld ix,fd_exr            ; (a closed fold: all its lines)
ex_dfx: ld a,(ex_nr)
        or a
        ret nz
        push hl
        ld hl,(cur_line)
        ld d,h
        ld e,l
        call fdx
        ld (ex_l1),hl
        ld (ex_l2),de
        pop hl
        ret
; no range given: the whole text
ex_dall:
        ld a,(ex_nr)
        or a
        ret nz
        push hl
        ld hl,0
        ld (ex_l1),hl
        ld hl,(tot_lf)
        ld (ex_l2),hl
        pop hl
        ret

; ---------------------------------------------------------------------
; range: [addr[,addr]] or %.  -> ex_l1, ex_l2, ex_nr; HL after it.
; CF = bad range (message set)
ex_range:
        xor a
        ld (ex_nr),a
        ld (ex_ovr),a
        ld a,(hl)
        cp '%'
        jr nz,.a
        inc hl
        ld a,2
        ld (ex_nr),a
        push hl
        ld hl,0
        ld (ex_l1),hl
        ld hl,(tot_lf)
        ld (ex_l2),hl
        pop hl
        or a
        ret
.a:     call ex_addr
        ret c
        or a
        ret z                   ; no address
        call .z
        ld (ex_l1),de
        ld (ex_l2),de
        ld a,1
        ld (ex_nr),a
        ld a,(hl)
        cp ','
        jr z,.two
        cp ';'
        jr nz,.ok
.two:   inc hl
        call ex_addr
        ret c
        or a
        jr z,.bad
        call .z
        ld (ex_l2),de
        ld a,2
        ld (ex_nr),a
        ; backwards: swap
        push hl
        ld hl,(ex_l2)
        ld de,(ex_l1)
        or a
        sbc hl,de
        jr nc,.ord
        add hl,de
        ld (ex_l1),hl
        ld (ex_l2),de
.ord:   pop hl
.ok:    or a
        ret
.bad:   ld hl,m_badrange
        call set_msg
        scf
        ret
.z:     ld a,d                  ; line -1 -> 0
        and e
        inc a
        ret nz
        ld de,0
        ret

; one address -> DE = line (0-based, clamped), A = 1 found / 0 none.
; CF = error
ex_addr:
        call skip_bl
        ld a,(hl)
        cp '.'
        jr z,.cur
        cp '$'
        jr z,.last
        cp "'"
        jr z,.mark
        cp '+'
        jr z,.rel
        cp '-'
        jr z,.rel
        cp '0'
        jr c,.none
        cp '9'+1
        jr nc,.none
        call parse_num          ; HL value, DE after
        ex de,hl
        dec de                  ; 0 -> -1 (before the first line)
        jr .off
.none:  xor a
        ret
.cur:   inc hl
.rel:   ld de,(cur_line)
        jr .off
.last:  inc hl
        ld de,(tot_lf)
        jr .off
.mark:  inc hl
        ld a,(hl)
        inc hl
        push hl
        call mark_idx
        jr c,.nom
        call mark_line
        ex de,hl
        pop hl
        jr .off
.nom:   pop hl
        ld hl,m_nomark
        call set_msg
        scf
        ret
.off:   ; +N -N offsets
        ld a,(hl)
        cp '+'
        jr z,.plus
        cp '-'
        jr z,.minus
        ; -1 stays (before the first line), other negatives -> 0,
        ; past the end -> the last line
        ld a,d
        and e
        inc a
        jr z,.r1
        bit 7,d
        jr z,.pos
        ld de,0
.pos:   push hl
        ld hl,(tot_lf)
        or a
        sbc hl,de
        jr nc,.cl
        ld de,(tot_lf)
        ld a,1
        ld (ex_ovr),a
.cl:    pop hl
.r1:    ld a,1
        or a
        ret
.plus:  call .num
        ex de,hl
        add hl,bc
        ex de,hl
        jr .off
.minus: call .num
        ex de,hl
        or a
        sbc hl,bc
        ex de,hl
        jr .off
; +N / -N -> BC = N (1 if no digits), HL after
.num:   inc hl
        ld a,(hl)
        cp '0'
        jr c,.one
        cp '9'+1
        jr nc,.one
        push de
        call parse_num
        ld b,h
        ld c,l
        ex de,hl
        pop de
        ret
.one:   ld bc,1
        ret

; A = mark index -> HL = its line (the cursor stays).  CF = not set
mark_line:
        call mark_get
        ret c
pos_line:                       ; HL = position -> HL = line
        push de
        push hl
        call cur_pos
        ex (sp),hl              ; save the cursor, HL = position
        call goto_pos
        ld de,(cur_line)
        pop hl
        push de
        call goto_pos
        pop hl
        pop de
        or a
        ret

; ---------------------------------------------------------------------
; :d :y :> :< on lines ex_l1..ex_l2
ex_d:   ld a,'d'
        jr ex_lop
ex_y:   ld a,'y'
ex_lop: ld (op_key),a
        call ex_regarg
        call ex_dflt
ex_lines_op:
        ld hl,(ex_l2)
        call goto_line
        call cur_pos
        ld (op_end),hl
        ld hl,(ex_l1)
        call goto_line
        call cur_pos
        ld (op_start),hl
        ld a,MT_LINE
        ld (mtype),a
        jp op_apply

; :j  (two lines when one is given)
ex_j:   call ex_dflt
        ld hl,(ex_l2)
        ld de,(ex_l1)
        or a
        sbc hl,de
        inc hl
        ld (count),hl
        ex de,hl
        call goto_line
        jp c_J

; :k x / :mark x
ex_k:   ld hl,(ex_arg)
        ld a,(hl)
        call mark_idx
        jp c,ex_unknown
        push af
        call ex_dflt
        ld hl,(ex_l2)
        call goto_line
        call cur_pos
        pop af
        jp mark_set

; :pu  (the register below the line)
ex_pu:  call ex_regarg
        call ex_dflt
        ld hl,(ex_l2)
        call goto_line
        ld hl,0
        ld (count),hl
        jp c_p

; :up - write only when modified;  :sav name - write and rename
ex_up:  ld a,(modified)
        or a
        ret z
        jp ex_w
ex_sav: call get_arg_name
        jp z,no_name
        call set_fname
        ld hl,(ex_arg)
        ld (hl),0               ; ex_w without a name: the new name
        jp ex_w

; ---------------------------------------------------------------------
; :t addr / :co addr - copy lines;  :m addr - move lines
ex_t:   xor a
        jr ex_tm
ex_m:   ld a,1
ex_tm:  ld (tm_move),a
        call ex_dflt
        ld hl,(ex_arg)
        call ex_addr
        ret c
        or a
        jp z,ex_unknown
        ld a,(ex_ovr)           ; :m 99 past the end: E16
        or a
        jp nz,ex_range.bad
        ld (tm_dest),de
        ld a,(tm_move)
        or a
        jr z,.cp
        ; :m into the range itself?
        ld hl,(tm_dest)
        inc hl                  ; dest+1 (dest may be -1)
        ld de,(ex_l1)
        or a
        sbc hl,de
        jr c,.cp                ; dest < l1 (dest+1 <= l1-1... ok)
        jr z,.cp                ; dest = l1-1: nothing moves, fine
        ld hl,(ex_l2)
        ld de,(tm_dest)
        or a
        sbc hl,de
        jr z,.cp                ; dest = l2
        jr c,.cp                ; dest > l2
        ld hl,m_mvself
        jp set_msg
.cp:    ; source text: start of l1 .. LF of l2
        ld hl,(ex_l1)
        call goto_line
        call cur_pos
        ld (tm_s),hl
        ld hl,(ex_l2)
        call goto_line
        call line_end
        call cur_pos
        ld (tm_e),hl
        ld hl,(ex_l2)
        ld de,(ex_l1)
        or a
        sbc hl,de
        inc hl
        ld (tm_k),hl            ; number of lines
        ; destination
        ld hl,(tm_dest)
        ld de,(tot_lf)
        or a
        sbc hl,de
        jr nz,.mid
        ; after the last line: LF + text
        call buf_len
        call goto_pos
        ld a,LF
        call ins_char
        jp c,tm_full
        call tm_copy
        jr nc,.moved
        call del_back           ; (no room: the LF goes too)
        jr tm_full
.mid:   ld hl,(tm_dest)
        inc hl
        call goto_line
        call tm_copy
        jr c,tm_full
        ld a,LF
        call ins_char
        jr c,tm_full
.moved: ld a,(tm_move)
        or a
        jr z,.cur
        ; :m - delete the old lines (they moved down if the copy was
        ; above them)
        ld hl,(tm_dest)
        inc hl
        ld de,(ex_l1)
        or a
        sbc hl,de
        jr z,.before
        jr nc,.after
.before:
        ld hl,(ex_l1)
        ld de,(tm_k)
        add hl,de
        ld (ex_l1),hl
        ld hl,(ex_l2)
        add hl,de
        ld (ex_l2),hl
        jr .del
.after: ld hl,(tm_dest)         ; the copy is below: it moves up
        ld de,(tm_k)
        or a
        sbc hl,de
        ld (tm_dest),hl
.del:   ld hl,(ex_l1)
        call goto_line
        call cur_pos
        ld (ra),hl
        ld hl,(ex_l2)
        call goto_line
        call line_end
        call cur_pos
        ld (rb),hl
        call del_lines
.cur:   ld hl,(tm_dest)         ; the cursor: last line of the copy
        ld de,(tm_k)
        add hl,de
        call goto_line
        call first_nb
        jp set_want
tm_full:
        ld hl,m_full
        jp set_msg

; insert the text tm_s..tm_e at the cursor (it may contain the cursor).
; CF = no room
tm_copy:
        ld a,(vbig)
        or a
        jp nz,tm_big
        call cur_pos
        ld (tm_d),hl
        ; piece 2 (after the gap): max(s,d)..e
        ld hl,(tm_e)
        ld de,(tm_d)
        or a
        sbc hl,de
        jr c,.no2
        jr z,.no2
        ld hl,(tm_s)
        or a
        sbc hl,de
        jr nc,.p2
        ld hl,0                 ; HL = max(s,d) - d
.p2:    push hl
        ld de,(ge)
        add hl,de
        ld (tm_p2),hl
        pop de
        ld hl,(tm_e)
        ld bc,(tm_d)
        or a
        sbc hl,bc
        or a
        sbc hl,de
        ld (tm_n2),hl
        jr .p1
.no2:   ld hl,0
        ld (tm_n2),hl
.p1:    ; piece 1 (before the gap): s..min(e,d)
        ld hl,(tm_s)
        ld de,(tm_d)
        or a
        sbc hl,de
        jr nc,.ins2             ; s >= d: no piece 1
        ld hl,(tm_e)
        or a
        sbc hl,de
        add hl,de
        jr c,.m1
        ex de,hl                ; HL = min(e,d)
.m1:    ld de,(tm_s)
        or a
        sbc hl,de
        ld b,h
        ld c,l
        ld hl,TB
        add hl,de
        call ins_block
        ret c
.ins2:  ld bc,(tm_n2)
        ld hl,(tm_p2)
        jp ins_block

; ---------------------------------------------------------------------
; :g/pat/cmd  :g!/pat/cmd  :v/pat/cmd
ex_v:   ld a,1
        jr ex_g2
ex_g:   ld a,(ex_bang)
ex_g2:  ld (g_inv),a
        call cur_pos
        ld (g_cur),hl
        call ex_dall
        ld hl,(ex_raw)
        call skip_bl
        ld a,(hl)
        cp '/'
        jp nz,ex_unknown
        inc hl
        ld de,g_pat
        call copy_part
        ld a,c
        or a
        jp z,ex_unknown
        ld (g_plen),a
        ld de,g_cbuf            ; the command for each line
        ld bc,COLS
        ldir
        xor a
        ld (s_word),a
        ld hl,0
        ld (g_n),hl
        ld hl,(ex_l1)
        ld (g_l),hl
        ld hl,(ex_l2)
        ld (g_end),hl
        ld hl,g_cbuf            ; :g/pat/normal keys: one key replay
        call skip_bl            ; goes from match to match (nm_next)
        ld de,gn_w
        ld b,4
.nw:    ld a,(de)
        cp (hl)
        jr nz,.lp
        inc hl
        inc de
        djnz .nw
.nk:    ld a,(hl)
        cp 'a'
        jr c,.nb
        inc hl
        jr .nk
.nb:    call skip_bl
        ld (ex_arg),hl
        ld hl,(g_l)
        call gn_find
        jp c,pat_not_found
        ld (ex_l1),hl
        ld hl,(g_end)           ; (enough rounds)
        ld (ex_l2),hl
        ld a,2
        ld (ex_nr),a
        ld hl,(tot_lf)
        ld (g_tot),hl
        call ex_norm
        ld a,1
        ld (gn_on),a
        ret
.lp:    call pk
        ld hl,(g_l)
        call gn_find
        jr c,.done
        ; run the command on this line
        ld hl,(g_n)
        inc hl
        ld (g_n),hl
        ld hl,(g_l)
        ld (g_last),hl
        ld (ex_l1),hl
        ld (ex_l2),hl
        ld a,1
        ld (ex_nr),a
        ld hl,(tot_lf)
        ld (g_tot),hl
        ld hl,g_cbuf
        ld de,cmd_buf           ; a fresh copy for each line
        ld bc,COLS
        ldir
        ld hl,cmd_buf
        call x_ex_cmd
        call cur_pos            ; (where the last command left the cursor)
        ld (g_cur),hl
        ; lines removed or added
        ld hl,(g_tot)
        ld de,(tot_lf)
        or a
        sbc hl,de               ; removed (negative = added)
        ex de,hl
        ld hl,(g_end)
        or a
        sbc hl,de
        ld (g_end),hl
        bit 7,d
        jr nz,.add
        ld a,d
        or e
        jr nz,.lp               ; removed: the next line is here now
        jr .nx
.add:   ld hl,(g_l)
        or a
        sbc hl,de               ; + added
        ld (g_l),hl
.nx:    ld hl,(g_l)
        inc hl
        ld (g_l),hl
        jr .lp
.done:  ld hl,(g_n)
        ld a,h
        or l
        jr nz,.dn
        ld hl,(g_cur)           ; none: the cursor stays
        call goto_pos
        jp pat_not_found
.dn:
        ld hl,g_cbuf            ; no command: to the last match
        call skip_bl
        ld a,(hl)
        or a
        ld hl,(g_cur)
        jp nz,goto_pos
        ld hl,(g_last)
        call goto_line
        jp first_nb

gn_w:   db 'norm'
g_cur:  dw 0

; HL = line: Z = the search pattern is in it
line_has:
        call goto_line
        ld a,1
        ld (hl_max),a
        ld (hl_emp),a
        xor a
        ld (hl_n),a
        ld hl,(ge)              ; the line starts after the gap
        call hl_scan
        ld a,(hl_n)
        dec a                   ; Z = a match
        ret

; ---------------------------------------------------------------------
; :[range]s/pat/rep/[g][i][I]  (plain text; & in rep = the match)
ex_s:   call ex_dflt
        ld hl,(ex_raw)
        ld a,(hl)
        cp '/'
        jr z,.sl
        ; :s with no pattern: like :&
        xor a
        ld (sub_g),a
        jr subst_again
.sl:    inc hl
        ld de,sub_pat
        call copy_part
        ld a,c
        or a
        jr nz,.pok
        ld a,(pat_len)          ; :s//x/ uses the last search pattern
        or a
        jp z,ex_unknown
        push hl
        ld hl,search_pat
        ld de,sub_pat
        ld c,a
        ld b,0
        ldir
        pop hl
        ld c,a
.pok:   ld a,c
        ld (sub_plen),a
        ld de,sub_rep
        call copy_part
        ld a,c
        ld (rep_len),a
        xor a
        ld (sub_g),a
        ld (sub_ic),a
        ld (sub_cn),a
.fl:    ld a,(hl)
        inc hl
        cp 'g'
        jr z,.g
        cp 'i'
        jr z,.i
        cp 'I'
        jr z,.ci
        cp 'n'
        jr z,.n
        cp 'c'
        jr z,.c
        jr subst_again
.c:     ld a,(seg_dx)           ; c: ask at each match (big machines)
        or a
        ld hl,m_256
        jp z,set_msg
        ld a,2
        jr .cn
.n:     ld a,1                  ; n: only count the matches
.cn:    ld (sub_cn),a
        jr .fl
.g:     ld a,1
        ld (sub_g),a
        jr .fl
.i:     ld a,1
        ld (sub_ic),a
        jr .fl
.ci:    ld a,2
        ld (sub_ic),a
        jr .fl

; substitute with the stored pattern / replacement on ex_l1..ex_l2
subst_again:
        ld a,(sub_plen)
        or a
        jp z,ex_unknown
        ld hl,sub_pat           ; it becomes the search pattern too
        ld de,search_pat
        ld c,a
        ld b,0
        ldir
        ld (pat_len),a
        call srch_flags
        ld a,(sub_ic)
        or a
        jr z,.f
        dec a
        ld (s_ic),a             ; i -> 1, I -> 0
        xor 1
        ld (s_ic),a
.f:     xor a
        ld (s_word),a
        call hl_prep2
        call cur_pos
        ld (mark_pos),hl
        ld hl,0
        ld (sub_n),hl
        ld hl,(ex_l2)
        ld (sub_end),hl
        ld (sub_last),hl
        ld hl,(ex_l1)
        call goto_line
        call sf_hook            ; (big machines: whole lines over there)
.line:  call pk
        call line_start
.scan:  ld a,(hl_any)           ; a known first character: skip to it
        or a
        jr nz,.slow
        ld bc,(hl_cb)
        ld hl,(tend)
        ld de,(ge)
        or a
        sbc hl,de
        ex de,hl
.fs:    ld a,d
        or e
        jp z,.nextl
        ld a,(hl)
        cp LF
        jr z,.fe
        cp c
        jr z,.fe
        cp b
        jr z,.fe
        inc hl
        dec de
        jr .fs
.fe:    ld de,(ge)
        or a
        sbc hl,de
        jr z,.at
        ld de,(gs)              ; logical target = gs-tbv+offset
        add hl,de
        ld de,(tbv)
        or a
        sbc hl,de
        call goto_pos
.at:    call at_eol
        jp z,.nextl
.slow:  call match_cursor        ; (also at the line end: $)
        jr z,.rep
        call at_eol
        jp z,.nextl
        jp .adv
.rep:   ld a,(sub_cn)
        or a
        jr z,.rp2
        dec a
        jr z,.cnt
        ld ix,dx_conf           ; c: ask
        call farD
        or a
        jr z,.rp2
.skp:   ld bc,(m_len)           ; skipped: over it, not counted
        ld a,b
        or c
        call nz,move_right_n
        jr .sk
.cnt:   ld bc,(m_len)           ; n: over the match
        ld a,b
        or c
        call nz,move_right_n
        jr .idone
.rp2:
        ; replace: the new text first (& and \1 read the match, which is
        ; just after it), then the match goes
        call sub_ins            ; (plain text: in one piece)
        jr c,.del
        ld hl,sub_rep
        ld a,(rep_len)
        ld b,a
.ins:   ld a,b
        or a
        jr z,.del
        ld a,(hl)
        cp 0x5C
        jr nz,.amp
        dec b
        jr z,.del
        inc hl
        ld a,(hl)
        sub '0'
        cp 10
        jr c,.grp               ; \0-\9: a group of the match
        ld a,(hl)
        jr .one
.amp:   cp '&'
        jr nz,.one
        xor a
.grp:   push hl
        push bc
        ld ix,rx_gget           ; HL = offset in the match, BC = length
        call far3
.am:    ld a,b
        or c
        jr z,.am0
        push hl
        ld de,(ge)
        add hl,de
        ld a,(hl)
        pop hl
        call ins_char
        inc hl
        dec bc
        jr .am
.am0:   pop bc
        pop hl
        jr .nx
.one:   call ins_char
.nx:    inc hl
        dec b
        jr .ins
.del:   ld a,(buf_full)         ; the new text did not fit: the match
        or a                    ; stays
        jr nz,.skp
        ld bc,(m_len)
        ld a,b
        or c
        call nz,del_n
.idone: ld hl,(sub_n)
        inc hl
        ld (sub_n),hl
        ld hl,(cur_line)
        ld (sub_last),hl
.sk:    call cur_pos
        ld (sub_pe),hl
        ld a,(sub_g)
        or a
        jr z,.nextl
        ld hl,(m_len)           ; an empty match: step over a character
        ld a,h
        or l
        jp nz,.scan
        call at_eol
        jr z,.nextl
        call right1
        jp .scan
.adv:   call right1
        jp .scan
.nextl: ld hl,(cur_line)
        ld de,(sub_end)
        or a
        sbc hl,de
        jr nc,.end
        ld hl,(tot_lf)
        ld de,(cur_line)
        or a
        sbc hl,de
        jr z,.end
        call line_end
        call right1             ; over the LF
        jp .line
.end:   ld hl,(sub_n)
        ld a,h
        or l
        jr z,.none
        ld hl,(sub_last)
        call goto_line
        call first_nb
        ld ix,dx_send           ; (:s///c stopped with q)
        call farDx
        call set_want
        ld de,msg_buf
        ld hl,(sub_n)
        call fmt_dec
        ld hl,m_subst
        ld a,(sub_cn)
        dec a                   ; (only n counts)
        jr nz,.ms
        ld hl,m_match
.ms:    call copy_z
        xor a
        ld (de),a
        ret
.none:  ld ix,dx_snone           ; (:s///c, all skipped)
        call farDx
        ret c
        ld hl,(mark_pos)
        call goto_pos
        jp pat_not_found

; ---------------------------------------------------------------------
; matching: ignorecase / smartcase and whole words (* #)
; search start: s_ic from the options and the pattern
srch_flags:
        xor a
        ld (hl_off),a           ; a new search shows its matches again
        call srch_fl2
        jp hl_prep2             ; (first characters for the fast skip)
srch_fl2:
        ld a,(set_ic)
        ld (s_ic),a
        or a
        ret z
        ld a,(set_scs)
        or a
        ret z
        ld hl,search_pat
        ld a,(pat_len)
        ld b,a
.lp:    ld a,(hl)
        cp 'A'
        jr c,.n
        cp 'Z'+1
        jr nc,.n
        xor a                   ; an upper case letter: exact case
        ld (s_ic),a
        ret
.n:     inc hl
        djnz .lp
        ret

; A, (HL) compare with s_ic.  Z = equal
ch_eq:  cp (hl)
        ret z
        ld c,a
        ld a,(s_ic)
        or a
        jr z,.ne
        ld a,c
        or 0x20
        cp 'a'
        jr c,.ne
        cp 'z'+1
        jr nc,.ne
        ld a,(hl)
        or 0x20
        push bc
        ld b,a
        ld a,c
        or 0x20
        cp b
        pop bc
        ld a,c
        ret
.ne:    ld a,c
        or a
        ret nz
        inc a                   ; (A was 0: still not equal)
        ret

; Z = search_pat at the cursor
match_cursor:
        call cur_pos
        ld (s_p),hl
; Z = search_pat at logical position s_p
match_at:
        ld a,(s_word)
        or a
        jr nz,.lt
        push ix                 ; / ? :s :g : regular expression
        ld ix,rx_at             ; (help segment)
        call far3
        pop ix
        ret
.lt:
        ld a,(pat_len)
        ld (m_len),a
        xor a
        ld (m_len+1),a
        ld a,(s_word)
        or a
        jr z,.go
        ld hl,(s_p)             ; whole word: no word char before
        ld a,h
        or l
        jr z,.go
        dec hl
        call wchar_at
        jr z,.no
.go:    ld hl,(s_p)
        ld de,search_pat
        ld a,(pat_len)
        ld b,a
.lp:    push hl
        push bc
        call char_at
        pop bc
        pop hl
        jr c,.no
        ex de,hl
        call ch_eq
        ex de,hl
        jr nz,.no
        inc hl
        inc de
        djnz .lp
        ld a,(s_word)           ; and none after
        or a
        ret z
        call wchar_at
        jr z,.no
        xor a
        ret
.no:    or 1
        ret
; Z = a word character at position HL
wchar_at:
        push hl
        push bc
        call char_at
        jr c,.n
        ld c,a
        xor a
        ld (bigword),a
        ld a,c
        call char_class
        pop bc
        pop hl
        cp 1
        ret
.n:     pop bc
        pop hl
        or 1
        ret

; * and #: the word under the cursor, as a whole word
c_star: xor a
        jr c_word
c_hash: ld a,1
c_word: ld ix,h_word            ; (help segment)
        jp far3

; / and ?: plain text (s_word off)
x_srch_new:
        xor a
        ld (s_word),a
        ret

; ---------------------------------------------------------------------
; :set nu nonu ic noic scs noscs ai noai (several allowed)
ex_set: ld hl,(ex_arg)
.nx:    call skip_bl
        ld a,(hl)
        or a
        ret z
        ld b,1                  ; value
        cp 'n'
        jr nz,.w
        inc hl
        ld a,(hl)
        dec hl
        cp 'o'
        jr nz,.w
        inc hl
        inc hl
        ld b,0
.w:     ld de,set_tab
.lk:    ld a,(de)
        or a
        jr z,.bad
        push hl
        push de
        call set_cmp
        pop de
        jr z,.hit
        pop hl
.sk:    ld a,(de)
        inc de
        or a
        jr nz,.sk
        inc de
        inc de
        jr .lk
.hit:   pop af                  ; drop the saved HL (HL = after the word)
        ex de,hl
.sk2:   ld a,(hl)
        inc hl
        or a
        jr nz,.sk2
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld (hl),b
        ex de,hl
        jr .nx
.bad:   call set_x
        jr nc,.nx
        ld hl,m_badopt
        jp set_msg
; HL = digits -> A = 1..16 (CF = not)
sx_dec: ld e,0
        ld a,(hl)
        sub '0'
        cp 10
        ccf
        ret c
.lp:    ld a,(hl)
        sub '0'
        cp 10
        jr nc,.e
        ld d,a
        ld a,e
        add a,a
        add a,a
        add a,e
        add a,a
        add a,d
        ld e,a
        inc hl
        jr .lp
.e:     ld a,e
        dec a
        cp 16
        ccf
        ld a,e
        ret
; HL = text, DE = table word: Z = the word matches (HL after it)
set_cmp:
.lp:    ld a,(de)
        or a
        jr z,.end
        cp (hl)
        ret nz
        inc hl
        inc de
        jr .lp
.end:   ld a,(hl)
        or a
        ret z
        cp ' '
        ret
set_tab:
        db 'nu',0 : dw set_nu
        db 'number',0 : dw set_nu
        db 'ic',0 : dw set_ic
        db 'ignorecase',0 : dw set_ic
        db 'scs',0 : dw set_scs
        db 'smartcase',0 : dw set_scs
        db 'wrap',0 : dw set_wrap
        db 'hls',0 : dw set_hls
        db 'hlsearch',0 : dw set_hls
        db 'ai',0 : dw set_ai
        db 'autoindent',0 : dw set_ai
        db 0

; ---------------------------------------------------------------------
; :help - pages of keys; a key shows the next page, ESC returns
ex_help:
        ld hl,help_text-0x4000  ; the help segment is put in page 2
.page:  xor a
.row:   ld (hrow),a
        push hl
        ld hl,linebuf
        ld de,linebuf+1
        ld bc,COLS-1
        ld (hl),' '
        ldir
        pop hl
        ld a,(seg_yk)
        out (0xB2),a
        ld de,linebuf
.ch:    ld a,(hl)
        inc hl
        call hp_dc
        jr nz,.ch
.eol:   call hdr_done          ; page 2 back
        push hl
        ld a,0xFF
        ld (row_curs),a
        ld a,(hrow)
        push af
        cp TROWS
        ld a,CM_TEXT
        jr nz,.m
        ld a,CM_STAT
.m:     ld (row_mask),a
        pop af
        push af
        call blit_row
        pop af
        pop hl
        inc a
        cp SROWS
        jr nz,.row
        push hl
        call wait_key
        pop hl
        cp K_ESC
        jp z,force_redraw  ; (a :tree panel or a split would keep it)
        ld a,(seg_yk)
        out (0xB2),a
        ld a,(hl)
        call hdr_done
        cp 0xFF                 ; the end of the last page
        jr nz,.page
        ret

; A = a help byte -> linebuf at DE.  Z = 0 (the row's end)
hp_dc:  or a
        ret z
        cp 0x20
        jr c,.pr
        cp 0x91
        jr nc,.pe
        cp 0x80
        jr c,.c
        and 0x7F                ; 0x80+n = n blanks
        add a,e
        ld e,a
        ret                     ; (NZ: n > 0)
.c:     ld (de),a
        inc de
        ret
.pe:    sub 0x91-32             ; 0x91.. -> 32..
.pr:    push hl                 ; a pair of bytes
        dec a
        ld l,a
        ld h,0
        add hl,hl               ; (more than 128 codes)
        ld bc,help_bpe-0x4000
        add hl,bc
        ld a,(hl)
        inc hl
        push hl
        call hp_dc
        pop hl
        ld a,(hl)
        call hp_dc
        pop hl
        or 1
        ret

; :[range]norm[al] keys : the keys on every line (the cursor at its start)
ex_norm:
        xor a
        ld (gn_on),a
        ld ix,fd_rt             ; (only this line, also in a fold)
        call ex_dfx
        ld hl,(ex_arg)
        ld de,NRM_B
        ld bc,0
.cp:    ld a,(hl)
        or a
        jr z,.ce
        ex de,hl
        call yk_wr
        ex de,hl
        inc hl
        inc de
        inc c
        ld a,c
        cp 126
        jr c,.cp
.ce:    ld a,c
        or a
        ret z
        ex de,hl
        ld a,K_ESC              ; an unfinished command ends
        call yk_wr
        inc c
        ld hl,(ex_l1)
        ld (nm_line),hl
        push bc
        call goto_line
        pop bc
        ld hl,(ex_l2)
        ld de,(ex_l1)
        or a
        sbc hl,de
        inc hl
        ex de,hl                ; DE = lines
        ld hl,NRM_B
        ld a,0xFE
        jp rp_push_r
; the next line (by number, like vim; goto_line stops at the last)
nm_next:
        push ix
        ld a,(gn_on)
        or a
        jr z,.nm
        call gn_next
        pop ix
        ret
.nm:    ld hl,(nm_line)
        inc hl
        ld (nm_line),hl
        call goto_line
        pop ix
        or a
        ret
