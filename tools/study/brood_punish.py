#!/usr/bin/env python3
"""BROOD PUNISH (job brood-punish, docs/brood_punish.md). A measuring tool: Hard OPTIMAL v Hard OPTIMAL to 15:00, the Brood
against the Clockwork (both spots), the Crown and itself, every game played twice: arm `on` (main with the job) and arm
`off` (the match switch bp:off: bpunish and bpair off). Same seeds, maps and spots in both arms.
    python3 tools/study/brood_punish.py run ARM [--jobs 2] [--first N]
    python3 tools/study/brood_punish.py table
Data: docs/brood_punish/data/<arm>/<tag>/ (result.json, story.txt).
Score = income earned + 2 x army at the bell or the defeat (a beaten side's counted a quarter); the Brood's g = log(its
score / the other's); led = 10% ahead. In the mirror "the Brood" is player 0 (spot A on spot 0, B on spot 1)."""
import os, sys, json, math, statistics as st
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm

DATA = os.path.join(qm.ROOT, "docs/brood_punish/data")
ARMS = {"on": [], "off": ["bp:off"], "off_b": ["bp:off"], "on_b": [], "on_m": [], "on_mb": []}     # (off_b: the same games off again, for the noise)
OLD = {"on_v1": [], "on_v2": [], "on_v3": [], "on_v3b": []}     # (earlier builds, data kept: v1 hunted the head of a push; v2 groups up to 600 / 22 Raptors; v3 (twice) still sent squads at the van of a push at ~8:00)
END = 900
CELL = ""           # (run ... --cell br: only that cell's games)
CELLS = [("clockwork", 8), ("crown", 4), ("brood", 4)]


def games():
    out = []
    i = 0
    for foe, k in CELLS:
        for j in range(k):
            m = qm.PARITY_MAPS[(i // 2) % 6]
            spot = j % 2
            seed = 1203001 + i
            me, op = ("brood", "optimal"), (foe, "optimal")
            s1, s2 = (me, op) if spot == 0 else (op, me)
            out.append(("g%02d_br_%s_%s_s%d" % (i, qm.SHORT[foe], m, spot), m, seed, [(s1[0], s1[1], 0), (s2[0], s2[1], 1)]))
            i += 1
    return out


def one(d):
    f = os.path.join(d, "result.json")
    if not os.path.exists(f):
        return None
    g = json.load(open(f))
    tag = os.path.basename(d)
    spot = int(tag[-1])
    si = 0 if spot == 0 else 1
    oi = 1 - si
    fin, winner = g["final"], g["winner"]
    sc = [x["income"] + 2 * x["army"] for x in fin]
    a = sc[si] * (0.25 if winner == oi else 1.0)
    b = sc[oi] * (0.25 if winner == si else 1.0)
    if winner >= 0:
        res = "W" if winner == si else "L"
    else:
        res = "w" if sc[si] > 1.1 * sc[oi] else ("l" if sc[oi] > 1.1 * sc[si] else "=")
    sc_ = g.get("scouting", {}).get(str(si), {})
    pun = sc_.get("punish", {}).get("n", {})
    deny = sc_.get("deny", {}).get("n", {})
    return {"tag": tag, "g": math.log(max(1.0, a) / max(1.0, b)), "res": res, "end": g["end"],
            "hunts": pun.get("sent", 0), "won": pun.get("won", 0), "killed": pun.get("killed", 0), "lost": pun.get("lost", 0),
            "fathers": deny.get("fathers_sent", 0), "deny_kills": deny.get("killed", 0)}


def run(arm, jobs=2, first=0):
    qm.EXTRA = ARMS[arm]
    out = "/tmp/brood_punish_run/" + arm
    data = os.path.join(DATA, arm)
    gl = games()[: first or None]
    if CELL:
        gl = [g for g in gl if g[0].split("_")[2] == CELL]
    with ThreadPoolExecutor(jobs) as ex:
        for r in ex.map(lambda g: qm.run_one(g, out, END, data), gl):
            print(r, flush=True)


def table(on="on"):
    rows = {}
    for arm in ("off", on):  # (compare off with off_b for the noise: table off_b)
        for g in games():
            r = one(os.path.join(DATA, arm, g[0]))
            if r:
                rows.setdefault(g[0], {})[arm] = r
    print("| game | off | on | g off | g on | hunts (won) | fathers sent | deny kills |")
    print("|---|---|---|---|---|---|---|---|")
    diffs = {}
    for tag in sorted(rows):
        x = rows[tag]
        if on not in x or "off" not in x:
            continue
        o, n = x["off"], x[on]
        print("| %s | %s | %s | %+.2f | %+.2f | %d (%d) | %d | %d / %d |" % (tag, o["res"], n["res"], o["g"], n["g"], n["hunts"], n["won"],
              n["fathers"], o["deny_kills"], n["deny_kills"]))
        diffs.setdefault(tag.split("_")[2], []).append(n["g"] - o["g"])
    print()
    print("| v | games | mean g on - off | better / worse | won or led off | on |")
    print("|---|---|---|---|---|---|")
    for foe, ds in diffs.items():
        tags = [t for t in rows if t.split("_")[2] == foe and on in rows[t] and "off" in rows[t]]
        wl = lambda arm: sum(1 for t in tags if rows[t][arm]["res"] in ("W", "w"))
        sd = st.stdev(ds) if len(ds) > 1 else 0.0
        t = (st.mean(ds) / (sd / math.sqrt(len(ds)))) if sd > 0 else 0.0
        print("| %s | %d | %+.2f (t %.1f) | %d / %d | %d | %d |" % (foe, len(ds), st.mean(ds), t, sum(1 for d in ds if d > 0.05),
              sum(1 for d in ds if d < -0.05), wl("off"), wl(on)))


if __name__ == "__main__":
    if sys.argv[1] == "run":
        jobs = int(sys.argv[sys.argv.index("--jobs") + 1]) if "--jobs" in sys.argv else 2
        first = int(sys.argv[sys.argv.index("--first") + 1]) if "--first" in sys.argv else 0
        CELL = sys.argv[sys.argv.index("--cell") + 1] if "--cell" in sys.argv else ""
        run(sys.argv[2], jobs, first)
    elif sys.argv[1] == "table":
        table(sys.argv[2] if len(sys.argv) > 2 else "on")
    elif sys.argv[1] == "list":
        for g in games():
            print(g)
