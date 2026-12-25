; ---------------------------------------------------------------------
; :tree [dir] - a file tree on the left (as nvim-tree): the buffer
; [tree] in the left window of a vertical split.  Ctrl-W Ctrl-W goes
; there and back.  ENTER on a directory opens / closes it, on a file
; opens it in the other window, on the first line (the root): one up.
; The tree is kept here (tr_ent) and the buffer is written from it.
TR_MAX  equ 250                 ; lines of the tree (in a segment of its
                                ; own, mapped in page 2 when used)
TE      equ 16                  ; entry: level, flags (1 dir, 2 open), name
TT_MAX  equ 200                 ; names of one directory (after the tree
                                ; in its segment)
TTE     equ 14

tr_n:   db 0                    ; entries
tr_rt:  ds 64                   ; the root (zero-terminated, \ at the end)
tr_seg: db 0                    ; the tree's segment
tr_tn:  db 0                    ; names read
tr_tmp  equ 0x8000+TR_MAX*TE    ; flag, name (13) each (tree segment)
tr_e1   equ iobuf               ; an entry copied out (tr_show)
tr_pl   equ iobuf+16            ; tr_path: the entries above (12)
m_trn   equ tr_nm+1
m_trnd: db 'E: No files (the tree needs a disk)',0
m_trfu: db 'E: The tree is full',0
m_tr2:  db 'E: Close a window first (:only)',0
m_trmem: db 'E: Not enough memory',0

; Z = the current buffer is the tree
tr_is:  ld hl,fname
        ld de,tr_nm
        ld b,7
.l:     ld a,(de)
        cp (hl)
        ret nz
        inc hl
        inc de
        djnz .l
        ret
tr_nm:  db 6,'[tree]',0

; from fd_pre (A = key): ENTER in the tree.  A = 0 then (done)
tr_key: cp 'K'                  ; K: help for the word under the cursor
        jr z,.k
        cp K_ENTER
        ret nz
        push af
        call tr_is
        jr z,.t
        pop af
        ret
.t:     pop af
        call tr_enter
.z:     xor a
        ld (nkey),a
        ret
.k:     call kh_key
        jr .z

; :tree [dir]
tr_cmd: call tr_is              ; in the tree: it goes
        jr nz,.n
        ld ix,x_close
        jp far_a
.n:     ld hl,win_n
        call rd_aux
        dec a
        jr z,.one
        ld hl,win_cur           ; two windows: is the other one the tree?
        call rd_aux
        xor 1
        ld e,a
        ld d,0
        ld hl,w_buf
        add hl,de
        ld a,(tr_bf)
        cp (hl)
        jr nz,.no
        ld ix,win_other         ; then it goes
        call far_a
        call tr_is
        jr nz,.back
        ld ix,x_close
        jp far_a
.back:  ld ix,win_other
        call far_a
.no:    ld hl,m_tr2
        jp set_msg
.one:   ld hl,(ex_arg)          ; the root: the argument or the file's dir
        ld a,(hl)
        or a
        jr z,.fd
        ld de,tr_rt
        ld b,60
.ca:    ld a,(hl)
        or a
        jr z,.ce
        cp ' '
        jr z,.ce
        cp '/'
        jr nz,.c1
        ld a,0x5C
.c1:    ld (de),a
        inc hl
        inc de
        djnz .ca
.ce:    dec de                  ; a \ at the end
        ld a,(de)
        inc de
        cp 0x5C
        jr z,.c2
        cp ':'
        jr z,.c2
        ld a,0x5C
        ld (de),a
        inc de
.c2:    xor a
        ld (de),a
        jr .go
.fd:    ld hl,fname             ; the directory of the current file
        ld b,(hl)
        inc hl
        ld de,tr_rt
        ld c,0
.d:     ld a,b
        or a
        jr z,.de
        ld a,(hl)
        ld (de),a
        inc hl
        inc de
        dec b
        cp 0x5C
        jr z,.ds
        cp '/'
        jr z,.ds
        cp ':'
        jr nz,.d
.ds:    ld a,e
        sub low tr_rt
        ld c,a
        jr .d
.de:    ld hl,tr_rt
        ld b,0
        add hl,bc
        ld (hl),0
.go:    call tr_mem
        jr nc,.mo
        ld hl,m_trmem
        jp set_msg
.mo:    ld hl,no_arg_z          ; :vsplit (no name), then [tree] on the left
        ld (ex_arg),hl
        ld ix,x_vsplit
        call far_a
        call tr_open
        call tr_root
        call tr_show
        jr tr_vs

; [tree] becomes the current buffer
tr_open:
        ld hl,m_trn
        ld de,cmd_buf
        ld bc,7
        ldir
        ld hl,cmd_buf
        ld (ex_arg),hl
        xor a
        ld (ex_bang),a
        ld ix,x_edit
        call far_a
        ld hl,cur_buf
        call rd_aux
        ld (tr_bf),a
        xor a
        ld (msg_buf),a
        ret
tr_bf:  db 0xFF

; (idle) the split column: TR_VC when the tree is in the left window
TR_VC   equ 24                  ; (a multiple of 8: hlsearch bytes)
tr_vs:  ld hl,win_cur
        call rd_aux
        or a
        ld a,(w_buf)
        jr nz,.o
        ld hl,cur_buf
        call rd_aux
.o:     ld hl,tr_bf
        cp (hl)
        ld a,TR_VC
        jr z,.s
        ld a,COLS/2
.s:     ld hl,vs_c
        cp (hl)
        ret z
        ld (hl),a
        ld c,a
        ld hl,geovb+3           ; right: first column, width
        call wr_aux
        inc hl
        ld a,COLS
        sub c
        call wr_aux
        ld a,c                  ; left: width (the | after it)
        dec a
        ld hl,geova+4
        call wr_aux
        ld (o_force),a
        ld ix,redraw
        jp far_a

; the tree: the root's names
tr_root:
        xor a
        ld (tr_n),a
        call tr_len             ; B = length
        xor a                   ; insert at 0, level 0
        ld c,0
        call tr_list
        ld a,(tr_n)
        or a
        ret nz
        ld hl,m_trnd
        jp set_msg
; tr_rt: B = its length, HL at its 0
tr_len: ld hl,tr_rt             ; (copied to linebuf, DE at its 0)
        ld de,linebuf
; HL -> DE zero-terminated, B = length (without the 0)
tr_cps: ld b,0
.l:     ld a,(hl)
        ld (de),a
        or a
        ret z
        inc hl
        inc de
        inc b
        jr .l

; linebuf (B long) = a directory: its names sorted (directories first)
; into tr_ent at index A, with level C.  CF = the tree is full
tr_list:                        ; (its names are read into the tree's
        call tr_map             ; segment)
        call tr_l2
        jp tr_unm
tr_l2:  push af
        push bc
        xor a
        ld (tr_tn),a
        ld c,0
        ld de,tr_tmp
.rd:    push bc
        push de
        ld hl,linebuf
        ld ix,dk_get            ; (help segment: DIR into a file, read it)
        call far3
        call tr_map             ; (it uses page 2)
        pop de
        pop bc
        jr c,.end
        ld a,(tr_tn)
        cp TT_MAX
        jr nc,.end
        inc a
        ld (tr_tn),a
        push bc
        ld a,(dk_dl)            ; skip the directory part
        ld c,a
        ld b,0
        add hl,bc
        push de
        inc de
        ld b,12
        ld c,0                  ; flag
.cn:    ld a,(hl)
        or a
        jr z,.cz
        inc hl
        cp 0x5C
        jr nz,.cc
        ld c,1                  ; a directory
        jr .cz
.cc:    ld (de),a
        inc de
        djnz .cn
.cz:    xor a
        ld (de),a
        pop de
        ld a,c
        xor 1                   ; (0 = directory: first in the sort)
        ld (de),a
        ld hl,TTE
        add hl,de
        ex de,hl
        pop bc
        inc c
        jr .rd
.end:   ld ix,dk_close          ; (aux: the list file goes)
        call far_a
        call tr_map
        call tr_sort
        pop bc                  ; C = level
        pop af                  ; A = index
        ld e,a
        ld a,(tr_tn)
        or a
        ret z
        ld b,a
        ld a,(tr_n)             ; room?
        add a,b
        jr c,.full
        cp TR_MAX+1
        jr nc,.full
        call tr_map
        push bc
        ld a,e                  ; make room: entries from E on move B down
        call tr_ptr
        push hl
        ld a,(tr_n)
        call tr_ptr             ; HL = the end
        pop de
        push de
        or a
        sbc hl,de               ; bytes to move
        ld b,h
        ld c,l
        pop de
        pop hl                  ; H = B (count), L = level
        push hl
        push de
        ld a,b
        or c
        jr z,.nm
        push de
        ld e,h                  ; (count * TE)
        ld d,0
        ex de,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ex de,hl                ; DE = count*TE
        pop hl                  ; HL = from
        push hl
        add hl,bc
        dec hl                  ; the last byte to move
        push hl
        add hl,de
        ex de,hl                ; DE = its new place
        pop hl
        lddr
        pop de
.nm:    pop de                  ; DE = the first new entry
        pop bc                  ; B = count, C = level
        ld a,(tr_n)
        add a,b
        ld (tr_n),a
        ld hl,tr_tmp
.cp:    push bc
        ld a,c
        ld (de),a               ; level
        inc de
        ld a,(hl)               ; flag: 0 = directory
        xor 1
        ld (de),a
        inc de
        inc hl
        ld bc,13
        ldir
        ex de,hl                ; (TE = 2 + 13 + 1)
        inc hl
        ex de,hl
        pop bc
        djnz .cp
        call tr_unm
        or a
        ret
.full:  ld hl,m_trfu
        call set_msg
        scf
        ret
; A = index -> HL = its entry (page 2: tr_map first)
tr_ptr: ld l,a
        ld h,0x80/16
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ret
tr_map: push af
        ld a,(tr_seg)
        out (0xB2),a
        pop af
        ret
tr_unm: push af
        ld a,(seg_t+1)
        out (0xB2),a
        pop af
        ret
; the tree's segment (once).  CF = no memory
tr_mem: ld a,(tr_seg)
        or a
        ret nz
        ld hl,pool_n
        call rd_aux
        cp 2
        ret c
        ld ix,pool_take
        call far_a
        ld (tr_seg),a
        or a
        ret
; tr_tmp sorted: by flag, then name (insertion sort)
tr_sort:
        ld a,(tr_tn)
        cp 2
        ret c
        ld c,1                  ; C = the entry being placed
.o:     ld a,(tr_tn)
        cp c
        ret z
        ld b,c
.i:     ld a,b                  ; compare entry B-1 with B
        dec a
        call tr_tp
        push hl
        ld a,b
        call tr_tp
        pop de                  ; DE = B-1, HL = B
        push bc
        push de
        push hl
        ld b,TTE
.cmp:   ld a,(de)
        cp (hl)
        jr nz,.cd
        or a
        jr z,.cd2               ; (equal names: no change)
        inc de
        inc hl
        djnz .cmp
.cd2:   pop hl
        pop de
        pop bc
        jr .nx
.cd:    pop hl
        pop de
        jr c,.ok                ; B-1 < B: in place
        ld b,TTE                ; swap them
.sw:    ld a,(de)
        ld c,(hl)
        ld (hl),a
        ld a,c
        ld (de),a
        inc de
        inc hl
        djnz .sw
        pop bc
        dec b
        jr nz,.i
        jr .nx
.ok:    pop bc
.nx:    inc c
        jr .o
tr_tp:  push de
        ld l,a
        ld h,0
        ld e,l
        ld d,h
        add hl,hl               ; *14 = *16 - *2
        add hl,hl
        add hl,hl
        add hl,hl
        ex de,hl
        add hl,hl
        ex de,hl
        or a
        sbc hl,de
        ld de,tr_tmp
        add hl,de
        pop de
        ret

; the buffer written from the tree, the cursor on line A (0 = root)
tr_show:
        ld a,1
tr_sh2: ld (tr_cl),a
        ld ix,buf_clear
        call far_a
        ld a,1
        ld (log_off),a
        ld hl,tr_rt             ; the root line
        ld a,(hl)
        or a
        jr nz,.r
        ld hl,m_trdot
.r:     call tr_ins
        ld a,(tr_n)
        or a
        jr z,.e
        ld b,a
        ld hl,0x8000
.l:     push bc
        push hl
        call tr_map
        ld de,tr_e1
        ld bc,TE
        ldir
        call tr_unm
        ld hl,tr_e1
        ld a,LF
        call tr_ic
        ld b,(hl)               ; indent: 2 per level
        inc b
        inc hl
.sp:    dec b
        jr z,.sx
        ld a,' '
        call tr_ic
        call tr_ic
        jr .sp
.sx:    ld a,(hl)               ; + / - before a directory
        inc hl
        ld c,' '
        bit 0,a
        jr z,.f
        ld c,'+'
        bit 1,a
        jr z,.f
        ld c,'-'
.f:     ld a,c
        call tr_ic
        ld a,' '
        call tr_ic
        push af
        ld a,c
        cp ' '
        jr z,.nm
        pop af
        call tr_ins
        ld a,0x5C
        call tr_ic
        jr .nx
.nm:    pop af
        call tr_ins
.nx:    pop hl
        ld de,TE
        add hl,de
        pop bc
        djnz .l
.e:     xor a
        ld (log_off),a
        ld (modified),a
        ld ix,gap_to_start
        call far_a
        ld ix,undo_reset
        call far_a
        ld hl,0
        ld (top_line),hl
        ld a,(tr_cl)
        ld l,a
        ld h,0
        ld ix,goto_line
        call far_a
        ld ix,first_nb
        call far_a
        ld ix,set_want
        jp far_a
tr_cl:  db 0
m_trdot: db '.',0x5C,0
; HL = zero-terminated text into the buffer
tr_ins: ld a,(hl)
        or a
        ret z
        call tr_ic
        inc hl
        jr tr_ins
tr_ic:  push hl
        push de
        push bc
        push af
        ld ix,fins
        call far_a
        pop af
        pop bc
        pop de
        pop hl
        ret

; ENTER on line cur_line of the tree
tr_enter:
        ld hl,(cur_line)
        ld a,h
        or a
        ret nz
        ld a,l
        or a
        jp z,tr_up
        dec a
        ld hl,tr_n
        cp (hl)
        ret nc
        ld (tr_ix),a
        call tr_map
        call tr_ptr
        inc hl
        ld a,(hl)
        bit 0,a
        jp z,tr_file
        bit 1,a
        jr nz,.cl
        set 1,(hl)              ; open: its names after it
        call tr_path            ; linebuf, B
        ld a,(tr_ix)
        call tr_ptr
        ld c,(hl)
        inc c
        call tr_unm
        ld a,(tr_ix)
        inc a
        call tr_list
        jr .sh
.cl:    res 1,(hl)              ; close: the deeper ones after it go
        dec hl
        ld c,(hl)               ; its level
        ld a,(tr_ix)
        ld b,a
.f:     inc b                   ; B = the first not deeper
        ld a,(tr_n)
        cp b
        jr z,.fe
        ld a,b
        call tr_ptr
        ld a,(hl)
        cp c
        jr z,.fe
        jr c,.fe
        jr .f
.fe:    ld a,(tr_ix)
        inc a
        ld c,a                  ; C = first to go, B = first to stay
        ld a,b
        sub c
        jr z,.sh0
        ld (tr_rm),a
        ld a,c
        call tr_ptr
        push hl
        ld a,b
        call tr_ptr             ; HL = from
        push hl
        ld a,(tr_n)
        call tr_ptr
        pop de
        or a
        sbc hl,de               ; bytes after
        ld b,h
        ld c,l
        ex de,hl                ; HL = from
        pop de                  ; DE = to
        ld a,b
        or c
        jr z,.n0
        ldir
.n0:    call tr_unm
        ld a,(tr_rm)
        ld e,a
        ld a,(tr_n)
        sub e
        ld (tr_n),a
.sh0:   call tr_unm
.sh:    ld a,(tr_ix)
        inc a
        jp tr_sh2
tr_ix:  db 0
tr_rm:  db 0
; the root one directory up
tr_up:  call tr_len              ; B = length, HL at the 0
        ld a,b
        or a
        jr z,.dd                ; (the current dir: ..\)
        dec hl
        ld a,(hl)               ; "A:" / "A:\": the top
        cp ':'
        ret z
        ld a,b
        cp 2
        jr c,.cut
        dec hl
        ld a,(hl)
        inc hl
        cp ':'
        ret z
        cp '.'                  ; "..\" at the end: one more
        jr z,.dd
.cut:   dec b                   ; back to the \ or : before
.l:     ld a,b
        or a
        jr z,.z
        dec hl
        dec b
        ld a,(hl)
        cp 0x5C
        jr z,.c
        cp ':'
        jr nz,.l
.c:     inc hl
.z:     ld (hl),0
        jr .go
.dd:    call tr_len             ; ..\ at the end (the 0 is at HL)
        ld (hl),'.'
        inc hl
        ld (hl),'.'
        inc hl
        ld (hl),0x5C
        inc hl
        ld (hl),0
.go:    call tr_root
        xor a
        jp tr_sh2
; entry tr_ix: its path (root + directories above + name) -> linebuf, B
tr_path:
        ld a,(tr_ix)            ; tr_pl: the entry, then the ones above it
        ld (tr_pl),a
        call tr_ptr
        ld c,(hl)               ; its level
        ld b,1
.up:    ld a,c
        or a
        jr z,.cp
        dec c                   ; the nearest one before with level C
        ld a,(tr_ix)
.s:     dec a
        push af
        call tr_ptr
        ld a,(hl)
        cp c
        jr z,.fd
        pop af
        jr .s
.fd:    pop af
        ld e,b
        ld d,0
        ld hl,tr_pl
        add hl,de
        ld (hl),a
        inc b
        jr .up
.cp:    ld a,b
        ld (tr_pc),a
        call tr_len             ; DE at the 0
.nx:    ld a,(tr_pc)            ; from the top down
        dec a
        ld (tr_pc),a
        ld c,a
        ld b,0
        ld hl,tr_pl
        add hl,bc
        ld a,(hl)
        push de
        call tr_ptr
        pop de
        inc hl
        ld a,(hl)               ; flags
        inc hl
.cn:    ld c,a
        ld a,(hl)
        or a
        jr z,.ce
        ld (de),a
        inc hl
        inc de
        ld a,c
        jr .cn
.ce:    bit 0,c
        jr z,.cf
        ld a,0x5C
        ld (de),a
        inc de
.cf:    ld a,(tr_pc)
        or a
        jr nz,.nx
        xor a
        ld (de),a
        ld hl,linebuf           ; B = its length
        ex de,hl
        or a
        sbc hl,de
        ld b,l
        ret
tr_pc:  db 0
; ENTER on a file: open it in the other window
tr_file:
        call tr_path            ; linebuf
        call tr_unm
        ld hl,linebuf
        ld de,cmd_buf
        ld bc,COLS
        ldir
        ld hl,win_n             ; the tree alone: a window for the file
        call rd_aux
        dec a
        jr nz,.two
        ld hl,no_arg_z
        ld (ex_arg),hl
        ld ix,x_vsplit
        call far_a
.two:   ld ix,win_other
        call far_a
        ld hl,cmd_buf
        ld (ex_arg),hl
        xor a
        ld (ex_bang),a
        ld ix,x_edit
        jp far_a
