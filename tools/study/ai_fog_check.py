#!/usr/bin/env python3
"""AI FOG CHECK (ai-fog-check, docs/ai_fog_audit.md): a measuring tool, it changes no rule. Hard OPTIMAL v Hard OPTIMAL
on the parity maps to END s, every matchup, each game twice: with the computers' fog rules (the default) and with
`fogfair:off` (the old all-seeing computers). Same map, seed and spots both times.
    python3 tools/study/ai_fog_check.py run  OUT [--games 4] [--jobs 2] [--end 900] [--godot BIN] [--pairs crbr,crcw,...]
    python3 tools/study/ai_fog_check.py report OUT
"""
import os, sys, json, subprocess, shutil
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MAPS = ["greenhold", "dune_sea", "frostfang", "ashford_crossing", "hollowfen", "cinder_steps"]
FAC = {"cr": "crown", "cw": "clockwork", "br": "brood"}
PAIRS = ["crbr", "crcw", "cwbr", "crcr", "cwcw", "brbr"]
ARMS = {"fair": [], "old": ["fogfair:off"]}


def games(n, pairs):
    out = []
    for p in pairs:
        for i in range(n):
            m = MAPS[i % len(MAPS)]
            a, b = FAC[p[:2]], FAC[p[2:]]
            if i % 2 == 1:
                a, b = b, a           # (sides swapped every other game)
            out.append(("%s_%s_%d" % (p, m, i), m, 6100 + 17 * i + PAIRS.index(p), a, b))
    return out


def run_one(g, arm, out, end, godot):
    tag, m, seed, a, b = g
    d = os.path.join(out, arm, tag)
    if os.path.exists(os.path.join(d, "result.json")):
        return tag + " " + arm + " (had)"
    os.makedirs(d, exist_ok=True)
    cmd = ["timeout", "3600", godot, "--headless", "--fixed-fps", "30", "--path", ROOT, "--script",
           "res://tools/qa_match.gd", "--", "map:" + m, "seed:%d" % seed, "end:%d" % end, "out:" + d,
           "slots:%s/optimal/0,%s/optimal/1" % (a, b)] + ARMS[arm]
    with open(os.path.join(d, "run.out"), "wb") as f:
        subprocess.call(cmd, stdout=f, stderr=subprocess.STDOUT)
    for fn in ("log.txt", "story.txt"):
        try:
            os.remove(os.path.join(d, fn))      # (big; the disk is short)
        except OSError:
            pass
    return tag + " " + arm


def at(res, p, t):
    best = None
    for row in res.get("minutes", []):
        if row.get("p") == p and row.get("t", 0) <= t:
            best = row
    return best or {}


def report(out):
    rows = []
    for arm in ARMS:
        base = os.path.join(out, arm)
        if not os.path.isdir(base):
            continue
        for tag in sorted(os.listdir(base)):
            f = os.path.join(base, tag, "result.json")
            if not os.path.exists(f):
                continue
            r = json.load(open(f))
            slots = r.get("slots", [])
            facs = [s[0] if isinstance(s, list) else s.get("faction") for s in slots]
            rows.append((tag, arm, r, facs))
    by = {}
    for tag, arm, r, facs in rows:
        by.setdefault(tag, {})[arm] = (r, facs)
    lines = ["| game | arm | factions | winner | army 12:00 (p0/p1) | income 12:00 | halls 15:00 | buildings lost |",
             "|---|---|---|---|---|---|---|---|"]
    agg = {}
    for tag in sorted(by):
        for arm in ARMS:
            if arm not in by[tag]:
                continue
            r, facs = by[tag][arm]
            w = r.get("winner_side", -1)
            a0, a1 = at(r, 0, 720), at(r, 1, 720)
            h0, h1 = at(r, 0, 900), at(r, 1, 900)
            lines.append("| %s | %s | %s | %s | %s / %s | %s / %s | %s / %s | %s / %s |" % (
                tag, arm, " v ".join(facs), "P%d" % (w + 1) if w >= 0 else "none", a0.get("army", "-"), a1.get("army", "-"),
                a0.get("income", "-"), a1.get("income", "-"), h0.get("halls", "-"), h1.get("halls", "-"),
                h0.get("bld_lost", "-"), h1.get("bld_lost", "-")))
            pair = tag.split("_")[0]
            s = agg.setdefault((pair, arm), {"n": 0, "decided": 0, "inc": 0.0, "army": 0.0, "lost": 0, "fac_w": {}})
            s["n"] += 1
            if w >= 0:
                s["decided"] += 1
                s["fac_w"][facs[w]] = s["fac_w"].get(facs[w], 0) + 1
            else:
                # (not decided: the side whose army at the end is 1.5x the other's "led")
                x0, x1 = h0.get("army", 0) or 0, h1.get("army", 0) or 0
                if x0 >= 1.5 * max(1, x1) or x1 >= 1.5 * max(1, x0):
                    k = facs[0] if x0 > x1 else facs[1]
                    s["fac_w"][k + " led"] = s["fac_w"].get(k + " led", 0) + 1
            s["inc"] += (a0.get("income", 0) or 0) + (a1.get("income", 0) or 0)
            s["army"] += (a0.get("army", 0) or 0) + (a1.get("army", 0) or 0)
            s["lost"] += (h0.get("bld_lost", 0) or 0) + (h1.get("bld_lost", 0) or 0)
    lines += ["", "| matchup | arm | games | decided | won (or led 1.5x at the end) by | mean income 12:00 (both) | mean army 12:00 (both) | buildings lost / game |",
              "|---|---|---|---|---|---|---|---|"]
    for (pair, arm), s in sorted(agg.items()):
        n = max(1, s["n"])
        lines.append("| %s | %s | %d | %d | %s | %.0f | %.0f | %.1f |" % (pair, arm, s["n"], s["decided"],
                     ", ".join("%s %d" % kv for kv in sorted(s["fac_w"].items())) or "-", s["inc"] / n / 2, s["army"] / n / 2, s["lost"] / n))
    print("\n".join(lines))


if __name__ == "__main__":
    arg = lambda k, d: sys.argv[sys.argv.index(k) + 1] if k in sys.argv else d
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(1)
    out = os.path.abspath(sys.argv[2])
    if sys.argv[1] == "report":
        report(out)
        sys.exit(0)
    gl = games(int(arg("--games", "4")), arg("--pairs", ",".join(PAIRS)).split(","))
    jobs = [(g, arm) for g in gl for arm in ARMS]
    godot = arg("--godot", "godot")
    end = int(arg("--end", "900"))
    print("%d runs" % len(jobs), flush=True)
    with ThreadPoolExecutor(int(arg("--jobs", "2"))) as ex:
        for t in ex.map(lambda j: run_one(j[0], j[1], out, end, godot), jobs):
            print("done", t, flush=True)
