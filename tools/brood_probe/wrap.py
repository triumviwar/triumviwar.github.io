import re,sys
# THE BROOD COMPUTER'S PROBE (brood-ai-perf, docs/brood_ai_perf.md): used by probe.sh. Puts a timing wrapper round each named function.
# usage: wrap.py file func1 func2 ...   wraps each top-level (static) func with a timing probe
path=sys.argv[1]; src=open(path).read()
for name in sys.argv[2:]:
    m=re.search(r'^(static )?func '+re.escape(name)+r'\((.*?)\)( -> ([\w\[\]]+))?:\n', src, re.M)
    assert m, name
    st=m.group(1) or ''; args=m.group(2); ret=m.group(4)
    params=[]
    depth=0; cur=''
    for ch in args:
        if ch in '([{': depth+=1
        if ch in ')]}': depth-=1
        if ch==',' and depth==0: params.append(cur); cur=''
        else: cur+=ch
    if cur.strip(): params.append(cur)
    pn=[re.split(r'[:=]',p.strip())[0].strip() for p in params]
    head=m.group(0).replace('func '+name+'(', 'func '+name+'__p(',1)
    call=name+'__p('+', '.join(pn)+')'
    if ret=='void':
        body='\tvar _pt := NbProbe.t0()\n\t%s\n\tNbProbe.add("%s", _pt)\n'%(call,name)
    else:
        body='\tvar _pt := NbProbe.t0()\n\tvar _pr = %s\n\tNbProbe.add("%s", _pt)\n\treturn _pr\n'%(call,name)
    wrapper=m.group(0)+body+'\n\n'
    src=src[:m.start()]+wrapper+head+src[m.end():]
open(path,'w').write(src)
