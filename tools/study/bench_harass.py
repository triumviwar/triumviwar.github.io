#!/usr/bin/env python3
"""BENCH HARASS (bench-harass, docs/bench_harass.md): the harass benchmark player (scripts/bench_raid.gd) against the Hard
OPTIMAL computer of each faction, all nine pairings, on the parity maps.
    python3 tools/study/bench_harass.py list [--n 4]
    python3 tools/study/bench_harass.py run OUT [--n 4] [--data DATA] [--jobs 2] [--only harass|base] [--root DIR]
    python3 tools/study/bench_harass.py report [--data DATA]      (writes DATA/../tables.md and prints it)
  harass: "<faction>/balanced/<side>/harass" v "<foe>/optimal/<side>" to 15:00, N games a pairing, maps and sides rotating;
  base  : the same tags, seeds and sides with the harass slot played by the Hard OPTIMAL computer, to 8:00 (the baseline
          for the enemy's workers and income at 8:00).
Done games (DATA/<tag>/result.json) are skipped."""
import os, sys, json, shutil
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm

FACS = ["crown", "clockwork", "brood"]
SH = qm.SHORT
MAPS = qm.PARITY_MAPS
END = 900
BASE_END = 480
DATA = os.path.join(qm.ROOT, "docs/bench_harass/data")


def games(n, base=False):
    out = []
    k = 0
    for hf in FACS:
        for cf in FACS:
            for i in range(n):
                m = MAPS[(k + i * 2) % len(MAPS)]
                seed = 12900 + 17 * k + i
                me = (hf, "balanced" if not base else "optimal", 0, "harass" if not base else "hard")
                foe = (cf, "optimal", 1, "hard")
                swap = i % 2 == 1
                s1, s2 = (foe, me) if swap else (me, foe)
                tag = "%s_%s_v_%s_%s_%d" % ("base" if base else "hz", SH[hf], SH[cf], m, i)
                out.append((tag, m, seed, [(s1[0], s1[1], 0, s1[3]), (s2[0], s2[1], 1, s2[3])], 1 if swap else 0))
            k += 1
    return out


def run_one(g, out, data):
    tag, m, seed, slots, _hs = g
    spec = ",".join("/".join(str(x) for x in s) for s in slots)
    r = qm.run_one((tag, m, seed, []), out, BASE_END if tag.startswith("base_") else END, data, ["slots:" + spec])
    shutil.rmtree(os.path.join(out, tag), ignore_errors=True)      # (the run's own big files: only DATA/<tag> is kept)
    return r


# ------------------------------------------------------------------ the report

def load(data, tag):
    p = os.path.join(data, tag, "result.json")
    if not os.path.exists(p):
        return None
    with open(p) as f:
        return json.load(f)


def at_min(r, p, m):
    for x in r["minutes"]:
        if x["p"] == p and int(round(x["t"] / 60)) == m:
            return x
    return None


def outcome(r, si):
    oi = 1 - si
    if r["winner"] >= 0:
        return "W" if r["winner"] == si else "L"
    fin = sorted(r["final"], key=lambda x: x["p"])
    sc = [x["income"] + 2 * x["army"] for x in fin]
    if sc[si] > 1.1 * sc[oi]:
        return "w"
    if sc[oi] > 1.1 * sc[si]:
        return "l"
    return "="


WORKERS = {"labourer", "winder", "grub"}


def workers_killed(r, foe, by, until=480.0):
    n = 0
    for d in r.get("deaths", []):
        if d[0] <= until and d[2] == foe and d[1] in WORKERS and d[4] == by:
            n += 1
    return n


def report(data):
    rows = []
    out = ["# Bench harass: tables\n",
           "The harass player (first named) against the Hard OPTIMAL computer, to 15:00. W-D-L = won, at the bell, lost; "
           "won or led = the harass player won or was 10% ahead (income + 2 x army) at the bell / the computer was. "
           "Workers killed = the computer's workers the harass player's side killed by 8:00. Income at 8:00 = the "
           "computer's gold earned by 8:00, against the same seed with the harass slot played by the Hard OPTIMAL computer "
           "(the baseline); 'workers at 8:00' the computer's workers alive.\n",
           "| pairing | games | W-D-L | won or led (harass / computer / even) | workers killed by 8:00 (harass / base) | "
           "computer income 8:00 (v harass / base) | computer workers 8:00 (v harass / base) | first raid out | raids sent |",
           "|---|---|---|---|---|---|---|---|---|"]
    tot = {"W": 0, "w": 0, "=": 0, "l": 0, "L": 0}
    for hf in FACS:
        for cf in FACS:
            gs = [g for g in games(99) if g[0].startswith("hz_%s_v_%s_" % (SH[hf], SH[cf]))]
            res = []
            wk, wkb, inc, incb, wrk, wrkb, fo, sent = [], [], [], [], [], [], [], []
            for g in gs:
                r = load(data, g[0])
                if r is None:
                    continue
                hs = g[4]
                fs = 1 - hs
                o = outcome(r, hs)
                res.append(o)
                tot[o] += 1
                wk.append(workers_killed(r, fs, hs))
                m8 = at_min(r, fs, 8)
                if m8:
                    inc.append(m8["income"])
                    wrk.append(m8["workers"])
                rb = r.get("bench", {}).get(str(hs), {}).get("raid", {})
                if rb.get("first_out", -1) >= 0:
                    fo.append(rb["first_out"])
                sent.append(rb.get("sent", 0))
                b = load(data, g[0].replace("hz_", "base_", 1))
                if b is not None:
                    wkb.append(workers_killed(b, fs, hs))
                    b8 = at_min(b, fs, 8)
                    if b8:
                        incb.append(b8["income"])
                        wrkb.append(b8["workers"])
            if not res:
                continue
            avg = lambda xs: (sum(xs) / len(xs)) if xs else float("nan")
            c = {k: res.count(k) for k in "Ww=lL"}
            out.append("| %s harass v %s | %d | %d-%d-%d | %d / %d / %d | %.1f / %.1f | %.0f / %.0f | %.1f / %.1f | %s | %.1f |" % (
                hf, cf, len(res), c["W"], c["w"] + c["="] + c["l"], c["L"], c["W"] + c["w"], c["L"] + c["l"], c["="],
                avg(wk), avg(wkb), avg(inc), avg(incb), avg(wrk), avg(wrkb),
                ("%d:%02d" % (int(avg(fo)) // 60, int(avg(fo)) % 60)) if fo else "-", avg(sent)))
    out.append("\nAll: W-D-L %d-%d-%d, won or led %d / %d / %d." % (tot["W"], tot["w"] + tot["="] + tot["l"], tot["L"],
                                                                     tot["W"] + tot["w"], tot["L"] + tot["l"], tot["="]))
    txt = "\n".join(out) + "\n"
    with open(os.path.join(os.path.dirname(data), "tables.md"), "w") as f:
        f.write(txt)
    print(txt)


if __name__ == "__main__":
    arg = lambda k, d: sys.argv[sys.argv.index(k) + 1] if k in sys.argv else d
    if len(sys.argv) < 2 or sys.argv[1] not in ("list", "run", "report"):
        print(__doc__)
        sys.exit(1)
    data = os.path.abspath(arg("--data", DATA))
    if sys.argv[1] == "report":
        report(data)
        sys.exit(0)
    n = int(arg("--n", "4"))
    only = arg("--only", "")
    gl = []
    if only in ("", "harass"):
        gl += games(n)
    if only in ("", "base"):
        gl += games(n, True)
    if sys.argv[1] == "list":
        for g in gl:
            print(g[0], g[1], g[2], g[3])
        print(len(gl), "games")
        sys.exit(0)
    out = os.path.abspath(sys.argv[2])
    if "--root" in sys.argv:
        qm.RUN_ROOT = os.path.abspath(arg("--root", qm.ROOT))
    print("%d games" % len(gl), flush=True)
    with ThreadPoolExecutor(int(arg("--jobs", "2"))) as ex:
        for t in ex.map(lambda g: run_one(g, out, data), gl):
            print("done", t, flush=True)
