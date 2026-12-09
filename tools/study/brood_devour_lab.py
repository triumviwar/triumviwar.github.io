#!/usr/bin/env python3
"""BROOD DEVOUR in the battle lab (job brood-devour, docs/brood_devour.md): equal-value fights, the Brood's Challenger armies
(TCR Tyrant Challengers + Raptors, TCS Tyrant Challengers + Spitters, StC Storm Challengers, VC Venom Challengers) against the
Crown (MCH, MH) and the Clockwork (CW), size 1500 and 3000, open ground, seeds 0-1, each fight in two arms: `on` (the branch)
and `off` (`devour:off frenzy:off matarmor:off`).
    tools/battle_lab.gd -- jobs:<jobs> out:<arm>.jsonl [devour:off frenzy:off matarmor:off]
    python3 tools/study/brood_devour_lab.py <dir with on.jsonl and off.jsonl>
score = side A's (the enemy's) share, so the Brood's share is 1 - score."""
import sys, os, json, math, statistics as st


def rows(f):
    out = {}
    for l in open(f):
        l = l.strip()
        if not l:
            continue
        r = json.loads(l)
        out[(r["ca"], r["cb"], r["size"], r["seed"])] = r
    return out


def main(d):
    on, off = rows(os.path.join(d, "on.jsonl")), rows(os.path.join(d, "off.jsonl"))
    keys = sorted(set(on) & set(off))
    print("| enemy | Brood army | fights | Brood share off | on | on - off (t) | Brood won off / on | devours | frenzies | healed |")
    print("|---|---|---|---|---|---|---|---|---|---|")
    groups = {}
    for k in keys:
        groups.setdefault((k[0], k[1]), []).append(k)
    tot = {"dev": 0, "fz": 0, "heal": 0.0}
    alld = []
    for g, ks in sorted(groups.items()):
        a = [1 - off[k]["score"] for k in ks]
        b = [1 - on[k]["score"] for k in ks]
        ds = [y - x for x, y in zip(a, b)]
        alld += ds
        sd = st.stdev(ds) if len(ds) > 1 else 0.0
        t = st.mean(ds) / (sd / math.sqrt(len(ds))) if sd > 0 else 0.0
        dev = sum(sum(int(c.get("devour", 0)) for c in on[k].get("spells", {}).values()) for k in ks)
        fz = sum(sum(int(c.get("frenzy", 0)) for c in on[k].get("spells", {}).values()) for k in ks)
        heal = sum(sum(float(c.get("healed", 0)) for c in on[k].get("devour", {}).values()) for k in ks)
        tot["dev"] += dev
        tot["fz"] += fz
        tot["heal"] += heal
        wo = sum(1 for k in ks if off[k]["winner"] in ("brood", "b"))
        wn = sum(1 for k in ks if on[k]["winner"] in ("brood", "b"))
        print("| %s | %s | %d | %.2f | %.2f | %+.2f (t %.1f) | %d / %d | %d | %d | %.0f |" % (g[0], g[1], len(ks), st.mean(a),
              st.mean(b), st.mean(ds), t, wo, wn, dev, fz, heal))
    sd = st.stdev(alld)
    print()
    print("all %d fights: Brood share on - off %+.3f (t %.1f), %d better / %d worse; devours %d, frenzies %d, healed %.0f" % (
        len(alld), st.mean(alld), st.mean(alld) / (sd / math.sqrt(len(alld))), sum(1 for x in alld if x > 0.02),
        sum(1 for x in alld if x < -0.02), tot["dev"], tot["fz"], tot["heal"]))


if __name__ == "__main__":
    main(sys.argv[1])
