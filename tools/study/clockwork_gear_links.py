#!/usr/bin/env python3
"""CLOCKWORK GEAR LINKS (job clockwork-gear-links, docs/clockwork_gear_links.md). A measuring tool: it changes no rule.
Hard OPTIMAL v Hard OPTIMAL to 20:00 on the parity maps, the same game list as the win-rate study of 2026-11-26
(game i = seed 1126001 + i, map PARITY_MAPS[i % 6], spot (i // 6) % 2: games 0-5 put the Clockwork on spot A, 6-11 on
spot B, so every block of 12 splits the spots evenly). Arms: "off" (`-- gearlinks:off`: the game as before), "on" (`-- gearlinkstep:0.1`: +10% a Clocktower, at most +20%, the first
design), "half" (the default since: +5% a Clocktower, at most +10%), "zero" (`-- gearlinkstep:0`: shafts and the computer's linking, no bonus).
    python3 tools/study/clockwork_gear_links.py run ARM[,ARM] CELL[,CELL] [--games 0-2,6-8] [--jobs 2]
    python3 tools/study/clockwork_gear_links.py table [CELL ...]
Cells: crown_clock (the Clockwork v the Crown), clock_brood (v the Brood), clock_mirror ("our" side = slot 0).
Data: docs/clockwork_gear_links/data/<arm>/<cell>/<tag>/ (result.json, links.txt: the match log's gearlinks/cwlinks lines,
towers.txt: every 60 s the Clockwork sides' Clocktowers, networks, linked towers and cogs a minute: tools/gear_links_trace.gd)."""
import os, sys, json, glob, math, shutil, subprocess, statistics as st
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm

MAPS = qm.PARITY_MAPS
ROOT = qm.ROOT
DATA = os.path.join(ROOT, "docs/clockwork_gear_links/data")
CELLS = {"crown_clock": ("clockwork", "crown"), "clock_brood": ("clockwork", "brood"), "clock_mirror": ("clockwork", "clockwork")}
CUT = 1200
TMP = os.environ.get("GL_TMP", "/tmp/claude-0/gl_out")


def game(cell, i):
    me, foe = CELLS[cell]
    m = MAPS[i % 6]
    spot = (i // 6) % 2
    seed = 1126001 + i
    a, b = (me, foe) if spot == 0 else (foe, me)
    tag = "g%02d_%s_%s" % (i, m, "AB"[spot])
    return tag, m, seed, [(a, "optimal", 0), (b, "optimal", 1)], spot


def run_one(cell, arm, i):
    tag, m, seed, slots, spot = game(cell, i)
    dd = os.path.join(DATA, arm, cell, tag)
    if os.path.exists(os.path.join(dd, "result.json")):
        return tag + " (had)"
    d = os.path.join(TMP, arm, cell, tag)
    os.makedirs(d, exist_ok=True)
    spec = ",".join("%s/%s/%d" % s for s in slots)
    extra = {"off": ["gearlinks:off"], "on": ["gearlinkstep:0.1"], "half": ["gearlinkstep:0.05"], "zero": ["gearlinkstep:0"]}.get(arm, [])
    cmd = ["timeout", "3600", "godot", "--headless", "--fixed-fps", "30", "--path", ROOT, "--script", "res://tools/gear_links_trace.gd",
           "--", "map:" + m, "seed:%d" % seed, "end:%d" % CUT, "out:" + d, "slots:" + spec] + extra
    errs = []
    with open(os.path.join(d, "run.out"), "wb") as f:
        p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, cwd=ROOT)
        n = 0
        for chunk in iter(lambda: p.stdout.read(65536), b""):
            for l in chunk.decode("utf-8", "replace").splitlines():
                if qm.ERR.search(l) and len(errs) < 200:
                    errs.append(l.strip())
            n += len(chunk)
        p.wait()
    os.makedirs(dd, exist_ok=True)
    for fn in ("result.json", "towers.txt"):
        if os.path.exists(os.path.join(d, fn)):
            shutil.copy(os.path.join(d, fn), dd)
    if os.path.exists(os.path.join(d, "log.txt")):
        with open(os.path.join(d, "log.txt"), errors="replace") as f, open(os.path.join(dd, "links.txt"), "w") as o:
            for l in f:
                if "[gearlinks" in l or "[cwlinks" in l:
                    o.write(l)
    if errs:
        with open(os.path.join(dd, "errors.txt"), "w") as f:
            f.write("\n".join(errs) + "\n")
    shutil.rmtree(d, ignore_errors=True)          # (the disk is small: keep only what the study reads)
    return tag + ("" if os.path.exists(os.path.join(dd, "result.json")) else " FAILED") + (" (%d error lines)" % len(errs) if errs else "")


def rng(s):
    out = []
    for part in s.split(","):
        a, _, b = part.partition("-")
        out += list(range(int(a), int(b or a) + 1))
    return out


def cmd_run(argv):
    arms, cells = argv[0].split(","), argv[1].split(",")
    games = rng("0-11")
    jobs = 1
    if "--games" in argv:
        games = rng(argv[argv.index("--games") + 1])
    if "--jobs" in argv:
        jobs = int(argv[argv.index("--jobs") + 1])
    work = [(c, arm, i) for i in games for c in cells for arm in arms]
    with ThreadPoolExecutor(jobs) as ex:
        for r in ex.map(lambda w: run_one(*w), work):
            print(r, flush=True)


def one(cell, arm, d):
    rp = os.path.join(d, "result.json")
    if not os.path.exists(rp):
        return None
    g = json.load(open(rp))
    tag = os.path.basename(d)
    i = int(tag[1:3])
    spot = (i // 6) % 2
    si = 0 if cell == "clock_mirror" else [k for k, s in enumerate(g["slots"]) if s[0] == "clockwork"][0]
    oi = 1 - si
    at = {}
    for x in g["minutes"]:
        at[(x["p"], int(round(x["t"] / 60)))] = x
    end, winner, fin = g["end"], g["winner"], g["final"]
    if end > CUT:
        mm = CUT // 60
        if (0, mm) in at and (1, mm) in at:
            fin = [at[(0, mm)], at[(1, mm)]]
        end, winner = CUT, -1
    fin = sorted(fin, key=lambda x: x["p"])
    sc = [x["income"] + 2 * x["army"] for x in fin]
    s_me = sc[si] * (0.25 if winner == oi else 1.0)
    s_op = sc[oi] * (0.25 if winner == si else 1.0)
    gv = math.log(max(1.0, s_me) / max(1.0, s_op))
    if winner >= 0:
        res = "W" if winner == si else "L"
    else:
        res = "w" if sc[si] > 1.1 * sc[oi] else ("l" if sc[oi] > 1.1 * sc[si] else "=")
    inc = {}
    for mn in (6, 8, 10, 12, 14, 16):
        x = at.get((si, mn))
        y = at.get((si, mn - 2))
        inc[mn] = (x["income"] - y["income"]) / 2.0 if x and y else None        # (cogs a minute over the two minutes before)
    tw = {}
    tp = os.path.join(d, "towers.txt")
    if os.path.exists(tp):
        for l in open(tp):
            p = l.split()
            if not p or p[0].startswith("#") or int(p[1]) != si:
                continue
            tw[int(round(int(p[0]) / 60))] = [int(v) for v in p[2:]]
    return {"tag": tag, "spot": spot, "res": res, "g": gv, "inc": inc, "tw": tw, "end": end}


def rows(cell, arm):
    return [x for x in (one(cell, arm, d) for d in sorted(glob.glob(os.path.join(DATA, arm, cell, "g*")))) if x]


def mean(v):
    v = [x for x in v if x is not None]
    return sum(v) / len(v) if v else float("nan")


def cmd_table(argv):
    cells = argv or list(CELLS)
    out = []
    for cell in cells:
        R = {arm: rows(cell, arm) for arm in ("off", "on", "half", "zero")}
        if not any(R.values()):
            continue
        out.append("\n### " + cell + "\n")
        out.append("| arm | games | won | led | even | trailed | lost | won or led | cogs/min 8:00 | 12:00 | 16:00 | towers 12:00 | most linked 12:00 | 16:00 | shafts 16:00 |")
        out.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
        for arm, rs in R.items():
            if not rs:
                continue
            c = [x["res"] for x in rs]
            tw = lambda m, k: mean([x["tw"].get(m, [None] * 4)[k] for x in rs])
            out.append("| %s | %d | %d | %d | %d | %d | %d | %d | %.0f | %.0f | %.0f | %.1f | %.1f | %.1f | %.1f |" % (
                arm, len(rs), c.count("W"), c.count("w"), c.count("="), c.count("l"), c.count("L"), c.count("W") + c.count("w"),
                mean([x["inc"][8] for x in rs]), mean([x["inc"][12] for x in rs]), mean([x["inc"][16] for x in rs]),
                tw(12, 0), tw(12, 2), tw(16, 2), tw(16, 3)))
        # paired by game: g (log of our score over theirs), on minus off
        off = {x["tag"]: x for x in R["off"]}
        for arm in ("on", "half", "zero"):
          diffs = [x["g"] - off[x["tag"]]["g"] for x in R[arm] if x["tag"] in off]
          if len(diffs) >= 2:
            sd = st.stdev(diffs)
            t = (sum(diffs) / len(diffs)) / (sd / math.sqrt(len(diffs))) if sd > 0 else 0.0
            better = sum(1 for v in diffs if v > 0.05)
            worse = sum(1 for v in diffs if v < -0.05)
            out.append("\nPaired (%d games): mean g %s - off %+.2f (t %.1f), %d better, %d worse." % (len(diffs), arm, sum(diffs) / len(diffs), t, better, worse))
    print("\n".join(out))


if __name__ == "__main__":
    {"run": cmd_run, "table": cmd_table}[sys.argv[1]](sys.argv[2:])
