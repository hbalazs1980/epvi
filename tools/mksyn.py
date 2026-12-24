#!/usr/bin/env python3
"""Keyword tables for the syntax highlighting (src/syn.inc).
For each language the 26 groups (first letter A-Z) one after the other:
the rest of every word after its first letter, the last byte with bit 7
set, a 0 byte ends the group.  Assembled at the run-time address SYN_D
(the diff segment); x_init copies it there."""
import sys

BASIC = """ABS  AND ANGLE ASK  AT ATN BIN BLACK BLUE CALL  CASE
CEIL CHAIN CHR$ CLEAR CLOSE CODE COLOR COLOUR CONTINUE COPY COS  
CSIZE CYAN DATA DATE$ DEF DEG DELETE DIM DISPLAY DO EDIT ELLIPSE ELSE END
ENVELOPE EOF  ERASE EXIT  EXP   FILL FOR FREE FROM
GOSUB GOTO GRAPHICS GREEN HANDLER IF IMAGE IN INFO INK INKEY$ INPUT INT
INTERRUPT IP JOY KEY LBOUND LCASE$ LEN LET LINE LIST LN LOAD LOG LOG10
LOG2  LOOP LTRIM$ MAGENTA MAX MAXLEN MERGE MIN MOD NEW NEXT NOT NUMBER
OF OK ON OPEN OPTION OR ORD OUT PALETTE PAPER PEEK PI  PLOT POKE POS
PRINT PROGRAM RAD RANDOMIZE READ RECORD RED REM RENUMBER REPEAT RESTORE
RETRY RETURN RGB RND ROUND RTRIM$ RUN SAVE SELECT SET SGN SIN  SIZE
SOUND SPEEK SPOKE SQR STEP STOP STR$ STYLE SUB TAN  TEXT THEN TIME$ TO
TRACE  TYPE UBOUND UCASE$ UNTIL USING USR VAL  WAIT WHEN
WHILE WHITE WORD YELLOW    CURSOR"""

ASM = """ADC ADD AND BIT CALL CCF CP CPD CPDR CPI CPIR CPL DAA DEC DI DJNZ EI EX
EXX HALT IM IN INC IND INDR INI INIR JP JR LD LDD LDDR LDI LDIR NEG NOP OR
OTDR OTIR OUT OUTD OUTI POP PUSH RES RET RETI RETN RL RLA RLC RLCA RLD RR
RRA RRC RRCA RRD RST SBC SCF SET SLA SLL SRA SRL SUB XOR
ORG EQU DB DW DS DEFB DEFW DEFS   INCLUDE  END MACRO ENDM IF
ELSE ENDIF ALIGN EXOS     """

C = """AUTO BREAK CASE CHAR CONST CONTINUE DEFAULT DO DOUBLE ELSE ENUM EXTERN
FLOAT FOR GOTO IF INT LONG REGISTER RETURN SHORT SIGNED SIZEOF STATIC STRUCT
SWITCH TYPEDEF UNION UNSIGNED VOID VOLATILE WHILE INLINE BOOL TRUE FALSE NULL
INCLUDE DEFINE IFDEF IFNDEF ENDIF UNDEF PRAGMA ELIF ERROR UINT8_T UINT16_T
INT8_T INT16_T UINT32_T INT32_T SIZE_T"""

SH = """IF THEN ELSE ELIF FI FOR WHILE UNTIL DO DONE IN CASE ESAC FUNCTION RETURN
EXIT ECHO CD EXPORT SET UNSET READ TEST BREAK CONTINUE LOCAL SHIFT SOURCE
ALIAS TRUE FALSE TRAP SELECT PRINTF EVAL EXEC"""

def groups(words):
    ws = sorted(set(words.split()))
    out = []
    for i in range(26):
        L = chr(65 + i)
        g = []
        for w in ws:
            if w[0] == L:
                assert len(w) >= 2 and len(w) <= 12, w
                b = [ord(ch) for ch in w[1:]]
                b[-1] |= 0x80
                g += b
        out.append(g + [0])
    return out

def emit(name, gs, lines):
    # the 26 groups one after the other (syn_font finds where each starts)
    lines.append('%s:' % name)
    for g in gs:
        lines.append('        db %s' % ','.join('0x%02X' % x for x in g))

lines = ['; made by tools/mksyn.py: do not edit']
emit('sy_gb', groups(BASIC), lines)
emit('sy_ga', groups(ASM), lines)
emit('sy_gc', groups(C), lines)
emit('sy_gs', groups(SH), lines)
open(sys.argv[1], 'w').write('\n'.join(lines) + '\n')
n = sum(len(g) for L in (BASIC, ASM, C, SH) for g in groups(L))
print('syn tables: %d bytes' % n)
