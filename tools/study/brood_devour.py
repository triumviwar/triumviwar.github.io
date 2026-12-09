#!/usr/bin/env python3
"""BROOD DEVOUR (job brood-devour, docs/brood_devour.md). A measuring tool: Hard OPTIMAL v Hard OPTIMAL to 15:00, the Brood
against the Crown and the Clockwork (8 games each, the parity maps, the Brood on spot A and B in turn), each game in both
arms: `on` (as the branch: mature units armoured, DEVOUR and FRENZY) and `off` (`devour:off frenzy:off matarmor:off`).
    PATH=<dir with godot>:$PATH python3 tools/study/brood_devour.py run ARM [DATA_DIR] [PART/PARTS]
    python3 tools/study/brood_devour.py table [DATA_DIR]
Score = income earned + 2 x army at the bell or the defeat (a beaten side's counted a quarter); the Brood's g =
log(its score / the other's) (in the mirror: player 1's); led = 10% ahead. Casts from result.json "brood_spells"."""
import os, sys, json, math, statistics as st

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm

SCR = os.environ.get("BD_SCR", "/tmp/brood_devour")
DATA = os.path.join(SCR, "data")
ARMS = {"on": ["rec:off"], "off": ["devour:off", "frenzy:off", "matarmor:off", "rec:off"]}      # (rec:off: no replay kept, less memory)
END = 900
CELLS = [("crown", 8), ("clockwork", 8)]


def games():
    out = []
    i = 0
    for foe, k in CELLS:
        for j in range(k):
            m = qm.PARITY_MAPS[(i * 5) % 6]
            spot = j % 2
            seed = 1209501 + i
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
    casts = {}
    for side, c in g.get("brood_spells", {}).items():
        for k, n in c.items():
            if k in ("devour", "frenzy"):
                casts[k] = casts.get(k, 0) + n
    for side, c in g.get("brood_devour", {}).items():
        casts["healed"] = casts.get("healed", 0) + int(c.get("healed", 0))
    return {"tag": tag, "g": math.log(max(1.0, a) / max(1.0, b)), "res": res, "end": g["end"], "casts": casts}


def run(arm, data, part="0/1"):
    qm.EXTRA = ARMS[arm]
    out = os.path.join(SCR, "run", arm)
    k, n = (int(x) for x in part.split("/"))
    for i, g in enumerate(games()):
        if i % n != k:
            continue
        print(qm.run_one(g, out, END, os.path.join(data, arm)), flush=True)


def table(data):
    by = {}
    tot = {"on": {}, "off": {}}
    print("| game | off | on | g off | g on | casts on |")
    print("|---|---|---|---|---|---|")
    for g in games():
        o = one(os.path.join(data, "off", g[0]))
        n = one(os.path.join(data, "on", g[0]))
        if not (o and n):
            continue
        for arm, r in (("on", n), ("off", o)):
            for k, v in r["casts"].items():
                tot[arm][k] = tot[arm].get(k, 0) + v
        print("| %s | %s | %s | %+.2f | %+.2f | %s |" % (g[0], o["res"], n["res"], o["g"], n["g"],
              ", ".join("%s %d" % kv for kv in sorted(n["casts"].items())) or "-"))
        by.setdefault(g[0].split("_")[2], []).append((o, n))
    print()
    print("| v | games | mean g on - off (t) | better / worse | won or led off / on | lost off / on |")
    print("|---|---|---|---|---|---|")
    for foe, pr in by.items():
        ds = [n["g"] - o["g"] for o, n in pr]
        sd = st.stdev(ds) if len(ds) > 1 else 0.0
        t = (st.mean(ds) / (sd / math.sqrt(len(ds)))) if sd > 0 else 0.0
        wl = lambda k: sum(1 for p in pr if p[k]["res"] in ("W", "w"))
        ll = lambda k: sum(1 for p in pr if p[k]["res"] in ("L", "l"))
        print("| %s | %d | %+.2f (t %.1f) | %d / %d | %d / %d | %d / %d |" % (foe, len(ds), st.mean(ds), t,
              sum(1 for d in ds if d > 0.05), sum(1 for d in ds if d < -0.05), wl(0), wl(1), ll(0), ll(1)))
    print()
    print("casts on:", tot["on"], " off:", tot["off"])


if __name__ == "__main__":
    data = sys.argv[3] if sys.argv[1] == "run" and len(sys.argv) > 3 else (sys.argv[2] if sys.argv[1] == "table" and len(sys.argv) > 2 else DATA)
    if sys.argv[1] == "run":
        run(sys.argv[2], data, sys.argv[4] if len(sys.argv) > 4 else "0/1")
    elif sys.argv[1] == "table":
        table(data)
    elif sys.argv[1] == "list":
        for g in games():
            print(g)
