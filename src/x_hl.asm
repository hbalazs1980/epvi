; =====================================================================
;  aux code: hlsearch - every match of the last search pattern is shown
;  highlighted.  render_row calls x_hl_line before each text line, cell
;  calls x_hlcell for each visible character while hl_n > 0; the cells
;  are marked in hl_bits, which blit_row ORs into the row.
; =====================================================================

HL_MAX  equ 20                  ; matches kept per line
HL_SCAN equ 250                 ; characters searched per line

; :noh - hide the highlight until the next search
ex_noh: ld a,1
        ld (hl_off),a
        ret

; rp = gap buffer address of the line about to be drawn: collect its
; matches as [first, last] address pairs in hl_r
x_hl_line:
        ld a,HL_MAX
        ld (hl_max),a
        xor a
        ld (hl_emp),a
        ld (hl_n),a
        ld (hl_k),a
        ld hl,hl_r
        ld (hl_ip),hl
        ld hl,0xFFFF
        ld (hl_nx),hl
        ld a,(r_eof)
        or a
        ret nz
        ld a,(rrow)
        or a
        jr z,.setup             ; the first row: look at the pattern
        ld a,(hl_on)
        or a
        ret z
.cs:    ld hl,(rp)
        jp hl_scan
.setup: ld (hl_on),a
        ld a,(set_hls)
        or a
        ret z
        ld a,(hl_off)
        or a
        ret nz
        ld a,(pat_len)
        or a
        ret z
        call hl_prep
        ld a,1
        ld (hl_on),a
        jr .cs

; look at search_pat: s_ic, s_len, the first characters a match can
; start with (hl_cb, hl_any) and whether it is plain text (hl_lit)
hl_prep:
        call srch_fl2
hl_prep2:                       ; (s_ic already set)
        call buf_len
        ld (s_len),hl
        ; C, B = the possible first characters (hl_any: any character)
        xor a
        ld (hl_any),a
        ld (hl_lit),a
        ld a,(s_word)
        or a
        jr nz,.nl
        ld hl,search_pat        ; no special character: plain text
        ld a,(pat_len)
        ld b,a
.pl:    ld a,(hl)
        inc hl
        push hl
        push bc
        ld hl,hl_meta
        ld bc,hl_meta_n
        cpir
        pop bc
        pop hl
        jr z,.nl
        djnz .pl
        ld a,1
        ld (hl_lit),a
.nl:
        ld hl,search_pat        ; a | in it (\|): any first character
        ld a,(pat_len)
        ld c,a
        ld b,0
        ld a,'|'
        cpir
        jr z,.any
        ld hl,search_pat
        ld a,(pat_len)
        ld b,a
        ld a,(s_word)
        or a
        jr nz,.nw
        ld a,b                  ; \< at the start: the character after it
        cp 3
        jr c,.nw
        ld a,(hl)
        cp 0x5C
        jr nz,.nw
        inc hl
        ld a,(hl)
        dec hl
        cp '<'
        jr nz,.nw
        inc hl
        inc hl
        dec b
        dec b
.nw:    ld c,(hl)
        ld a,(s_word)
        or a
        jr nz,.lit
        ld a,c
        push hl
        push bc
        ld hl,hl_meta
        ld b,hl_meta_n
.mt:    cp (hl)
        jr z,.any0
        inc hl
        djnz .mt
        pop bc
        pop hl
        ld a,b
        cp 2
        jr c,.lit
        inc hl
        ld a,(hl)
        cp '*'
        jr z,.any
        cp 0x5C
        jr nz,.lit
        inc hl
        ld a,(hl)
        cp '='
        jr z,.any
        cp '?'
        jr z,.any
        cp '{'
        jr nz,.lit
        jr .any
.any0:  pop bc
        pop hl
.any:   ld a,1
        ld (hl_any),a
.lit:   ld b,c
        ld a,(s_ic)
        or a
        jr z,.cs0
        ld a,c
        or 0x20
        cp 'a'
        jr c,.cs0
        cp 'z'+1
        jr nc,.cs0
        xor 0x20
        ld b,a                  ; upper case
        or 0x20
        ld c,a                  ; lower case
.cs0:   ld (hl_cb),bc
        ret

; HL = gap buffer address of a line: its matches (at most hl_max) into
; hl_r, hl_n
hl_scan:
        ld bc,(hl_cb)
        ld ixl,HL_SCAN          ; characters left to look at
        call hl_run
.go:    ld a,(hl_any)
        or a
        jr nz,.scana
.scan:  ld a,d
        or e
        jr z,.bnd
        ld a,(hl)
        cp LF
        ret z
        cp c
        jr z,.cand
        cp b
        jr z,.cand
        inc hl
        dec de
        dec ixl
        jr nz,.scan
        ret
.scana: ld a,d
        or e
        jr z,.bnd
        ld a,(hl)
        cp LF
        jr nz,.cand
        ld a,(hl_emp)           ; (:g/^$/ - also at the line end)
        or a
        ret z
        ld ixl,1
        jr .cand
.adv:   inc hl
        dec de
        dec ixl
        jr nz,.go
        ret
.bnd:   ld a,(hl_atg)
        or a
        ret z                   ; end of the text
        ld hl,(tend)
        ld de,(ge)
        or a
        sbc hl,de
        ex de,hl                ; DE = bytes after the gap
        xor a
        ld (hl_atg),a
        ld hl,(ge)
        jr .go
.cand:  call pk                 ; (keys typed meanwhile are kept)
        ld (hl_pp),hl
        push ix
        push bc
        push de
        ; logical position
        ld a,(hl_atg)
        or a
        jr nz,.lg
        ld de,(ge)
        or a
        sbc hl,de
        ld de,(gs)
        add hl,de
.lg:    ld de,(tbv)
        or a
        sbc hl,de
        ld (s_p),hl
        ld a,(hl_lit)
        or a
        jr z,.rx
        call hl_litm            ; plain text: compare here
        jr c,.rx                ; (it would cross the gap)
        jr nz,.no
        jr .hit
.rx:    call match_at
        jr nz,.no
.hit:   ld hl,(m_len)
        ld a,h
        or l
        jr nz,.rec
        ld a,(hl_emp)
        or a
        jr z,.no                ; an empty match shows nothing
.rec:
        ld a,(hl_max)
        ld e,a
        ld a,(hl_n)
        cp e
        jr nc,.full
        inc a
        ld (hl_n),a
        ld (hl_k),a
        dec a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,hl_r
        add hl,de
        ld de,(hl_pp)
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        ld a,(hl_n)
        dec a
        jr nz,.nf
        ld (hl_nx),de           ; the first match
.nf:    push hl
        ld hl,(s_p)
        ld de,(m_len)
        add hl,de
        dec hl
        call hl_phys
        ex de,hl
        pop hl
        ld (hl),e
        inc hl
        ld (hl),d
        ; go on after the match
        ld hl,(s_p)
        ld de,(m_len)
        add hl,de
        call hl_phys
        pop de
        pop bc
        pop ix
        call hl_run
        jp .go
.full:  pop de
        pop bc
        pop ix
        ret
.no:    pop de
        pop bc
        pop ix
        ld hl,(hl_pp)
        jp .adv

; Z = the plain text pattern is at hl_pp (m_len = its length), also
; across the gap; CF = it would run past the end: ask match_at
hl_litm:
        ld a,(pat_len)
        ld e,a
        ld d,0
        ld (m_len),de
        ld b,a
        ld hl,(hl_pp)
        ld de,search_pat
.lp:    push de
        ld de,(gs)              ; at the gap: on after it
        or a
        sbc hl,de
        add hl,de
        jr nz,.ng
        ld hl,(ge)
.ng:    ld de,(tend)
        or a
        sbc hl,de
        add hl,de
        pop de
        scf
        ret z
        ld a,(de)
        call ch_eq
        jr nz,.nm
        inc hl
        inc de
        djnz .lp
        xor a
        ret
.nm:    or 1
        ret

hl_meta:    db ".[\\^*~$"
hl_meta_n   equ $-hl_meta

; HL = gap buffer address -> DE = bytes to the gap (hl_atg = 1) or to
; the end of the text
hl_run: push hl
        ex de,hl
        ld hl,(gs)
        or a
        sbc hl,de
        jr c,.aft
        ex de,hl
        ld a,1
        ld (hl_atg),a
        pop hl
        ret
.aft:   ld hl,(tend)
        or a
        sbc hl,de
        ex de,hl
        xor a
        ld (hl_atg),a
        pop hl
        ret

; HL = logical position -> HL = its address in the gap buffer
hl_phys equ v_addr

; HL = address after the character, DE = its cell in linebuf: mark the
; cell when the character is inside a match.  The cells come in text
; order, so hl_ip only moves forward through the sorted matches.
x_hlcell:
        push hl
        push de
        push bc
        dec hl
        ex de,hl                ; DE = the character's address
        ld hl,(hl_ip)
.lp:    ld a,(hl_k)
        or a
        jr z,.none
        push hl
        inc hl
        inc hl
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a                  ; HL = last
        or a
        sbc hl,de
        pop hl
        jr nc,.in               ; not past this match
        inc hl
        inc hl
        inc hl
        inc hl
        ld (hl_ip),hl
        ld a,(hl_k)
        dec a
        ld (hl_k),a
        jr z,.none
        ld a,(hl)               ; the next match starts here
        ld (hl_nx),a
        inc hl
        ld a,(hl)
        ld (hl_nx+1),a
        dec hl
        jr .lp
.none:  ld hl,0xFFFF
        ld (hl_nx),hl
        jr .out
.in:    ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a                  ; HL = first
        ex de,hl
        or a
        sbc hl,de
        jr c,.out               ; before the match
        pop bc
        pop de
        push de
        push bc
        ld a,e
        and 7
        ld b,a
        ld a,e
        rrca
        rrca
        rrca
        and 0x1F
        ld l,a
        ld h,0
        ld de,hl_bits
        add hl,de
        ld a,1
        inc b
.sh:    dec b
        jr z,.sd
        add a,a
        jr .sh
.sd:    or (hl)
        ld (hl),a
.out:   pop bc
        pop de
        pop hl
        ret

; / ? n N: Z = a match at s_p.  Forward, when there is none, s_p moves on
; to just before the next possible start (not past the end or s_start)
x_smatch:
        ld a,(hl_any)
        or a
        jr z,.lit
        call srch_win           ; (big buffer: the window there; with a
        jp match_at             ; first character it is read in place)
.lit:
        ld bc,(hl_cb)
        ld hl,(s_p)
        call char_at
        jr c,.no
        cp c
        jp z,match_at
        cp b
        jp z,match_at
.no:    ld a,(s_dir)
        or a
        jp nz,sk_bw
        ld hl,(s_len)
        ld a,(s_wrap)
        or a
        jr z,.l
        ld hl,(s_start)
.l:     ld (sk_lim),hl
        ld hl,(s_p)
        inc hl
.r:     ld (sk_p),hl
        ex de,hl
        ld hl,(sk_lim)
        or a
        sbc hl,de               ; characters to the limit
        jr z,.e
        jr c,.e
        ld (sk_n),hl
        ld hl,(sk_p)
        call v_addrw
        jr c,.far               ; outside the window
        ld (sk_a),hl
        ex de,hl
        ld hl,(gs)
        or a
        sbc hl,de
        jr nc,.bg               ; before the gap: up to it
        ld hl,(tend)
        or a
        sbc hl,de
.bg:    ld de,(sk_n)
        call sort_hd            ; HL = this run
        ld (sk_n),hl
        ld de,(sk_a)
        call sk_scan            ; (page 0: cpir for one character)
        jr z,.f
        ld hl,(sk_p)            ; none in this run
        ld de,(sk_n)
        add hl,de
        jr .r
.f:     ex de,hl
        ld de,(sk_a)
        or a
        sbc hl,de
        ld de,(sk_p)
        add hl,de
        ld (sk_p),hl
.e:     ld hl,(sk_p)
.e2:    dec hl
        ld (s_p),hl
.nz:    or 1
        ret
.far:   ld ix,x2_skf            ; big machines: read there, the gap stays
        call x2c
        jr z,.e                 ; (none: next time)
        jr c,.e2
        jr .r                   ; the window again
