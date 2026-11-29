#!/usr/bin/env python3
# THE COMPUTERS' PROBE (ai-perf-all, docs/ai_perf_all.md): the before/after tables from probed perf_bench runs.
#   python3 tools/ai_probe/stats.py BEFORE_DIR AFTER_DIR [--md]
# Each DIR holds NAME.out (a perf_bench run with aiprobe spike:50) and NAME.trace (trace:FILE). Prints, per run and in
# total: each computer's ticks over 8 ms, 99th percentile and worst, by part; the frames over 50 ms a minute and what
# took the time in them; and whether the before and after traces are the same.
import sys, re, glob, os, collections

PARTS = ['tick', 's0', 's1', 's2', 's3', 's4', 'idle']
WATCH = {
    'crown': ['ai_crown:_army', 'ai:_workers', 'ai_crown:_produce', 'ai_expand_wall:plan_for', 'ai_crown:_safe_hall_spot',
              'ai:plan_cottage_wall', 'ai_crown_balloon:tick', 'ai:_find_spot_free', 'ai:_threat', 'ai:_mine'],
    'clockwork': ['ai_clockwork:_army', 'ai_cw_army:tick', 'ai_clockwork:_safe_hall_spot', 'ai:_heavy_spot', 'ai:_find_spot_free',
                  'ai_cw_army:_gather_home', 'ai_cw_push:tick', 'ai:_workers', 'ai:_threat', 'ai:_mine'],
    'brood': ['ai_brood_new:_tick_ai'],
    'outside': ['expansion_spots:refresh', 'clock_sites:pick', 'crown_sites:pick'],
}


def read(path):
    r = {'probe': {}, 'probe12': {}, 'mins': [], 'spikes': [], 'over50': 0, 'worst': 0.0, 'minutes': 0}
    for line in open(path, errors='replace'):
        if line.startswith('AIPROBE12 ') or line.startswith('AIPROBE '):
            a = line.split()
            tag = 'probe12' if a[0] == 'AIPROBE12' else 'probe'
            fac, part = a[1], a[2]
            n, over, p99, worst, tot, calls = int(a[3]), int(a[4]), float(a[5]), float(a[6]), float(a[7]), int(a[8])
            d = r[tag].setdefault(fac, {})
            if part in d:          # (two parts with one name: the faction's own and "outside" both print under fac)
                part = part + '#2'
            d[part] = (n, over, p99, worst, tot, calls)
        elif line.startswith('PERF min'):
            m = re.search(r'PERF min\s+(\d+).*?worst\s+([\d.]+) ms.*?>50ms\s+(\d+)', line)
            if m:
                r['mins'].append((int(m.group(1)), int(m.group(3)), float(m.group(2))))
                r['over50'] += int(m.group(3))
                r['worst'] = max(r['worst'], float(m.group(2)))
        elif line.startswith('PERF spike'):
            m = re.search(r'PERF spike (\d+) ms at (\d+):(\d+): (.*)', line)
            if m:
                zones = m.group(4).split(' | ')[0]
                top = zones.split(', ')[0].rsplit(' ', 1)[0] if zones.strip() else '(nothing named)'
                r['spikes'].append((int(m.group(1)), int(m.group(2)) * 60 + int(m.group(3)), top, zones))
    r['minutes'] = len(r['mins'])
    return r


def cause(z):
    if z.startswith('ai'):
        return 'computers'
    if z.startswith('hud'):
        return 'HUD'
    if z.startswith('expansion'):
        return 'expansion marks'
    if z in ('units', 'buildings', 'projectiles', 'effects'):
        return 'units/buildings'
    if z.startswith('game'):
        return 'game (paths, fog, grid)'
    if z.startswith('replay') or z.startswith('autosave'):
        return 'replay/autosave'
    if z == '(nothing named)':
        return 'nothing named'
    return z


def main():
    bdir, adir = sys.argv[1], sys.argv[2]
    names = sorted(os.path.basename(f)[:-4] for f in glob.glob(bdir + '/*.out'))
    tot = {'before': collections.defaultdict(lambda: [0, 0, [], 0.0]), 'after': collections.defaultdict(lambda: [0, 0, [], 0.0])}
    print('## Per run: the computers\' ticks (whole tick) over 8 ms, 99th percentile, worst (ms); frames over 50 ms')
    print()
    print('| run | side | 12 min: >8 ms before / after | p99 before / after | worst before / after | 20 min: >8 ms before / after | worst before / after |')
    print('|---|---|---|---|---|---|---|')
    causes = {'before': collections.Counter(), 'after': collections.Counter()}
    frames = {}
    same = {}
    for nm in names:
        b = read(f'{bdir}/{nm}.out')
        if not os.path.exists(f'{adir}/{nm}.out'):
            continue
        a = read(f'{adir}/{nm}.out')
        for fac in sorted(set(b['probe']) | set(a['probe'])):
            if fac == 'outside':
                continue
            pb12 = b['probe12'].get(fac, {}).get('tick')
            pa12 = a['probe12'].get(fac, {}).get('tick')
            pb = b['probe'].get(fac, {}).get('tick')
            pa = a['probe'].get(fac, {}).get('tick')
            if not pb or not pa:
                continue
            f = lambda x, i: ('%d' % x[i] if i < 2 else '%.1f' % x[i]) if x else '-'
            print(f'| {nm} | {fac} | {f(pb12,1)} / {f(pa12,1)} | {f(pb12,2)} / {f(pa12,2)} | {f(pb12,3)} / {f(pa12,3)} | {f(pb,1)} / {f(pa,1)} | {f(pb,3)} / {f(pa,3)} |')
        frames[nm] = (b['over50'], a['over50'], b['minutes'], a['minutes'], b['worst'], a['worst'])
        for tag, r in (('before', b), ('after', a)):
            for s in r['spikes']:
                causes[tag][cause(s[2])] += 1
        tb, ta = f'{bdir}/{nm}.trace', f'{adir}/{nm}.trace'
        if os.path.exists(tb) and os.path.exists(ta):
            same[nm] = (open(tb, 'rb').read() == open(ta, 'rb').read(), os.path.getsize(tb), os.path.getsize(ta))
    print()
    print('## Frames over 50 ms')
    print()
    print('| run | before (a minute) | after (a minute) | worst frame before / after ms |')
    print('|---|---|---|---|')
    sb = sa = mb = ma = 0
    for nm, (ob, oa, nb, na, wb, wa) in frames.items():
        print(f'| {nm} | {ob} ({ob / max(1, nb):.1f}) | {oa} ({oa / max(1, na):.1f}) | {wb:.0f} / {wa:.0f} |')
        sb += ob; sa += oa; mb += nb; ma += na
    print(f'| **all** | {sb} ({sb / max(1, mb):.2f}) | {sa} ({sa / max(1, ma):.2f}) | |')
    print()
    print('## What the frames over 50 ms spent the most time on (the slowest part named in each)')
    print()
    print('| part | before | after |')
    print('|---|---|---|')
    for k in sorted(set(causes['before']) | set(causes['after']), key=lambda k: -causes['before'][k]):
        print(f"| {k} | {causes['before'][k]} | {causes['after'][k]} |")
    print()
    print('## By part, all runs together (12 minutes / 20 minutes): ticks the part ran in, of them over 8 ms, worst ms')
    print()
    for fac in ['crown', 'clockwork', 'brood', 'outside']:
        rows = []
        for part in PARTS + WATCH.get(fac, []):
            acc = {'before': [0, 0, 0.0, 0.0], 'after': [0, 0, 0.0, 0.0]}
            for nm in frames:
                for tag, d in (('before', bdir), ('after', adir)):
                    r = read(f'{d}/{nm}.out')
                    e = r['probe'].get(fac, {}).get(part)
                    if e:
                        acc[tag][0] += e[0]; acc[tag][1] += e[1]; acc[tag][2] = max(acc[tag][2], e[3]); acc[tag][3] += e[4]
            if acc['before'][0] or acc['after'][0]:
                rows.append((part, acc))
        if not rows:
            continue
        print(f'### {fac}')
        print()
        print('| part | ticks | over 8 ms before / after | worst before / after | total s before / after |')
        print('|---|---|---|---|---|')
        for part, acc in rows:
            b, a = acc['before'], acc['after']
            print(f'| {part} | {b[0]} | {b[1]} / {a[1]} | {b[2]:.1f} / {a[2]:.1f} | {b[3] / 1000:.1f} / {a[3] / 1000:.1f} |')
        print()
    print('## The game traces (every unit, building and resource every 5 game seconds), before against after')
    print()
    for nm, (s, lb, la) in same.items():
        print(f"- {nm}: {'the same, byte for byte' if s else 'DIFFERENT'} ({lb} / {la} bytes)")


main()
