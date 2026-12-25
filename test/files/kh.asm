; K test
        ld hl,0x4000
        ldir
        EXOS 6
        out (0B4h),a
        in a,(#B5)
        foo 12
        rst 0x30
