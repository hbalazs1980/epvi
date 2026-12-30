#!/usr/bin/env python3
# finds direct calls/jumps between code segments that share page 3
# (aux, help, diff, init): those must go through far_a / far3 / farD
import re,sys,os
S=os.path.join(os.path.dirname(__file__),'..','src')
seg={'aux':['aux.asm','x_keys.asm','x_vis.asm','x_cmds.asm','x_ex.asm','x_buf.asm','x_win.asm','x_regs.asm','x_more4.asm','x_comp.asm','x_draw.asm','x_hl.asm','x_grep.asm','x_blk.asm','x_tab.asm','x_vars3.asm'],
     'help':['help.asm','x_extab.asm','x_more3.asm','x_rx.asm','x_mot.asm'],
     'dx':['x_diff.asm','x_sort.asm','x_dx2.asm','x_fold.asm'],
     'x':['x_main.asm','x_syn.asm','x_excmd.asm','x_lab.asm','x_qf.asm','x_bas.asm','x_swap.asm','x_vdot.asm','x_rxb.asm','x_part.asm','x_rrow.asm','x_dm.asm'],'x2':['x2_main.asm','x_tree.asm','x_khelp.asm','x_blit.asm'],'x3':['x3_main.asm','x_utf.asm'],'init':['x_init.asm']}
lab={}
for g,fs in seg.items():
    for f in fs:
        for l in open(os.path.join(S,f),errors='replace'):
            m=re.match(r'([A-Za-z_][\w]*):?\s',l)
            if m and not l[0].isspace() and m.group(1).upper() not in ('ENT',): lab.setdefault(m.group(1),g)
bad=0
for g,fs in seg.items():
    for f in fs:
        for n,l in enumerate(open(os.path.join(S,f),errors='replace'),1):
            l=l.split(';')[0]
            for m in re.finditer(r'\b(call|jp|jr|djnz)\s+(?:(?:n?z|n?c|p|m|pe|po)\s*,\s*)?([A-Za-z_]\w*)',l,re.I):
                t=m.group(2)
                if t in lab and lab[t]!=g and not (g=='init' and lab[t]=='help') and not ({g,lab[t]}=={'help','x3'}):
                    print(f'{f}:{n}: {g} -> {lab[t]} {t}'); bad+=1
            for m in re.finditer(r'ld\s+ix\s*,\s*([A-Za-z_]\w*)',l,re.I):
                pass
sys.exit(1 if bad else 0)
