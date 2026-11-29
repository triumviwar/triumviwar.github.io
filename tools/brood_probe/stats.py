# THE BROOD COMPUTER'S PROBE (brood-ai-perf, docs/brood_ai_perf.md): the before/after tables from probed runs.
# python3 stats.py DIR   with DIR holding run_old_<seed>.out / run_new_<seed>.out (a perf_bench run with nbprobe:all)
# and, if kept, trace_old_<seed>.txt / trace_new_<seed>.txt (perf_bench trace:FILE): are the decisions the same?
import sys, re, glob, os, collections
D = sys.argv[1]
def pct(v, q):
    if not v: return 0.0
    v = sorted(v); k = min(len(v) - 1, int(round(q * (len(v) - 1))))
    return v[k]
rows = {}
for tag in ['old', 'new']:
    for f in sorted(glob.glob(f'{D}/run_{tag}_*.out')):
        seed = f.split('_')[-1].split('.')[0]
        parts = collections.defaultdict(list)
        think = collections.defaultdict(float)   # (clock, part-group) -> total brood ms in one think call
        decs = []
        over50 = 0; mins = 0; worst = 0.0
        for line in open(f, errors='replace'):
            if line.startswith('NBTHINK'):
                a = line.split()
                clk = float(a[1]); part = a[3]; ms = float(a[4])
                parts[part].append(ms)
                think[clk] += ms
            elif line.startswith('NBDEC'):
                decs.append(line.strip())
            elif line.startswith('PERF min'):
                m = re.search(r'>50ms\s+(\d+)', line)
                if m: over50 += int(m.group(1)); mins += 1
                m = re.search(r'worst\s+([\d.]+) ms', line)
                if m: worst = max(worst, float(m.group(1)))
        rows[(tag, seed)] = dict(parts=parts, think=list(think.values()), decs=decs, over50=over50, mins=mins, worst=worst)
seeds = sorted({s for (_, s) in rows})
print('| seed | version | part | thinks | over 8 ms | 99th pct ms | worst ms |')
print('|---|---|---|---|---|---|---|')
for s in seeds:
    for tag in ['old', 'new']:
        r = rows.get((tag, s))
        if not r: continue
        for part in ['morphs', 'father', 'rootmaws', 'mature']:
            v = r['parts'].get(part, [])
            print(f"| {s} | {'before' if tag=='old' else 'after'} | {part} | {len(v)} | {sum(1 for x in v if x > 8)} | {pct(v, .99):.1f} | {max(v) if v else 0:.1f} |")
        v = r['think']
        print(f"| {s} | {'before' if tag=='old' else 'after'} | **whole Brood think** | {len(v)} | {sum(1 for x in v if x > 8)} | {pct(v, .99):.1f} | {max(v) if v else 0:.1f} |")
print()
print('| seed | version | frames over 50 ms (12 min) | worst frame ms |')
print('|---|---|---|---|')
for s in seeds:
    for tag in ['old', 'new']:
        r = rows.get((tag, s))
        if r: print(f"| {s} | {'before' if tag=='old' else 'after'} | {r['over50']} | {r['worst']:.0f} |")
print()
for s in seeds:
    a = rows.get(('old', s)); b = rows.get(('new', s))
    if a and b:
        same = a['decs'] == b['decs']
        print(f"seed {s}: decisions {len(a['decs'])} before, {len(b['decs'])} after, identical: {same}")
        if not same:
            for i, (x, y) in enumerate(zip(a['decs'], b['decs'])):
                if x != y: print('  first difference:', x, '|', y); break
        ta = f'{D}/trace_old_{s}.txt'; tb = f'{D}/trace_new_{s}.txt'
        if os.path.exists(ta) and os.path.exists(tb):
            print(f"  trace files identical: {open(ta,'rb').read() == open(tb,'rb').read()} ({os.path.getsize(ta)} / {os.path.getsize(tb)} bytes)")
