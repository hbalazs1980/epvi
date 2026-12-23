#!/usr/bin/env python3
# differential test: same keys in EPVI (emulator) and real vim, compare the files
import sys, re, subprocess, os, shutil
EP='/tmp/epvi'
ctl={'ESC':'\x1b','ENTER':'\r','UP':'\x1b[A','DOWN':'\x1b[B','LEFT':'\x1b[D','RIGHT':'\x1b[C',
     'ERASE':'\x08','DEL':'\x1b[3~','TAB':'\t'}
def tovim(t):
    o=''
    for m in re.finditer(r'\{([^}]+)\}|(.)', t, re.S):
        if m.group(1):
            k=m.group(1)
            if k.startswith('C-'): o+=chr(ord(k[2].lower())-96) if k[2].isalpha() else {'^':'\x1e'}[k[2]]
            elif k in ctl: o+=ctl[k]
            else: o+=k
        else: o+=m.group(2)
    return o
def run_vim(fn,keys,name):
    d=f'/tmp/vd/v_{name}'; shutil.rmtree(d,ignore_errors=True); os.makedirs(d)
    shutil.copy(f'{EP}/test/files/{fn}',d)
    open(f'{d}/keys','w').write(tovim(keys)+'\x1b\x1b:w! o.txt\r:qa!\r')
    ek='' if re.search(r'\{(UP|DOWN|LEFT|RIGHT|DEL)\}',keys) else ' noek'   # (ESC O x = a keypad key)
    rc=open(f'{d}/vimrc','w'); rc.write('set nocp hidden bs=indent,eol,start ts=8 noai nohls noswapfile'+ek+'\n'); rc.close()
    subprocess.run(['vim','-N','-u',f'{d}/vimrc','-i','NONE','-n','-X','-s','keys',fn],cwd=d,
        stdin=subprocess.DEVNULL,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=30,env=dict(os.environ,TERM='xterm'))
    try: return open(f'{d}/o.txt','rb').read()
    except: return None
def run_ep(fn,keys,name,wait):
    src=f'{EP}/test/vd_{name}.src'
    parts=keys.split('|||')
    s=f'B\nT :e file:{fn}{{ENTER}}\nwait {os.environ.get("LOADW","250")}\n'
    for p in parts: s+=f'T {p}\nwait {wait}\n'
    s+='T {ESC}{ESC}:w! file:o.txt{ENTER}\nwait '+os.environ.get('SAVEW','400')+'\n'
    open(src,'w').write(s)
    subprocess.run([f'{EP}/tools/run.sh',src],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=300)
    os.remove(src)
    try: return open(f'{EP}/run/vd_{name}/o.txt','rb').read()
    except: return None
cases=[l.rstrip('\n') for l in open(sys.argv[1]) if l.strip() and not l.startswith('#')]
only=sys.argv[2:] 
for i,c in enumerate(cases):
    name,fn,keys=c.split('|',2)
    if only and name not in only: continue
    v=run_vim(fn,keys.replace('|||',''),name)
    e=run_ep(fn,keys,name,40)
    if v==e: print(f'OK   {name}')
    else:
        print(f'DIFF {name}: {keys}')
        open(f'/tmp/vd/{name}.vim','wb').write(v or b'<none>'); open(f'/tmp/vd/{name}.ep','wb').write(e or b'<none>')
        r=subprocess.run(['diff',f'/tmp/vd/{name}.vim',f'/tmp/vd/{name}.ep'],capture_output=True,text=True,errors='replace')
        print('   '+'\n   '.join(r.stdout.splitlines()[:8]))
