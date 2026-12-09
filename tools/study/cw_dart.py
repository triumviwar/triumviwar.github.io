#!/usr/bin/env python3
"""SWIFT DARTS, the measure (job cw-dart, docs/cw_dart.md). A measuring tool: it changes no rule.
Hard OPTIMAL v Hard OPTIMAL to 13:00 on the parity maps, the Clockwork's darts on (the default) and off (`-- cwdart:off`),
the same seeds both arms: game i = seed 1209001 + i, map PARITY_MAPS[i % 6], the Clockwork on spot (i // 2) % 2 ... so a
block of 4 puts it twice on each spot.
    python3 tools/study/cw_dart.py run ARM CELL[,CELL] [--games 0-3]       (ARM on | off; ONE godot at a time)
    python3 tools/study/cw_dart.py table [CELL ...]
Cells: crown_clock (the Clockwork v the Crown), clock_brood (v the Brood), clock_mirror ("our" side = slot 0).
Data: docs/cw_dart/data/<arm>/<cell>/<tag>/result.json (+ story.txt)."""
import os, sys, json, glob, shutil, subprocess, statistics as st

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm

MAPS = qm.PARITY_MAPS
ROOT = qm.ROOT
DATA = os.path.join(ROOT, "docs/cw_dart/data")
GODOT = os.environ.get("GODOT", "godot")
CELLS = {"crown_clock": "crown", "clock_brood": "brood", "clock_mirror": "clockwork"}
CUT = 780


def game(cell, i):
    foe = CELLS[cell]
    m = MAPS[i % 6]
    spot = (i // 2) % 2
    seed = 1209001 + i
    a, b = ("clockwork", foe) if spot == 0 else (foe, "clockwork")
    if cell == "clock_mirror":
        a, b = "clockwork", "clockwork"
    return "g%02d_%s_%s" % (i, m, "AB"[spot]), m, seed, [(a, "optimal", 0), (b, "optimal", 1)], (0 if a == "clockwork" else 1)


def run_one(cell, arm, i):
    tag, m, seed, slots, me = game(cell, i)
    dd = os.path.join(DATA, arm, cell, tag)
    if os.path.exists(os.path.join(dd, "result.json")):
        return tag + " (had)"
    d = os.path.join(os.environ.get("CWDART_TMP", "/tmp/cwdart_out"), arm, cell, tag)
    os.makedirs(d, exist_ok=True)
    spec = ",".join("%s/%s/%d" % s for s in slots)
    extra = ["cwdart:off"] if arm == "off" else []
    cmd = ["timeout", "3000", GODOT, "--headless", "--fixed-fps", "30", "--path", ROOT, "--script", "res://tools/qa_match.gd",
           "--", "map:" + m, "seed:%d" % seed, "end:%d" % CUT, "out:" + d, "slots:" + spec, "diff:hard"] + extra
    with open(os.path.join(d, "run.out"), "wb") as f:
        subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT)
    os.makedirs(dd, exist_ok=True)
    for fn in ("result.json", "story.txt"):
        if os.path.exists(os.path.join(d, fn)):
            shutil.copy(os.path.join(d, fn), dd)
    errs = [l.strip() for l in open(os.path.join(d, "run.out"), errors="replace") if qm.ERR.search(l)]
    if errs:
        with open(os.path.join(dd, "errors.txt"), "w") as f:
            f.write("\n".join(errs[:200]) + "\n")
    shutil.rmtree(d, ignore_errors=True)       # (keep the disk free: only result.json / story.txt are kept)
    return tag + ("" if os.path.exists(os.path.join(dd, "result.json")) else " FAILED") + (" (%d error lines)" % len(errs) if errs else "")


def _at(r, p, t):
    best = None
    for row in r["minutes"]:
        if row["p"] == p and row["t"] <= t:
            best = row
    return best or {}


def score(r, me):
    """+1 won, -1 lost, else the lead at the bell by army + income (-0.5..0.5)."""
    if r.get("over") and r.get("winner", -1) >= 0:
        return 1.0 if r["winner"] == me else -1.0
    a = _at(r, me, CUT)
    b = _at(r, 1 - me, CUT)
    va = a.get("army", 0) + a.get("income", 0) / 10.0
    vb = b.get("army", 0) + b.get("income", 0) / 10.0
    return 0.5 * (va - vb) / max(va + vb, 1.0)


def table(cells):
    out = []
    for cell in cells:
        out.append("\n## %s\n" % cell)
        out.append("| game | arm | result | our army 10:00 / 13:00 | their army 13:00 | income 13:00 | darts loaded / thrown (auto) / landed | dart hits / damage / kills | SWIFT DARTS at |")
        out.append("|---|---|---|---|---|---|---|---|---|")
        sums = {"on": [], "off": []}
        for arm in ("on", "off"):
            for dd in sorted(glob.glob(os.path.join(DATA, arm, cell, "*", "result.json"))):
                tag = dd.split("/")[-2]
                i = int(tag[1:3])
                me = game(cell, i)[4]
                r = json.load(open(dd))
                s = score(r, me)
                sums[arm].append(s)
                dk = dict(r.get("darts", {}).get(str(me), {}))
                if cell == "clock_mirror":
                    # (the mirror: both sides throw darts: the columns count both)
                    for k2, v2 in r.get("darts", {}).get(str(1 - me), {}).items():
                        dk[k2] = dk.get(k2, 0) + v2
                ta = r.get("tech_at", {}).get("%d:swift_dart" % me, None)
                res = ("WON" if s == 1.0 else "LOST" if s == -1.0 else "lead %+.2f" % s)
                out.append("| %s | %s | %s | %d / %d | %d | %d | %d / %d (%d) / %d | %d / %d / %d | %s |" % (
                    tag, arm, res, _at(r, me, 600).get("army", 0), _at(r, me, CUT).get("army", 0), _at(r, 1 - me, CUT).get("army", 0),
                    _at(r, me, CUT).get("income", 0), dk.get("loaded", 0), dk.get("thrown", 0), dk.get("auto", 0), dk.get("landed", 0),
                    dk.get("hits", 0), dk.get("dmg", 0), dk.get("kills", 0), "%d:%02d" % (ta // 60, ta % 60) if ta else "-"))
        for arm in ("on", "off"):
            v = sums[arm]
            if v:
                out.append("\n%s: %d games, mean score %+.2f, won %d, lost %d" % (arm, len(v), st.mean(v), v.count(1.0), v.count(-1.0)))
        on, off = sums["on"], sums["off"]
        if on and off and len(on) == len(off):
            diffs = [a - b for a, b in zip(on, off)]
            sd = st.stdev(diffs) if len(diffs) > 1 else 0.0
            t = st.mean(diffs) / (sd / len(diffs) ** 0.5) if sd > 0 else 0.0
            out.append("paired on - off: %+.2f (t %.1f), better %d / worse %d" % (st.mean(diffs), t, sum(1 for x in diffs if x > 0.01), sum(1 for x in diffs if x < -0.01)))
    return "\n".join(out)


def main():
    a = sys.argv[1:]
    if not a:
        print(__doc__)
        return
    if a[0] == "run":
        arm, cells = a[1], a[2].split(",")
        g0, g1 = 0, 3
        if "--games" in a:
            lo, hi = a[a.index("--games") + 1].split("-")
            g0, g1 = int(lo), int(hi)
        for i in range(g0, g1 + 1):
            for cell in cells:
                print(cell, arm, run_one(cell, arm, i), flush=True)
    elif a[0] == "table":
        print(table(a[1:] or list(CELLS)))


if __name__ == "__main__":
    main()
