import re, sys, os
# THE COMPUTERS' PROBE (ai-perf-all, docs/ai_perf_all.md): used by probe.sh.
#   wrap.py SKIPFILE file1.gd file2.gd ...    puts a timing wrapper round every top-level (static) func of each file
#   wrap.py --undo file1.gd ...               takes them out again
# Each file's wrappers call "<name>__aip<n>" (n = the file's own number), so a subclass's wrapper and its base's never call
# each other's bodies (super.f() still reaches the base's body). Every line the probe adds ends with "#aiprobe".
# SKIPFILE: names not to wrap, one a line ("name" anywhere, "file.gd:name" in that file); the hot little helpers, so
# the probe's own cost stays small.
ENGINE = ('_init', '_ready', '_process', '_physics_process', '_notification', '_draw', '_input', '_unhandled_input',
          '_to_string', '_get', '_set', '_enter_tree', '_exit_tree', '_get_property_list', '_gui_input')
MARK = '#aiprobe'


def sig_end(lines, i):
    depth = 0
    j = i
    while j < len(lines):
        for ch in lines[j]:
            if ch in '([{': depth += 1
            elif ch in ')]}': depth -= 1
        if depth == 0 and lines[j].rstrip().endswith(':'):
            return j
        j += 1
    return -1


def split_params(s):
    out, depth, cur = [], 0, ''
    for ch in s:
        if ch in '([{': depth += 1
        if ch in ')]}': depth -= 1
        if ch == ',' and depth == 0:
            out.append(cur); cur = ''
        else:
            cur += ch
    if cur.strip(): out.append(cur)
    return [re.split(r'[:=]', p.strip())[0].strip() for p in out]


def wrap(path, n, skip, only=None):
    base = os.path.basename(path)
    lines = open(path).read().split('\n')
    out = []
    i = 0
    count = 0
    while i < len(lines):
        l = lines[i]
        m = re.match(r'^(static )?func (\w+)\(', l)
        if not m:
            out.append(l); i += 1; continue
        name = m.group(2)
        j = sig_end(lines, i)
        if j < 0 or (only is not None and name not in only) or name.startswith(ENGINE) or name in skip or (base + ':' + name) in skip or '__aip' in name:
            out.append(l); i += 1; continue
        sig = '\n'.join(lines[i:j + 1])
        a = sig.index('(') + 1
        depth, k = 1, a
        while depth:
            if sig[k] in '([{': depth += 1
            elif sig[k] in ')]}': depth -= 1
            k += 1
        params = sig[a:k - 1]
        if '...' in params:
            out.append(l); i += 1; continue
        rm = re.search(r'->\s*([\w\[\], ]+?)\s*:\s*$', sig)
        ret = rm.group(1).strip() if rm else None
        pn = split_params(params)
        inner = name + '__aip%d' % n
        call = inner + '(' + ', '.join(pn) + ')'
        sig_lines = sig.split('\n')
        out.extend(sig_lines)
        if ret == 'void':
            out += ['\tvar _pt: int = AiProbe.t0() ' + MARK, '\t%s %s' % (call, MARK), '\tAiProbe.add("%s:%s", _pt) %s' % (base[:-3], name, MARK), MARK, MARK]
        else:
            out += ['\tvar _pt: int = AiProbe.t0() ' + MARK, '\tvar _pr = %s %s' % (call, MARK), '\tAiProbe.add("%s:%s", _pt) %s' % (base[:-3], name, MARK), '\treturn _pr ' + MARK, MARK, MARK]
        # the body under the new name
        out.append(sig_lines[0].replace('func ' + name + '(', 'func ' + inner + '(', 1))
        out.extend(sig_lines[1:])
        count += 1
        i = j + 1
        # the body: a bare super() means super.<this function>() (its name changed)
        while i < len(lines) and (lines[i] == '' or lines[i][0] in '\t ' ):
            ln = lines[i]
            if re.search(r'\bsuper\(', ln):
                ln = re.sub(r'\bsuper\(', 'super.%s(' % name, ln) + ' #aipsup'
            out.append(ln)
            i += 1
    open(path, 'w').write('\n'.join(out))
    return count


def undo(path):
    lines = open(path).read().split('\n')
    out = []
    i = 0
    while i < len(lines):
        l = lines[i]
        if l.rstrip().endswith(MARK) or l == MARK:
            i += 1; continue
        m = re.match(r'^(static )?func (\w+)\(', l)
        if m and '__aip' not in m.group(2):
            # a wrapper's signature: drop it if its next line is the probe's
            j = sig_end(lines, i)
            if j >= 0 and j + 1 < len(lines) and lines[j + 1].rstrip().endswith(MARK) and 'AiProbe.t0()' in lines[j + 1]:
                i = j + 1
                continue
        l = re.sub(r'(func \w+?)__aip\d+\(', r'\1(', l)
        if l.endswith(' #aipsup'):
            l = re.sub(r'\bsuper\.\w+\(', 'super(', l[:-len(' #aipsup')])
        out.append(l)
        i += 1
    open(path, 'w').write('\n'.join(out))


if sys.argv[1] == '--undo':
    for p in sys.argv[2:]:
        undo(p)
elif sys.argv[1] == '--only':
    only = set(sys.argv[2].split(','))
    tot = 0
    for n, p in enumerate(sys.argv[3:]):
        tot += wrap(p, 90 + n, set(), only)
    print('wrapped', tot, 'functions')
else:
    skip = set()
    if os.path.exists(sys.argv[1]):
        skip = {s.strip() for s in open(sys.argv[1]) if s.strip() and not s.startswith('#')}
    tot = 0
    for n, p in enumerate(sys.argv[2:]):
        tot += wrap(p, n, skip)
    print('wrapped', tot, 'functions in', len(sys.argv) - 2, 'files')
