import re,sys
# THE BROOD COMPUTER'S PROBE (brood-ai-perf, docs/brood_ai_perf.md): used by probe.sh. Takes the wrappers out again (the files as they were).
for path in sys.argv[1:]:
    s=open(path).read()
    pat=re.compile(r'^(static )?func (\w+)\([^\n]*\n\tvar _pt := NbProbe\.t0\(\)\n(?:\tvar _pr = [^\n]*\n|\t\w+__p\([^\n]*\n)\tNbProbe\.add\("\w+", _pt\)\n(?:\treturn _pr\n)?\n\n', re.M)
    names=[m.group(2) for m in pat.finditer(s)]
    s=pat.sub('',s)
    for n in names:
        s=s.replace(n+'__p(',n+'(')
    s=re.sub(r'^\t*NbProbe\.(think|dec)\([^\n]*\n','',s,flags=re.M)
    open(path,'w').write(s)
    print(path,len(names))
