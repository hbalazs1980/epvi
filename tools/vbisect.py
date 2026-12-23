#!/usr/bin/env python3
# bisect.py file keys: the shortest key prefix where EPVI and vim differ
import sys, re, subprocess
sys.path.insert(0,'/tmp/epvi/tools')
fn,keys=sys.argv[1],sys.argv[2]
tag=sys.argv[3] if len(sys.argv)>3 else 'x'
toks=re.findall(r'\{[^}]+\}|.',keys)
def same(n):
    k=''.join(toks[:n]); open('/tmp/fz/b_'+tag+'.txt','w').write(f'bs{tag}|{fn}|{k}\n')
    r=subprocess.run(['python3','/tmp/epvi/tools/vdiff.py','/tmp/fz/b_'+tag+'.txt'],capture_output=True,text=True)
    return r.stdout.startswith('OK')
lo,hi=0,len(toks)
while hi-lo>1:
    m=(lo+hi)//2
    if same(m): lo=m
    else: hi=m
print('first diff after:',''.join(toks[:hi]))
same(hi)
subprocess.run(['python3','/tmp/epvi/tools/vdiff.py','/tmp/fz/b_'+tag+'.txt'])
