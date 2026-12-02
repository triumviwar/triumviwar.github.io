#!/usr/bin/env python3
"""THE CROWN'S RESEARCH SPREAD (job crown-research-study, docs/crown_research_study.md). A measuring tool.
The owner (2026-12-02): "Spreading the Crown's research over its other buildings: do a study on this compared to the
other factions as well."
    python3 tools/study/crown_research_study.py mine            when each research lands in the computers' games already
                                                                 on disk (winrate 2026-11-26 + the Rootmaw 1.1 study)
    python3 tools/study/crown_research_study.py run MATCHUP ARM [--jobs 2] [--only i,j]
    python3 tools/study/crown_research_study.py queue [--jobs 2] [--n N]   (every matchup, both arms, game by game)
    python3 tools/study/crown_research_study.py report
MATCHUP: crown_brood | crown_clock | crown_mirror. ARM: default | trade (the match switch `crownres:trade`).
The paired games: Hard OPTIMAL v Hard OPTIMAL to 20:00 on the six parity maps, the seeds and the fixed 15/15 spot split of
tools/study/winrate_rootmaw_11.py (game i: seed 1127001 + i, map PARITY_MAPS[i % 6], spot ((i // 6) + (i % 6)) % 2); both
arms play the SAME games, so each game is a pair. Score as there: income earned + 2 x army at the bell or the defeat (a
beaten side's a quarter), g = log(ours / theirs); led = 10% ahead at the bell. In the mirror the switch is on for BOTH
Crowns (it is a rule of the game, not of one player), so its numbers are the timings, not a side's edge.
Data: docs/crown_research_study/data/<matchup>/<arm>/<tag>/ (result.json, story.txt)."""
import os, sys, json, glob, math, shutil, statistics as st
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm

ROOT = qm.ROOT
MINE_DIRS = ["docs/winrate_2026_11_26/data/*/default/*/result.json",
             "docs/winrate_rootmaw_1_1/data/*/default/*/result.json"]
MATCHUPS = {"crown_brood": ("crown", "brood"), "crown_clock": ("crown", "clockwork"), "crown_mirror": ("crown", "crown")}
ARMS = {"default": [], "trade": ["crownres:trade"], "spread": ["crownres:spread"]}
ARM_NAME = {"default": "today (Armoury)", "trade": "BY TRADE", "spread": "NO ARMOURY RESEARCH"}
# the queue: (matchup, arms, games); the first games of every cell first, so a cut run is still paired and balanced
PLAN = [("crown_brood", ["default", "trade", "spread"], 18), ("crown_clock", ["default", "trade"], 18),
        ("crown_mirror", ["default", "trade"], 12)]
DATA = os.path.join(ROOT, "docs/crown_research_study/data")
OUT = "/tmp/claude-0/crs_out"
END = 1200
CROWN_KEYS = ["bayonet", "matchlock", "pouch", "armour", "flintlock", "charges", "caplock", "quadrant", "charge"]


def fac_of(slot):
    return slot.get("faction") if isinstance(slot, dict) else slot[0]


def mmss(t):
    return "-" if t is None else "%d:%02d" % (int(t) // 60, int(t) % 60)


def med(v):
    v = [x for x in v if x is not None]
    return st.median(v) if v else None


# ------------------------------------------------------------------ mining the old games

def mine():
    """Per faction and research: in how many games it was researched by 20:00, and the median / first-quartile time."""
    seen = {}      # (fac) -> number of player-games
    times = {}     # (fac, key) -> [t]
    end_by = {}
    for pat in MINE_DIRS:
        for f in sorted(glob.glob(os.path.join(ROOT, pat))):
            g = json.load(open(f))
            slots = g["slots"]
            end = min(float(g["end"]), END)
            for p, s in enumerate(slots):
                fac = fac_of(s)
                seen[fac] = seen.get(fac, 0) + 1
                for k, t in g.get("tech_at", {}).items():
                    pp, key = k.split(":", 1)
                    if int(pp) == p and float(t) <= END:
                        times.setdefault((fac, key), []).append(float(t))
    print("Player-games read: " + ", ".join("%s %d" % (f, n) for f, n in sorted(seen.items())))
    for fac in ["crown", "clockwork", "brood"]:
        print("\n## %s\n" % fac)
        print("| research | at | researched by 20:00 | earliest | quarter | median |")
        print("|---|---|---|---|---|---|")
        keys = sorted({k for (f, k) in times if f == fac}, key=lambda k: med(times[(fac, k)]))
        for k in keys:
            v = sorted(times[(fac, k)])
            q = v[len(v) // 4]
            print("| %s | %s | %d of %d (%d%%) | %s | %s | %s |" % (k, at_of(k), len(v), seen[fac], round(100 * len(v) / seen[fac]),
                  mmss(v[0]), mmss(q), mmss(med(v))))


def at_of(key):
    import re
    src = open(os.path.join(ROOT, "scripts/defs.gd")).read()
    m = re.search(r'"%s": \{[^\n]*?"at": "([a-z_]+)"' % key, src)
    return m.group(1) if m else "?"


# ------------------------------------------------------------------ the paired games

def games(n=30):
    out = []
    for i in range(n):
        m = qm.PARITY_MAPS[i % 6]
        spot = ((i // 6) + (i % 6)) % 2
        out.append((i, "g%02d_%s_s%d" % (i, m, spot), m, 1127001 + i, spot))
    return out


def job(mu, arm, g):
    i, tag, m, seed, spot = g
    a, b = MATCHUPS[mu]
    ex = list(ARMS[arm])
    if a == b:
        slots = [(a, "optimal", 0), (b, "optimal", 1)]
        if spot == 1:
            ex.append("spotswap")
    else:
        s1, s2 = ((a, "optimal"), (b, "optimal")) if spot == 0 else ((b, "optimal"), (a, "optimal"))
        slots = [(s1[0], s1[1], 0), (s2[0], s2[1], 1)]
    dd = os.path.join(DATA, mu, arm)
    os.makedirs(dd, exist_ok=True)
    with open(os.path.join(dd, "extra.txt"), "w") as f:
        f.write(" ".join(ARMS[arm]) + "\n")
    r = qm.run_one((tag, m, seed, slots), os.path.join(OUT, mu, arm), END, dd, ex)
    shutil.rmtree(os.path.join(OUT, mu, arm, tag), ignore_errors=True)      # (the disk is small: raw logs go)
    return r


def one(mu, d):
    f = os.path.join(d, "result.json")
    if not os.path.exists(f):
        return None
    g = json.load(open(f))
    tag = os.path.basename(d)
    spot = int(tag[-1])
    a, b = MATCHUPS[mu]
    if a == b:
        si = 1 if spot == 1 else 0
    else:
        si = [k for k, s in enumerate(g["slots"]) if fac_of(s) == "crown"][0]
    oi = 1 - si
    at = {(x["p"], int(round(x["t"] / 60))): x for x in g["minutes"]}
    end, winner, fin = float(g["end"]), int(g["winner"]), g["final"]
    if end > END:
        mm = END // 60
        if (0, mm) in at and (1, mm) in at:
            fin = [at[(0, mm)], at[(1, mm)]]
        end, winner = END, -1
    if not g.get("over", winner >= 0):
        winner = -1
    sc = [x["income"] + 2 * x["army"] for x in fin]
    s_me = sc[si] * (0.25 if winner == oi else 1.0)
    s_op = sc[oi] * (0.25 if winner == si else 1.0)
    gv = math.log(max(1.0, s_me) / max(1.0, s_op))
    if winner >= 0:
        res = "W" if winner == si else "L"
    else:
        res = "w" if sc[si] > 1.1 * sc[oi] else ("l" if sc[oi] > 1.1 * sc[si] else "=")
    tech = {}
    for k, t in g.get("tech_at", {}).items():
        pp, key = k.split(":", 1)
        tech.setdefault(int(pp), {})[key] = float(t)
    r = {"tag": tag, "res": res, "end": end, "g": gv, "tech": tech.get(si, {}), "tech_op": tech.get(oi, {}),
         "crowns": [p for p, s in enumerate(g["slots"]) if fac_of(s) == "crown"], "tech_all": tech}
    for mn in (8, 12, 16):
        for key, k in (("income", "inc"), ("army", "army")):
            x = at.get((si, mn)); y = at.get((oi, mn))
            r["%s%d_me" % (k, mn)] = x.get(key) if x else None
            r["%s%d_op" % (k, mn)] = y.get(key) if y else None
        x = at.get((si, mn))
        r["spent%d_me" % mn] = x.get("spent") if x else None
    return r


def rows(mu, arm):
    out = {}
    for d in sorted(glob.glob(os.path.join(DATA, mu, arm, "g*"))):
        x = one(mu, d)
        if x:
            out[x["tag"]] = x
    return out


def tstat(v):
    if len(v) < 2:
        return 0.0
    sd = st.stdev(v)
    return (sum(v) / len(v)) / (sd / math.sqrt(len(v))) if sd > 0 else 0.0


def mean(v):
    v = [x for x in v if x is not None]
    return sum(v) / len(v) if v else None


def fmt(v, p=0):
    return "-" if v is None else ("{:,.%df}" % p).format(v)


def report():
    names = {"crown_brood": "Crown v Brood", "crown_clock": "Crown v Clockwork", "crown_mirror": "Crown mirror (both Crowns under the same rule)"}
    for mu in MATCHUPS:
        R = {a: rows(mu, a) for a in ARMS if os.path.isdir(os.path.join(DATA, mu, a))}
        R = {a: r for a, r in R.items() if r}
        if not R:
            continue
        common = set.intersection(*[set(r) for r in R.values()])
        print("\n## %s (%d paired games)\n" % (names[mu], len(common)))
        if mu != "crown_mirror":
            print("| layout | Crown won | Crown led | even | other led | other won | Crown won or led | other won or led | mean g |")
            print("|---|---|---|---|---|---|---|---|---|")
            for a, rr in R.items():
                xs = [rr[t] for t in common]
                c = {k: sum(1 for x in xs if x["res"] == k) for k in "Ww=lL"}
                print("| %s | %d | %d | %d | %d | %d | %d | %d | %+.2f |" % (ARM_NAME[a], c["W"], c["w"], c["="], c["l"], c["L"],
                      c["W"] + c["w"], c["L"] + c["l"], mean([x["g"] for x in xs]) or 0.0))
            for arm in R:
                if arm != "default" and "default" in R:
                    ds = [R[arm][t]["g"] - R["default"][t]["g"] for t in common]
                    print("\nPaired: %s minus today, mean g %+.2f (t %.1f), better for the Crown in %d, worse in %d." % (
                        ARM_NAME[arm], mean(ds), tstat(ds), sum(1 for d in ds if d > 0.05), sum(1 for d in ds if d < -0.05)))
            print("\nIncome earned and army, Crown / other:\n")
            print("| layout | income 8:00 | 12:00 | 16:00 | army 8:00 | 12:00 | 16:00 |")
            print("|---|---|---|---|---|---|---|")
            for a, rr in R.items():
                xs = [rr[t] for t in common]
                c = lambda k: "%s / %s" % (fmt(mean([x[k + "_me"] for x in xs])), fmt(mean([x[k + "_op"] for x in xs])))
                print("| %s | %s | %s | %s | %s | %s | %s |" % (ARM_NAME[a], c("inc8"), c("inc12"), c("inc16"), c("army8"), c("army12"), c("army16")))
        else:
            print("| layout | decided by 20:00 | mean game end |")
            print("|---|---|---|")
            for a, rr in R.items():
                xs = [rr[t] for t in common]
                print("| %s | %d | %s |" % (ARM_NAME[a], sum(1 for x in xs if x["res"] in "WL"), mmss(mean([x["end"] for x in xs]))))
        print("\nWhen the Crown's research landed (median of the games it landed in by 20:00, and in how many):\n")
        print("| research | " + " | ".join(ARM_NAME[a] for a in R) + " |")
        print("|---|" + "---|" * len(R))
        for k in CROWN_KEYS:
            cells = []
            for a, rr in R.items():
                v = []
                n = 0
                for t in common:
                    x = rr[t]
                    for p in x["crowns"]:
                        n += 1
                        if k in x["tech_all"].get(p, {}):
                            v.append(x["tech_all"][p][k])
                cells.append("%s (%d of %d)" % (mmss(med(v)), len(v), n))
            print("| %s | %s |" % (k, " | ".join(cells)))


def main():
    a = sys.argv[1:]
    if not a or a[0] == "mine":
        mine()
        return
    if a[0] == "report":
        report()
        return
    jobs = int(a[a.index("--jobs") + 1]) if "--jobs" in a else 2
    n = int(a[a.index("--n") + 1]) if "--n" in a else 30
    if a[0] == "run":
        mu, arm = a[1], a[2]
        gl = games(n)
        if "--only" in a:
            only = {int(x) for x in a[a.index("--only") + 1].split(",")}
            gl = [g for g in gl if g[0] in only]
        with ThreadPoolExecutor(jobs) as ex:
            for r in ex.map(lambda g: job(mu, arm, g), gl):
                print(r, flush=True)
    elif a[0] == "queue":
        q = []
        for i in range(max(p[2] for p in PLAN)):
            for mu, arms, nn in PLAN:
                if i < nn:
                    for arm in arms:
                        q.append((mu, arm, games(nn)[i]))
        q = [x for x in q if not os.path.exists(os.path.join(DATA, x[0], x[1], x[2][1], "result.json"))]
        print("%d games to play" % len(q), flush=True)
        with ThreadPoolExecutor(jobs) as ex:
            for r in ex.map(lambda x: job(*x), q):
                print(r, flush=True)

if __name__ == "__main__":
    main()
