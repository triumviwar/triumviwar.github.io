#!/usr/bin/env python3
"""(map-pool-remake, docs/map_pool_remake.md) The computer study of the new maps and the maps whose layout changed: Hard
OPTIMAL v Hard OPTIMAL to 15:00 with tools/qa_match.gd (through qa_matches.run_one). On every map: all nine ordered
pairings (the first faction on spot A, then the same pair swapped: both spots) and three more mirror games (so six
mirror games a map), each with its own seed. On the team maps also a team game a side.
    python3 tools/study/map_pool_study.py run OUT --data DATA [--jobs 2] [--end 900] [--maps a,b]
    python3 tools/study/map_pool_study.py list
    python3 tools/study/map_pool_study.py report DATA      (the table: spot edges, length, halls lost, stuck units)"""
import json
import os
import sys
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm  # noqa: E402

MAPS = ["thornwood_maze", "redrock_canyon", "cornerhold", "baobab_kraal", "glacier_gate", "mangrove_reach",
        "malabar_rains", "kongo_highveld"]
TEAM = {"malabar_rains": 2, "kongo_highveld": 3}
FACS = ["crown", "brood", "clockwork"]
S = qm.SHORT


def queue(maps):
    out = []
    for mi, m in enumerate(maps):
        k = 0
        for a in FACS:
            for b in FACS:
                seed = 29110 + 100 * mi + k
                out.append(("mp_%s_%s%s_a" % (m, S[a], S[b]), m, seed, [(a, "optimal", 0), (b, "optimal", 1)]))
                k += 1
        for f in FACS:
            seed = 29150 + 100 * mi + k
            out.append(("mp_%s_%s%s_b" % (m, S[f], S[f]), m, seed, [(f, "optimal", 1), (f, "optimal", 0)]))
            k += 1
        if m in TEAM:
            n = TEAM[m]
            for r in range(2):
                sl = []
                for i in range(2 * n):
                    sl.append((FACS[(i + r) % 3], "optimal", i // n))
                out.append(("mp_%s_team%d" % (m, r), m, 29190 + 100 * mi + r, sl))
    return out


def report(data):
    rows = {}
    for tag in sorted(os.listdir(data)):
        p = os.path.join(data, tag, "result.json")
        if not os.path.exists(p):
            continue
        r = json.load(open(p))
        m = tag[3:].rsplit("_", 2)[0] if "team" not in tag else tag[3:].rsplit("_", 1)[0]
        rows.setdefault(m, []).append((tag, r))
    return rows


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    arg = lambda k, dflt: sys.argv[sys.argv.index(k) + 1] if k in sys.argv else dflt
    maps = arg("--maps", ",".join(MAPS)).split(",")
    if sys.argv[1] == "list":
        for g in queue(maps):
            print(g)
        sys.exit(0)
    if sys.argv[1] == "report":
        for m, rs in report(sys.argv[2]).items():
            print(m, len(rs))
        sys.exit(0)
    out = os.path.abspath(sys.argv[2])
    data = os.path.abspath(arg("--data", os.path.join(qm.ROOT, "docs/map_pool_remake/data")))
    gl = queue(maps)
    with ThreadPoolExecutor(int(arg("--jobs", "2"))) as ex:
        for t in ex.map(lambda g: qm.run_one(g, out, int(arg("--end", "900")), data), gl):
            print(t, flush=True)
