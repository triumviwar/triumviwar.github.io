"""THE MUSIC against the effects (job audio-study, docs/audio_study.md): every piece measured (integrated loudness,
loudness range, true peak, sub-bass and presence shares), marked ticked or not by default (Music.FEATURED + Music.BEST)
and by its role (open / skirmish / battle / calm / menu / sting), and where it sits in the game (Music.VOL and the
music slider's default) against the fight effects as they are heard.

    python3 tools/audio/music_check.py [--out docs/audio_study]
"""
import argparse, csv, glob, json, os, re, sys
import numpy as np
import pyloudnorm as pyln
from scipy import signal
import soundfile as sf

sys.path.insert(0, os.path.dirname(__file__))
import audio_study as AS


def consts():
    txt = open(os.path.join(AS.ROOT, "scripts/music.gd")).read()

    def arr(name):
        m = re.search(r"const %s := \[(.*?)\]" % name, txt, re.S)
        return re.findall(r'"([a-z0-9_]+)"', m.group(1)) if m else []
    roles = dict(re.findall(r'"([a-z]+_battle_\d+)": "([a-z]+)"', re.search(r"const ROLES := \{(.*?)\}", txt, re.S).group(1)))
    return set(arr("FEATURED")), set(arr("BEST")), roles


def role_of(stem, roles):
    if stem in roles:
        return roles[stem]
    if stem.startswith("menu"):
        return "menu"
    if "_battle" in stem:
        return "battle"
    if "_peace" in stem:
        return "calm"
    if stem.startswith(("win", "defeat")):
        return "sting"
    return "other"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(AS.ROOT, "docs/audio_study"))
    a = ap.parse_args()
    feat, best, roles = consts()
    rows = []
    for f in sorted(glob.glob(os.path.join(AS.ROOT, "assets/music/*.ogg"))):
        stem = os.path.basename(f)[:-4]
        x, sr = sf.read(f, dtype="float64", always_2d=True)
        if x.shape[1] == 1:
            x = np.repeat(x, 2, axis=1)
        m = pyln.Meter(sr)
        L = m.integrated_loudness(x)
        kw = x.copy()
        for fl in m._filters.values():
            kw = signal.lfilter(fl.b, fl.a, kw, axis=0)
        p = (kw ** 2).sum(axis=1)
        w, h = 3 * sr, sr
        st = np.array([-0.691 + 10 * np.log10(p[i:i + w].mean() + 1e-12) for i in range(0, max(len(p) - w, 0) + 1, h)])
        sts = st[st > -70]
        rel = 10 * np.log10(np.mean(10 ** (sts / 10))) - 20 if len(sts) else -70
        g = sts[sts > rel]
        lra = float(np.percentile(g, 95) - np.percentile(g, 10)) if len(g) > 2 else 0.0
        tp = 20 * np.log10(np.abs(signal.resample_poly(x[:sr * 40], 4, 1, axis=0)).max() + 1e-9)
        fr, P = signal.welch(x.mean(axis=1)[:sr * 120], sr, nperseg=8192)
        tot = P.sum() + 1e-20
        heard = L + AS.MUSIC_VOL + AS.MUSIC_SLIDER
        rows.append({"piece": stem, "role": role_of(stem, roles), "elevenlabs": stem in feat,
                     "ticked": stem in feat or stem in best or stem.startswith(("win", "defeat", "hub", "mission")),
                     "length_s": round(len(x) / sr, 1), "lufs": round(L, 1), "lra": round(lra, 1),
                     "st_p10": round(float(np.percentile(sts, 10)), 1) if len(sts) else -70,
                     "st_p90": round(float(np.percentile(sts, 90)), 1) if len(sts) else -70,
                     "true_peak_db": round(tp, 1), "sub_share": round(float(P[fr < 80].sum() / tot), 3),
                     "pres_share": round(float(P[(fr >= 2000) & (fr < 5000)].sum() / tot), 3),
                     "heard_lufs": round(heard, 1)})
    with open(os.path.join(a.out, "music.csv"), "w", newline="") as fh:
        wr = csv.DictWriter(fh, list(rows[0].keys()))
        wr.writeheader()
        wr.writerows(rows)
    summ = {}
    for key in ["ticked", "not ticked"]:
        rs = [r for r in rows if r["ticked"] == (key == "ticked")]
        for role in sorted(set(r["role"] for r in rs)):
            q = [r for r in rs if r["role"] == role]
            summ["%s | %s" % (key, role)] = {"n": len(q), "lufs_median": round(float(np.median([r["lufs"] for r in q])), 1),
                                            "lufs_min": min(r["lufs"] for r in q), "lufs_max": max(r["lufs"] for r in q),
                                            "lra_median": round(float(np.median([r["lra"] for r in q])), 1),
                                            "quiet_p10_median": round(float(np.median([r["st_p10"] for r in q])), 1),
                                            "sub_median": round(float(np.median([r["sub_share"] for r in q])), 3)}
    json.dump(summ, open(os.path.join(a.out, "music_summary.json"), "w"), indent=1)
    for k, v in summ.items():
        print(k, v)


if __name__ == "__main__":
    main()
