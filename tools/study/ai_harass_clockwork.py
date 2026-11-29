#!/usr/bin/env python3
"""AI HARASS, THE CLOCKWORK (ai-harass-clockwork, docs/ai_harass_clockwork.md): the Clockwork computer's four fixes
(scripts/ai_harass_clockwork.gd, switches ahcw<name>:on/off) measured one at a time.
    python3 tools/study/ai_harass_clockwork.py list ARM [--n 4]
    python3 tools/study/ai_harass_clockwork.py run OUT ARM [--n 4] [--jobs 2] [--only harass|cpu]
    python3 tools/study/ai_harass_clockwork.py report [ARM ...]      (writes docs/ai_harass_clockwork/tables.md)
  ARM is a name and its switches: "base" (ahcw:off) or e.g. "flex=ahcwflex:on" or "flex+raid=ahcwflex:on+ahcwraid:on".
  harass: the harass practice player (docs/bench_harass.md) of each faction v the Hard OPTIMAL Clockwork, to 15:00, the
          bench-harass study's own tags, seeds and sides (N a faction; the base arm can use that study's games:
          `seed-base` copies them in);
  cpu   : the Hard OPTIMAL Clockwork v the Hard OPTIMAL computer of each faction, to 20:00, sides alternating.
Done games (DATA/<arm>/<tag>/result.json) are skipped."""
import os, sys, json, shutil, math
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm
import bench_harass as bh

FACS = ["crown", "clockwork", "brood"]
SH = qm.SHORT
MAPS = qm.PARITY_MAPS
DATA = os.path.join(qm.ROOT, "docs/ai_harass_clockwork/data")
H_END = 900
C_END = 1200
WORKERS = {"labourer", "winder", "grub"}
MARKS = ("hits back (", "Ratchet Turret by a hall", "holds its push:", "turns back to Balanced", "meets a small raid",
         "whole army defends", "optimal: reads", "push 1 goes out", "push 2 goes out")


def harass_games(n):
    """[(tag, map, seed, slots, cw_side)] from bench_harass's list: the computer is the Clockwork."""
    out = []
    for g in bh.games(n):
        tag, m, seed, slots, hs = g
        if "_v_cw_" not in tag:
            continue
        out.append((tag, m, seed, slots, 1 - hs))
    return out


def cpu_games(n):
    out = []
    k = 0
    for f in FACS:
        for i in range(n):
            m = MAPS[(k * 3 + i * 2 + 1) % len(MAPS)]
            seed = 22900 + 31 * k + i
            me = ("clockwork", "optimal", 0, "hard")
            foe = (f, "optimal", 1, "hard")
            swap = i % 2 == 1
            s1, s2 = (foe, me) if swap else (me, foe)
            tag = "cpu_cw_v_%s_%s_%d" % (SH[f], m, i)
            out.append((tag, m, seed, [(s1[0], s1[1], 0, s1[3]), (s2[0], s2[1], 1, s2[3])], 1 if swap else 0))
        k += 1
    return out


def parse_arm(a):
    if "=" in a:
        name, sw = a.split("=", 1)
        return name, [x for x in sw.split("+") if x]
    if a == "base":
        return "base", ["ahcw:off"]
    return a, []


def run_one(g, out, data, sw):
    tag, m, seed, slots, _cs = g
    spec = ",".join("/".join(str(x) for x in s) for s in slots)
    end = H_END if tag.startswith("hz_") else C_END
    r = qm.run_one((tag, m, seed, []), out, end, data, ["slots:" + spec, "ahcwteam:%d" % _cs] + sw)
    lg = os.path.join(qm.LOG_DIR, tag + ".log") if qm.LOG_DIR else ""
    if os.path.exists(lg) and os.path.isdir(os.path.join(data, tag)):
        with open(lg, errors="replace") as f, open(os.path.join(data, tag, "ahcw.txt"), "w") as o:
            for l in f:
                if any(k in l for k in MARKS):
                    o.write(l)
    shutil.rmtree(os.path.join(out, tag), ignore_errors=True)
    return r


# ------------------------------------------------------------------ the report

def load(data, tag):
    p = os.path.join(data, tag, "result.json")
    if not os.path.exists(p):
        return None
    with open(p) as f:
        return json.load(f)


def score(r, si):
    o = bh.outcome(r, si)
    return {"W": 2, "w": 1, "=": 0, "l": -1, "L": -2}[o], o


def halls_lost(r, p):
    prev = None
    lost = 0
    for x in sorted([x for x in r["minutes"] if x["p"] == p], key=lambda x: x["t"]):
        if prev is not None and x["halls"] < prev:
            lost += prev - x["halls"]
        prev = x["halls"]
    return lost


def workers_lost(r, p, until=480.0):
    return sum(1 for d in r.get("deaths", []) if d[0] <= until and d[2] == p and d[1] in WORKERS)


def row(r, cs):
    sc, o = score(r, cs)
    m8 = bh.at_min(r, cs, 8) or {}
    return {"score": sc, "o": o, "inc8": m8.get("income", float("nan")), "wrk8": m8.get("workers", float("nan")),
            "wlost8": workers_lost(r, cs), "halls_lost": halls_lost(r, cs),
            "wkill": sum(1 for d in r.get("deaths", []) if d[2] == 1 - cs and d[1] in WORKERS and d[4] == cs)}


def paired(a, b):
    """a, b: {tag: score}. -> (n, better, worse, mean diff, t)."""
    tags = sorted(set(a) & set(b))
    d = [b[t] - a[t] for t in tags]
    if not d:
        return 0, 0, 0, float("nan"), float("nan")
    n = len(d)
    m = sum(d) / n
    sd = math.sqrt(sum((x - m) ** 2 for x in d) / (n - 1)) if n > 1 else 0.0
    t = m / (sd / math.sqrt(n)) if sd > 0 else float("nan")
    return n, sum(1 for x in d if x > 0), sum(1 for x in d if x < 0), m, t


def sign_p(better, worse):
    n = better + worse
    if n == 0:
        return 1.0
    k = min(better, worse)
    p = sum(math.comb(n, i) for i in range(0, k + 1)) / 2 ** n
    return min(1.0, 2 * p)


def arm_rows(name, which):
    data = os.path.join(DATA, name)
    games = harass_games(99) if which == "harass" else cpu_games(99)
    out = {}
    for g in games:
        r = load(data, g[0])
        if r is not None:
            out[g[0]] = (row(r, g[4]), g)
    return out


def avg(xs):
    xs = [x for x in xs if x == x]
    return sum(xs) / len(xs) if xs else float("nan")


def report(arms):
    lines = ["# AI harass, the Clockwork: tables\n",
             "Read from the Clockwork computer's side. Score: won 2, led 1 (10% ahead at the bell, income + 2 x army), even 0, "
             "trailed -1, lost -2. Workers lost = its workers killed by 8:00; halls lost = Clocktowers lost over the game; enemy "
             "workers killed = by the Clockwork, over the whole game. "
             "Paired = against the base arms (base and base2: the mean of their scores on a tag) on the same tags (same map, seed and sides): better / worse games, the mean "
             "change of the score, its t, and a two-sided sign test.\n"]
    for which, title in (("harass", "Against the harass practice player (to 15:00)"), ("cpu", "Against the Hard OPTIMAL computers (to 20:00)")):
        lines += ["## " + title + "\n",
                  "| arm | games | W-w-=-l-L | won or led | mean score | income 8:00 | workers 8:00 | workers lost by 8:00 | halls lost | enemy workers killed | paired v base (better/worse, mean, t, sign p) |",
                  "|---|---|---|---|---|---|---|---|---|---|---|"]
        base = arm_rows("base", which)
        b2 = arm_rows("base2", which)
        bs = {}             # tag -> the mean score of the base arms (base, base2) on that tag
        for k in set(base) | set(b2):
            xs = [d[k][0]["score"] for d in (base, b2) if k in d]
            bs[k] = sum(xs) / len(xs)
        for name in arms:
            rows = arm_rows(name, which)
            if not rows:
                continue
            rs = [v[0] for v in rows.values()]
            c = {k: sum(1 for x in rs if x["o"] == k) for k in "Ww=lL"}
            pr = ""
            if name not in ("base", "base2"):
                n, b, w, m, t = paired(bs, {k: v[0]["score"] for k, v in rows.items()})
                pr = "%d/%d, %+.2f, t %.1f, p %.2f" % (b, w, m, t, sign_p(b, w)) if n else ""
            lines.append("| %s | %d | %d-%d-%d-%d-%d | %d | %+.2f | %.0f | %.1f | %.1f | %.2f | %.1f | %s |" % (
                name, len(rs), c["W"], c["w"], c["="], c["l"], c["L"], c["W"] + c["w"], avg([x["score"] for x in rs]),
                avg([x["inc8"] for x in rs]), avg([x["wrk8"] for x in rs]), avg([x["wlost8"] for x in rs]),
                avg([x["halls_lost"] for x in rs]), avg([x["wkill"] for x in rs]), pr))
        # by enemy faction
        lines += ["", "By enemy faction (mean score / income at 8:00):", "",
                  "| arm | " + " | ".join(FACS) + " |", "|---|" + "---|" * len(FACS)]
        for name in arms:
            rows = arm_rows(name, which)
            if not rows:
                continue
            cells = []
            for f in FACS:
                key = "hz_%s_v_cw_" % SH[f] if which == "harass" else "cpu_cw_v_%s_" % SH[f]
                rs = [v[0] for k, v in rows.items() if k.startswith(key)]
                cells.append("%+.2f / %.0f (%d)" % (avg([x["score"] for x in rs]), avg([x["inc8"] for x in rs]), len(rs)) if rs else "-")
            lines.append("| %s | %s |" % (name, " | ".join(cells)))
        lines.append("")
    txt = "\n".join(lines) + "\n"
    os.makedirs(os.path.dirname(DATA), exist_ok=True)
    with open(os.path.join(os.path.dirname(DATA), "tables.md"), "w") as f:
        f.write(txt)
    print(txt)


if __name__ == "__main__":
    arg = lambda k, d: sys.argv[sys.argv.index(k) + 1] if k in sys.argv else d
    if len(sys.argv) < 2 or sys.argv[1] not in ("list", "run", "report", "seed-base"):
        print(__doc__)
        sys.exit(1)
    if sys.argv[1] == "report":
        names = [a for a in sys.argv[2:] if not a.startswith("--")] or sorted(os.listdir(DATA))
        for b in ("base2", "base"):
            if b in names:
                names.remove(b)
            names.insert(0, b)
        report(names)
        sys.exit(0)
    if sys.argv[1] == "seed-base":
        dst = os.path.join(DATA, "base")
        for g in harass_games(4):
            s = os.path.join(bh.DATA, g[0])
            if os.path.exists(os.path.join(s, "result.json")) and not os.path.exists(os.path.join(dst, g[0])):
                shutil.copytree(s, os.path.join(dst, g[0]))
        sys.exit(0)
    n = int(arg("--n", "4"))
    only = arg("--only", "")
    if sys.argv[1] == "list":
        name, sw = parse_arm(sys.argv[2])
    else:
        name, sw = parse_arm(sys.argv[3])
    gl = []
    if only in ("", "harass"):
        gl += harass_games(n)
    if only in ("", "cpu"):
        gl += cpu_games(n)
    if sys.argv[1] == "list":
        for g in gl:
            print(g[0], g[1], g[2], g[3], sw)
        print(len(gl), "games, arm", name)
        sys.exit(0)
    out = os.path.abspath(sys.argv[2])
    data = os.path.join(DATA, name)
    qm.LOG_DIR = os.path.join(out, "_logs", name)       # (outside the repo; ahcw.txt keeps the fixes' own lines)
    print("%d games, arm %s %s" % (len(gl), name, sw), flush=True)
    with ThreadPoolExecutor(int(arg("--jobs", "2"))) as ex:
        for t in ex.map(lambda g: run_one(g, out, data, sw), gl):
            print("done", t, flush=True)
