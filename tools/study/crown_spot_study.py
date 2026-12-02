#!/usr/bin/env python3
"""THE CROWN SPOT STUDY (job crown-spot-study, docs/crown_spot_study.md; the owner said "Do it" 2026-12-02).
crown-mirror-20 found spot B ahead in the Crown mirror (20 v 7 won or led, its 4th hall at 10:00 v 13:00). This job made
the Crown computer's spot-dependent choices decide in their own start's frame (switches `fairscout`, `fairwall`) and
measures it here: every arm runs the same seeds both ways, the fix on ("fix") and off ("off": fairscout:off fairwall:off,
the play of main), so the pairs differ only by the fix.

    mirror  Hard OPTIMAL Crown v Hard OPTIMAL Crown, 30 games, crown-mirror-20's seeds (1126001 + i), map PARITY_MAPS[i % 6],
            P1 on spot B when (i + i // 6) % 2 (the switch `spotswap`): 15 / 15
    mirrorsw  the same 30 seeds the other way round (P1 on the other spot): with `mirror` every seed is played both ways, so
            each player's plan dice (AIOptimal: seeded by the match seed and the player) stand once on each spot
    vbrood  Hard OPTIMAL Crown (P1) v Hard OPTIMAL Brood, 8 games, seeds 1202101 + i, the Crown on spot B the same way
    vclock  Hard OPTIMAL Crown (P1) v Hard OPTIMAL Clockwork, 8 games, seeds 1202201 + i

    python3 tools/study/crown_spot_study.py run ARM[,ARM] [--jobs 2] [--push]     (ARM = mirror_fix, mirror_off, ...)
    python3 tools/study/crown_spot_study.py report
    python3 tools/study/crown_spot_study.py cm20        (crown-mirror-20's 110 games by the plans each spot drew)
Every game to 20:00 (a defeat ends it sooner). Data: docs/crown_spot_study/data/<arm>/<tag>/ (result.json, story.txt).
Won = the other side beaten; led = 10% ahead at the bell on income earned + 2 x army (crown-mirror-20's rule)."""
import os, re, sys, json, glob, math, shutil, statistics as st
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm
import crown_mirror_20 as cm

MAPS = qm.PARITY_MAPS
DATA = os.path.join(qm.ROOT, "docs/crown_spot_study/data")
OFF = ["fairscout:off", "fairwall:off"]
SETS = {"mirror": (30, 1126001, ("crown", "crown")), "mirrorsw": (30, 1126001, ("crown", "crown")), "vbrood": (8, 1202101, ("crown", "brood")),
        "vclock": (8, 1202201, ("crown", "clockwork"))}


def spot_of(i):
    return (i + i // 6) % 2


def queue(arm):
    s, mode = arm.rsplit("_", 1)
    n, seed0, fac = SETS[s]
    out = []
    for i in range(n):
        m = MAPS[i % 6]
        sp = spot_of(i) if s != "mirrorsw" else 1 - spot_of(i)      # (mirrorsw: the same seeds the other way round)
        tag = "g%02d_%s_%s" % (i, m, "A" if sp == 0 else "B")
        extra = (OFF if mode == "off" else []) + (["spotswap"] if sp else [])
        out.append((tag, m, seed0 + i, [(fac[0], "optimal", 0), (fac[1], "optimal", 1)], extra))
    return out


def run(g, out, dd):
    tag, m, seed, slots, extra = g
    r = qm.run_one((tag, m, seed, slots), out, cm.CUT, dd, extra)
    shutil.rmtree(os.path.join(out, tag), ignore_errors=True)       # (the game's own files: the disk is small)
    return r


def first_min(g, p, k):
    """the first minute side p stood with k halls (None: never by 20:00)."""
    for x in sorted(g["minutes"], key=lambda x: x["t"]):
        if x["p"] == p and x["t"] <= cm.CUT and (x.get("halls") or 0) >= k:
            return x["t"] / 60.0
    return None


def rows_of(arm):
    cm.DATA = DATA
    rows = []
    for d in sorted(glob.glob(os.path.join(DATA, arm, "g*"))):
        x = cm.one(d)
        if not x:
            continue
        g = json.load(open(os.path.join(d, "result.json")))
        a = 0 if x["spot"] == 0 else 1        # (the side on spot A)
        x["halls_at"] = {k: (first_min(g, a, k), first_min(g, 1 - a, k)) for k in (3, 4, 5)}
        rows.append(x)
    return rows


def picks_of(d, sp):
    """the plan each spot's side picked first ({"A": plan, "B": plan}) and the minutes of its expansions, from story.txt."""
    spot = lambda p: ("A" if p == 1 else "B") if sp == 0 else ("B" if p == 1 else "A")
    pk, ex = {}, {"A": [], "B": []}
    f = os.path.join(d, "story.txt")
    if not os.path.exists(f):
        return pk, ex
    for l in open(f, errors="replace"):
        m = re.match(r"\[(\d+):(\d+)\] P(\d) Crown (.*)", l)
        if not m:
            continue
        s_, t, txt = spot(int(m.group(3))), int(m.group(1)) + int(m.group(2)) / 60.0, m.group(4)
        r = re.match(r"reads the enemy as (\w+).*?picks ([\w ]+?):", txt)
        if r and s_ not in pk:
            pk[s_] = r.group(2)
        if txt.startswith("expands"):
            ex[s_].append(t)
    return pk, ex


def winner_spot(x):
    """the spot whose side won or led ("=" even)."""
    if x["res"] == "=":
        return "="
    p1 = x["res"] in "Ww"
    return "A" if p1 == (x["spot"] == 0) else "B"


def cm20():
    """crown-mirror-20's 110 games by the plans each spot's side drew."""
    cm.DATA = os.path.join(qm.ROOT, "docs/crown_mirror_20/data")
    cells = {}
    hall4 = {}
    for arm in ("base", "base2", "p2", "p3", "p4"):
        for d in sorted(glob.glob(os.path.join(cm.DATA, arm, "g*"))):
            x = cm.one(d)
            if not x:
                continue
            pk, ex = picks_of(d, x["spot"])
            key = (pk.get("A", "?"), pk.get("B", "?"))
            c = cells.setdefault(key, {"A": 0, "B": 0, "=": 0, "seeds": set()})
            c[winner_spot(x)] += 1
            c["seeds"].add(int(os.path.basename(d)[1:3]))
            for s_ in "AB":
                hall4.setdefault(pk.get(s_, "?"), []).append(ex[s_][2] if len(ex[s_]) > 2 else 25.0)
    print("| spot A's plan | spot B's plan | games (seeds) | spot A won or led | spot B | even |")
    print("|---|---|---|---|---|---|")
    for k in sorted(cells):
        c = cells[k]
        print("| %s | %s | %d (%d) | %d | %d | %d |" % (k[0], k[1], c["A"] + c["B"] + c["="], len(c["seeds"]), c["A"], c["B"], c["="]))
    print()
    for k, v in sorted(hall4.items()):
        print("- %s: 4th hall laid at a median %.1f min (%d sides; 25 = not by 20:00)" % (k, st.median(v), len(v)))


def both_ways():
    """every seed played both ways (mirror_fix and mirrorsw_fix): the spot's effect with each player's dice on both spots."""
    a = {int(x["tag"][1:3]): x for x in rows_of("mirror_fix")}
    b = {int(x["tag"][1:3]): x for x in rows_of("mirrorsw_fix")}
    common = sorted(set(a) & set(b))
    if not common:
        return
    ga = []      # per seed: the mean over its two games of g for the side on spot A
    wa = wb = ev = 0
    for i in common:
        for x in (a[i], b[i]):
            w = winner_spot(x)
            wa += w == "A"
            wb += w == "B"
            ev += w == "="
        ga.append(((a[i]["g"] if a[i]["spot"] == 0 else -a[i]["g"]) + (b[i]["g"] if b[i]["spot"] == 0 else -b[i]["g"])) / 2.0)
    print("- both ways (the fix on): %d seeds, %d games: spot A won or led %d, spot B %d, even %d (sign p %.2f); mean g for spot A %+.2f (t %.1f)" % (
        len(common), 2 * len(common), wa, wb, ev, sign_p(wa, wb), sum(ga) / len(ga), cm.tstat(ga)))
    hs = {"A": [], "B": []}
    for i in common:
        for x in (a[i], b[i]):
            hs["A"].append(x["halls_at"][4][0])
            hs["B"].append(x["halls_at"][4][1])
    print("  4th hall standing, median minute: spot A %s, spot B %s" % (cm.f1(med(hs["A"])), cm.f1(med(hs["B"]))))


def sign_p(a, b):
    n = a + b
    if n == 0:
        return 1.0
    k = min(a, b)
    p = sum(math.comb(n, i) for i in range(k + 1)) / 2 ** n
    return min(1.0, 2 * p)


def med(v):
    v = [x for x in v if x is not None]
    return st.median(v) if v else None


def report():
    f = cm.f1
    print("| arm | games | decided | spot A won or led / spot B (p) | mean g for spot A (t) | P1 won or led / P2 | 3rd hall A / B (median min) | 4th hall A / B | 5th hall A / B |")
    print("|---|---|---|---|---|---|---|---|---|")
    for s in SETS:
        for mode in ("off", "fix"):
            arm = s + "_" + mode
            rows = rows_of(arm)
            if not rows:
                continue
            sm = cm.summ(rows)
            ha = {k: (med([x["halls_at"][k][0] for x in rows]), med([x["halls_at"][k][1] for x in rows])) for k in (3, 4, 5)}
            if s in ("mirror", "mirrorsw"):
                spot = "%d / %d (%.2f)" % (sm["a"], sm["b"], sign_p(sm["a"], sm["b"]))
                hall = " | ".join("%s / %s" % (f(ha[k][0]), f(ha[k][1])) for k in (3, 4, 5))
            else:
                # the Crown is P1: its result on spot A against on spot B
                ca = [x for x in rows if x["spot"] == 0]
                cb = [x for x in rows if x["spot"] == 1]
                wa = sum(1 for x in ca if x["res"] in "Ww")
                wb = sum(1 for x in cb if x["res"] in "Ww")
                spot = "Crown won or led on A %d of %d, on B %d of %d" % (wa, len(ca), wb, len(cb))
                hall = " | ".join("Crown A %s, B %s" % (f(med([x["halls_at"][k][0] for x in ca])), f(med([x["halls_at"][k][1] for x in cb]))) for k in (3, 4, 5))
            print("| %s | %d | %d | %s | %+.2f (%.1f) | %d / %d | %s |" % (arm, sm["n"], sm["dec"], spot, sm["ag"], sm["at"], sm["p1"], sm["p2"], hall))
    print()
    print("Game by game, fix against off (the same seed):")
    for s in SETS:
        off = {x["tag"]: x for x in rows_of(s + "_off")}
        fix = {x["tag"]: x for x in rows_of(s + "_fix")}
        common = sorted(set(off) & set(fix))
        if not common:
            continue
        d = [fix[t]["g"] - off[t]["g"] for t in common]
        better = sum(1 for v in d if v > 0.05)
        worse = sum(1 for v in d if v < -0.05)
        print("- %s: %d pairs, P1's g fix - off mean %+.2f (t %.1f), P1 better in %d, worse in %d (sign p %.2f)" % (
            s, len(common), sum(d) / len(d), cm.tstat(d), better, worse, sign_p(better, worse)))
    both_ways()


if __name__ == "__main__":
    arg = lambda key, d: sys.argv[sys.argv.index(key) + 1] if key in sys.argv else d
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "run":
        arms = sys.argv[2].split(",")
        qm.RUN_ROOT = os.path.abspath(arg("--root", qm.ROOT))
        jobs = int(arg("--jobs", "2"))
        work = []
        for arm in arms:
            dd = os.path.join(DATA, arm)
            os.makedirs(dd, exist_ok=True)
            work += [(arm, g, "/tmp/claude-0/css_out/" + arm, dd) for g in queue(arm)]
        # (pairs side by side: game i of every arm before game i + 1)
        work.sort(key=lambda w: (int(w[1][0][1:3]), arms.index(w[0])))
        with ThreadPoolExecutor(jobs) as ex:
            for t in ex.map(lambda w: (w[0], run(w[1], w[2], w[3])), work):
                print("done", *t, flush=True)
    elif cmd == "report":
        report()
    elif cmd == "cm20":
        cm20()
    else:
        print(__doc__)
