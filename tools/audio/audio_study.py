"""THE SOUND LIBRARY, measured (job audio-study, docs/audio_study.md).

Every sound effect and English voice file of the game: loudness (integrated and loudest-moment LUFS, sample and true
peak), length, spectral balance, STRIDENCY (the share of the sound in the ear's most sensitive band, 2-5 kHz, and the
rasp of that band), sharp onsets, clipping, and the level it is played at in the game (scripts/sound_mix.gd).

    python3 tools/audio/audio_study.py [--out docs/audio_study] [--only PREFIX] [--no-charts] [--tag before]

Writes <out>/library[_tag].csv (one row a file), <out>/library_summary[_tag].json (per kind and faction) and the
charts. The pt/es voice folders are left out: the voices are English only (owner 2026-11-29).
"""
import argparse, csv, glob, json, os, re, subprocess, sys
import numpy as np
import pyloudnorm as pyln
from scipy import signal

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SR = 44100
MUSIC_LUFS = -12.8        # the mastered pieces (docs/music_mix_pass.md)
MUSIC_VOL = -8.0          # Music.VOL
MUSIC_SLIDER = -6.0       # Music.music_vol is 0.5 by default (linear_to_db 0.5)
MUSIC_HEARD = MUSIC_LUFS + MUSIC_VOL + MUSIC_SLIDER     # how loud the music is in the game by default (LUFS)


def load(p):
    """Stereo at SR. A mono file is played by the engine at full level on both sides, so it is doubled (not -3 dB as
    ffmpeg's own upmix would make it)."""
    try:
        import soundfile as sf
        x, sr = sf.read(p, dtype="float32", always_2d=True)
    except Exception:
        raw = subprocess.run(["ffmpeg", "-v", "quiet", "-i", p, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
                             capture_output=True).stdout
        x, sr = np.frombuffer(raw, dtype=np.float32).reshape(-1, 1), SR
    if sr != SR and len(x):
        from math import gcd
        k = gcd(SR, sr)
        x = signal.resample_poly(x, SR // k, sr // k, axis=0).astype(np.float32)
    if x.shape[1] == 1:
        x = np.repeat(x, 2, axis=1)
    return x[:, :2]


def gains(path=None, trim=False):
    """Each file's level in the game: scripts/sound_mix.gd (GAIN, then ADDED), and with trim the study's mix's group trims
    (Sfx.TRIM in scripts/sfx.gd)."""
    g = {}
    txt = open(path or os.path.join(ROOT, "scripts/sound_mix.gd")).read()
    for m in re.finditer(r'"(res://[^"]+)":\s*(-?[\d.]+)', txt):
        g.setdefault(m.group(1), float(m.group(2)))
    if trim:
        sfx = open(os.path.join(ROOT, "scripts/sfx.gd")).read()
        t = re.search(r"const TRIM := \{(.*?)\}", sfx, re.S).group(1)
        for k, v in re.findall(r'"(res://[^"]+)":\s*(-?[\d.]+)', t):
            for f in list(g):
                if f.startswith(k):
                    g[f] += float(v)
    return g


def factions():
    """unit / building kind -> faction, from scripts/defs.gd."""
    out = {}
    key = None
    for line in open(os.path.join(ROOT, "scripts/defs.gd")):
        m = re.match(r'^\t"([a-z0-9_]+)":\s*\{', line)
        if m:
            key = m.group(1)
        m2 = re.search(r'"faction":\s*"(crown|clockwork|brood)"', line)
        if m2 and key and key not in out:
            out[key] = m2.group(1)
    return out


FAC = {}
SHORT = {"crown": "crown", "clock": "clockwork", "brood": "brood"}
EXTRA = {"clock_soldier": "clockwork", "springer": "clockwork", "cuckoo": "clockwork", "gearknight": "clockwork",
         "great_winder": "clockwork", "owl": "clockwork", "ticking_owl": "clockwork", "ballista": "clockwork",
         "netter": "clockwork", "winder": "clockwork", "pendulum": "clockwork", "ratchet": "clockwork",
         "windup_soldier": "clockwork", "cog_press": "clockwork", "bolt": "clockwork", "gear": "clockwork",
         "clock": "clockwork", "brood": "brood", "grub": "brood", "spitter": "brood", "raptor": "brood",
         "skywing": "brood", "brute": "brood", "hatch": "brood", "acid": "brood", "roar": "brood", "burrow": "brood",
         "bite": "brood", "musketeer": "crown", "musket": "crown", "cannon": "crown", "mortar": "crown",
         "cuirassier": "crown", "crown": "crown", "missionary": "crown", "hoe": "crown", "horse": "crown",
         "band": "crown", "bugle": "crown", "recruit": "crown"}


def faction_of(rel):
    p = rel.replace("assets/audio/", "").replace("assets/voice/", "voice/")
    if p.startswith("campaign/"):
        return "campaign"
    parts = p.split("/")
    for i, s in enumerate(parts[:-1]):
        if s in SHORT:
            return SHORT[s]
    base = re.sub(r"_\d+$", "", os.path.splitext(parts[-1])[0])
    cands = [parts[1]] if len(parts) > 2 and parts[0] == "voice" else []
    cands.append(base)
    keys = sorted(set(list(FAC) + list(EXTRA)), key=len, reverse=True)
    for c in cands:
        for k in keys:
            if c == k or c.startswith(k + "_") or c.endswith("_" + k) or ("_" + k + "_") in c:
                return FAC.get(k) or EXTRA.get(k)
    for k in keys:
        if k in p:
            return FAC.get(k) or EXTRA.get(k)
    return "shared"


def category(rel):
    p = rel.replace("assets/audio/", "").replace("assets/voice/", "voice/")
    b = os.path.basename(p)
    if rel.startswith("campaign/voice/"):
        return "campaign voice"
    if rel.startswith("campaign/"):
        return "campaign sounds"
    if p.startswith("voice/announcer"):
        return "announcer"
    if p.startswith("voice/taunt"):
        return "taunts"
    if p.startswith("voice/crown_bugle") or p.startswith("voice/crown_recruit"):
        return "bugle and recruit calls"
    if p.startswith("voice/"):
        return "unit voices"
    if p.startswith("band/"):
        return "band"
    if re.search(r"(^|/)(alert|base_alert|alarm|error(_\d)?|no_res|no_supply)\.wav$", p):
        return "alerts and refusals"
    if p.startswith("ui/") or b in ("click.wav", "done.wav"):
        return "interface"
    if p.startswith("select/") or b == "select_building.wav":
        return "building picks"
    if p.startswith("work/"):
        return "work"
    if p.startswith("ambience/"):
        return "ambience"
    if p.startswith("horse/"):
        return "horse"
    if "death" in b or "collapse" in b:
        return "deaths and collapses"
    if re.search(r"(attack|hit|shot|bomb|explosion|canister|musket|cannon|clash|bite|bolt|zap|acid|boom|tongue|devour"
                 r"|charge|sweep|crank|wound|gear_hit|ratchet|heal|whoosh|roar)", b):
        return "fight: attacks and hits"
    if re.search(r"(built|ready|placed|research|done|hatch|lay_egg|moult|cocoon|root|grub_take)", b):
        return "buildings, production, Brood growth"
    return "other effects"


def measure(path, gain_db):
    x = load(path)
    n = len(x)
    if n == 0:
        return None
    mono = x.mean(axis=1).astype(np.float64)
    length = n / SR
    meter = pyln.Meter(SR)
    xp = x.astype(np.float64)
    if n < int(0.45 * SR):
        xp = np.vstack([xp, np.zeros((int(0.45 * SR) - n, 2))])
    try:
        lufs = float(meter.integrated_loudness(xp))
    except Exception:
        lufs = -70.0
    if not np.isfinite(lufs):
        lufs = -70.0
    # loudest moment: momentary loudness (400 ms, K-weighted), as the ear hears a short effect
    kw = xp.copy()
    for f in meter._filters.values():
        kw = signal.lfilter(f.b, f.a, kw, axis=0)
    w = int(0.4 * SR)
    pw = (kw ** 2).sum(axis=1)
    cs = np.concatenate([[0.0], np.cumsum(pw)])
    step = int(0.05 * SR)
    ms = (cs[w::step] - cs[:len(cs) - w:step][:len(cs[w::step])]) / w
    mom = -0.691 + 10 * np.log10(ms.max() + 1e-12)
    peak = float(np.abs(x).max())
    tp = float(np.abs(signal.resample_poly(xp[:min(len(xp), 60 * SR)], 4, 1, axis=0)).max())
    # clipping: runs of 3+ samples at full scale
    a = np.abs(x).max(axis=1) >= 0.999
    runs = 0
    if a.any():
        d = np.diff(np.concatenate([[0], a.astype(int), [0]]))
        st, en = np.where(d == 1)[0], np.where(d == -1)[0]
        runs = int(((en - st) >= 3).sum())
    nper = int(min(4096, max(256, 2 ** int(np.log2(max(n, 256))))))
    f, P = signal.welch(mono, SR, nperseg=nper)
    tot = P.sum() + 1e-20

    def band(lo, hi):
        return float(P[(f >= lo) & (f < hi)].sum() / tot)
    bands = {"sub": band(20, 80), "low": band(80, 250), "mid": band(250, 2000), "pres": band(2000, 5000),
             "bright": band(5000, 10000), "air": band(10000, 22051)}
    centroid = float((f * P).sum() / tot)
    # rasp: the 2-5 kHz envelope's modulation at 20-150 Hz (a buzz or a rattle), as a share of its modulation
    sos = signal.butter(4, [2000, 5000], "bandpass", fs=SR, output="sos")
    seg = mono[:min(n, 20 * SR)]
    pb = signal.sosfilt(sos, seg)
    env = np.abs(signal.hilbert(pb))
    env_ds = signal.resample_poly(env, 1, 50)
    rough = 0.0
    if len(env_ds) > 64:
        fe, Pe = signal.welch(env_ds - env_ds.mean(), SR / 50, nperseg=min(512, len(env_ds)))
        rough = float(Pe[(fe >= 20) & (fe <= 150)].sum() / (Pe[fe > 0.5].sum() + 1e-20))
    # onsets: the steepest rise of the 2 ms envelope over 5 ms (dB); crest factor of the loudest 400 ms
    e2 = np.sqrt(np.convolve(mono ** 2, np.ones(88) / 88, mode="same") + 1e-12)
    edb = np.maximum(20 * np.log10(e2 + 1e-9), -70.0)
    lag = int(0.005 * SR)
    rise = float((edb[lag:] - edb[:-lag]).max()) if n > lag + 1 else 0.0
    c2 = np.concatenate([[0.0], np.cumsum(mono ** 2)])
    rms = np.sqrt(((c2[w:] - c2[:-w]) / w).max()) if n > w else np.sqrt((mono ** 2).mean())
    crest = 20 * np.log10(peak / (rms + 1e-9) + 1e-9)
    harsh = bands["pres"] + 0.5 * bands["bright"]
    ingame = mom + gain_db
    return {"length_s": round(length, 3), "lufs": round(lufs, 1), "loudest_lufs": round(mom, 1),
            "peak_db": round(20 * np.log10(peak + 1e-9), 1), "true_peak_db": round(20 * np.log10(tp + 1e-9), 1),
            "clip_runs": runs, "crest_db": round(crest, 1), "rise_db_5ms": round(rise, 1),
            "centroid_hz": round(centroid), **{"b_" + k: round(v, 3) for k, v in bands.items()},
            "harsh": round(harsh, 3), "rough": round(rough, 3), "mix_gain_db": gain_db,
            "ingame_loudest": round(ingame, 1), "over_music_db": round(ingame - MUSIC_HEARD, 1)}


def strident_score(r):
    """0-100: how strident a sound will be in the game. Its presence share, its rasp, its hard edge and how loud it is
    played over the music each add; a soft dull sound scores near 0."""
    s = 45 * min(r["harsh"] / 0.6, 1.0)
    s += 15 * min(r["rough"] / 0.35, 1.0)
    s += 15 * min(max(r["rise_db_5ms"] - 10, 0) / 30, 1.0)
    s += 25 * min(max(r["over_music_db"] + 4, 0) / 16, 1.0)
    return round(s, 1)


def agg(rs):
    v = lambda k: [x[k] for x in rs]
    return {"n": len(rs), "ingame_median": round(float(np.median(v("ingame_loudest"))), 1),
            "over_music_median": round(float(np.median(v("over_music_db"))), 1),
            "ingame_p10": round(float(np.percentile(v("ingame_loudest"), 10)), 1),
            "ingame_p90": round(float(np.percentile(v("ingame_loudest"), 90)), 1),
            "spread_db": round(float(np.percentile(v("ingame_loudest"), 90) - np.percentile(v("ingame_loudest"), 10)), 1),
            "harsh_median": round(float(np.median(v("harsh"))), 3),
            "strident_median": round(float(np.median(v("strident"))), 1),
            "true_peak_max": round(float(max(v("true_peak_db"))), 1),
            "over_0dBTP": int(sum(1 for x in rs if x["true_peak_db"] > 0.0)),
            "clipped_files": int(sum(1 for x in rs if x["clip_runs"] > 0)),
            "length_median": round(float(np.median(v("length_s"))), 2)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(ROOT, "docs/audio_study"))
    ap.add_argument("--only", default="")
    ap.add_argument("--tag", default="")
    ap.add_argument("--no-charts", action="store_true")
    ap.add_argument("--trim", action="store_true", help="the study's mix: Sfx.TRIM on top of the table")
    a = ap.parse_args()
    global FAC
    FAC = factions()
    G = gains(trim=a.trim)
    files = []
    for pat in ["assets/audio/**/*", "assets/voice/**/*", "campaign/voice/**/*", "campaign/sounds/**/*"]:
        files += [f for f in glob.glob(os.path.join(ROOT, pat), recursive=True) if f.endswith((".wav", ".ogg", ".mp3"))]
    files = sorted(set(files))
    files = [f for f in files if not re.search(r"/u(pt|es)__", f)]
    if a.only:
        files = [f for f in files if os.path.relpath(f, ROOT).startswith(a.only)]
    os.makedirs(a.out, exist_ok=True)
    rows = []
    for i, f in enumerate(files):
        rel = os.path.relpath(f, ROOT)
        g = G.get("res://" + rel, 0.0)
        r = measure(f, g)
        if r is None:
            continue
        r = {"file": rel, "category": category(rel), "faction": faction_of(rel), "in_mix_table": ("res://" + rel) in G, **r}
        r["strident"] = strident_score(r)
        rows.append(r)
        if i % 200 == 0:
            print(i, len(files), rel, file=sys.stderr)
    sfx = "_" + a.tag if a.tag else ""
    with open(os.path.join(a.out, "library%s.csv" % sfx), "w", newline="") as fh:
        wr = csv.DictWriter(fh, list(rows[0].keys()))
        wr.writeheader()
        wr.writerows(rows)
    summ = {"music_heard_lufs": MUSIC_HEARD, "n": len(rows), "by_category": {}, "by_faction_category": {}}
    for c in sorted(set(r["category"] for r in rows)):
        summ["by_category"][c] = agg([r for r in rows if r["category"] == c])
        for fa in ["crown", "clockwork", "brood", "shared"]:
            rs = [r for r in rows if r["category"] == c and r["faction"] == fa]
            if len(rs) >= 3:
                summ["by_faction_category"]["%s | %s" % (fa, c)] = agg(rs)
    json.dump(summ, open(os.path.join(a.out, "library_summary%s.json" % sfx), "w"), indent=1)
    print("files %d, music heard at %.1f LUFS" % (len(rows), MUSIC_HEARD))
    if not a.no_charts:
        charts(rows, a.out, sfx)


def charts(rows, out, sfx=""):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    col = {"crown": "#7b4fb0", "clockwork": "#c0392b", "brood": "#2e8b57", "shared": "#888888"}
    fx = [r for r in rows if r["category"] not in ("campaign voice", "ambience", "band")]
    fig, ax = plt.subplots(figsize=(10, 6.5))
    for fa in col:
        rs = [r for r in fx if r["faction"] == fa]
        ax.scatter([r["harsh"] for r in rs], [r["over_music_db"] for r in rs], s=14, c=col[fa], label=fa, alpha=0.75)
    for r in sorted(fx, key=lambda r: -r["strident"])[:14]:
        ax.annotate(r["file"].split("/", 2)[-1].rsplit(".", 1)[0], (r["harsh"], r["over_music_db"]), fontsize=7)
    ax.axhline(0, color="#444", lw=0.8)
    ax.set_xlabel("presence share (2-5 kHz, plus half of 5-10 kHz) of the sound's energy")
    ax.set_ylabel("dB over the music as heard in the game (loudest moment)")
    ax.set_title("Every effect and game voice: how loud over the music, how strident")
    ax.legend()
    fig.tight_layout()
    fig.savefig(os.path.join(out, "loud_v_harsh%s.png" % sfx), dpi=110)
    plt.close(fig)
    cats = sorted(set(r["category"] for r in rows),
                  key=lambda c: np.median([r["over_music_db"] for r in rows if r["category"] == c]))
    fig, ax = plt.subplots(figsize=(10, 6.5))
    ax.boxplot([[r["over_music_db"] for r in rows if r["category"] == c] for c in cats], vert=False,
               tick_labels=cats, showfliers=True)
    ax.axvline(0, color="#444", lw=0.8)
    ax.set_xlabel("dB over the music as heard in the game (loudest moment)")
    ax.set_title("Loudness in the game by kind of sound")
    fig.tight_layout()
    fig.savefig(os.path.join(out, "loud_by_category%s.png" % sfx), dpi=110)
    plt.close(fig)
    bk = ["b_sub", "b_low", "b_mid", "b_pres", "b_bright", "b_air"]
    names = ["<80", "80-250", "250-2k", "2-5k", "5-10k", ">10k"]
    cols = ["#2c3e50", "#2980b9", "#27ae60", "#e67e22", "#e74c3c", "#9b59b6"]
    cats2 = sorted(set(r["category"] for r in rows))
    fig, ax = plt.subplots(figsize=(10, 6.5))
    left = np.zeros(len(cats2))
    for k, nm, c in zip(bk, names, cols):
        v = np.array([np.mean([r[k] for r in rows if r["category"] == ca]) for ca in cats2])
        ax.barh(cats2, v, left=left, color=c, label=nm + " Hz")
        left += v
    ax.set_xlabel("mean share of the energy")
    ax.set_title("Where the sound sits, by kind")
    ax.legend(fontsize=8, ncol=6, loc="lower center", bbox_to_anchor=(0.5, -0.22))
    fig.tight_layout()
    fig.savefig(os.path.join(out, "spectrum_by_category%s.png" % sfx), dpi=110)
    plt.close(fig)


if __name__ == "__main__":
    main()
