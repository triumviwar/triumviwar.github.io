#!/usr/bin/env python3
"""AI FLOAT POSTS (job ai-float-posts, docs/ai_float_posts.md). A measuring tool: it changes no rule.
Hard OPTIMAL v Hard OPTIMAL on the six parity maps, every pairing incl. the mirrors, the qa-matches parity games (seeds and
tags of tools/study/qa_matches.py: round 0 and round 1 swap the sides, so each cross pairing plays each start spot once a
map and the spots split evenly), the same games with and without the new rules:
    python3 tools/study/ai_float_posts.py run ARM [--jobs 2] [--end 900] [--only TAG,TAG] [--pairs crbr,crcw] [--maps a,b]
    python3 tools/study/ai_float_posts.py table ARM ARM [ARM ...]
ARM: "old" (float:off posts:off), "new" (both on), "float" (float on, posts:off), "posts" (posts on, float:off).
Data: docs/ai_float_posts/data/<arm>/<tag>/result.json (+ story.txt)."""
import os, sys, json, glob, math, statistics as st
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm
import shutil

qm.KEEP_GREP = "float"      # (the match log's spend-rule lines kept as DATA/<tag>/planlog.txt)

ROOT = qm.ROOT
DATA = os.path.join(ROOT, "docs/ai_float_posts/data")
OUT = "/home/claude/work/afp_out"
ARMS = {"old": ["float:off", "posts:off"], "new": [], "float": ["posts:off"], "posts": ["float:off"],
        "pold": ["float:off", "posts:off"], "pnew": [],
        "sire": [], "sireoff": ["wkbsire:off"]}      # (sire / sireoff: the nest cure on all the time, the owner 2026-12-03)      # (pold / pnew: the plan games, `--set plans`)
FAC = {"cr": "crown", "br": "brood", "cw": "clockwork"}


# (the owner's tournament game, 2026-12-03: written plans, not OPTIMAL) a plan matchup on each map, both spots:
# `--set plans`
PLAN_SETS = [("pl1", ("brood", "spitter"), ("clockwork", "owls")), ("pl2", ("clockwork", "springer"), ("crown", "optimal")),
             ("pl3", ("crown", "siege"), ("brood", "optimal"))]


def plan_games(maps):
    out = []
    for mi, m in enumerate(qm.PARITY_MAPS):
        if maps and m not in maps:
            continue
        for pi, (name, a, b) in enumerate(PLAN_SETS):
            for r in (0, 1):
                s1, s2 = (b, a) if r else (a, b)
                out.append(("%s_%s_r%d" % (name, m, r), m, 8800 + 10 * mi + 2 * pi + r, [(s1[0], s1[1], 0), (s2[0], s2[1], 1)]))
    return out


def games(pairs=None, maps=None, gset=""):
    if gset == "plans":
        return plan_games(maps)
    out = []
    for g in qm.parity():
        pr = g[0].split("_")[-2]
        if pairs and pr not in pairs:
            continue
        if maps and g[1] not in maps:
            continue
        out.append(g)
    return out


def run(arm, jobs, end, only, pairs, maps, gset=""):
    q = games(pairs, maps, gset)
    if only:
        q = [g for g in q if g[0] in only]
    data = os.path.join(DATA, arm)
    out = os.path.join(OUT, arm)
    with ThreadPoolExecutor(jobs) as ex:
        def one(g):
            r = qm.run_one(g, out, end, data, ARMS[arm])
            shutil.rmtree(os.path.join(out, g[0]), ignore_errors=True)      # (the big match logs: not kept)
            return r
        for r in ex.map(one, q):
            print(arm, r, flush=True)


def load(arm):
    res = {}
    for f in glob.glob(os.path.join(DATA, arm, "*", "result.json")):
        res[os.path.basename(os.path.dirname(f))] = json.load(open(f))
    return res


def side_rows(tag, r):
    """per side: faction, pair, the float counter, post changes, income, army at the end, outcome"""
    out = []
    n = len(r["slots"])
    fin = {s["p"]: s for s in r["final"]}
    for p in range(n):
        fac = r["slots"][p][0]
        foe = r["slots"][1 - p][0]
        mins = [m for m in r["minutes"] if m["p"] == p]
        def at(t, k):
            v = [m[k] for m in mins if m["t"] <= t]
            return v[-1] if v else 0
        won = r["over"] and r["winner_side"] == r["slots"][p][2] if r.get("winner_side", -1) >= 0 else False
        lost = r["over"] and r.get("winner_side", -1) >= 0 and r["winner_side"] != r["slots"][p][2]
        fl = r.get("float", [{}] * n)[p]
        po = r.get("posts", [{}] * n)[p]
        out.append({"tag": tag, "p": p, "fac": fac, "foe": foe, "s500": fl.get("s500", 0), "s1000": fl.get("s1000", 0), "s1000nc": fl.get("s1000nc", 0),
                    "slvl": fl.get("slvl", 0), "peak": fl.get("peak", 0), "posts": po.get("all", 0), "posts_d": po,
                    "inc8": at(480, "income"), "inc12": at(720, "income"), "inc_end": fin[p]["income"] if p in fin else 0,
                    "army8": at(480, "army"), "army12": at(720, "army"), "army_end": fin[p]["army"] if p in fin else 0,
                    "won": won, "lost": lost, "end": r["end"], "fa": r.get("float_ai", [{}] * n)[p]})
    return out


def lead_score(rows, tag):
    """won 1, lost -1, else the end's army+income edge sign (the qa studies' 'led')"""
    a, b = rows
    if a["won"]:
        return 1
    if a["lost"]:
        return -1
    va = a["army_end"] + a["inc_end"] * 0.25
    vb = b["army_end"] + b["inc_end"] * 0.25
    return 0.5 if va > vb * 1.1 else (-0.5 if vb > va * 1.1 else 0)


def table(arms):
    data = {a: load(a) for a in arms}
    tags = sorted(set.intersection(*[set(d) for d in data.values()]))
    print("paired games:", len(tags))
    by = {}
    for a in arms:
        for t in tags:
            for s in side_rows(t, data[a][t]):
                key = (s["fac"], s["foe"])
                by.setdefault((a, key), []).append(s)
    keys = sorted(set(k for (_, k) in by))
    def m(xs):
        return st.mean(xs) if xs else float("nan")
    print("\n## By faction and foe: seconds bank>1000 / bank>level / peak / post changes / income 8:00 12:00 / army 12:00 / end")
    for k in keys:
        line = "%-9s v %-9s" % k
        for a in arms:
            rs = by.get((a, k), [])
            line += " | %s n%d f1k %4.0f flv %4.0f pk %5.0f po %4.1f in8 %5.0f in12 %6.0f ar12 %5.0f won %d lost %d" % (
                a, len(rs), m([x["s1000"] for x in rs]), m([x["slvl"] for x in rs]), m([x["peak"] for x in rs]),
                m([x["posts"] for x in rs]), m([x["inc8"] for x in rs]), m([x["inc12"] for x in rs]), m([x["army12"] for x in rs]),
                sum(x["won"] for x in rs), sum(x["lost"] for x in rs))
        print(line)
    print("\n## By faction (all foes)")
    for f in ["crown", "clockwork", "brood"]:
        line = "%-9s" % f
        for a in arms:
            rs = [x for (aa, k), v in by.items() if aa == a and k[0] == f for x in v]
            line += " | %s n%d f1k %4.0f nc %4.0f flv %4.0f pk %5.0f po %4.1f in12 %6.0f ar12 %5.0f" % (
                a, len(rs), m([x["s1000"] for x in rs]), m([x["s1000nc"] for x in rs]), m([x["slvl"] for x in rs]), m([x["peak"] for x in rs]),
                m([x["posts"] for x in rs]), m([x["inc12"] for x in rs]), m([x["army12"] for x in rs]))
        print(line)
    if len(arms) == 2:
        a0, a1 = arms
        print("\n## Paired outcome change (side 0's view of each cross game; mirrors: spot A's view): won 1 / led .5 / even 0")
        pkey = lambda t: t.split("_")[0] if t.startswith("pl") else t.split("_")[-2]
        firsts = {n: a[0] for (n, a, b) in PLAN_SETS}
        firsts.update({p: FAC[p[:2]] for p in ["crbr", "crcw", "brcw", "crcr", "brbr", "cwcw"]})
        for pr in sorted(set(pkey(t) for t in tags)):
            d = []
            for t in [t for t in tags if pkey(t) == pr]:
                s0 = lead_score(side_rows(t, data[a0][t]), t)
                s1 = lead_score(side_rows(t, data[a1][t]), t)
                # (the pairing's first faction's view)
                r0 = data[a0][t]
                first = firsts[pr]
                flip = r0["slots"][0][0] != first if r0["slots"][0][0] != r0["slots"][1][0] else False
                d.append((-1 if flip else 1) * (s1 - s0))
            mean = m(d)
            sd = st.stdev(d) if len(d) > 1 else 0.0
            tt = mean / (sd / math.sqrt(len(d))) if sd > 0 else 0.0
            print("%s (%s's view): %d games, mean change %+.2f (t %.1f), better %d worse %d" % (pr, firsts[pr], len(d), mean, tt,
                  sum(1 for x in d if x > 0), sum(1 for x in d if x < 0)))
        print("\n## Post changes by key (sum over games)")
        for a in arms:
            tot = {}
            for t in tags:
                for s in side_rows(t, data[a][t]):
                    for k, v in s["posts_d"].items():
                        if isinstance(v, list):
                            tot.setdefault((s["fac"], k), [0, 0])
                            tot[(s["fac"], k)][0] += v[0]
                            tot[(s["fac"], k)][1] += v[1]
            print(a, {"%s/%s" % k: v for k, v in sorted(tot.items())})
        print("\n## What the spend rule did (new arm): acts, units, producers, supply, first act")
        for f in ["crown", "clockwork", "brood"]:
            rs = [s for t in tags for s in side_rows(t, data[a1][t]) if s["fac"] == f]
            print(f, "units %.1f producers %.2f supply %.2f first %s" % (m([s["fa"].get("units", 0) for s in rs]),
                  m([s["fa"].get("built", 0) for s in rs]), m([s["fa"].get("supply", 0) for s in rs]),
                  sorted(s["fa"].get("first", -1) for s in rs)[:6]))


if __name__ == "__main__":
    a = sys.argv[1:]
    def opt(name, d=None):
        if name in a:
            return a[a.index(name) + 1]
        return d
    if a[0] == "run":
        run(a[1], int(opt("--jobs", "2")), int(opt("--end", "900")), (opt("--only", "") or "").split(",") if opt("--only") else None,
            opt("--pairs", "").split(",") if opt("--pairs") else None, opt("--maps", "").split(",") if opt("--maps") else None,
            opt("--set", ""))
    elif a[0] == "table":
        table(a[1:])
