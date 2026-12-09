#!/usr/bin/env python3
"""THE CLOCKWORK REWORK, the measure (job clockwork-rework, docs/clockwork_rework.md). A measuring tool: it changes no rule.
Hard OPTIMAL v Hard OPTIMAL to 13:00 on the parity maps, the rework on (the default) and off (`-- cwrw:off`), the same
seeds both arms: game i = seed 1209501 + i, map PARITY_MAPS[i % 6], the Clockwork on spot (i // 2) % 2 ... so a block of
4 puts it twice on each spot. In the mirror BOTH Clockworks have the rework (on) or neither (off).
    python3 tools/study/clockwork_rework.py run ARM CELL[,CELL] [--games 0-3]       (ARM on | off)
    python3 tools/study/clockwork_rework.py table [CELL ...]
Cells: crown_clock (the Clockwork v the Crown), clock_brood (v the Brood), clock_mirror ("our" side = slot 0).
Data: docs/clockwork_rework/data/<arm>/<cell>/<tag>/result.json (+ story.txt)."""
import os, sys, json, glob, shutil, subprocess, statistics as st

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm

MAPS = qm.PARITY_MAPS
ROOT = qm.ROOT
DATA = os.path.join(ROOT, "docs/clockwork_rework/data")
GODOT = os.environ.get("GODOT", "godot")
CELLS = {"crown_clock": "crown", "clock_brood": "brood", "clock_mirror": "clockwork"}
CUT = 780


def game(cell, i):
    foe = CELLS[cell]
    m = MAPS[i % 6]
    spot = (i // 2) % 2
    seed = 1209501 + i
    a, b = ("clockwork", foe) if spot == 0 else (foe, "clockwork")
    if cell == "clock_mirror":
        a, b = "clockwork", "clockwork"
    return "g%02d_%s_%s" % (i, m, "AB"[spot]), m, seed, [(a, "optimal", 0), (b, "optimal", 1)], (0 if a == "clockwork" else 1)


def run_one(cell, arm, i):
    tag, m, seed, slots, me = game(cell, i)
    dd = os.path.join(DATA, arm, cell, tag)
    if os.path.exists(os.path.join(dd, "result.json")):
        return tag + " (had)"
    d = os.path.join(os.environ.get("CWRW_TMP", "/tmp/claude-0/-home-claude/3bf5c283-94b1-59fe-b83b-7f9d81ecfc35/scratchpad/cwrw_out"), arm, cell, tag)
    os.makedirs(d, exist_ok=True)
    spec = ",".join("%s/%s/%d" % s for s in slots)
    extra = ["cwrw:off"] if arm == "off" else []
    cmd = ["timeout", "10000", GODOT, "--headless", "--fixed-fps", "30", "--path", ROOT, "--script", "res://tools/qa_match.gd",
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
    if os.path.exists(os.path.join(dd, "result.json")):
        shutil.rmtree(d, ignore_errors=True)
    else:
        shutil.copy(os.path.join(d, "run.out"), os.path.join(dd, "run.out"))       # (keep the disk free: only result.json / story.txt are kept)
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
    keys = ["cwrw_shocks", "cwrw_shocked", "cwrw_ai_jumps", "cwrw_fast_nets", "cwrw_spread", "cwrw_soaked", "cwrw_owl_bombs", "cwrw_army_held"]
    for cell in cells:
        out.append("\n## %s\n" % cell)
        out.append("| game | arm | result | our army 10:00 / 13:00 | their army 13:00 | income 13:00 | shocks (men) / jumps in | fast nets / spread | soaked | owl bombs on groups | builds held |")
        out.append("|---|---|---|---|---|---|---|---|---|---|---|")
        sums = {"on": {}, "off": {}}
        for arm in ("on", "off"):
            for dd in sorted(glob.glob(os.path.join(DATA, arm, cell, "*", "result.json"))):
                tag = dd.split("/")[-2]
                i = int(tag[1:3])
                me = game(cell, i)[4]
                r = json.load(open(dd))
                s = score(r, me)
                sums[arm][i] = s
                ai = dict(r.get("cwrw", {}).get(str(me), {}))
                if cell == "clock_mirror":
                    for k2, v2 in r.get("cwrw", {}).get(str(1 - me), {}).items():
                        if k2 in keys:
                            ai[k2] = ai.get(k2, 0) + v2
                res = ("WON" if s == 1.0 else "LOST" if s == -1.0 else "lead %+.2f" % s)
                out.append("| %s | %s | %s | %d / %d | %d | %d | %d (%d) / %d | %d / %d | %d | %d | %d |" % (
                    tag, arm, res, _at(r, me, 600).get("army", 0), _at(r, me, CUT).get("army", 0), _at(r, 1 - me, CUT).get("army", 0),
                    _at(r, me, CUT).get("income", 0), ai.get("cwrw_shocks", 0), ai.get("cwrw_shocked", 0), ai.get("cwrw_ai_jumps", 0),
                    ai.get("cwrw_fast_nets", 0), ai.get("cwrw_spread", 0), ai.get("cwrw_soaked", 0), ai.get("cwrw_owl_bombs", 0), ai.get("cwrw_army_held", 0)))
        for arm in ("on", "off"):
            v = list(sums[arm].values())
            if v:
                out.append("\n%s: %d games, mean score %+.2f, won %d, lost %d, won or led %d" % (arm, len(v), st.mean(v), v.count(1.0), v.count(-1.0), sum(1 for x in v if x > 0)))
        both = sorted(set(sums["on"]) & set(sums["off"]))
        if len(both) > 1:
            diffs = [sums["on"][i] - sums["off"][i] for i in both]
            sd = st.stdev(diffs)
            t = st.mean(diffs) / (sd / len(diffs) ** 0.5) if sd > 0 else 0.0
            out.append("paired on - off (%d pairs): %+.2f (t %.1f), better %d / worse %d" % (len(diffs), st.mean(diffs), t, sum(1 for x in diffs if x > 0.01), sum(1 for x in diffs if x < -0.01)))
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
