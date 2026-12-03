#!/usr/bin/env python3
"""AI STRAYS, the measure (job ai-strays, docs/ai_strays.md). A measuring tool: it changes no rule.
Hard OPTIMAL v Hard OPTIMAL to 20:00 (a defeat ends it sooner) on the six parity maps (qa_matches.PARITY_MAPS), every
pairing of the three factions (the three cross pairings and the three mirrors), the start spots split evenly:
    pairing p, map i: seed 1203001 + 10 * p + i; a cross pairing puts its first faction on spot A on maps 0, 2, 4 and on
    spot B on maps 1, 3, 5 (so each faction plays each spot three times a pairing); a mirror is spot A v spot B.
Arms: "base" (the old behaviour, `strays:off`) and "on" (the unit manager and the territory map), the same seeds: paired.
Every game writes result.json with "strays" (tools/stray_watch.gd: the stray detector).
    python3 tools/study/ai_strays.py list
    python3 tools/study/ai_strays.py run ARM [--jobs 2] [--end 1200] [--only PAIR] [--rounds 1] [--root FROZEN_COPY]
    python3 tools/study/ai_strays.py report [ARM ...]      (markdown: strays per side-game by kind and source, outcomes)
    python3 tools/study/ai_strays.py pair                  (base v on, paired: strays and outcomes)
Data: docs/ai_strays/data/<arm>/<tag>/result.json (the run's raw output is deleted: the disk is small)."""
import os, sys, json, math, shutil, subprocess, statistics as st
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm

MAPS = qm.PARITY_MAPS
DATA = os.path.join(qm.ROOT, "docs/ai_strays/data")
OUT = os.environ.get("STRAYS_OUT", "/tmp/ai_strays_runs")
PAIRS = [("crown", "brood"), ("crown", "clockwork"), ("brood", "clockwork"),
         ("crown", "crown"), ("brood", "brood"), ("clockwork", "clockwork")]
SH = {"crown": "cr", "brood": "br", "clockwork": "cw"}
ARMS = {"base": ["strays:off"], "on": []}      # (the base arm is main's behaviour: until the manager exists the switch changes nothing)
KINDS = ["idle_open", "lone_far", "ignored", "intruder", "waiting", "idle_worker"]
# (the unit manager's lists, scripts/ai_units.gd: parts whose orders send units far / leave them standing far ON PURPOSE)
FAR_PARTS = ["army/wave", "army/harass", "army/finish", "army/hunt", "raid", "scout", "crown_hold", "crown/siege",
             "crown/mirror", "crown/harass", "cw/push", "cw/raid", "cw/bta", "cw/btc", "cw/harass", "cw/hunt", "brood/wave",
             "brood/finish", "brood/hitback", "brood/vcw_raid", "brood/scout", "brood/hunt", "transition", "units/answer"]
POST_PARTS = ["scout", "crown_hold", "brood/scout", "brood/pickets", "army/screen", "army/r5"]


def _in(src, parts):
    return any(src == p or src.startswith(p + "/") for p in parts)


def orphan(row):
    """The strays no part owns on purpose: standing out in the open (not a post), far on a small job (not a far errand),
    standing by an enemy without fighting, an intruder left alone. Unit-seconds a side-game."""
    s = row["src"]
    o = sum(v for k, v in s.get("idle_open", {}).items() if not _in(k, POST_PARTS))
    o += sum(v for k, v in s.get("lone_far", {}).items() if not _in(k, FAR_PARTS))
    return o + row["secs"]["ignored"] + row["secs"]["intruder"]
CUT = 1200


def queue(only="", rounds=1):
    out = []
    for r in range(rounds):
        for p, (a, b) in enumerate(PAIRS):
            pk = SH[a] + SH[b]
            if only and pk != only:
                continue
            for i, m in enumerate(MAPS):
                seed = 1203001 + 100 * r + 10 * p + i
                flip = (i % 2 == 1) and a != b
                s0, s1 = ((b, 0), (a, 1)) if flip else ((a, 0), (b, 1))
                tag = "%s_r%d_%d_%s_%s" % (pk, r, i, m, "B" if flip else "A")
                out.append((tag, m, seed, [(s0[0], "optimal", 0), (s1[0], "optimal", 1)]))
    return out


def run(arm, jobs, end, only, rounds):
    data = os.path.join(DATA, arm)
    os.makedirs(data, exist_ok=True)
    q = queue(only, rounds)

    def one(g):
        r = qm.run_one(g, os.path.join(OUT, arm), end, data, ARMS[arm])
        shutil.rmtree(os.path.join(OUT, arm, g[0]), ignore_errors=True)
        print(r, flush=True)

    with ThreadPoolExecutor(jobs) as ex:
        list(ex.map(one, q))


def load(arm):
    out = {}
    d = os.path.join(DATA, arm)
    if not os.path.isdir(d):
        return out
    for tag in sorted(os.listdir(d)):
        f = os.path.join(d, tag, "result.json")
        if os.path.exists(f):
            out[tag] = json.load(open(f))
    return out


def outcome(g, p):
    """+1 won, -1 lost, else by the score at the bell (income + 2 x army): w / l / = like the win-rate studies."""
    end, winner = g["end"], g["winner"]
    at = {(x["p"], int(round(x["t"] / 60))): x for x in g["minutes"]}
    fin = sorted(g["final"], key=lambda x: x["p"])
    if end > CUT:
        mm = CUT // 60
        if (0, mm) in at and (1, mm) in at:
            fin = [at[(0, mm)], at[(1, mm)]]
        winner = -1
    sc = [x["income"] + 2 * x["army"] for x in fin]
    o = 1 - p
    if winner >= 0:
        return ("W" if winner == p else "L"), math.log(max(1, sc[p] * (0.25 if winner == o else 1)) / max(1, sc[o] * (0.25 if winner == p else 1)))
    res = "w" if sc[p] > 1.1 * sc[o] else ("l" if sc[o] > 1.1 * sc[p] else "=")
    return res, math.log(max(1, sc[p]) / max(1, sc[o]))


def sides(games):
    """One row a computer side a game: faction, foe, the minutes played, the strays by kind, the sources."""
    rows = []
    for tag, g in games.items():
        sl = g["slots"]
        for p in (0, 1):
            s = g.get("strays", {}).get(str(p))
            if s is None:
                continue
            rows.append({"tag": tag, "p": p, "fac": sl[p][0], "foe": sl[1 - p][0], "mins": max(1.0, min(g["end"], CUT) / 60.0),
                         "secs": s["secs"], "eps": s["eps"], "src": s["src"], "ex": s["examples"], "res": outcome(g, p)})
    return rows


def report(arms):
    for arm in arms:
        rows = sides(load(arm))
        print("\n## Arm %s: %d side-games\n" % (arm, len(rows)))
        print("Unit-seconds of strays a side-game (the mean), by kind and by the side's faction v its foe:\n")
        print("| side | n | " + " | ".join(KINDS) + " |")
        print("|---" * (len(KINDS) + 2) + "|")
        keys = sorted(set((r["fac"], r["foe"]) for r in rows))
        for k in keys:
            rs = [r for r in rows if (r["fac"], r["foe"]) == k]
            print("| %s v %s | %d | " % (k[0], k[1], len(rs)) + " | ".join("%.0f" % st.mean(r["secs"][x] for r in rs) for x in KINDS) + " |")
        print("| ALL | %d | " % len(rows) + " | ".join("%.0f" % st.mean(r["secs"][x] for r in rows) for x in KINDS) + " |")
        print("\nOrphan strays (no part's purpose: idle_open off a post, lone_far off a far errand, ignored, intruder), the mean a side-game: "
              + "; ".join("%s v %s %.0f" % (k[0], k[1], st.mean(orphan(r) for r in rows if (r["fac"], r["foe"]) == k)) for k in keys)
              + "; ALL %.0f" % st.mean(orphan(r) for r in rows))
        print("\nWhich computer part gave the stray its last order (unit-seconds, all games):\n")
        for x in KINDS:
            tot = {}
            for r in rows:
                for s, v in r["src"].get(x, {}).items():
                    tot[s] = tot.get(s, 0) + v
            top = sorted(tot.items(), key=lambda kv: -kv[1])[:8]
            if top:
                print("- %s: " % x + ", ".join("%s %d" % (s, v) for s, v in top))
        print("\nUnit kinds most often stray:\n")
        for x in KINDS:
            kc = {}
            for r in rows:
                for e in r["ex"].get(x, []):
                    kc[e["unit"]] = kc.get(e["unit"], 0) + e["len"]
            top = sorted(kc.items(), key=lambda kv: -kv[1])[:6]
            if top:
                print("- %s: " % x + ", ".join("%s %d" % kv for kv in top))
        res = {}
        for r in rows:
            res.setdefault(r["fac"] + " v " + r["foe"], []).append(r["res"][0])
        print("\nOutcomes (W won, w led at the bell, = even, l trailed, L lost):\n")
        for k in sorted(res):
            print("- %s: %s" % (k, "".join(res[k])))


def examples(arm, kind, n=15):
    rows = sides(load(arm))
    ex = []
    for r in rows:
        for e in r["ex"].get(kind, []):
            ex.append((e["len"], r["tag"], r["fac"], e))
    for l, tag, fac, e in sorted(ex, key=lambda x: -x[0])[:n]:
        print("%s %s %d:%02d %ds %s at %s, last order by %s (%ss before) %s" % (tag, fac, e["t"] // 60, e["t"] % 60, l, e["unit"], e["cell"], e["src"] or "-", e["src_age"], e["x"]))


def pair():
    a, b = load("base"), load("on")
    tags = sorted(set(a) & set(b))
    ra = {(r["tag"], r["p"]): r for r in sides({t: a[t] for t in tags})}
    rb = {(r["tag"], r["p"]): r for r in sides({t: b[t] for t in tags})}
    keys = sorted(set(ra) & set(rb))
    print("%d games, %d side-games paired\n" % (len(tags), len(keys)))
    print("| kind | base mean | on mean | change | sides better / worse |")
    print("|---|---|---|---|---|")
    for x in KINDS:
        va = [ra[k]["secs"][x] for k in keys]
        vb = [rb[k]["secs"][x] for k in keys]
        bet = sum(1 for i in range(len(keys)) if vb[i] < va[i])
        wor = sum(1 for i in range(len(keys)) if vb[i] > va[i])
        ma, mb = st.mean(va), st.mean(vb)
        print("| %s | %.0f | %.0f | %s | %d / %d |" % (x, ma, mb, ("%+.0f%%" % (100 * (mb - ma) / ma)) if ma > 0 else "-", bet, wor))
    va = [orphan(ra[k]) for k in keys]
    vb = [orphan(rb[k]) for k in keys]
    d = [vb[i] - va[i] for i in range(len(keys))]
    t = st.mean(d) / (st.stdev(d) / math.sqrt(len(d))) if len(d) > 2 and st.stdev(d) > 0 else 0.0
    print("| ORPHANS (no part's purpose) | %.0f | %.0f | %s | %d / %d |" % (st.mean(va), st.mean(vb), ("%+.0f%%" % (100 * (st.mean(vb) - st.mean(va)) / st.mean(va))) if st.mean(va) > 0 else "-",
                                                                     sum(1 for x in d if x < 0), sum(1 for x in d if x > 0)))
    print("\n(orphans paired t %.1f)" % t)
    for gname in sorted(set(ra[k]["fac"] + " v " + ra[k]["foe"] for k in keys)):
        ks = [k for k in keys if ra[k]["fac"] + " v " + ra[k]["foe"] == gname]
        print("- orphans %s: %.0f -> %.0f" % (gname, st.mean(orphan(ra[k]) for k in ks), st.mean(orphan(rb[k]) for k in ks)))
    print("\nOutcomes per side, paired: g = ln(own score / foe score); d = on - base\n")
    print("| side | n | base g | on g | mean d | t | better / worse |")
    print("|---|---|---|---|---|---|---|")
    groups = {}
    for k in keys:
        groups.setdefault(ra[k]["fac"] + " v " + ra[k]["foe"], []).append(k)
    groups["ALL (non-mirror)"] = [k for k in keys if ra[k]["fac"] != ra[k]["foe"]]
    for gname in sorted(groups):
        ks = groups[gname]
        d = [rb[k]["res"][1] - ra[k]["res"][1] for k in ks]
        t = (st.mean(d) / (st.stdev(d) / math.sqrt(len(d)))) if len(d) > 2 and st.stdev(d) > 0 else 0.0
        print("| %s | %d | %+.2f | %+.2f | %+.2f | %.1f | %d / %d |" % (gname, len(ks), st.mean(ra[k]["res"][1] for k in ks), st.mean(rb[k]["res"][1] for k in ks),
                                                         st.mean(d), t, sum(1 for x in d if x > 0.05), sum(1 for x in d if x < -0.05)))
    for arm, rr in (("base", ra), ("on", rb)):
        res = {}
        for k in keys:
            r = rr[k]
            res.setdefault(r["fac"] + " v " + r["foe"], []).append(r["res"][0])
        print("\n%s results: " % arm + "; ".join("%s %s" % (k, "".join(v)) for k, v in sorted(res.items())))


if __name__ == "__main__":
    a = sys.argv[1:]
    if not a or a[0] == "list":
        for g in queue():
            print(g)
    elif a[0] == "run":
        arm = a[1]
        jobs = int(a[a.index("--jobs") + 1]) if "--jobs" in a else 2
        end = int(a[a.index("--end") + 1]) if "--end" in a else CUT
        only = a[a.index("--only") + 1] if "--only" in a else ""
        rounds = int(a[a.index("--rounds") + 1]) if "--rounds" in a else 1
        if "--root" in a:
            qm.RUN_ROOT = a[a.index("--root") + 1]      # (a frozen copy, tools/study/freeze_copy.sh: later edits don't reach it)
        run(arm, jobs, end, only, rounds)
    elif a[0] == "report":
        report(a[1:] or ["base"])
    elif a[0] == "examples":
        examples(a[1], a[2], int(a[3]) if len(a) > 3 else 15)
    elif a[0] == "pair":
        pair()
