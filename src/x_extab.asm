; ex command table (help segment): full name, 0, handler; ex_mins has
; the shortest abbreviation of each (as in vim: any prefix that long)
ex_tab:
        db 'write',0 : dw ex_w
        db 'wall',0 : dw x_wa
        db 'update',0 : dw ex_up
        db 'saveas',0 : dw ex_sav
        db 'quit',0 : dw x_quit
        db 'qall',0 : dw x_qa
        db 'wq',0 : dw x_wq
        db 'wqall',0 : dw x_wqa
        db 'xall',0 : dw x_wqa
        db 'xit',0 : dw x_x
        db 'run',0 : dw x_run
        db 'debug',0 : dw x_deb
        db 'echo',0 : dw x_echo
        db 'exit',0 : dw x_x
        db 'vsplit',0 : dw x_vsplit
        db 'diffsplit',0 : dw x_dsplit
        db 'diffthis',0 : dw x_dthis
        db 'diffoff',0 : dw x_doff
        db 'diffupdate',0 : dw x_dupd
        db 'vnew',0 : dw x_vnew
        db 'edit',0 : dw x_edit
        db 'read',0 : dw ex_r
        db 'normal',0 : dw ex_norm
        db 'set',0 : dw ex_set
        db 'help',0 : dw ex_help
        db 'file',0 : dw ex_file
        db 'new',0 : dw x_wnew
        db 'split',0 : dw x_split
        db 'close',0 : dw x_close
        db 'only',0 : dw x_only
        db 'enew',0 : dw x_enew
        db 'ls',0 : dw x_ls
        db 'buffers',0 : dw x_ls
        db 'files',0 : dw x_ls
        db 'buffer',0 : dw x_b
        db 'bnext',0 : dw x_bn
        db 'bprevious',0 : dw x_bp
        db 'bdelete',0 : dw x_bdw
        db 'bwipeout',0 : dw x_bdw
        db 'grep',0 : dw ex_grep
        db 'nohlsearch',0 : dw ex_noh
        db 'substitute',0 : dw ex_s
        db 'delete',0 : dw ex_d
        db 'yank',0 : dw ex_y
        db 'join',0 : dw ex_j
        db 'move',0 : dw ex_m
        db 't',0 : dw ex_t
        db 'copy',0 : dw ex_t
        db 'global',0 : dw ex_g
        db 'vglobal',0 : dw ex_v
        db 'k',0 : dw ex_k
        db 'mark',0 : dw ex_k
        db 'put',0 : dw ex_pu
        db 'registers',0 : dw x_regs
        db 'display',0 : dw x_regs
        db 'undo',0 : dw c_u
        db 'redo',0 : dw c_redo
        db 'sort',0 : dw x_sort
        db 0
ex_mins:
        db 1,2,2,3,1,2,2,3,2,1,3,3,2,4,2,5
        db 5,5,5,3,1,1,4,2,1,1,3,2,3,2,3,2
        db 7,5,1,2,2,2,2,2,3,1,1,1,1,1,1,2
        db 1,1,1,2,2,3,2,1,3,3

; ex_word -> DE = its handler (CF = not a command of the table)
ex_find:
        ld hl,ex_tab
        ld ix,ex_mins
.lk:    ld a,(hl)
        or a
        scf
        ret z
        ld de,ex_word
        ld b,0                  ; letters that match
.cmp:   ld a,(de)
        or a
        jr z,.end
        cp (hl)
        jr nz,.nx
        inc hl
        inc de
        inc b
        jr .cmp
.end:   ld a,b                  ; the word ended: a long enough prefix?
        cp (ix+0)
        jr nc,.hit
.nx:    ld a,(hl)
        inc hl
        or a
        jr nz,.nx
        inc hl
        inc hl
        inc ix
        jr .lk
.hit:   xor a
.sk:    cp (hl)
        inc hl
        jr nz,.sk
        ld e,(hl)
        inc hl
        ld d,(hl)
        ret
