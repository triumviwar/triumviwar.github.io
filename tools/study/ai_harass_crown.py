#!/usr/bin/env python3
"""AI HARASS CROWN (ai-harass-crown, docs/ai_harass_crown.md): the Crown computer's fixes (scripts/ai_harass_crown.gd, switches
ahcr<name>:on/off) measured against the harass practice player (docs/bench_harass.md) and against the Hard OPTIMAL computers.
    python3 tools/study/ai_harass_crown.py run ARM [--set hz|cc|all] [--n 8] [--jobs 2] [--sw "ahcr:off ..."] [--root FROZEN] [--only TAGPREFIX]
    python3 tools/study/ai_harass_crown.py report ARM [ARM2 ...]       (a table a set, ARM2.. paired against the first)
    python3 tools/study/ai_harass_crown.py list
  hz: the harass player (Crown, Clockwork, Brood; Balanced) v the Crown's Hard OPTIMAL computer, to 15:00, N games an enemy
      faction, the parity maps and sides rotating (bench_harass.py's seeds: hz_*_v_cr_* tags);
  cc: the Crown's Hard OPTIMAL computer v each faction's Hard OPTIMAL computer, to 20:00, N/2 games an enemy faction. In the
      mirror only the Crown on the first slot of the pair gets the fixes (`ahcrteam:<team>`).
Data: docs/ai_harass_crown/data/<ARM>/<tag>/result.json. Done games are skipped."""
import os, sys, json, shutil, math
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_matches as qm

FACS = ["crown", "clockwork", "brood"]
SH = qm.SHORT
MAPS = qm.PARITY_MAPS
DATA = os.path.join(qm.ROOT, "docs/ai_harass_crown/data")
OUT = os.path.join(os.path.dirname(qm.ROOT), "work", "ahcr_runs")
ARMS = {
    # arm -> switches (every arm names all four so a default can change without changing what an arm means)
    "base": ["ahcr:off"],
}
WORKERS = {"labourer", "winder", "grub"}


def games(n):
    """[(tag, map, seed, slots, crown_team, end, set)]"""
    out = []
    # hz: the harass player first named, as bench_harass.py (same seeds for its first 4)
    for k, hf in enumerate(FACS):
        kk = k * 3          # (bench_harass.py's k of the "<hf> v crown" pairing: hf index * 3 + crown's index 0)
        for i in range(n):
            m = MAPS[(kk + i * 2) % len(MAPS)]
            seed = 12900 + 17 * kk + i
            me = (hf, "balanced", "harass")
            foe = ("crown", "optimal", "hard")
            swap = i % 2 == 1
            s1, s2 = (foe, me) if swap else (me, foe)
            tag = "hz_%s_v_cr_%s_%d" % (SH[hf], m, i)
            out.append((tag, m, seed, [(s1[0], s1[1], 0, s1[2]), (s2[0], s2[1], 1, s2[2])], 0 if swap else 1, 900, "hz"))
    # cc: the Crown computer v the computers
    for k, cf in enumerate(FACS):
        for i in range(max(1, n // 2)):
            m = MAPS[(k + i * 2 + 1) % len(MAPS)]
            seed = 29100 + 31 * k + i
            swap = i % 2 == 1
            me = ("crown", "optimal", "hard")
            foe = (cf, "optimal", "hard")
            s1, s2 = (foe, me) if swap else (me, foe)
            tag = "cc_cr_v_%s_%s_%d" % (SH[cf], m, i)
            out.append((tag, m, seed, [(s1[0], s1[1], 0, s1[2]), (s2[0], s2[1], 1, s2[2])], 1 if swap else 0, 1200, "cc"))
    return out


def run_one(g, arm, sw):
    tag, m, seed, slots, ct, end, _s = g
    data = os.path.join(DATA, arm)
    spec = ",".join("/".join(str(x) for x in s) for s in slots)
    out = os.path.join(OUT, arm)
    extra = ["slots:" + spec, "ahcrteam:%d" % ct] + sw
    r = qm.run_one((tag, m, seed, []), out, end, data, extra)
    shutil.rmtree(os.path.join(out, tag), ignore_errors=True)
    return r


# ------------------------------------------------------------------ the report

def load(arm, tag):
    p = os.path.join(DATA, arm, tag, "result.json")
    if not os.path.exists(p):
        return None
    with open(p) as f:
        return json.load(f)


def at_min(r, p, m):
    for x in r["minutes"]:
        if x["p"] == p and int(round(x["t"] / 60)) == m:
            return x
    return None


def score(r, ct):
    """+2 won, +1 led (10% ahead at the bell: income + 2 x army), 0 even, -1 trailed, -2 lost (for the Crown team ct)"""
    if r["winner"] >= 0:
        return 2 if r["winner"] == ct else -2
    fin = sorted(r["final"], key=lambda x: x["p"])
    sc = [x["income"] + 2 * x["army"] for x in fin]
    if sc[ct] > 1.1 * sc[1 - ct]:
        return 1
    if sc[1 - ct] > 1.1 * sc[ct]:
        return -1
    return 0


def workers_lost(r, ct, until=480.0):
    return sum(1 for d in r.get("deaths", []) if d[0] <= until and d[2] == ct and d[1] in WORKERS)


def halls_lost(r, ct):
    return sum(1 for e in r.get("events", []) if e.get("ev") == "hall_lost" and e.get("p") == ct)


def metrics(r, ct):
    m8 = at_min(r, ct, 8) or {}
    return {"score": score(r, ct), "wl": workers_lost(r, ct), "inc8": m8.get("income", 0), "wk8": m8.get("workers", 0),
            "halls": halls_lost(r, ct), "army8": m8.get("army", 0)}


def tstat(d):
    n = len(d)
    if n < 2:
        return float("nan")
    mu = sum(d) / n
    sd = math.sqrt(sum((x - mu) ** 2 for x in d) / (n - 1))
    return mu / (sd / math.sqrt(n)) if sd > 0 else float("inf") if mu else 0.0


def sign_p(better, worse):
    """two-sided sign test"""
    n = better + worse
    if n == 0:
        return 1.0
    k = min(better, worse)
    p = sum(math.comb(n, i) for i in range(0, k + 1)) / 2 ** n
    return min(1.0, 2 * p)


def report(arms, n):
    gl = games(n)
    lines = []
    for st, title in (("hz", "v the harass player (to 15:00)"), ("cc", "v the Hard OPTIMAL computers (to 20:00)")):
        lines.append("\n### %s\n" % title)
        lines.append("| arm | games | W / led / even / trailed / L | won or led | Crown workers lost by 8:00 | income 8:00 | workers 8:00 | halls lost | paired score v %s (better/worse, sign p; mean, t) | paired income 8:00 (t) | paired workers lost (t) |" % arms[0])
        lines.append("|---|---|---|---|---|---|---|---|---|---|---|")
        for a in arms:
            ms, pairs = [], []
            for g in gl:
                if g[6] != st:
                    continue
                r = load(a, g[0])
                if r is None:
                    continue
                m = metrics(r, g[4])
                ms.append(m)
                if a != arms[0]:
                    b = load(arms[0], g[0])
                    if b is not None:
                        pairs.append((m, metrics(b, g[4])))
            if not ms:
                continue
            av = lambda k: sum(x[k] for x in ms) / len(ms)
            c = [sum(1 for x in ms if x["score"] == s) for s in (2, 1, 0, -1, -2)]
            pr = ""
            pi = pw = ""
            if pairs:
                ds = [p[0]["score"] - p[1]["score"] for p in pairs]
                bt, wr = sum(1 for d in ds if d > 0), sum(1 for d in ds if d < 0)
                pr = "%d/%d, p %.2f; %+.2f, t %.1f" % (bt, wr, sign_p(bt, wr), sum(ds) / len(ds), tstat(ds))
                di = [p[0]["inc8"] - p[1]["inc8"] for p in pairs]
                pi = "%+.0f (t %.1f)" % (sum(di) / len(di), tstat(di))
                dw = [p[0]["wl"] - p[1]["wl"] for p in pairs]
                pw = "%+.1f (t %.1f)" % (sum(dw) / len(dw), tstat(dw))
            lines.append("| %s | %d | %d / %d / %d / %d / %d | %d | %.1f | %.0f | %.1f | %.2f | %s | %s | %s |" % (
                a, len(ms), c[0], c[1], c[2], c[3], c[4], c[0] + c[1], av("wl"), av("inc8"), av("wk8"), av("halls"), pr, pi, pw))
    # by enemy faction
    lines.append("\n### By enemy faction (won or led of games; workers lost by 8:00; income 8:00)\n")
    lines.append("| arm | " + " | ".join("%s %s" % (st, f) for st in ("hz", "cc") for f in FACS) + " |")
    lines.append("|---|" + "---|" * 6)
    for a in arms:
        cells = []
        for st in ("hz", "cc"):
            for f in FACS:
                ms = []
                for g in gl:
                    if g[6] != st or ("_%s_v_cr_" % SH[f] not in g[0] and "_cr_v_%s_" % SH[f] not in g[0]):
                        continue
                    if st == "hz" and not g[0].startswith("hz_%s_" % SH[f]):
                        continue
                    if st == "cc" and not g[0].startswith("cc_cr_v_%s_" % SH[f]):
                        continue
                    r = load(a, g[0])
                    if r is not None:
                        ms.append(metrics(r, g[4]))
                if ms:
                    cells.append("%d/%d; %.1f; %.0f" % (sum(1 for x in ms if x["score"] > 0), len(ms),
                                                         sum(x["wl"] for x in ms) / len(ms), sum(x["inc8"] for x in ms) / len(ms)))
                else:
                    cells.append("-")
        lines.append("| %s | %s |" % (a, " | ".join(cells)))
    txt = "\n".join(lines) + "\n"
    print(txt)
    return txt


if __name__ == "__main__":
    arg = lambda k, d: sys.argv[sys.argv.index(k) + 1] if k in sys.argv else d
    if len(sys.argv) < 2 or sys.argv[1] not in ("list", "run", "report"):
        print(__doc__)
        sys.exit(1)
    n = int(arg("--n", "8"))
    if sys.argv[1] == "list":
        for g in games(n):
            print(g)
        sys.exit(0)
    if sys.argv[1] == "report":
        arms = [a for a in sys.argv[2:] if not a.startswith("--") and not a.isdigit()]
        report(arms, n)
        sys.exit(0)
    arm = sys.argv[2]
    sw = arg("--sw", " ".join(ARMS.get(arm, []))).split()
    st = arg("--set", "all")
    if "--root" in sys.argv:
        qm.RUN_ROOT = os.path.abspath(arg("--root", qm.ROOT))      # (a frozen copy: tools/study/freeze_copy.sh)
    gl = [g for g in games(n) if st == "all" or g[6] == st]
    pre = arg("--only", "")
    if pre:
        gl = [g for g in gl if g[0].startswith(pre)]      # (a tag prefix: e.g. cc_cr_v_br for the Brood computer only)
    # (the 20:00 games first: they take longest)
    gl.sort(key=lambda g: -g[5])
    print("%d games, arm %s, switches %s" % (len(gl), arm, sw), flush=True)
    with ThreadPoolExecutor(int(arg("--jobs", "2"))) as ex:
        for t in ex.map(lambda g: run_one(g, arm, sw), gl):
            print("done", t, flush=True)
