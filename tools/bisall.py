#!/usr/bin/env python3
# bisall.py cases.txt pvdiff_out: bisect every DIFF case (4 at a time)
import sys, re, subprocess, concurrent.futures as cf
cases={l.split('|',1)[0]:l.rstrip('\n') for l in open(sys.argv[1]) if l.strip()}
names=[m.group(1) for m in re.finditer(r'^DIFF (\S+):',open(sys.argv[2]).read(),re.M)]
def one(n):
    _,f,k=cases[n].split('|',2)
    r=subprocess.run(['python3','/tmp/epvi/tools/vbisect.py',f,k,n],capture_output=True,text=True)
    return f'## {n} {f}\n'+'\n'.join(r.stdout.splitlines()[:12])
with cf.ThreadPoolExecutor(4) as ex:
    for out in ex.map(one,names): print(out,flush=True)
