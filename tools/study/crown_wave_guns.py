#!/usr/bin/env python3
"""CROWN WAVE GUNS (job crown-wave-guns, docs/crown_wave_guns.md). A measuring tool: it changes no rule.
Hard games to 15:00, every arm plays the SAME games (map, seed, spots):
  ck   the Crown OPTIMAL v the Clockwork OPTIMAL on the six parity maps
  cb   the Crown OPTIMAL v the Brood OPTIMAL on the six parity maps
  cc   the Crown mirror (OPTIMAL v OPTIMAL) on the six parity maps
  kt   the owner's game: the Clockwork BALANCED v the Crown TIMING ATTACK on Cinder Steps
game i (0..n-1) has seed 3041201 + i (kt: 1090362156 + i), map PARITY_MAPS[i % 6], spot (i // 6) % 2 (spot 0: the Crown,
or the first Crown, in slot 0). tools/cwg_watch.gd (in tools/qa_match.gd) counts the Crown's lone guns; AICrownGuns'
count (result.json crown_ai guns) every fight's guns set at contact and firing in its first 10 s; AIGunHunt the hunts.
    python3 tools/study/crown_wave_guns.py run ARM [--jobs 2] [--end 900] [--only ck,cb,cc,kt] [--n 20] [--root FROZEN]
    python3 tools/study/crown_wave_guns.py report [ARM ...]
ARM: on (the new code) | off (`cwg:off`: all of it, the hunt too) | nohunt (`cwghunt:off`: the Crown's fixes only).
Data: docs/crown_wave_guns/data/<arm>/<tag>/ (result.json, story.txt, planlog.txt)."""
import os, sys, json, glob, statistics as st, math
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm

ARMS = {"off": ["cwg:off"], "on": [], "nohunt": ["cwghunt:off"]}
DATA = os.path.join(qm.ROOT, "docs/crown_wave_guns/data")
OUT = "/tmp/claude-0/cwg_runs"
PAIRS = {"ck": ("optimal", "clockwork", "optimal"), "cb": ("optimal", "brood", "optimal"),
         "cc": ("optimal", "crown", "optimal"), "kt": ("timing", "clockwork", "balanced")}


def arg(k, d):
    return sys.argv[sys.argv.index(k) + 1] if k in sys.argv else d


def queue(n=20, only=""):
    out = []
    keys = only.split(",") if only else list(PAIRS)
    for i in range(n):
        for key in keys:
            cplan, foe, fplan = PAIRS[key]
            if key == "kt":
                m, seed, spot = "cinder_steps", 1090362156 + i, i % 2
            else:
                m, seed, spot = qm.PARITY_MAPS[i % 6], 3041201 + i, (i // 6) % 2
            a, b = ("crown", cplan), (foe, fplan)
            s1, s2 = (a, b) if spot == 0 else (b, a)
            tag = "%s_g%02d_%s_s%d" % (key, i, m, spot)
            out.append((tag, m, seed, [(s1[0], s1[1], 0), (s2[0], s2[1], 1)]))
    return out


def run(arm, jobs=2, end=900, only="", n=20):
    qm.EXTRA = ARMS[arm]
    qm.KEEP_GREP = "Crown"
    data = os.path.join(DATA, arm)
    out = os.path.join(OUT, arm)
    q = queue(n, only)
    with ThreadPoolExecutor(jobs) as ex:
        for r in ex.map(lambda g: qm.run_one(g, out, end, data), q):
            print(r, flush=True)


def crown_slots(tag):
    if tag.startswith("cc"):
        return [0, 1]
    return [0 if tag.endswith("_s0") else 1]


def score(side):
    return float(side.get("income", side.get("earned", 0)) or 0) + 2.0 * float(side.get("army", 0) or 0)


def load(arm):
    out = {}
    for f in sorted(glob.glob(os.path.join(DATA, arm, "*", "result.json"))):
        tag = os.path.basename(os.path.dirname(f))
        try:
            out[tag] = json.load(open(f))
        except Exception:
            pass
    return out


def outcome(tag, r):
    c = crown_slots(tag)[0]
    if r.get("over") and r.get("winner", -1) >= 0:
        return "won" if r["winner"] == c else "lost"
    fin = r.get("final", [])
    if len(fin) < 2:
        return "?"
    a, b = score(fin[c]), score(fin[1 - c])
    if a > b * 1.1:
        return "led"
    if b > a * 1.1:
        return "behind"
    return "even"


def crown_ai(r, slot):
    ca = r.get("crown_ai", {})
    if isinstance(ca, list):
        return ca[slot] if slot < len(ca) else {}
    return ca.get(str(slot), {}) if isinstance(ca, dict) else {}


def fights(r, slot):
    g = crown_ai(r, slot).get("guns", {})
    return g.get("fights", []) if isinstance(g, dict) else []


def stats(arm, key):
    res = {t: r for t, r in load(arm).items() if t.startswith(key + "_")}
    agg = {"games": len(res), "out_fights": 0, "out_guns": 0, "out_set": 0, "out_fired": 0, "out_k": 0.0, "out_l": 0.0,
           "all_guns": 0, "all_set": 0, "all_fired": 0, "k": 0.0, "l": 0.0, "lone_s": 0.0, "near_s": 0.0, "died_lone": 0,
           "guns_lost": 0, "runs_near": 0, "waits": 0, "backs": 0, "lone_back": 0, "hunt_sent": 0, "hunt_guns_killed": 0,
           "won": 0, "led": 0, "even": 0, "behind": 0, "lost": 0, "errors": 0}
    for t, r in res.items():
        for s in crown_slots(t):
            for f in fights(r, s):
                # [t0, home, formed, guns, set, fired, killed, lost, x, y]
                if not isinstance(f, (list, tuple)) or len(f) < 8:
                    continue
                guns, setn, fired, k, l = int(f[3]), int(f[4]), int(f[5]), float(f[6]), float(f[7])
                agg["all_guns"] += guns
                agg["all_set"] += setn
                agg["all_fired"] += fired
                agg["k"] += k
                agg["l"] += l
                if not f[1] and guns > 0:
                    agg["out_fights"] += 1
                    agg["out_guns"] += guns
                    agg["out_set"] += setn
                    agg["out_fired"] += fired
                    agg["out_k"] += k
                    agg["out_l"] += l
            cw = r.get("cwg", {}).get(str(s), {})
            for k in ("lone_s", "near_s", "died_lone", "guns_lost", "runs_near"):
                agg[k] += cw.get(k, 0)
            c = crown_ai(r, s).get("cwg", {})
            for k in ("waits", "backs", "lone_back"):
                agg[k] += int(c.get(k, 0))
        for tm, h in r.get("gunhunt", {}).items():
            if int(tm) not in crown_slots(t) or t.startswith("cc"):
                agg["hunt_sent"] += int(h.get("sent", 0))
                agg["hunt_guns_killed"] += int(h.get("guns_killed", 0))
        o = outcome(t, r)
        if o in agg:
            agg[o] += 1
        if os.path.exists(os.path.join(DATA, arm, t, "errors.txt")):
            agg["errors"] += 1
    return agg


def paired(key, a="on", b="off"):
    """Per game: on minus off, of the Crown's (score share at the end)."""
    ra, rb = load(a), load(b)
    d = []
    for t in sorted(ra):
        if not t.startswith(key + "_") or t not in rb:
            continue
        c = crown_slots(t)[0]
        fa, fb = ra[t].get("final", []), rb[t].get("final", [])
        if len(fa) < 2 or len(fb) < 2:
            continue
        sa = score(fa[c]) / max(1.0, score(fa[c]) + score(fa[1 - c]))
        sb = score(fb[c]) / max(1.0, score(fb[c]) + score(fb[1 - c]))
        if ra[t].get("over") and ra[t].get("winner", -1) >= 0:
            sa = 1.0 if ra[t]["winner"] == c else 0.0
        if rb[t].get("over") and rb[t].get("winner", -1) >= 0:
            sb = 1.0 if rb[t]["winner"] == c else 0.0
        d.append(sa - sb)
    if len(d) < 2:
        return None
    m = st.mean(d)
    sd = st.stdev(d)
    return {"n": len(d), "mean": m, "t": m / (sd / math.sqrt(len(d))) if sd > 0 else 0.0,
            "better": sum(1 for x in d if x > 0.02), "worse": sum(1 for x in d if x < -0.02)}


def report(arms):
    for key in PAIRS:
        print("== %s (%s)" % (key, " v ".join(PAIRS[key])))
        for arm in arms:
            s = stats(arm, key)
            if s["games"] == 0:
                continue
            pct = lambda a, b: "%d%%" % round(100.0 * a / b) if b else "-"
            print("  %-4s games %2d | out fights w/ guns %3d: guns %3d set at contact %s fired 10 s %s k/l %.2f | all: set %s fired %s k/l %.2f"
                  % (arm, s["games"], s["out_fights"], s["out_guns"], pct(s["out_set"], s["out_guns"]), pct(s["out_fired"], s["out_guns"]),
                     s["out_k"] / max(1.0, s["out_l"]), pct(s["all_set"], s["all_guns"]), pct(s["all_fired"], s["all_guns"]), s["k"] / max(1.0, s["l"])))
            print("       lone gun-s %d (near the enemy %d) runs near %d, lone guns died %d of %d lost | waits %d backs %d sent back %d | enemy hunts %d killed %d guns"
                  % (s["lone_s"], s["near_s"], s["runs_near"], s["died_lone"], s["guns_lost"], s["waits"], s["backs"], s["lone_back"], s["hunt_sent"], s["hunt_guns_killed"]))
            print("       W-led-even-behind-L %d-%d-%d-%d-%d  errors %d" % (s["won"], s["led"], s["even"], s["behind"], s["lost"], s["errors"]))
        for a, b in (("on", "off"), ("nohunt", "off"), ("on", "nohunt")):
            if a not in arms or b not in arms:
                continue
            p = paired(key, a, b)
            if p:
                print("  paired %s-%s (the Crown's share): n %d mean %+.3f t %.2f better %d worse %d" % (a, b, p["n"], p["mean"], p["t"], p["better"], p["worse"]))


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "report"
    if cmd == "run":
        qm.RUN_ROOT = os.path.abspath(arg("--root", qm.ROOT))
        run(sys.argv[2], int(arg("--jobs", "2")), int(arg("--end", "900")), arg("--only", ""), int(arg("--n", "20")))
    else:
        report(sys.argv[2:] or ["off", "on", "nohunt"])
