#!/usr/bin/env python3
"""AI SCOUTING STUDY (ai-scouting, docs/ai_scouting.md): Hard OPTIMAL v Hard OPTIMAL, Crown v Brood, Crown v Clockwork and
Clockwork v Brood on the six parity maps, each game twice: ON (as built) and OFF (`scoutmid:off reckon:off lookfirst:off`).
Game i of a pairing: seed 1209001 + i, map PARITY_MAPS[i % 6], spot i % 2 (spot 0: the pairing's first faction in slot 0).
A measuring tool.
    python3 tools/study/ai_scouting.py run DATA [--n 6] [--end 900] [--jobs 2] [--pairs cb,ck,kb]
    python3 tools/study/ai_scouting.py report DATA
Score = income earned + 2 x army at the end, a beaten side's score a quarter; g = ln(first / second); led = 10% ahead."""
import os, sys, json, math, glob, shutil, subprocess
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
MAPS = ["greenhold", "dune_sea", "frostfang", "ashford_crossing", "hollowfen", "cinder_steps"]
PAIRS = {"cb": ("crown", "brood"), "ck": ("crown", "clockwork"), "kb": ("clockwork", "brood")}
ARMS = {"on": [], "off": ["scoutmid:off", "reckon:off", "lookfirst:off"], "on2": []}   # (on2: round 2 of the code, same seeds)


def queue(n, pairs, arms=("on", "off")):
    q = []
    for i in range(n):
        for pk in pairs:
            for arm in arms:
                q.append((arm, pk, i))
    return q


def run(job, data, end):
    arm, pk, i = job
    a, b = PAIRS[pk]
    m, spot, seed = MAPS[i % 6], i % 2, 1209001 + i
    d = os.path.join(data, arm, "%s_g%02d_%s_s%d" % (pk, i, m, spot))
    if os.path.exists(os.path.join(d, "result.json")):
        return d + " (had)"
    os.makedirs(d, exist_ok=True)
    slots = ("%s/optimal/0,%s/optimal/1" % (a, b)) if spot == 0 else ("%s/optimal/0,%s/optimal/1" % (b, a))
    cmd = ["timeout", "5400", "godot", "--headless", "--fixed-fps", "30", "--path", ROOT, "--script",
           "res://tools/qa_match.gd", "--", "map:" + m, "seed:%d" % seed, "end:%d" % end, "out:" + d, "slots:" + slots, "replay:off"] + ARMS[arm]
    with open(os.path.join(d, "run.out"), "wb") as f:
        rc = subprocess.call(cmd, stdout=f, stderr=subprocess.STDOUT)
    log = os.path.join(d, "log.txt")
    if os.path.exists(log):           # keep only the lines about looks, calls and pushes (the full log is big)
        with open(log, errors="replace") as f, open(os.path.join(d, "looks.txt"), "w") as o:
            for l in f:
                if "slow frame" not in l and "busy with" not in l and any(k in l for k in ("look", "calls its", "holds its", "posts a", "lost its scout", "attacks", "push", "counter")):
                    o.write(l)
        os.remove(log)
    return "%s rc %d" % (d, rc)


def one(d):
    f = os.path.join(d, "result.json")
    if not os.path.exists(f):
        return None
    g = json.load(open(f))
    pk = os.path.basename(d).split("_")[0]
    first = PAIRS[pk][0]
    si = 0 if g["slots"][0][0] == first else 1
    oi = 1 - si
    fin, winner = g["final"], g["winner"]
    sc = [x["income"] + 2 * x["army"] for x in fin]
    s_me = sc[si] * (0.25 if winner == oi else 1.0)
    s_op = sc[oi] * (0.25 if winner == si else 1.0)
    gv = math.log(max(1.0, s_me) / max(1.0, s_op))
    if winner >= 0:
        res = "W" if winner == si else "L"
    else:
        res = "w" if sc[si] > 1.1 * sc[oi] else ("l" if sc[oi] > 1.1 * sc[si] else "=")
    mid = {}
    for p in ("0", "1"):
        e = g.get("scouting", {}).get(p, {}).get("mid", {})
        mid[int(p)] = e
    return {"pk": pk, "tag": os.path.basename(d), "res": res, "g": gv, "si": si, "mid": mid, "end": g["end"]}


def tstat(v):
    if len(v) < 2:
        return 0.0
    m = sum(v) / len(v)
    sd = math.sqrt(sum((x - m) ** 2 for x in v) / (len(v) - 1))
    return m / (sd / math.sqrt(len(v))) if sd > 0 else 0.0


def report(data):
    out = []
    rows = {}
    for arm in ("on", "off", "on2"):
        for d in sorted(glob.glob(os.path.join(data, arm, "*"))):
            x = one(d)
            if x:
                rows[(arm, x["tag"])] = x
    out.append("| pairing | arm | games | first won | first led | even | second led | second won | mean g |")
    out.append("|---|---|---|---|---|---|---|---|---|")
    for pk, (a, b) in PAIRS.items():
        for arm in ("on", "on2", "off"):
            xs = [x for (ar, t), x in rows.items() if ar == arm and x["pk"] == pk]
            if not xs:
                continue
            c = {k: sum(1 for x in xs if x["res"] == k) for k in "Ww=lL"}
            out.append("| %s v %s | %s | %d | %d | %d | %d | %d | %d | %+.2f |" % (a, b, arm, len(xs), c["W"], c["w"], c["="], c["l"], c["L"],
                       sum(x["g"] for x in xs) / len(xs)))
    out.append("")
    for on_arm in ("on", "on2"):
        out.append("Paired (same seed, %s minus OFF, g of the first faction):" % on_arm.upper())
        for pk, (a, b) in PAIRS.items():
            dg = []
            for (arm, t), x in rows.items():
                if arm == on_arm and x["pk"] == pk and ("off", t) in rows:
                    dg.append(x["g"] - rows[("off", t)]["g"])
            if dg:
                out.append("- %s v %s: %d pairs, mean %+.2f, t %.1f, better %d / worse %d" % (a, b, len(dg), sum(dg) / len(dg), tstat(dg),
                           sum(1 for v in dg if v > 0.05), sum(1 for v in dg if v < -0.05)))
    out.append("")
    out.append("Per computer side and game (ON arm unless said): looks, scouts lost, watchers, gate, pushes and their trade:")
    out.append("| faction | arm | sides | trips | trips/10min | scouts lost | watcher posts | watchers lost | looks asked | timeouts | called off | re-aimed | reckon holds | pushes | killed in pushes | lost in pushes | trade |")
    out.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
    for fac in ("crown", "clockwork", "brood"):
        for arm in ("on", "on2", "off"):
            agg = {}
            sides = 0
            mins = 0.0
            pk_, kl, ls = 0, 0, 0
            for (ar, t), x in rows.items():
                if ar != arm:
                    continue
                a, b = PAIRS[x["pk"]]
                for p, fac_p in ((x["si"], a), (1 - x["si"], b)):
                    if fac_p != fac:
                        continue
                    e = x["mid"].get(p, {})
                    sides += 1
                    mins += x["end"] / 60.0
                    for k in ("trips", "scouts_lost", "watch_posts", "watchers_lost", "looks_asked", "look_timeouts", "calloffs", "reaims", "reckon_holds"):
                        agg[k] = agg.get(k, 0) + int(e.get(k, 0))
                    for pp in e.get("pushes", []):
                        pk_ += 1
                        kl += pp[2]
                        ls += pp[3]
            if not sides:
                continue
            f = lambda k: "%.1f" % (agg.get(k, 0) / sides)
            out.append("| %s | %s | %d | %s | %.1f | %s | %s | %s | %s | %s | %s | %s | %s | %.1f | %d | %d | %.2f |" % (fac, arm, sides, f("trips"),
                       10.0 * agg.get("trips", 0) / max(1.0, mins), f("scouts_lost"), f("watch_posts"), f("watchers_lost"), f("looks_asked"),
                       f("look_timeouts"), f("calloffs"), f("reaims"), f("reckon_holds"), pk_ / sides, kl / sides, ls / sides, kl / max(1, ls)))
    out.append("")
    out.append("Games (result of the first faction):")
    for (arm, t), x in sorted(rows.items(), key=lambda kv: kv[0][1]):
        if arm == "on":
            o = rows.get(("off", t))
            o2 = rows.get(("on2", t))
            out.append("- %s: ON %s (g %+.2f) / ON2 %s / OFF %s" % (t, x["res"], x["g"], ("%s (g %+.2f)" % (o2["res"], o2["g"])) if o2 else "-",
                       ("%s (g %+.2f)" % (o["res"], o["g"])) if o else "-"))
    return "\n".join(out)


if __name__ == "__main__":
    arg = lambda k, dflt: sys.argv[sys.argv.index(k) + 1] if k in sys.argv else dflt
    if len(sys.argv) < 3 or sys.argv[1] not in ("run", "report"):
        print(__doc__)
        sys.exit(1)
    data = os.path.abspath(sys.argv[2])
    if sys.argv[1] == "report":
        print(report(data))
        sys.exit(0)
    q = queue(int(arg("--n", "6")), arg("--pairs", "cb,ck,kb").split(","), arg("--arms", "on,off").split(","))
    with ThreadPoolExecutor(int(arg("--jobs", "2"))) as ex:
        for r in ex.map(lambda j: run(j, data, int(arg("--end", "900"))), q):
            print(r, flush=True)
