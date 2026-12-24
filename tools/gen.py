#!/usr/bin/env python3
"""Script generator for the headless ep128emu runner.
Input lines:
  T <text>     type text; tokens {ESC} {ENTER} {UP} {DOWN} {LEFT} {RIGHT}
               {ERASE} {DEL} {TAB} {C-x} (ctrl), {S-UP} etc.
  B            boot + load epvi.com
  S <name>     screenshot name.ppm
  other lines pass through (wait, peek, ...)
"""
import sys, re
rows = ["n\\bcvxz", "h\x01gdfsa", "uqyrtew", "7164532", "", "8\x019-0^", "j\x01k;l:]", "", "m\x01,/.\x01 ", "i\x01o@p["]
km = {}
for r, s in enumerate(rows):
    for b, c in enumerate(s):
        if c != '\x01': km[c] = (r*8+b, False)
for c in 'abcdefghijklmnopqrstuvwxyz': km[c.upper()] = (km[c][0], True)
shifted = {'!':'1','"':'2','#':'3','$':'4','%':'5','&':'6',"'":'7','(':'8',')':'9','_':'0',
           '=':'-','~':'^','`':'@','{':'[','+':';','*':':','}':']','<':',','>':'.','?':'/','|':'\\'}
for k, v in shifted.items(): km[k] = (km[v][0], True)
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
            while tok[:2] in ('C-', 'S-'):
                mods.append(CTRL if tok[0] == 'C' else SHIFT); tok = tok[2:]
            if tok in special: key(special[tok], mods)
            elif len(tok) == 1: key(km[tok][0], mods + ([SHIFT] if km[tok][1] else []))
            else: raise SystemExit('bad token ' + tok)
        else:
            c = m.group(2)
            code, sh = km[c]
            key(code, [SHIFT] if sh else [])
for ln in open(sys.argv[1]):
    ln = ln.rstrip('\n')
    if ln.startswith('T '): typ(ln[2:])
    elif ln == 'B':
        out += ['wait 700', 'type              load "file:epvi.com"|', 'wait 300']
    elif ln.startswith('S '): out.append('shot %s.ppm' % ln[2:].strip())
    else: out.append(ln)
open(sys.argv[2], 'w').write('\n'.join(out) + '\n')
