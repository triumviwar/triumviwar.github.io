#!/usr/bin/env python3
"""CROWN FIELD FIXES (job crown-field-fixes, docs/crown_field_fixes.md). A measuring tool: it changes no rule.
Hard Crown v Hard Brood (and a check v the Clockwork) to END, the same games for every arm; tools/cff_watch.gd (in
tools/qa_match.gd) counts frozen firearm men and where the Crown's guns die.
    python3 tools/study/crown_field_fixes.py run ARM [--jobs 2] [--end 900] [--only cb|ck] [--n 10] [--root FROZEN_COPY]
    python3 tools/study/crown_field_fixes.py report [ARM ...]
ARM: off (every fix off) | on (the default code)
Data: docs/crown_field_fixes/data/<arm>/<tag>/ (result.json, story.txt)."""
import os, sys, json, glob, shutil, statistics as st
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm

ARMS = {"base": [], "base2": [], "fin": [], "finp": ["cffphase:off"], "off": ["cffgate:off"], "on": []}
DATA = os.path.join(qm.ROOT, "docs/crown_field_fixes/data")
OUT = "/home/claude/runs/cff"
MAPS = ["frostfang", "greenhold", "dune_sea", "frostfang", "ashford_crossing", "hollowfen", "frostfang", "cinder_steps"]
PLANS = {"cb": [("siege", "spitter"), ("optimal", "optimal")], "ck": [("optimal", "optimal")]}
FOE = {"cb": "brood", "ck": "clockwork"}


def queue(n=10, only=""):
    out = []
    for i in range(n):
        for key in ("cb", "ck"):
            if only and key != only:
                continue
            if key == "ck" and i % 2 == 1:
                continue        # (the Clockwork check: half as many)
            m = MAPS[i % len(MAPS)]
            pc, pf = PLANS[key][i % len(PLANS[key])]
            spot = (i // 2) % 2
            a, b = ("crown", pc), (FOE[key], pf)
            s1, s2 = (a, b) if spot == 0 else (b, a)
            tag = "%s_g%02d_%s_%s_s%d" % (key, i, m, pc, spot)
            out.append((tag, m, 3011001 + i, [(s1[0], s1[1], 0), (s2[0], s2[1], 1)]))
    return out


def one(g, arm, end):
    data = os.path.join(DATA, arm)
    out = os.path.join(OUT, arm)
    r = qm.run_one(g, out, end, data)
    shutil.rmtree(os.path.join(out, g[0]), ignore_errors=True)     # (the raw output is big: the disk is small)
    return r


def run(arm, jobs=2, end=900, only="", n=10, root=""):
    qm.EXTRA = ARMS[arm]
    if root:
        qm.RUN_ROOT = root      # (a frozen copy: the code may change meanwhile)
    with ThreadPoolExecutor(jobs) as ex:
        for r in ex.map(lambda g: one(g, arm, end), queue(n, only)):
            print(r, flush=True)


def crown_slot(tag):
    return 0 if tag.endswith("_s0") else 1


def score(side):
    return float(side.get("income", side.get("earned", 0)) or 0) + 2.0 * float(side.get("army", 0) or 0)


def outcome(tag, r):
    c = crown_slot(tag)
    if r.get("over") and r.get("winner", -1) >= 0:
        return "won" if r["winner"] == c else "lost"
    fin = r.get("final", [])
    if len(fin) < 2:
        return "?"
    a, b = score(fin[c]), score(fin[1 - c])
    return "led" if a > b * 1.1 else ("behind" if b > a * 1.1 else "even")


def summ(arm, key):
    rows = []
    for f in sorted(glob.glob(os.path.join(DATA, arm, key + "_*", "result.json"))):
        tag = os.path.basename(os.path.dirname(f))
        r = json.load(open(f))
        c = crown_slot(tag)
        cf = r.get("cff", {})
        gl = [x for x in cf.get("guns_lost", []) if x["team"] == c]
        home = [x for x in gl if not x["in_push"]]
        bad = [x for x in home if x["ramp"] or x["gate_d"] < 2.5 or (x["wall_d"] < 3.0 and x["foes"] > 0)]
        fin = r.get("final", [{}, {}])
        rows.append({"tag": tag, "out": outcome(tag, r), "guns_lost": len(gl), "home_lost": len(home), "gate_lost": len(bad),
                     "frozen": len([x for x in cf.get("frozen", []) if x["team"] == c]),
                     "frozen_s": float(cf.get("frozen_s", {}).get(str(c), 0)),
                     "score": score(fin[c]) - score(fin[1 - c]) if len(fin) > 1 else 0})
    return rows


def report(arms):
    for key in ("cb", "ck"):
        print("== %s" % key)
        for arm in arms:
            rows = summ(arm, key)
            if not rows:
                continue
            o = {}
            for x in rows:
                o[x["out"]] = o.get(x["out"], 0) + 1
            print("%-4s games %2d  %s  guns lost %d (at home %d, in the gate/ramp/at the wall %d)  frozen men %d (%d s)  score %+.0f"
                  % (arm, len(rows), o, sum(x["guns_lost"] for x in rows), sum(x["home_lost"] for x in rows),
                     sum(x["gate_lost"] for x in rows), sum(x["frozen"] for x in rows), sum(x["frozen_s"] for x in rows),
                     st.mean(x["score"] for x in rows)))
        if len(arms) == 2:
            a = {x["tag"]: x for x in summ(arms[0], key)}
            b = {x["tag"]: x for x in summ(arms[1], key)}
            ds = [b[t]["score"] - a[t]["score"] for t in a if t in b]
            if len(ds) > 1:
                m, sd = st.mean(ds), st.stdev(ds)
                print("paired %s - %s: %+.0f (t %.2f, %d games, %d better / %d worse)" % (arms[1], arms[0], m,
                      m / (sd / len(ds) ** 0.5) if sd > 0 else 0, len(ds), sum(1 for d in ds if d > 0), sum(1 for d in ds if d < 0)))


if __name__ == "__main__":
    a = sys.argv[1:]
    def opt(k, d):
        return type(d)(a[a.index(k) + 1]) if k in a else d
    if a[0] == "run":
        run(a[1], opt("--jobs", 2), opt("--end", 900), opt("--only", ""), opt("--n", 10), opt("--root", ""))
    elif a[0] == "report":
        report([x for x in a[1:] if not x.startswith("--")] or ["off", "on"])
    elif a[0] == "list":
        for g in queue(opt("--n", 10)):
            print(g)
