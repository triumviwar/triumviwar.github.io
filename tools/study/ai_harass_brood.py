#!/usr/bin/env python3
"""AI HARASS BROOD (ai-harass-brood, docs/ai_harass_brood.md): the Brood computer's fixes against raids, measured.
    python3 tools/study/ai_harass_brood.py list
    python3 tools/study/ai_harass_brood.py run ARM [--root DIR] [--jobs 2] [--only hz|e8|cvc] [--n-hz 5] [--n-cvc 4]
    python3 tools/study/ai_harass_brood.py report [ARM ...]       (writes docs/ai_harass_brood/tables.md and prints it)
  ARM is a name in ARMS (its match switches); the games go to docs/ai_harass_brood/data/ARM/TAG/result.json.
  hz : the harass practice player (scripts/bench_raid.gd, "<faction>/balanced/<side>/harass") of each faction v the Hard
       OPTIMAL Brood computer, to 15:00, sides alternating, on the parity maps (bench-harass's seeds and maps first);
  e8 : the same, more games (8 / 6 / 16 against the Crown / Clockwork / Brood player), to 8:00 only: the workers and the
       income at 8:00, the raids' measure;
  cvc: the Hard OPTIMAL Brood computer v the Hard OPTIMAL computer of each faction, to 20:00, sides alternating.
Done games are skipped (a run can be stopped and started again)."""
import os, sys, json, math, shutil, collections
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm

FACS = ["crown", "clockwork", "brood"]
SH = qm.SHORT
MAPS = qm.PARITY_MAPS
HZ_END = 900
CVC_END = 1200
OUT = os.path.join(qm.ROOT, "docs/ai_harass_brood")
WORKERS = {"labourer", "winder", "grub"}
HALLS = {"town_hall", "clocktower", "mound_turtle", "brood_queen"}

# the arms: match switches (scripts/ai_harass_brood.gd)
ARMS = {
    "base": ["ahbr:off"],
    # (added one at a time: each arm is the fixes kept so far plus the next one; filled in as the measurements came)
    "open": ["ahbr:off", "ahbropen:on"],
    "raid": ["ahbr:off", "ahbrraid:on"],
    "raid2": ["ahbr:off", "ahbrraid:on"],          # (raid, second version: warriors first whenever raided and short at home)
    "gather": ["ahbr:off", "ahbrgather:on"],
    "hitback": ["ahbr:off", "ahbrhitback:on"],
    # (kept: only "gather", on by default since: its arm is the kept code's)
}


E8_END = 480
E8_N = {"crown": 8, "clockwork": 6, "brood": 16}     # (the Raptor raids hurt it most: more of those)


def games(n_hz=5, n_cvc=4, n_e8=99):
    out = []
    # e8: more games against the harass player, to 8:00 only (the workers and the income at 8:00: the raids' measure)
    for k0, hf in enumerate(FACS):
        for i in range(min(n_e8, E8_N[hf])):
            m = MAPS[(k0 + i) % len(MAPS)]
            seed = 1129500 + 37 * k0 + i
            me = (hf, "balanced", "harass")
            br = ("brood", "optimal", "hard")
            swap = i % 2 == 1
            a, b = (br, me) if swap else (me, br)
            out.append(("e8_%s_%d" % (SH[hf], i), m, seed, [(a[0], a[1], 0, a[2]), (b[0], b[1], 1, b[2])], 0 if swap else 1, E8_END))
    for k0, hf in enumerate(FACS):
        k = k0 * 3 + 2           # (bench-harass's pairing index of <hf> v brood: its seeds and maps for the first four)
        for i in range(n_hz):
            m = MAPS[(k + i * 2) % len(MAPS)]
            seed = 12900 + 17 * k + i
            me = (hf, "balanced", "harass")
            br = ("brood", "optimal", "hard")
            swap = i % 2 == 1
            a, b = (br, me) if swap else (me, br)
            out.append(("hz_%s_%d" % (SH[hf], i), m, seed, [(a[0], a[1], 0, a[2]), (b[0], b[1], 1, b[2])], 0 if swap else 1, HZ_END))
    for k0, cf in enumerate(FACS):
        for i in range(n_cvc):
            m = MAPS[(k0 * 2 + i) % len(MAPS)]
            seed = 1129300 + 31 * k0 + i
            br = ("brood", "optimal", "hard")
            fo = (cf, "optimal", "hard")
            swap = i % 2 == 1
            a, b = (fo, br) if swap else (br, fo)
            out.append(("cvc_%s_%d" % (SH[cf], i), m, seed, [(a[0], a[1], 0, a[2]), (b[0], b[1], 1, b[2])], 1 if swap else 0, CVC_END))
    return out


def run_one(g, arm, scratch):
    tag, m, seed, slots, bs, end = g
    data = os.path.join(OUT, "data", arm)
    spec = ",".join("/".join(str(x) for x in s) for s in slots)
    r = qm.run_one((tag, m, seed, []), scratch, end, data, ["slots:" + spec, "ahbrteam:%d" % bs] + ARMS[arm])
    # (ahbrteam: only the measured Brood computer plays the fixes: in the mirror the other one plays as before)
    shutil.rmtree(os.path.join(scratch, tag), ignore_errors=True)
    return r


# ------------------------------------------------------------------ the report

def load(arm, tag):
    p = os.path.join(OUT, "data", arm, tag, "result.json")
    if not os.path.exists(p):
        return None
    with open(p) as f:
        return json.load(f)


def at_min(r, p, m):
    for x in r["minutes"]:
        if x["p"] == p and int(round(x["t"] / 60)) == m:
            return x
    return None


def score(r, si):
    """+2 won, +1 led by 10% (income + 2 x army), 0 even, -1 trailed, -2 lost: from side si."""
    oi = 1 - si
    if r["winner"] >= 0:
        return 2 if r["winner"] == si else -2
    fin = sorted(r["final"], key=lambda x: x["p"])
    sc = [x["income"] + 2 * x["army"] for x in fin]
    if sc[si] > 1.1 * sc[oi]:
        return 1
    if sc[oi] > 1.1 * sc[si]:
        return -1
    return 0


def stats(r, bs):
    m8 = at_min(r, bs, 8)
    d8 = [d for d in r.get("deaths", []) if d[0] <= 480 and d[2] == bs and d[1] in WORKERS]
    halls = [d for d in r.get("deaths", []) if d[2] == bs and d[1] in HALLS]
    return {"score": score(r, bs), "wl": score(r, bs) > 0, "lost": score(r, bs) < 0,
            "wk_lost8": len(d8), "workers8": m8["workers"] if m8 else float("nan"),
            "income8": m8["income"] if m8 else float("nan"), "halls_lost": len(halls)}


def mean(xs):
    xs = [x for x in xs if x == x]
    return sum(xs) / len(xs) if xs else float("nan")


def paired_t(a, b):
    d = [x - y for x, y in zip(a, b) if x == x and y == y]
    n = len(d)
    if n < 2:
        return float("nan"), n
    m = sum(d) / n
    sd = math.sqrt(sum((x - m) ** 2 for x in d) / (n - 1))
    return (m / (sd / math.sqrt(n)) if sd > 0 else float("inf") if m else 0.0), n


def sign(a, b):
    up = sum(1 for x, y in zip(a, b) if x > y)
    dn = sum(1 for x, y in zip(a, b) if x < y)
    return up, dn


def sign_p(up, dn):
    """Two-sided exact sign test (ties left out)."""
    n = up + dn
    if n == 0:
        return 1.0
    k = min(up, dn)
    p = sum(math.comb(n, i) for i in range(k + 1)) / 2 ** n
    return min(1.0, 2 * p)


def report(arms):
    gl = games(99, 99, 99)
    out = ["# AI harass Brood: tables\n",
           "Read from the BROOD COMPUTER's side. hz = against the harass practice player (to 15:00), cvc = against the Hard "
           "OPTIMAL computers (to 20:00). Won or led = won, or 10% ahead at the bell (income + 2 x army). Score: won 2, led 1, "
           "even 0, trailed -1, lost -2. Workers lost = its grubs killed by 8:00; income = food earned by 8:00. Halls lost = "
           "Mound Turtles (and the Mother) killed. Paired against `base` game by game (same tag: same map, seed, sides); t = "
           "paired t of the score, sign = games better / worse; (+d, t) after workers lost and income = the mean paired change against base and its t.\n"]
    for kind in ("hz", "e8", "cvc"):
        out.append("\n## %s\n" % kind)
        out.append("| arm | games | won or led | lost | mean score | t (score v base) | sign | workers lost by 8:00 | workers at 8:00 | income 8:00 | halls lost |")
        out.append("|---|---|---|---|---|---|---|---|---|---|---|")
        for arm in arms:
            rows, base_sc, my_sc = [], [], []
            pairs = {"wk_lost8": ([], []), "income8": ([], [])}
            for g in gl:
                if not g[0].startswith(kind + "_"):
                    continue
                r = load(arm, g[0])
                if r is None:
                    continue
                s = stats(r, g[4])
                rows.append(s)
                b = load("base", g[0])
                if b is not None and arm != "base":
                    bst = stats(b, g[4])
                    base_sc.append(bst["score"])
                    my_sc.append(s["score"])
                    for k in pairs:
                        pairs[k][0].append(s[k])
                        pairs[k][1].append(bst[k])
            if not rows:
                continue
            t, n = paired_t(my_sc, base_sc)
            up, dn = sign(my_sc, base_sc)
            def pt(k):
                if arm == "base":
                    return ""
                tt, nn = paired_t(pairs[k][0], pairs[k][1])
                d = mean([x - y for x, y in zip(pairs[k][0], pairs[k][1])])
                return " (%+.1f, t %.1f)" % (d, tt) if nn >= 2 else ""
            out.append("| %s | %d | %d | %d | %+.2f | %s | %s | %.1f%s | %.1f | %.0f%s | %.2f |" % (
                arm, len(rows), sum(s["wl"] for s in rows), sum(s["lost"] for s in rows), mean([s["score"] for s in rows]),
                ("%.2f (n %d)" % (t, n)) if arm != "base" and n >= 2 else "-", ("%d / %d (p %.2f)" % (up, dn, sign_p(up, dn))) if arm != "base" else "-",
                mean([s["wk_lost8"] for s in rows]), pt("wk_lost8"), mean([s["workers8"] for s in rows]), mean([s["income8"] for s in rows]), pt("income8"),
                mean([s["halls_lost"] for s in rows])))
        # by enemy faction
        out.append("\nBy the enemy's faction (won or led / games, workers lost by 8:00, income 8:00):\n")
        out.append("| arm | " + " | ".join(FACS) + " |")
        out.append("|---|" + "---|" * len(FACS))
        for arm in arms:
            cells = []
            for f in FACS:
                rs = []
                for g in gl:
                    if g[0].startswith("%s_%s_" % (kind, SH[f])):
                        r = load(arm, g[0])
                        if r is not None:
                            rs.append(stats(r, g[4]))
                cells.append("%d/%d, %.1f, %.0f" % (sum(s["wl"] for s in rs), len(rs), mean([s["wk_lost8"] for s in rs]),
                                                   mean([s["income8"] for s in rs])) if rs else "-")
            out.append("| %s | %s |" % (arm, " | ".join(cells)))
    txt = "\n".join(out) + "\n"
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "tables.md"), "w") as f:
        f.write(txt)
    print(txt)


if __name__ == "__main__":
    arg = lambda k, d: sys.argv[sys.argv.index(k) + 1] if k in sys.argv else d
    if len(sys.argv) < 2 or sys.argv[1] not in ("list", "run", "report"):
        print(__doc__)
        sys.exit(1)
    if sys.argv[1] == "report":
        report([a for a in sys.argv[2:]] or [a for a in ARMS if os.path.isdir(os.path.join(OUT, "data", a))])
        sys.exit(0)
    gl = games(int(arg("--n-hz", "5")), int(arg("--n-cvc", "4")))
    only = arg("--only", "")
    if only:
        gl = [g for g in gl if g[0].startswith(only + "_")]
    if sys.argv[1] == "list":
        for g in gl:
            print(g)
        print(len(gl), "games")
        sys.exit(0)
    arm = sys.argv[2]
    if "--root" in sys.argv:
        qm.RUN_ROOT = os.path.abspath(arg("--root", qm.ROOT))
    scratch = arg("--scratch", "/home/claude/work/scratch")
    gl.sort(key=lambda g: -g[5])           # (the long games first: the pool ends evenly)
    print("%d games, arm %s %s" % (len(gl), arm, ARMS[arm]), flush=True)
    with ThreadPoolExecutor(int(arg("--jobs", "2"))) as ex:
        for t in ex.map(lambda g: run_one(g, arm, scratch), gl):
            print("done", t, flush=True)
