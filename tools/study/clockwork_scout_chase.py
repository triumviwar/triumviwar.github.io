#!/usr/bin/env python3
"""CLOCKWORK SCOUT CHASE (clockwork-scout-chase, docs/clockwork_scout_chase.md): Hard computers, each game twice: the fix
ON (arm "on") and OFF (arm "off", `scoutrein:off` = 0.38.336: hunters sent home on an attack-move, no rein-in, the harass
may adopt them). Clockwork v Brood on both spots (`spotswap`) and Crown v Brood. A measuring tool.
    python3 tools/study/clockwork_scout_chase.py run OUT [--jobs 2] [--end 720] [--godot PATH]
    python3 tools/study/clockwork_scout_chase.py report OUT
OUT/<arm>/<tag>/ keeps result.json, run.out and chase.txt (the match log's lines about scouts, the harass and the rein-in).
The study's own signature of the fault: a unit adopted by the harass "out alone" within 30 s of the same side letting a
scout go (CHASE ADOPT)."""
import os, re, sys, json, subprocess
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MAPS = ["hollowfen", "greenhold", "dune_sea"]
SEEDS = [1203001, 1203002]
ARMS = {"on": [], "off": ["scoutrein:off"]}
KEEP = re.compile(r"scout|harass|calls a|pulls back|goes home", re.I)


def games():
    out = []
    for m in MAPS:
        for s in SEEDS:
            for swap in (False, True):
                out.append(("cb_%s_%d%s" % (m, s, "_sw" if swap else ""), m, s, "brood/optimal/0,clockwork/optimal/1", swap))
            out.append(("crb_%s_%d" % (m, s), m, s, "crown/optimal/0,brood/optimal/1", s % 2 == 0))
    return out


def run(job, out, end, godot):
    arm, tag, m, seed, slots, swap = job
    d = os.path.join(out, arm, tag)
    if os.path.exists(os.path.join(d, "result.json")):
        return arm + "/" + tag + " (had)"
    os.makedirs(d, exist_ok=True)
    cmd = ["timeout", "3000", godot, "--headless", "--fixed-fps", "30", "--path", ROOT, "--script", "res://tools/qa_match.gd",
           "--", "map:" + m, "seed:%d" % seed, "end:%d" % end, "out:" + d, "slots:" + slots, "diff:hard"] + ARMS[arm] + (["spotswap"] if swap else [])
    with open(os.path.join(d, "run.out"), "wb") as f:
        subprocess.call(cmd, stdout=f, stderr=subprocess.STDOUT)
    lg = os.path.join(d, "log.txt")
    if os.path.exists(lg):
        with open(lg, errors="replace") as f, open(os.path.join(d, "chase.txt"), "w") as o:
            for l in f:
                if l.startswith("[") and KEEP.search(l) and "busy with" not in l:
                    o.write(l)
        os.remove(lg)
    for fn in ("story.txt",):
        p = os.path.join(d, fn)
        if os.path.exists(p):
            os.remove(p)
    return arm + "/" + tag


def _secs(s):
    mm, ss = s.split(":")
    return int(mm) * 60 + int(ss)


def chase_stats(path):
    lets = {}       # "P2" -> [secs]
    adopt = 0
    adopt_after = 0
    reined = 0
    if not os.path.exists(path):
        return 0, 0, 0
    for l in open(path, errors="replace"):
        m = re.match(r"\[(\d+:\d+)\] (P\d)", l)
        if not m:
            continue
        t, p = _secs(m.group(1)), m.group(2)
        if "lets the" in l and "scouting" in l:
            lets.setdefault(p, []).append(t)
        elif "harass the workers (out alone)" in l:
            adopt += 1
            if any(0 <= t - x <= 30 for x in lets.get(p, [])):
                adopt_after += 1
        elif "calls a" in l and "back from chasing a scout" in l:
            reined += 1
    return adopt, adopt_after, reined


def score(minute):
    return float(minute.get("income", 0)) + 2.0 * float(minute.get("army", 0))


def report(out):
    rows = {}
    for arm in ARMS:
        ad = os.path.join(out, arm)
        if not os.path.isdir(ad):
            continue
        for tag in sorted(os.listdir(ad)):
            rj = os.path.join(ad, tag, "result.json")
            if not os.path.exists(rj):
                continue
            d = json.load(open(rj))
            mins = d.get("minutes", [])
            last = {}
            for x in mins:
                last[int(x["p"])] = x
            win = int(d.get("winner", -1))
            lead = -1
            if win < 0 and len(last) == 2:
                a, b = score(last[0]), score(last[1])
                lead = 0 if a > b * 1.1 else (1 if b > a * 1.1 else -1)
            facs = [s.split("/")[0] if isinstance(s, str) else s.get("faction") for s in d.get("slots", [])]
            ad_, aa, rn = chase_stats(os.path.join(ad, tag, "chase.txt"))
            errs = 0
            ro = os.path.join(ad, tag, "run.out")
            if os.path.exists(ro):
                errs = sum(1 for l in open(ro, errors="replace") if "SCRIPT ERROR" in l)
            rows.setdefault(tag, {})[arm] = {"win": win, "lead": lead, "end": d.get("end"), "facs": facs,
                                             "inc": [last.get(p, {}).get("income", 0) for p in (0, 1)],
                                             "army": [last.get(p, {}).get("army", 0) for p in (0, 1)],
                                             "adopt": ad_, "adopt_after": aa, "reined": rn, "errs": errs}
    print("| game | arm | winner (led) | income P1/P2 at the end | army P1/P2 | harass adoptions (after a scout let go) | reined in | script errors |")
    print("|---|---|---|---|---|---|---|---|")
    tot = {a: {"adopt_after": 0, "reined": 0, "same": 0, "n": 0, "errs": 0} for a in ARMS}
    for tag in sorted(rows):
        for arm in ARMS:
            r = rows[tag].get(arm)
            if not r:
                continue
            w = ("P%d" % (r["win"] + 1)) if r["win"] >= 0 else ("(P%d)" % (r["lead"] + 1) if r["lead"] >= 0 else "even")
            print("| %s | %s | %s | %s / %s | %s / %s | %d (%d) | %d | %d |" % (tag, arm, w, r["inc"][0], r["inc"][1], r["army"][0], r["army"][1],
                                                                            r["adopt"], r["adopt_after"], r["reined"], r["errs"]))
            t = tot[arm]
            t["adopt_after"] += r["adopt_after"]
            t["reined"] += r["reined"]
            t["errs"] += r["errs"]
            t["n"] += 1
    same = 0
    both = 0
    for tag in rows:
        if "on" in rows[tag] and "off" in rows[tag]:
            both += 1
            a, b = rows[tag]["on"], rows[tag]["off"]
            ka = a["win"] if a["win"] >= 0 else 10 + a["lead"]
            kb = b["win"] if b["win"] >= 0 else 10 + b["lead"]
            same += 1 if ka == kb else 0
    print()
    for arm in ARMS:
        t = tot[arm]
        print("%s: %d games, harass adoptions right after a scout was let go %d, units reined in %d, script errors %d" % (arm, t["n"], t["adopt_after"], t["reined"], t["errs"]))
    print("paired games with the same result (winner or leader): %d of %d" % (same, both))


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return
    out = os.path.abspath(sys.argv[2])
    if sys.argv[1] == "report":
        report(out)
        return
    jobs, end, godot = 2, 720, "godot"
    a = sys.argv[3:]
    for i, x in enumerate(a):
        if x == "--jobs":
            jobs = int(a[i + 1])
        elif x == "--end":
            end = int(a[i + 1])
        elif x == "--godot":
            godot = a[i + 1]
    q = [(arm,) + g for g in games() for arm in ARMS]
    with ThreadPoolExecutor(jobs) as ex:
        for r in ex.map(lambda j: run(j, out, end, godot), q):
            print(r, flush=True)


if __name__ == "__main__":
    main()
