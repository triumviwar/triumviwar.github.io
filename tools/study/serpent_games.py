#!/usr/bin/env python3
"""THE SERPENT STUDY, REAL GAMES (job serpent-study, docs/serpent_study.md): Hard OPTIMAL Clockwork against a Hard OPTIMAL
enemy, to 20:00, on the six parity maps (round 0 on all six, round 1 with the spots swapped on the first four: 10 games),
traced by tools/serpent_trace.gd (every Brass Serpent every 5 s). A BLOCK is a matchup and the switches of every game in
it; blocks with the same matchup play the same 10 map/seed/side pairings, so they compare game by game.
A measuring tool: it changes no rule.
    python3 tools/study/serpent_games.py run BLOCK OPP [--extra a,b] [--jobs 1] [--n 10]
    python3 tools/study/serpent_games.py report [BLOCK ...]
OPP: brood, crown or clockwork (the mirror: "our" Clockwork is side 0 of the pairing, the other the enemy).
Data: docs/serpent_study/games/<BLOCK>/<tag>/ (result.json, story.txt, serp.json, serptrace.txt); extra.txt the switches."""
import json, math, os, shutil, subprocess, sys, statistics as st
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GAMES = os.path.join(ROOT, "docs/serpent_study/games")
GODOT = os.environ.get("GODOT", os.path.expanduser("~/bin/godot"))
MAPS = ["greenhold", "dune_sea", "frostfang", "ashford_crossing", "hollowfen", "cinder_steps"]
OPP_I = {"crown": 0, "brood": 1, "clockwork": 2}
TMP = "/tmp/claude-0/ss/games"


def queue(opp, n=10):
    out = []
    for r in (0, 1):
        for mi, m in enumerate(MAPS):
            if r == 1 and mi >= 4:
                continue
            seed = 5300 + 97 * r + 11 * mi + 3 * OPP_I[opp]
            swap = (r + mi) % 2 == 1
            me, foe = ("clockwork", "optimal"), (opp, "optimal")
            s1, s2 = (foe, me) if swap else (me, foe)
            out.append(("ss_%s_r%d" % (m, r), m, seed, [(s1[0], s1[1], 0), (s2[0], s2[1], 1)], 1 if swap else 0))
    return out[:n]


def run_one(block, g, extra):
    tag, m, seed, slots, me = g
    dd = os.path.join(GAMES, block, tag)
    if os.path.exists(os.path.join(dd, "result.json")):
        return tag + " (had)"
    d = os.path.join(TMP, block, tag)
    os.makedirs(d, exist_ok=True)
    spec = ",".join("%s/%s/%d" % s for s in slots)
    ex = [e.replace("{me}", str(me)) for e in extra]
    cmd = ["timeout", "4000", GODOT, "--headless", "--fixed-fps", "30", "--path", ROOT, "--script",
           "res://tools/serpent_trace.gd", "--", "map:" + m, "seed:%d" % seed, "end:1200", "out:" + d, "slots:" + spec] + ex
    with open(os.path.join(d, "run.out"), "wb") as f:
        rc = subprocess.call(cmd, stdout=f, stderr=subprocess.STDOUT)
    os.makedirs(dd, exist_ok=True)
    for fn in ("result.json", "story.txt", "serp.json", "serptrace.txt"):
        if os.path.exists(os.path.join(d, fn)):
            shutil.copy(os.path.join(d, fn), dd)
    json.dump({"me": me, "extra": ex, "rc": rc}, open(os.path.join(dd, "meta.json"), "w"))
    return "%s rc %d" % (tag, rc)


def one(block, tag):
    d = os.path.join(GAMES, block, tag)
    f = os.path.join(d, "result.json")
    if not os.path.exists(f):
        return None
    g = json.load(open(f))
    me = json.load(open(os.path.join(d, "meta.json")))["me"]
    op = 1 - me
    at = {}
    for x in g["minutes"]:
        at[(x["p"], int(round(x["t"] / 60)))] = x
    end, winner, fin = g["end"], g["winner"], g["final"]
    if end > 1200:
        if (0, 20) in at and (1, 20) in at:
            fin = [at[(0, 20)], at[(1, 20)]]
        end, winner = 1200, -1
    sc = [x["income"] + 2 * x["army"] for x in fin]
    s_me = sc[me] * (0.25 if winner == op else 1.0)
    s_op = sc[op] * (0.25 if winner == me else 1.0)
    gv = math.log(max(1.0, s_me) / max(1.0, s_op))
    if winner >= 0:
        res = "W" if winner == me else "L"
    else:
        res = "w" if sc[me] > 1.1 * sc[op] else ("l" if sc[op] > 1.1 * sc[me] else "=")
    sp = {"made": 0, "dmg": 0.0, "push": 0, "n": 0, "idle": 0, "home": 0, "fight": 0, "gmax": 0, "hmax": 1, "lives": [],
          "made_op": 0, "dmg_op": 0.0}
    sf = os.path.join(d, "serp.json")
    if os.path.exists(sf):
        for s in json.load(open(sf))["serpents"]:
            if s["team"] == me:
                sp["made"] += 0 if s.get("linked_into") and s["dmg"] == 0 and False else 1
                sp["dmg"] += s["dmg"]
                sp["push"] += s["push"]
                sp["n"] += s["n"]
                sp["idle"] += s["idle"]
                sp["home"] += s["home"]
                sp["fight"] += s["fight"]
                sp["gmax"] = max(sp["gmax"], s["gmax"])
                sp["hmax"] = max(sp["hmax"], s["hmax"])
                if s["died"] >= 0 and not s.get("linked_into"):
                    sp["lives"].append(s["died"] - s["born"])
            else:
                sp["made_op"] += 1
                sp["dmg_op"] += s["dmg"]
    return {"tag": tag, "res": res, "g": gv, "end": end, "sp": sp}


def report(blocks):
    base = None
    for b in blocks:
        tags = sorted(os.listdir(os.path.join(GAMES, b))) if os.path.isdir(os.path.join(GAMES, b)) else []
        rs = [x for x in (one(b, t) for t in tags) if x]
        if not rs:
            continue
        ex = open(os.path.join(GAMES, b, "extra.txt")).read().strip() if os.path.exists(os.path.join(GAMES, b, "extra.txt")) else ""
        W = sum(r["res"] == "W" for r in rs); w = sum(r["res"] == "w" for r in rs); e = sum(r["res"] == "=" for r in rs)
        l = sum(r["res"] == "l" for r in rs); L = sum(r["res"] == "L" for r in rs)
        g = st.mean(r["g"] for r in rs)
        made = sum(r["sp"]["made"] for r in rs); dmg = sum(r["sp"]["dmg"] for r in rs)
        n = sum(r["sp"]["n"] for r in rs)
        push = sum(r["sp"]["push"] for r in rs) / max(1, n)
        idle = sum(r["sp"]["idle"] for r in rs) / max(1, n)
        fight = sum(r["sp"]["fight"] for r in rs) / max(1, n)
        lives = [x for r in rs for x in r["sp"]["lives"]]
        line = (f"{b} [{ex}] {len(rs)} games: won {W} led {w} even {e} behind {l} lost {L}; g {g:+.2f}; serpents made {made}, "
                f"damage {dmg:.0f} ({dmg / max(1, made):.0f} a serpent), in the push {100 * push:.0f}% of looks, idle "
                f"{100 * idle:.0f}%, near a fight {100 * fight:.0f}%, median life {st.median(lives) if lives else 0:.0f} s, "
                f"biggest {max(r['sp']['gmax'] for r in rs)} gears / {max(r['sp']['hmax'] for r in rs)} heads")
        if base is not None:
            bt = {r["tag"]: r for r in base}
            ds = [r["g"] - bt[r["tag"]]["g"] for r in rs if r["tag"] in bt]
            if len(ds) > 1:
                sd = st.stdev(ds)
                t = st.mean(ds) / (sd / math.sqrt(len(ds))) if sd > 0 else 0
                line += f"; v the first block: paired g {st.mean(ds):+.2f} (t {t:.1f}), better {sum(x > 0.05 for x in ds)} worse {sum(x < -0.05 for x in ds)}"
        else:
            base = rs
        print(line)


if __name__ == "__main__":
    c = sys.argv[1]
    if c == "run":
        block, opp = sys.argv[2], sys.argv[3]
        extra, jobs, n = [], 1, 10
        a = sys.argv[4:]
        for i, x in enumerate(a):
            if x == "--extra":
                extra = [e for e in a[i + 1].split(",") if e]
            if x == "--jobs":
                jobs = int(a[i + 1])
            if x == "--n":
                n = int(a[i + 1])
        os.makedirs(os.path.join(GAMES, block), exist_ok=True)
        open(os.path.join(GAMES, block, "extra.txt"), "w").write(" ".join([opp] + extra) + "\n")
        q = queue(opp, n)
        with ThreadPoolExecutor(jobs) as ex:
            for r in ex.map(lambda g: run_one(block, g, extra), q):
                print(r, flush=True)
    elif c == "report":
        report(sys.argv[2:])
