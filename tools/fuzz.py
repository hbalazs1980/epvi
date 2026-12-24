#!/usr/bin/env python3
# random vim command sequences for vdiff.py:  fuzz.py SEED N > cases
import random, sys
seed=int(sys.argv[1]); n=int(sys.argv[2]); R=random.Random(seed)
import os
X=os.environ.get('FZX')=='1'
files=['words.txt','hello.c','pp.txt','lw.txt']+(['kk.c','kk.c','fo.txt'] if X else [])
mot=['h','j','k','l','w','b','e','W','B','E','0','^','$','gg','G','}','%','H','L','M','ge','_',
     'f{c}','t{c}','F{c}','T{c}',';',',','+','-']
obj=['iw','aw','iW','aW','i(','a(','ib','ab','i"','a"','ip','ap']
chars='aeiotnrs (){}";,.'
txt=['x','ab','hello','  q','(z)','1','foo bar']
def c(): return R.choice(chars).replace(' ','x') if False else R.choice('aeioutnrs(),;')
def cnt(): return R.choice(['','','','2','3'])
def m():
    s=R.choice(mot).replace('{c}',c()); return cnt()+s
def xcmd():
    k=R.random()
    if k<0.3: return R.choice(['zf','3zf'])+m()
    if k<0.45: return 'z'+R.choice('ocaRMdE')
    if k<0.6: return R.choice(['33G','20G','40G',':30{ENTER}','15j','Gk','gg'])
    if k<0.75: return ':%s/'+R.choice(['a','i','n','e'])+'/Q/'+R.choice(['gc','c'])+'{ENTER}'+''.join(R.choice('ynnyal') for _ in range(4))+'q'
    if k<0.85: return '/'+R.choice(['in','a','co'])+R.choice(['{ESC}','{ENTER}'])
    return ':'+R.choice(['s/a/B/','2,3d','g/a/d','1t$'])+'{ENTER}'+R.choice(['u',':{UP}{ENTER}','j:{UP}{ENTER}'])
def cmd():
    k=R.random()
    if X and k<0.3: return xcmd()
    if k<0.25: return m()
    if k<0.45:
        o=R.choice(['d','c','y','d','>','<','gU','gu','g~'])
        return cnt()+o+(R.choice(obj) if R.random()<0.35 else m())+('X{ESC}' if o=='c' else '')
    if k<0.55:
        o=R.choice(['x','X','D','J','~','p','P','dd','yy','cc','S','s','C','>>','<<','.','.','gJ'])
        return cnt()+o+('Y{ESC}' if o in ('cc','S','s','C') else '')
    if k<0.68: return R.choice(['i','a','o','O','A','I'])+R.choice(txt)+'{ESC}'
    if k<0.74: return 'r'+c()
    if k<0.82: return R.choice(['v','V'])+m()+R.choice(['d','y','cZ{ESC}','>','<','~','U','u','J','x','r'+c()])
    if k<0.86: return R.choice(['*','#','n','N'])
    if k<0.90: return '/'+R.choice(['a','e','t','in','()'])+'{ENTER}'
    if k<0.94: return R.choice(['ma','mb'])+m()+R.choice(["d'a","y`a","c'b"])
    if k<0.97: return 'R'+R.choice(txt)+R.choice(['','{ERASE}','{ERASE}{ERASE}'])+'{ESC}'
    return R.choice([':s/a/X/{ENTER}',':%s/e/E/g{ENTER}',':2,3d{ENTER}',':g/a/d{ENTER}',':1t${ENTER}',':2m0{ENTER}'])
for i in range(n):
    seq=''.join(cmd() for _ in range(R.randint(3,7)))
    f=R.choice(files)
    if f=='lw.txt':     # (long lines wrap in vim: H M L differ)
        for k in 'HML': seq=seq.replace(k,'j')
    print(f'z{seed}_{i}|{f}|{seq}')
