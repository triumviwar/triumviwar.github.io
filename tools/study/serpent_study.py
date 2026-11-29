#!/usr/bin/env python3
"""THE SERPENT STUDY (job serpent-study, docs/serpent_study.md): the Brass Serpent in the battle lab (tools/battle_lab.gd),
the same fights for every ARM (a way of making and using the Serpents), against the enemy armies the lab knows.
A measuring tool: it changes no rule.
    python3 tools/study/serpent_study.py jobs ARM            (prints the arm's jobs)
    python3 tools/study/serpent_study.py run ARM [ARM ...]   (runs them, rows in docs/serpent_study/data/<ARM>.jsonl)
    python3 tools/study/serpent_study.py report [--md FILE]  (the tables)
An arm is a Clockwork comp (side A) and lab arguments (ARMS below)."""
import json, os, subprocess, sys, math, statistics as st
from collections import defaultdict

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DATA = os.path.join(ROOT, "docs/serpent_study/data")
GODOT = os.environ.get("GODOT", os.path.expanduser("~/bin/godot"))
ENEMIES = [("crown", "M"), ("crown", "MCH"), ("crown", "MH"), ("crown", "H"),
           ("brood", "R"), ("brood", "R1S1"), ("brood", "B"), ("brood", "VC"),
           ("clockwork", "K"), ("clockwork", "P")]
SIZES = [600, 1500, 4000]
SEEDS = [int(x) for x in os.environ.get("SS_SEEDS", "0,1").split(",")]
# arm: (comp, lab args, what it is)
ARMS = {
    # how it is used today (the push never orders a Serpent)
    "today_Se": ("Se", "", "Serpents (6 small gears, new) as the lab gives them to the computer's push today"),
    "today_KSe": ("KSe", "", "Clock Soldiers + new Serpents, the computer's push today"),
    # references at the same fights
    "ref_K": ("K", "", "Clock Soldiers alone (no Winders)"),
    "ref_KW": ("KW", "", "Clock Soldiers + Winders"),
    "ref_P": ("P", "", "Pendulums + Winders"),
    # deployed by hand
    "hand_6s": ("Se", "serpcmd:amove", "new Serpents, sent at the enemy by hand"),
    "hand_16s": ("Se", "serpcmd:amove serpgears:16s", "full Serpents (16 small gears), by hand"),
    "hand_6s4b": ("Se", "serpcmd:amove serpgears:6s4b", "Serpents of 6 small + 4 big gears, by hand"),
    "hand_6s10b": ("Se", "serpcmd:amove serpgears:6s10b", "full Serpents of 6 small + 10 big gears, by hand"),
    "hand_hydra": ("Se", "serpcmd:amove serpgears:16s serphydra:3", "Hydras of 3 heads (48 small gears), by hand"),
    "hand_shoot": ("Se", "serpcmd:shoot serpgears:16s", "full Serpents sent at the enemy's shooters"),
    "hand_KSe": ("KSe", "serpcmd:amove", "Clock Soldiers (push) + new Serpents sent in by hand"),
    "hand_KSe_screen": ("KSe", "serpcmd:screen serpgears:16s", "Clock Soldiers + full Serpents walking ahead as a wall"),
    "hand_KSe_ride": ("KSe", "serpcmd:ride serpgears:16s", "as the wall, the Clock Soldiers riding on their bodies"),
    # the computer's fix: the push takes them as front units
    "fix_KSe": ("KSe", "serpfront:on", "Clock Soldiers + new Serpents, the push taking the Serpents (serpfront:on)"),
    "fix_Se": ("Se", "serpfront:on", "new Serpents, the push taking them (serpfront:on)"),
    "fix_KSe16": ("KSe", "serpfront:on serpgears:16s", "Clock Soldiers + full Serpents, serpfront:on"),
    # balance versions (well used: by hand)
    "bal1_6s": ("Se", "serpcmd:amove serpbal:1", "new Serpents by hand, balance 1 (BITE)"),
    "bal1_16s": ("Se", "serpcmd:amove serpgears:16s serpbal:1", "full Serpents by hand, balance 1 (BITE)"),
    "bal2_6s": ("Se", "serpcmd:amove serpbal:2", "new Serpents by hand, balance 2 (TOUGH)"),
    "bal2_16s": ("Se", "serpcmd:amove serpgears:16s serpbal:2", "full Serpents by hand, balance 2 (TOUGH)"),
    "bal3_6s": ("Se", "serpcmd:amove serpbal:3", "new Serpents by hand, balance 3 (GRINDER)"),
    "bal3_16s": ("Se", "serpcmd:amove serpgears:16s serpbal:3", "full Serpents by hand, balance 3 (GRINDER)"),
    "bal4_6s": ("Se", "serpcmd:amove serpbal:4", "new Serpents by hand, balance 4 (A LITTLE MORE BITE)"),
    "bal4_16s": ("Se", "serpcmd:amove serpgears:16s serpbal:4", "full Serpents by hand, balance 4 (A LITTLE MORE BITE)"),
    "bal2_KSe": ("KSe", "serpfront:on serpbal:2", "Clock Soldiers + new Serpents, serpfront:on, balance 2"),
    "bal1_KSe": ("KSe", "serpfront:on serpbal:1", "Clock Soldiers + new Serpents, serpfront:on, balance 1"),
    "bal3_KSe": ("KSe", "serpfront:on serpbal:3", "Clock Soldiers + new Serpents, serpfront:on, balance 3"),
}


def jobs(arm):
    comp = ARMS[arm][0]
    out = []
    for fb, cb in ENEMIES:
        for size in SIZES:
            for sd in SEEDS:
                out.append(f"clockwork {comp} {fb} {cb} {size} open {sd}")
    return out


def run(arms):
    for arm in arms:
        jf = os.path.join(DATA, f"{arm}.jobs")
        os.makedirs(DATA, exist_ok=True)
        open(jf, "w").write("\n".join(jobs(arm)) + "\n")
        cmd = [sys.executable, os.path.join(ROOT, "tools/study/battle_lab.py"), "run", jf, "--workers", "2", "--chunk", "15",
               "--out", os.path.join(DATA, f"{arm}.jsonl")]
        if ARMS[arm][1]:
            cmd += ["--extra", ARMS[arm][1]]
        print("ARM", arm, flush=True)
        subprocess.run(cmd, env=dict(os.environ, GODOT=GODOT))


def rows(arm):
    f = os.path.join(DATA, f"{arm}.jsonl")
    if not os.path.exists(f):
        return []
    return [json.loads(l) for l in open(f) if l.strip()]


def adj(r):
    """side A's share counting the health lost by the living too (a Serpent that lost gears but lives has paid for them)"""
    cl = r["c_lost"] + max(0.0, r["c_left"] - r["c_left_hp"])
    bl = r["b_lost"] + max(0.0, r["b_left"] - r["b_left_hp"])
    return bl / max(1.0, bl + cl)


def report(md=None):
    lines = []
    def P(s=""):
        lines.append(s)
    P("| arm | what | fights | share v Crown | v Brood | v Clockwork | all | all, seed 0 only | all, health counted | early / mid / late | Serpent: damage a Serpent, life (s), bites, never bit |")
    P("|---|---|---|---|---|---|---|---|---|---|---|")
    for arm in ARMS:
        rs = rows(arm)
        if not rs:
            continue
        def m(f):
            xs = [r["score"] for r in rs if f(r)]
            return f"{100 * st.mean(xs):.0f}" if xs else "-"
        sz = " / ".join(m(lambda r, s=s: r["size"] == s) for s in SIZES)
        sp = [r["serp"] for r in rs if r.get("serp")]
        if sp:
            dmg = st.mean(x["dmg"] / max(1, x["n"]) for x in sp)
            life = st.mean(x["life"] for x in sp if x["dead"] > 0) if any(x["dead"] > 0 for x in sp) else 0
            bites = st.mean(x["bites"] / max(1, x["n"]) for x in sp)
            never = sum(x["never"] for x in sp) / max(1, sum(x["n"] for x in sp))
            ss = f"{dmg:.0f}, {life:.0f}, {bites:.1f}, {100 * never:.0f}%"
        else:
            ss = "-"
        P(f"| {arm} | {ARMS[arm][2]} | {len(rs)} | {m(lambda r: r['fb'] == 'crown')} | {m(lambda r: r['fb'] == 'brood')} | "
          f"{m(lambda r: r['fb'] == 'clockwork')} | {m(lambda r: True)} | {m(lambda r: r['seed'] == 0)} | {100 * st.mean(adj(r) for r in rs):.0f} | {sz} | {ss} |")
    P()
    P("By enemy army (the Clockwork's share, all sizes):")
    P()
    hdr = "| arm | " + " | ".join(f"{ {'crown': 'Crown', 'brood': 'Brood', 'clockwork': 'Clockwork'}[f]} {c}" for f, c in ENEMIES) + " |"
    P(hdr)
    P("|---|" + "---|" * len(ENEMIES))
    for arm in ARMS:
        rs = rows(arm)
        if not rs:
            continue
        cells = []
        for fb, cb in ENEMIES:
            xs = [r["score"] for r in rs if r["fb"] == fb and r["cb"] == cb]
            cells.append(f"{100 * st.mean(xs):.0f}" if xs else "-")
        P(f"| {arm} | " + " | ".join(cells) + " |")
    txt = "\n".join(lines) + "\n"
    if md:
        open(md, "w").write(txt)
    try:
        print(txt)
    except BrokenPipeError:
        pass


if __name__ == "__main__":
    c = sys.argv[1]
    if c == "jobs":
        print("\n".join(jobs(sys.argv[2])))
    elif c == "run":
        run(sys.argv[2:])
    elif c == "report":
        report(sys.argv[3] if len(sys.argv) > 3 and sys.argv[2] == "--md" else None)
