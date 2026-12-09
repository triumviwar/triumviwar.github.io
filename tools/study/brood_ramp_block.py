#!/usr/bin/env python3
"""BROOD RAMP BLOCK (job brood-ramp-block, docs/brood_ramp_block.md). A measuring tool: Hard OPTIMAL v Hard OPTIMAL to
10:00, the Brood against the Crown (10 games: the Crown opens its Horseman rush v the Brood) and the Clockwork (4 games),
the six parity maps, the Brood on spot A and B in turn, every game in each arm: `off` (as main), `on` (the grub on post: rampblock:on rampblock:post) and `nopost`
(rampblock:on: the nearest grub runs to the ramp when riders come; v the Crown only, --cell cr) and `ready`
(rampblock:on rampblock:ready: the turtle grown across the ramp as soon as riders are read; v the Crown only).
    python3 tools/study/brood_ramp_block.py run ARM [--first N] [--cell cr|cw]
    python3 tools/study/brood_ramp_block.py table [on|nopost]
Data: docs/brood_ramp_block/data/<arm>/<tag>/ (result.json, story.txt).
Score = income earned + 2 x army at the bell or the defeat (a beaten side's counted a quarter); the Brood's g = log(its
score / the other's); led = 10% ahead. Grubs lost to riders: the Brood's grubs whose killer was a Horseman / Cuirassier
(kind "cuirassier") or a Dragoon, from the match's death log."""
import os, sys, json, math, statistics as st

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm

DATA = os.path.join(qm.ROOT, "docs/brood_ramp_block/data")
# (the arms as they are switched now: the ramp block is OFF by default; when the data was made it was ON by default,
# `rampblock:off` the off arm and `rampblock:nopost` the no-post arm: the same three games)
ARMS = {"on": ["rampblock:on", "rampblock:post"], "off": [], "nopost": ["rampblock:on"], "ready": ["rampblock:on", "rampblock:ready"],
        "scout": ["rampblock:on", "rampblock:scout"], "late": ["rampblock:on", "rampblock:scout", "rampblock:late"],
        "watch": ["rampblock:on", "rampblock:scout", "rampblock:watch"]}
# (rampblock-scout, 2026-12-09: the code had moved on since the first data (fog rules 0.38.414 and more), so off, nopost and
# scout were all played again on 0.38.419 into DATA2 with `--fresh`, plus the harass practice player and the mirror)
DATA2 = os.path.join(qm.ROOT, "docs/brood_ramp_block/scout_data")
END = 600
CELL = ""
CELLS = [("crown", 10), ("clockwork", 4)]
CELLS2 = [("crown", 12), ("clockwork", 4), ("brood", 4), ("harass", 6)]
FRESH = False
RIDERS = ("cuirassier", "dragoon")


def games():
    out = []
    i = 0
    for foe, k in (CELLS2 if FRESH else CELLS):
        for j in range(k):
            m = qm.PARITY_MAPS[i % 6] if not FRESH else qm.PARITY_MAPS[j % 6]
            spot = j % 2
            seed = (1208001 if not FRESH else 1209001) + i
            me = ("brood", "optimal")
            if foe == "harass":
                # (the harass practice player, docs/bench_harass.md: a Crown that rides into the main like a person)
                s1 = (me[0], me[1], 0) if spot == 0 else ("crown", "balanced", 0, "harass")
                s2 = ("crown", "balanced", 1, "harass") if spot == 0 else (me[0], me[1], 1)
                out.append(("g%02d_br_hz_%s_s%d" % (i, m, spot), m, seed, [s1, s2]))
            else:
                op = (foe, "optimal")
                s1, s2 = (me, op) if spot == 0 else (op, me)
                out.append(("g%02d_br_%s_%s_s%d" % (i, qm.SHORT[foe], m, spot), m, seed, [(s1[0], s1[1], 0), (s2[0], s2[1], 1)]))
            i += 1
    return out


def at_min(g, p, t):
    best = None
    for x in g["minutes"]:
        if x["p"] == p and x["t"] <= t + 5:
            best = x
    return best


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
    grubs = sum(1 for x in g.get("deaths", []) if x[1] == "grub" and x[2] == si and x[3] in RIDERS)
    killed_by_riders = sum(1 for x in g.get("deaths", []) if x[2] == si and x[3] in RIDERS)
    riders_lost = sum(1 for x in g.get("deaths", []) if x[2] == oi and x[1] in RIDERS)
    inc = {}
    for t in (360, 480, 600):
        m = at_min(g, si, t)
        o = at_min(g, oi, t)
        inc[t] = (m["income"] if m else 0, o["income"] if o else 0)
    rbk = g.get("scouting", {}).get(str(si), {}).get("rampblock", {})
    return {"tag": tag, "g": math.log(max(1.0, a) / max(1.0, b)), "res": res, "end": g["end"], "grubs": grubs,
            "rk": killed_by_riders, "rl": riders_lost, "inc": inc, "rb": rbk}


def run(arm):
    qm.EXTRA = ARMS[arm]
    out = "/tmp/claude-0/-home-claude/3bf5c283-94b1-59fe-b83b-7f9d81ecfc35/scratchpad/rb/run/" + arm
    data = os.path.join(DATA2 if FRESH else DATA, arm)
    gl = games()
    if CELL:
        gl = [g for g in gl if g[0].split("_")[2] == CELL]
    for g in gl:
        print(qm.run_one(g, out, END, data), flush=True)


def table(on="on"):
    rows = {}
    for arm in ("off", on):
        for g in games():
            r = one(os.path.join(DATA2 if FRESH else DATA, arm, g[0]))
            if r:
                rows.setdefault(g[0], {})[arm] = r
    print("| game | off | on | g off | g on | grubs to riders off / on | all lost to riders off / on | riders killed off / on | income 6:00 off / on | income 8:00 off / on | shut (first, s shut) |")
    print("|---|---|---|---|---|---|---|---|---|---|---|")
    by = {}
    for tag in sorted(rows):
        x = rows[tag]
        if on not in x or "off" not in x:
            continue
        o, n = x["off"], x[on]
        rb = n["rb"]
        sh = "%s at %s, %ss" % (rb.get("shut", 0), rb.get("first_shut", -1), rb.get("shut_s", 0)) if rb else "-"
        print("| %s | %s | %s | %+.2f | %+.2f | %d / %d | %d / %d | %d / %d | %d / %d | %d / %d | %s |" % (tag, o["res"], n["res"], o["g"], n["g"],
              o["grubs"], n["grubs"], o["rk"], n["rk"], o["rl"], n["rl"], o["inc"][360][0], n["inc"][360][0], o["inc"][480][0], n["inc"][480][0], sh))
        by.setdefault(tag.split("_")[2], []).append((o, n))
    print()
    print("| v | games | mean g on - off (t) | better / worse | won or led off / on | grubs to riders off / on | income 6:00 on / off | income 8:00 on / off |")
    print("|---|---|---|---|---|---|---|---|")
    for foe, pr in by.items():
        ds = [n["g"] - o["g"] for o, n in pr]
        sd = st.stdev(ds) if len(ds) > 1 else 0.0
        t = (st.mean(ds) / (sd / math.sqrt(len(ds)))) if sd > 0 else 0.0
        wl = lambda k: sum(1 for p in pr if p[k]["res"] in ("W", "w"))
        r6 = sum(n["inc"][360][0] for o, n in pr) / max(1, sum(o["inc"][360][0] for o, n in pr))
        r8 = sum(n["inc"][480][0] for o, n in pr) / max(1, sum(o["inc"][480][0] for o, n in pr))
        print("| %s | %d | %+.2f (t %.1f) | %d / %d | %d / %d | %d / %d | %.2f | %.2f |" % (foe, len(ds), st.mean(ds), t,
              sum(1 for d in ds if d > 0.05), sum(1 for d in ds if d < -0.05), wl(0), wl(1),
              sum(o["grubs"] for o, n in pr), sum(n["grubs"] for o, n in pr), r6, r8))


if __name__ == "__main__":
    FRESH = "--fresh" in sys.argv
    if sys.argv[1] == "run":
        CELL = sys.argv[sys.argv.index("--cell") + 1] if "--cell" in sys.argv else ""
        run(sys.argv[2])
    elif sys.argv[1] == "table":
        table(sys.argv[2] if len(sys.argv) > 2 else "on")
    elif sys.argv[1] == "list":
        for g in games():
            print(g)
