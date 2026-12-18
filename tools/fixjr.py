import re,subprocess,sys,os
# convert out-of-range jr to jp until the build has no such errors
for it in range(20):
    r=subprocess.run(['./build.sh'],capture_output=True,text=True,env=dict(os.environ))
    errs=re.findall(r'(\S+\.asm)\((\d+)\): error: \[JR\] Target out of range',r.stdout+r.stderr)
    if not errs: break
    for f,l in errs:
        p='src/'+f; L=open(p).read().split('\n'); n=int(l)-1
        L[n]=re.sub(r'\bjr\b','jp',L[n],1); open(p,'w').write('\n'.join(L))
print(r.stdout[-1500:]+r.stderr[-1500:])
