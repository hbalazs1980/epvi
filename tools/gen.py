#!/usr/bin/env python3
"""Script generator for the headless ep128emu runner.
Input lines:
  T <text>     type text; tokens {ESC} {ENTER} {UP} {DOWN} {LEFT} {RIGHT}
               {ERASE} {DEL} {TAB} {C-x} (ctrl), {S-UP} etc.
  B            boot + load epvi.com
  S <name>     screenshot name.ppm
EP_KB=de: keys of the German EXOS keyboard (Z/Y swapped, umlaut keys; with
  Ctrl the sign keys give the UK codes, so {C-^} is the same key as on UK)
  other lines pass through (wait, peek, ...)
"""
import sys, re, os
rows = ["n\\bcvxz", "h\x01gdfsa", "uqyrtew", "7164532", "", "8\x019-0^", "j\x01k;l:]", "", "m\x01,/.\x01 ", "i\x01o@p["]
km = {}
for r, s in enumerate(rows):
    for b, c in enumerate(s):
        if c != '\x01': km[c] = (r*8+b, False)
for c in 'abcdefghijklmnopqrstuvwxyz': km[c.upper()] = (km[c][0], True)
shifted = {'!':'1','"':'2','#':'3','$':'4','%':'5','&':'6',"'":'7','(':'8',')':'9','_':'0',
           '=':'-','~':'^','`':'@','{':'[','+':';','*':':','}':']','<':',','>':'.','?':'/','|':'\\'}
for k, v in shifted.items(): km[k] = (km[v][0], True)
km_uk = km
if os.environ.get('EP_KB') == 'de':      # German EXOS keyboard (EXOS 2.4 brd, BRD ROM)
    DE = {0x00:'nN',0x01:'><',0x02:'bB',0x03:'cC',0x04:'vV',0x05:'xX',0x06:'yY',0x08:'hH',0x0A:'gG',0x0B:'dD',0x0C:'fF',0x0D:'sS',
    0x0E:'aA',0x10:'uU',0x11:'qQ',0x12:'zZ',0x13:'rR',0x14:'tT',0x15:'eE',0x16:'wW',0x18:'7/',0x19:'1!',0x1A:'6&',0x1B:'4$',0x1C:'5%',0x1D:'3@',0x1E:'2"',
    0x28:'8(',0x2A:'9)',0x2B:'~?',0x2C:'0=',0x2D:"'`",0x30:'jJ',0x32:'kK',0x33:'|\\',0x34:'lL',0x35:'{[',0x36:'#^',0x40:'mM',0x42:',;',0x43:'-_',0x44:'.:',
    0x48:'iI',0x4A:'oO',0x4B:'}]',0x4C:'pP',0x4D:'+*',0x46:' '}
    km = {}
    for code, cs in DE.items():
        km[cs[0]] = (code, False)
        if len(cs) > 1: km[cs[1]] = (code, True)

special = {'ESC':0x1F,'ENTER':0x3E,'UP':0x3B,'DOWN':0x39,'LEFT':0x3D,'RIGHT':0x3A,
           'ERASE':0x2E,'DEL':0x41,'TAB':0x17,'INS':0x47,
           'F4':0x20,'F8':0x21,'F3':0x22,'F6':0x23,'F5':0x24,'F7':0x25,'F2':0x26,'F1':0x27}
SHIFT, CTRL = 0x07, 0x0F
out = []
def key(code, mods=()):
    for m in mods: out.append('down %02X' % m)
    if mods: out.append('wait 2')
    out.append('down %02X' % code); out.append('wait 3')
    out.append('up %02X' % code)
    if mods: out.append('wait 2')
    for m in mods: out.append('up %02X' % m)
    out.append('wait 3')
def typ(t):
    for m in re.finditer(r'\{([^}]+)\}|(.)', t, re.S):
        if m.group(1):
            tok = m.group(1)
            mods = []
            while tok[:2] in ('C-', 'S-', 'A-'):
                mods.append({'C': CTRL, 'S': SHIFT, 'A': 0x3F}[tok[0]]); tok = tok[2:]
            if tok in special: key(special[tok], mods)
            elif len(tok) == 1:
                k = km_uk if CTRL in mods and not tok.isalpha() else km   # (EXOS: Ctrl + a sign key = UK)
                key(k[tok][0], mods + ([SHIFT] if k[tok][1] else []))
            else: raise SystemExit('bad token ' + tok)
        else:
            c = m.group(2)
            code, sh = km[c]
            key(code, [SHIFT] if sh else [])
for ln in open(sys.argv[1]):
    ln = ln.rstrip('\n')
    if ln.startswith('T '): typ(ln[2:])
    elif ln == 'B':
        out += ['wait ' + os.environ.get('EP_BOOTW', '700')]
        if os.environ.get('EP_KB') == 'de': typ('              load "file:epvi.com"{ENTER}')
        else: out.append('type              load "file:epvi.com"|')
        out.append('wait 300')
    elif ln.startswith('S '): out.append('shot %s.ppm' % ln[2:].strip())
    else: out.append(ln)
open(sys.argv[2], 'w').write('\n'.join(out) + '\n')
