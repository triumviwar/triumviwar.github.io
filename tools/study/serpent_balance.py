#!/usr/bin/env python3
"""THE SERPENT BALANCE (job serpent-balance, docs/serpent_balance.md). A measuring tool: it changes no rule.
The owner (2026-11-29): "Yes test it to the limit" (the Brass Serpent buff: TOUGH, with the computer sending and growing
its Serpents). Hard OPTIMAL v Hard OPTIMAL to 20:00 on the six parity maps, traced by tools/serpent_trace.gd.
GAME i (0..N-1): seed 1129001 + i, map PARITY_MAPS[i % 6], spot ((i // 6) + (i % 6)) % 2: spot 0 = the Clockwork (our
side) in slot 0 = start spot A; spot 1 = our side on spot B. Every arm of a matchup plays the SAME games (paired).
In the mirror both sides are the Clockwork: "our" side (the one with the switches, :t<n>) is slot ((i // 6) % 2) and
spot 1 = `spotswap` (player 1 on spot A).
ARMS: A today (all off) | B serpfront + serpgrow | C B + serpbal:2 (TOUGH) | D B + serpbal:4 (A LITTLE MORE BITE)
      (+ E, F: in-between versions if wanted). Against the Crown B/C/D also have `serpkeep` (ai-lessons' kccomp makes no
      Serpent there today: without it the arms would be the same game).
    python3 tools/study/serpent_balance.py run MATCHUP ARM [--n 30] [--jobs 2] [--from 0]
    python3 tools/study/serpent_balance.py queue [--n 30] [--jobs 2] [--arms A,B,C,D] [--mus brood,crown,mirror]
    python3 tools/study/serpent_balance.py status
    python3 tools/study/serpent_balance.py report [--md FILE]
Data: docs/serpent_balance/data/<matchup>/<arm>/g<i>/ (result.json, story.txt, serp.json, meta.json)."""
import json, math, os, shutil, subprocess, sys, statistics as st, time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DATA = os.path.join(ROOT, "docs/serpent_balance/data")
GODOT = os.environ.get("GODOT", os.path.expanduser("~/bin/godot"))
MAPS = ["greenhold", "dune_sea", "frostfang", "ashford_crossing", "hollowfen", "cinder_steps"]
TMP = "/tmp/claude-0/sb/games"
MUS = {"brood": "brood", "crown": "crown", "mirror": "clockwork",
       # the harass practice player (docs/bench_harass.md) of each faction against our Clockwork
       "hz_crown": "crown", "hz_brood": "brood", "hz_clockwork": "clockwork"}
BASE = {"A": [], "B": ["front", "grow"], "C": ["front", "grow"], "D": ["front", "grow"],
        "E": ["front", "grow", "feed"], "F": ["front", "grow"]}
BAL = {"A": 0, "B": 0, "C": 2, "D": 4, "E": 2, "F": 6}
NAME = {"A": "today (all off)", "B": "serpfront + serpgrow (handling only)", "C": "TOUGH + serpfront + serpgrow",
        "D": "A LITTLE MORE BITE + serpfront + serpgrow", "E": "TOUGH + serpfront + serpgrow + serpfeed (the computer feeds them gears)", "F": "in-between F"}


def game(i):
    return i, MAPS[i % 6], 1129001 + i, ((i // 6) + (i % 6)) % 2


# (serpent-buff, docs/serpent_buff.md) the buff and the coaching are ON by default since that job: arm X = the default code,
# arm Y = X with the computer making no Serpents against the Crown (serpkeep:off), arm A2 = everything off on the new code
# (serpbuff:off serpcoach:off: it must replay arm A's games). In the mirror only "our" side has the buff and the coaching.
NEW_ARMS = {"X": [], "Y": ["serpkeep:off"], "A2": ["serpbuff:off", "serpcoach:off"]}
NAME.update({"X": "THE BUFF + the coaching (the new default)", "Y": "THE BUFF + the coaching, no Serpents v the Crown",
             "A2": "today replayed on the new code (serpbuff:off serpcoach:off)",
             "Xk": "THE BUFF + the coaching + Serpents v the Crown (serpkeep on; 5 games, then dropped)"})


def setup(mu, arm, i):
    if arm in NEW_ARMS:
        i, m, seed, spot = game(i)
        opp = MUS[mu]
        sw = list(NEW_ARMS[arm])
        if mu == "mirror":
            me = (i // 6) % 2
            slots = [("clockwork", "optimal", 0), ("clockwork", "optimal", 1)]
            ex = ["spotswap"] if spot == 1 else []
            if arm == "A2":
                sw = ["serpbuff:off", "serpcoach:off"]
            else:
                sw = ["serpbuff:t%d" % me, "serpcoach:t%d" % me] + [x for x in sw if x != "serpkeep:off"]
            return m, seed, slots, me, ex + sw
        me = spot
        mine, foe = ("clockwork", "optimal"), (opp, "optimal")
        s1, s2 = (mine, foe) if spot == 0 else (foe, mine)
        slots = [tuple(s1[:2]) + (0,), tuple(s2[:2]) + (1,)]
        return m, seed, slots, me, sw
    i, m, seed, spot = game(i)
    opp = MUS[mu]
    if mu == "mirror":
        me = (i // 6) % 2
        slots = [("clockwork", "optimal", 0), ("clockwork", "optimal", 1)]
        ex = ["spotswap"] if spot == 1 else []
        sw = ["serp%s:t%d" % (s, me) for s in BASE[arm]]
        if BAL[arm]:
            sw.append("serpbal:%d:t%d" % (BAL[arm], me))
    else:
        me = spot
        mine, foe = ("clockwork", "optimal"), (opp, "optimal")
        if mu.startswith("hz_"):
            mine, foe = ("clockwork", "optimal", "hard"), (opp, "balanced", "harass")
        s1, s2 = (mine, foe) if spot == 0 else (foe, mine)
        slots = [tuple(s1[:2]) + (0,) + tuple(s1[2:]), tuple(s2[:2]) + (1,) + tuple(s2[2:])]
        ex = []
        t = ":t%d" % me if opp == "clockwork" else ""
        sw = ["serp%s%s" % (s, t or ":on") for s in BASE[arm]]
        if BAL[arm]:
            sw.append("serpbal:%d%s" % (BAL[arm], t))
        if opp == "crown" and arm != "A":
            sw.append("serpkeep:on")
    return m, seed, slots, me, ex + sw


def run_one(mu, arm, i):
    m, seed, slots, me, ex = setup(mu, arm, i)
    tag = "g%02d" % i
    dd = os.path.join(DATA, mu, arm, tag)
    if os.path.exists(os.path.join(dd, "result.json")):
        return None
    d = os.path.join(TMP, mu, arm, tag)
    os.makedirs(d, exist_ok=True)
    spec = ",".join("/".join(str(x) for x in s) for s in slots)
    cmd = ["timeout", "5400", GODOT, "--headless", "--fixed-fps", "30", "--path", ROOT, "--script",
           "res://tools/serpent_trace.gd", "--", "map:" + m, "seed:%d" % seed, "end:1200", "out:" + d, "slots:" + spec] + ex
    t0 = time.time()
    with open(os.path.join(d, "run.out"), "wb") as f:
        p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        n = 0
        for chunk in iter(lambda: p.stdout.read(65536), b""):
            if n < 2_000_000:
                f.write(chunk)
            n += len(chunk)
        rc = p.wait()
    errs = 0
    with open(os.path.join(d, "run.out"), errors="replace") as f:
        errs = sum(1 for l in f if "SCRIPT ERROR" in l)
    os.makedirs(dd, exist_ok=True)
    for fn in ("result.json", "story.txt", "serp.json"):
        if os.path.exists(os.path.join(d, fn)):
            shutil.copy(os.path.join(d, fn), dd)
    json.dump({"me": me, "extra": ex, "rc": rc, "wall": round(time.time() - t0), "script_errors": errs, "map": m,
               "seed": seed}, open(os.path.join(dd, "meta.json"), "w"))
    shutil.rmtree(d, ignore_errors=True)
    return "%s %s %s rc %d %ds" % (mu, arm, tag, rc, time.time() - t0)


def queue(mus, arms, n, start=0):
    """interleaved so a cut run is still paired: game i in every arm and matchup before game i + 1"""
    return [(mu, a, i) for i in range(start, n) for mu in mus for a in arms]


# ------------------------------------------------------------------ report

def at_min(g, p, mn):
    best = None
    for x in g["minutes"]:
        if x["p"] == p and x["t"] <= mn * 60 + 1:
            if best is None or x["t"] > best["t"]:
                best = x
    return best


def one(mu, arm, i):
    d = os.path.join(DATA, mu, arm, "g%02d" % i)
    f = os.path.join(d, "result.json")
    if not os.path.exists(f):
        return None
    g = json.load(open(f))
    if g.get("skip"):
        return None
    meta = json.load(open(os.path.join(d, "meta.json")))
    me = meta["me"]
    op = 1 - me
    end, winner, fin = g["end"], g["winner"], g["final"]
    if end > 1200:
        a, b = at_min(g, 0, 20), at_min(g, 1, 20)
        if a and b:
            fin = [a, b]
        end, winner = 1200, -1
    sc = [x["income"] + 2 * x["army"] for x in fin]
    s_me = sc[me] * (0.25 if winner == op else 1.0)
    s_op = sc[op] * (0.25 if winner == me else 1.0)
    gv = math.log(max(1.0, s_me) / max(1.0, s_op))
    if winner >= 0:
        res = "W" if winner == me else "L"
    else:
        res = "w" if sc[me] > 1.1 * sc[op] else ("l" if sc[op] > 1.1 * sc[me] else "=")
    r = {"i": i, "res": res, "g": gv, "end": end, "me": me}
    for mn in (8, 12, 16):
        for who, p in (("me", me), ("op", op)):
            x = at_min(g, p, mn)
            r[f"inc{mn}_{who}"] = x["income"] if x else None
            r[f"army{mn}_{who}"] = x["army"] if x else None
    for who, p in (("me", me), ("op", op)):
        hs = [x["halls"] for x in g["minutes"] if x["p"] == p]
        peak = max(hs) if hs else 0
        last = 0 if winner == (1 - p) else (fin[p].get("halls", hs[-1] if hs else 0))
        r[f"halls_lost_{who}"] = max(0, peak - last)
    sp = {"made": 0, "dmg": 0.0, "fought": 0, "killed": 0, "cost": 0.0, "push": 0, "n": 0, "gmax": 0}
    sf = os.path.join(d, "serp.json")
    if os.path.exists(sf):
        for s in json.load(open(sf))["serpents"]:
            if s["team"] != me:
                continue
            sp["made"] += 1
            sp["dmg"] += s["dmg"]
            sp["fought"] += 1 if s["bites"] > 0 else 0
            sp["killed"] += 1 if s["died"] >= 0 and not s.get("linked_into") else 0
            nb = s.get("bmax", 0)
            sp["cost"] += 75 + 15 * max(0, s["gmax"] - nb) + 45 * nb if not s.get("linked_into") else 0
            sp["push"] += s["push"]
            sp["n"] += s["n"]
            sp["gmax"] = max(sp["gmax"], s["gmax"])
    r["sp"] = sp
    return r


def tstat(ds):
    if len(ds) < 2:
        return 0.0
    sd = st.stdev(ds)
    return st.mean(ds) / (sd / math.sqrt(len(ds))) if sd > 0 else 0.0


def sign_p(better, worse):
    """two-sided sign test p"""
    n = better + worse
    if n == 0:
        return 1.0
    k = min(better, worse)
    p = sum(math.comb(n, j) for j in range(0, k + 1)) / 2 ** n
    return min(1.0, 2 * p)


def mean(xs):
    xs = [x for x in xs if x is not None]
    return st.mean(xs) if xs else float("nan")


def report(md=None, n=60):
    L = []
    P = L.append
    arms = [a for a in "ABCDEF"] + ["A2", "X", "Xk", "Y"]
    for mu in ("crown", "brood", "mirror", "hz_crown", "hz_brood", "hz_clockwork"):
        rows = {a: [x for x in (one(mu, a, i) for i in range(n)) if x] for a in arms}
        rows = {a: v for a, v in rows.items() if v}
        if not rows:
            continue
        title = {"crown": "Clockwork v Crown", "brood": "Clockwork v Brood", "mirror": "Clockwork mirror (our side switched)",
                 "hz_crown": "Clockwork v the Crown harass player", "hz_brood": "Clockwork v the Brood harass player",
                 "hz_clockwork": "Clockwork v the Clockwork harass player"}[mu]
        P(f"### {title}")
        P("")
        P("| arm | games | won | led | even | behind | lost | won or led | won or led, enemy | g | paired g v A (t) | better / worse (sign p) | length (min) |")
        P("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
        base = {r["i"]: r for r in rows.get("A", [])}
        for a, rs in rows.items():
            c = {k: sum(r["res"] == k for r in rs) for k in "Ww=lL"}
            pg = ""
            bw = ""
            if a != "A" and base:
                ds = [r["g"] - base[r["i"]]["g"] for r in rs if r["i"] in base]
                if ds:
                    b, w = sum(x > 0.05 for x in ds), sum(x < -0.05 for x in ds)
                    pg = f"{st.mean(ds):+.2f} ({tstat(ds):.1f}) n {len(ds)}"
                    bw = f"{b} / {w} ({sign_p(b, w):.2f})"
            P(f"| {a} {NAME[a]} | {len(rs)} | {c['W']} | {c['w']} | {c['=']} | {c['l']} | {c['L']} | {c['W'] + c['w']} | "
              f"{c['L'] + c['l']} | {mean(r['g'] for r in rs):+.2f} | {pg} | {bw} | {mean(r['end'] for r in rs) / 60:.1f} |")
        P("")
        P("| arm | income 8 / 12 / 16 (ours) | income 8 / 12 / 16 (enemy) | army 8 / 12 / 16 (ours) | army 8 / 12 / 16 (enemy) | halls lost ours / enemy |")
        P("|---|---|---|---|---|---|")
        for a, rs in rows.items():
            def tri(k, who):
                return " / ".join(f"{mean(r[f'{k}{mn}_{who}'] for r in rs):,.0f}" for mn in (8, 12, 16))
            P(f"| {a} | {tri('inc', 'me')} | {tri('inc', 'op')} | {tri('army', 'me')} | {tri('army', 'op')} | "
              f"{mean(r['halls_lost_me'] for r in rs):.2f} / {mean(r['halls_lost_op'] for r in rs):.2f} |")
        P("")
        P("| arm | Serpents built (a game) | fought | killed | damage a Serpent | damage per 100 cogs | biggest (gears) | in the push |")
        P("|---|---|---|---|---|---|---|---|")
        for a, rs in rows.items():
            mk = sum(r["sp"]["made"] for r in rs)
            dm = sum(r["sp"]["dmg"] for r in rs)
            co = sum(r["sp"]["cost"] for r in rs)
            nn = sum(r["sp"]["n"] for r in rs)
            P(f"| {a} | {mk / len(rs):.1f} | {sum(r['sp']['fought'] for r in rs)} | {sum(r['sp']['killed'] for r in rs)} | "
              f"{dm / max(1, mk):.0f} | {100 * dm / max(1, co):.0f} | {max(r['sp']['gmax'] for r in rs)} | "
              f"{100 * sum(r['sp']['push'] for r in rs) / max(1, nn):.0f}% |")
        P("")
        if mu == "mirror" and "A" in rows:
            # the mirror's balance: our side's share in A (no switch anywhere) is the spot/side noise
            P("(In arm A of the mirror nothing is switched: 'won or led' there is only the side and spot noise.)")
            P("")
    txt = "\n".join(L) + "\n"
    if md:
        open(md, "w").write(txt)
    print(txt)


def status():
    for mu in MUS:
        for a in list("ABCDEF") + ["A2", "X", "Y"]:
            dd = os.path.join(DATA, mu, a)
            if os.path.isdir(dd):
                ws = []
                for t in os.listdir(dd):
                    mf = os.path.join(dd, t, "meta.json")
                    if os.path.exists(mf):
                        ws.append(json.load(open(mf))["wall"])
                print(mu, a, len(ws), "games", f"mean {mean(ws) / 60:.1f} min" if ws else "")


# ------------------------------------------------------------------ the battle lab (tools/battle_lab.gd)
# Every enemy army the lab knows (battle_lab.py's COMPS) at the three sizes, one seed; the Serpents sent in BY THE COMPUTER
# (serpfront: the push takes them), never by hand. Grown Serpents (serpgears:16s) because serpgrow keeps new ones home.
LAB = os.path.join(DATA, "lab")
LAB_ARMS = {
    "LA": ("KSe", "", "A today: Clock Soldiers + new Serpents, the push as today"),
    "LB": ("KSe", "serpfront:on serpgrow:on serpgears:16s", "B: Clock Soldiers + grown Serpents (16 small gears), pushed"),
    "LC": ("KSe", "serpfront:on serpgrow:on serpgears:16s serpbal:2", "C: the same, TOUGH"),
    "LD": ("KSe", "serpfront:on serpgrow:on serpgears:16s serpbal:4", "D: the same, A LITTLE MORE BITE"),
    "LBs": ("Se", "serpfront:on serpgrow:on serpgears:16s", "B: grown Serpents alone (85%, Winders 15%), pushed"),
    "LCs": ("Se", "serpfront:on serpgrow:on serpgears:16s serpbal:2", "C: grown Serpents alone, TOUGH"),
    "LDs": ("Se", "serpfront:on serpgrow:on serpgears:16s serpbal:4", "D: grown Serpents alone, A LITTLE MORE BITE"),
    "LCn": ("KSe", "serpfront:on serpbal:2", "C without serpgrow: Clock Soldiers + NEW Serpents, pushed, TOUGH"),
    # (serpent-buff, docs/serpent_buff.md: the buff candidates)
    "LNs0": ("Se", "serpfront:on", "today: NEW Serpents alone (6 small gears), pushed"),
    "LNs2": ("Se", "serpfront:on serpbal:2", "TOUGH: new Serpents alone, pushed"),
    "LNs6": ("Se", "serpfront:on serpbal:6", "BODY + BITE (6): new Serpents alone, pushed"),
    "LNs7": ("Se", "serpfront:on serpbal:8", "BODY + GRIND without the bite (8): new Serpents alone, pushed"),
    "LNs7b": ("Se", "serpfront:on serpbal:7", "BODY + BITE + GRIND (7): new Serpents alone, pushed"),
    "L6s": ("Se", "serpfront:on serpgrow:on serpgears:16s serpbal:6", "BODY + BITE (6): grown Serpents alone"),
    "L7s": ("Se", "serpfront:on serpgrow:on serpgears:16s serpbal:7", "BODY + BITE + GRIND (7): grown Serpents alone"),
    "LCn6": ("KSe", "serpfront:on serpbal:6", "BODY + BITE (6): Clock Soldiers + new Serpents, pushed"),
    "LCn7": ("KSe", "serpfront:on serpbal:7", "BODY + BITE + GRIND (7): Clock Soldiers + new Serpents, pushed"),
    "LK": ("K", "", "for comparison: Clock Soldiers alone"),
    "LP": ("P", "", "for comparison: Pendulums + Winders"),
}
LAB_SIZES = [600, 1500, 4000]


def lab_enemies():
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import battle_lab as bl
    return [(f, c) for f in ("crown", "brood", "clockwork") for c in bl.COMPS[f]]


def lab_run(arms, workers=2):
    os.makedirs(LAB, exist_ok=True)
    for arm in arms:
        comp, extra, _ = LAB_ARMS[arm]
        jf = os.path.join(LAB, arm + ".jobs")
        with open(jf, "w") as f:
            for sz in LAB_SIZES:
                for fb, cb in lab_enemies():
                    f.write(f"clockwork {comp} {fb} {cb} {sz} open 0\n")
        cmd = [sys.executable, os.path.join(ROOT, "tools/study/battle_lab.py"), "run", jf, "--workers", str(workers),
               "--chunk", "12", "--out", os.path.join(LAB, arm + ".jsonl")]
        if extra:
            cmd += ["--extra", extra]
        print("LAB", arm, flush=True)
        subprocess.run(cmd, env=dict(os.environ, GODOT=GODOT))


def lab_report():
    L = ["| arm | what | fights | v Crown | v Brood | v Clockwork | all | early / mid / late | health counted | damage a Serpent |",
         "|---|---|---|---|---|---|---|---|---|---|"]
    per = {}
    for arm, (comp, extra, what) in LAB_ARMS.items():
        f = os.path.join(LAB, arm + ".jsonl")
        if not os.path.exists(f):
            continue
        rs = [json.loads(l) for l in open(f) if l.strip().startswith("{")]
        rs = [r for r in rs if "err" not in r]
        if not rs:
            continue
        def m(fn):
            xs = [r["score"] for r in rs if fn(r)]
            return f"{100 * st.mean(xs):.0f}" if xs else "-"
        def adj(r):
            cl = r["c_lost"] + max(0.0, r["c_left"] - r["c_left_hp"])
            bl_ = r["b_lost"] + max(0.0, r["b_left"] - r["b_left_hp"])
            return bl_ / max(1.0, bl_ + cl)
        sp = [r["serp"] for r in rs if r.get("serp")]
        dmg = f"{st.mean(x['dmg'] / max(1, x['n']) for x in sp):.0f}" if sp else "-"
        L.append(f"| {arm} | {what} | {len(rs)} | {m(lambda r: r['fb'] == 'crown')} | {m(lambda r: r['fb'] == 'brood')} | "
                 f"{m(lambda r: r['fb'] == 'clockwork')} | {m(lambda r: True)} | "
                 + " / ".join(m(lambda r, z=z: r["size"] == z) for z in LAB_SIZES)
                 + f" | {100 * st.mean(adj(r) for r in rs):.0f} | {dmg} |")
        per[arm] = {(r["fb"], r["cb"]): [] for r in rs}
        for r in rs:
            per[arm][(r["fb"], r["cb"])].append(r["score"])
    L += ["", "By enemy army (the Clockwork's share, the three sizes together):", ""]
    ens = lab_enemies()
    arms = list(per)
    L.append("| enemy | " + " | ".join(arms) + " |")
    L.append("|---|" + "---|" * len(arms))
    for e in ens:
        L.append(f"| {e[0]} {e[1]} | " + " | ".join(
            (f"{100 * st.mean(per[a][e]):.0f}" if per[a].get(e) else "-") for a in arms) + " |")
    txt = "\n".join(L) + "\n"
    print(txt)
    return txt


if __name__ == "__main__":
    c = sys.argv[1]
    a = sys.argv[2:]
    def opt(k, d):
        return a[a.index(k) + 1] if k in a else d
    n, jobs, start = int(opt("--n", 30)), int(opt("--jobs", 2)), int(opt("--from", 0))
    if c == "run":
        q = [(a[0], a[1], i) for i in range(start, n)]
    elif c == "queue":
        q = queue(opt("--mus", "brood,crown,mirror").split(","), opt("--arms", "A,B,C,D").split(","), n, start)
    if c in ("run", "queue"):
        with ThreadPoolExecutor(jobs) as ex:
            for r in ex.map(lambda x: run_one(*x), q):
                if r:
                    print(r, flush=True)
    elif c == "status":
        status()
    elif c == "lab":
        lab_run([x for x in a if not x.startswith("--") and x != str(jobs)], jobs)
    elif c == "labreport":
        t = lab_report()
        if "--md" in a:
            open(opt("--md", ""), "w").write(t)
    elif c == "report":
        report(opt("--md", None), int(opt("--n", 60)))
