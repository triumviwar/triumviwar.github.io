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


def _lead(r):
    """the side ahead: the winner, else the one 10% ahead by income + 2 x army at the bell (the tournaments' lead
    rule), else -1 (even)"""
    if r.get("over") and r.get("winner_side", -1) >= 0:
        return r["winner_side"], True
    side_of = {i: s[2] for i, s in enumerate(r["slots"])}
    tot = {0: 0.0, 1: 0.0}
    for f in r["final"]:
        tot[side_of[f["p"]]] += f["income"] + 2 * f["army"]
    if tot[0] > 1.1 * tot[1]:
        return 0, False
    if tot[1] > 1.1 * tot[0]:
        return 1, False
    return -1, False


def report(data):
    """one row a map: games, decided, spot A (side 0) won / led, spot B won / led, even, minutes, halls lost a
    player, stuck units a game; then the games"""
    by = {}
    for tag in sorted(os.listdir(data)):
        p = os.path.join(data, tag, "result.json")
        if not os.path.exists(p):
            continue
        r = json.load(open(p))
        by.setdefault(r["map"], []).append((tag, r))
    lines = ["| map | games | decided | spot A won / led | spot B won / led | even | mean end (min) | halls lost a player | stuck units a game |",
             "|---|---|---|---|---|---|---|---|---|"]
    games = []
    for m in MAPS:
        rs = by.get(m, [])
        if not rs:
            continue
        cnt = {"aw": 0, "al": 0, "bw": 0, "bl": 0, "ev": 0, "dec": 0}
        ends, halls, stuck = [], [], []
        for tag, r in rs:
            side, won = _lead(r)
            if won:
                cnt["dec"] += 1
            cnt["ev" if side < 0 else ("a" if side == 0 else "b") + ("w" if won else "l")] += 1
            end = r["minutes"][-1]["t"] if r.get("minutes") else r["end"]
            ends.append(end / 60.0)
            peak = {}
            for row in r.get("minutes", []):
                peak[row["p"]] = max(peak.get(row["p"], 0), row["halls"])
            for f in r["final"]:
                halls.append(max(0, peak.get(f["p"], f["halls"]) - f["halls"]))
            st = [e for e in r.get("events", []) if e.get("ev") == "stuck"]
            stuck.append(len(st))
            facs = "/".join(s[0] for s in r["slots"])
            games.append("| %s | %s | %s | %s | %.1f | %d |" % (tag, facs, "decided" if won else "at the bell",
                         {0: "spot A", 1: "spot B", -1: "even"}[side], end / 60.0, len(st)))
        lines.append("| %s | %d | %d | %d / %d | %d / %d | %d | %.1f | %.2f | %.1f |" % (
            m, len(rs), cnt["dec"], cnt["aw"], cnt["al"], cnt["bw"], cnt["bl"], cnt["ev"], sum(ends) / len(ends),
            sum(halls) / max(1, len(halls)), sum(stuck) / len(stuck)))
    return "\n".join(lines) + "\n\n| game | factions (slot order) | how | ahead | end (min) | stuck |\n|---|---|---|---|---|---|\n" + "\n".join(games)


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
        print(report(sys.argv[2]))
        sys.exit(0)
    out = os.path.abspath(sys.argv[2])
    data = os.path.abspath(arg("--data", os.path.join(qm.ROOT, "docs/map_pool_remake/data")))
    gl = queue(maps)
    with ThreadPoolExecutor(int(arg("--jobs", "2"))) as ex:
        for t in ex.map(lambda g: qm.run_one(g, out, int(arg("--end", "900")), data), gl):
            print(t, flush=True)
