"""THE MIX IN PLAY, measured (job audio-study, docs/audio_study.md).

Reads what tools/audio/mix_play.gd recorded: the movie's sound (the game's real output) and the JSON of every player
that sounded. Rebuilds each kind of sound as its own track (music, ambience, fight effects, unit voices, announcer and
alerts, band, dialogue, interface) from the files, levels, pitches and buses the game used, checks that the tracks add
up to the real output, then measures:
  - the whole: loudness (integrated, short-term over time, loudness range), true peak, samples at full scale;
  - how many sounds at once (median, 95th percentile, most);
  - which sounds take the most of the loudness;
  - MASKING: for every voice, announcer line, alert and dialogue line, how far it stands above everything else while
    it sounds (in the speech band, 1-4 kHz), and the share of its time under +3 dB (hard to make out);
  - the music against the effects; the prioritiser's choices (Sfx.trace: played, gap, cap, far, fog, dropped).

    python3 tools/audio/mix_analyse.py <name> <out.wav> <trace.json> [--json result.json] [--png chart.png]
"""
import argparse, json, os, re, sys
from collections import Counter, defaultdict
import numpy as np
import pyloudnorm as pyln
from scipy import signal
import soundfile as sf

sys.path.insert(0, os.path.dirname(__file__))
import audio_study as AS

ROOT = AS.ROOT
SR = 48000
_cache = {}


def res(path):
    return os.path.join(ROOT, path[len("res://"):]) if path.startswith("res://") else None


def audio(path):
    if path in _cache:
        return _cache[path]
    f = res(path)
    x = None
    if f and os.path.exists(f):
        try:
            x, sr = sf.read(f, dtype="float32", always_2d=True)
            if x.shape[1] == 1:
                x = np.repeat(x, 2, axis=1)
            x = x[:, :2]
            if sr != SR:
                from math import gcd
                k = gcd(SR, sr)
                x = signal.resample_poly(x, SR // k, sr // k, axis=0).astype(np.float32)
        except Exception:
            x = None
    _cache[path] = x
    return x


def kind_of(path, bus):
    if path.startswith("res://assets/music/") or path.startswith("music:"):
        return "music"
    if "/ambience/" in path or path == "ambience":
        return "ambience"
    rel = path[len("res://"):] if path.startswith("res://") else path
    if rel.startswith("campaign/voice/"):
        return "dialogue"
    c = AS.category(rel)
    if c == "band":
        return "band"
    if c in ("announcer", "alerts and refusals", "taunts"):
        return "announcer and alerts"
    if c in ("unit voices", "bugle and recruit calls", "horse"):
        return "unit voices"
    if c in ("interface", "building picks"):
        return "interface"
    return "fight effects"


def bus_db(buses, t, which):
    """The bus's level at time t (dB): Music = volume + its amplify (the band's duck); SFX = volume; Fight (the study's
    mix: the fight's sounds, ducked under voices) = its own volume, sent into SFX."""
    i = int(np.searchsorted(buses[:, 0], t))
    i = min(max(i, 0), len(buses) - 1)
    if which == "Music":
        return buses[i, 1] + buses[i, 3]
    if which == "Fight":
        return buses[i, 2] + (buses[i, 4] if buses.shape[1] > 4 else 0.0)
    return buses[i, 2]


def _buses(d):
    """[t, music, sfx, amplify, fight] a row (older recordings have no Fight bus: 0)."""
    if not d["buses"]:
        return np.zeros((1, 5))
    return np.array([[b[0], b[1], b[2], b[3], float(b[6]) if len(b) > 6 else 0.0] for b in d["buses"]])


def render(d, secs):
    n = int(secs * SR) + SR
    stems = defaultdict(lambda: np.zeros((n, 2), dtype=np.float32))
    names = defaultdict(lambda: np.zeros(n, dtype=np.float32))     # energy envelope per sound name (mono power)
    buses = _buses(d)
    segs = []
    for s in d["segments"]:
        x = audio(s["path"])
        k = kind_of(s["path"], s["bus"])
        t0, t1 = float(s["t0"]), float(s["t1"]) if s["t1"] >= 0 else secs
        if x is None or t1 <= t0:
            segs.append((k, s, None))
            continue
        pitch = float(s["pitch"]) or 1.0
        # the frame it was first seen in had already mixed pos0 seconds of it: start where it truly started
        start = t0 - float(s["pos0"]) / pitch if float(s["pos0"]) < 0.06 else t0
        p_from = 0.0 if float(s["pos0"]) < 0.06 else float(s["pos0"])
        i0, i1 = int(start * SR), int(t1 * SR)
        if i1 <= max(i0, 0):
            continue
        m = i1 - i0
        src = p_from * SR + np.arange(m) * pitch
        src = src[src < len(x) - 1]
        m = len(src)
        if m <= 0:
            continue
        a = src.astype(np.int64)
        fr = (src - a)[:, None].astype(np.float32)
        y = x[a] * (1 - fr) + x[a + 1] * fr
        tt = start + np.arange(m) / SR
        vt = np.array([v[0] for v in s["vols"]])
        vd = np.array([v[1] for v in s["vols"]])
        vol = np.interp(tt, vt, vd) if len(vt) > 1 else np.full(m, vd[0])
        bd = np.array([bus_db(buses, t, s["bus"]) for t in tt[::480]])
        bdi = np.interp(np.arange(m), np.arange(0, m, 480)[:len(bd)], bd)
        g = (10 ** ((vol + bdi) / 20)).astype(np.float32)[:, None]
        y = y * g
        lo = max(i0, 0)
        y = y[lo - i0:]
        hi = min(lo + len(y), n)
        stems[k][lo:hi] += y[:hi - lo]
        base = re.sub(r"_\d+\.(wav|ogg)$", "", s["path"].replace("res://assets/audio/", "").replace("res://", ""))
        base = re.sub(r"\.(wav|ogg)$", "", base)
        names[(k, base)][lo:hi] += (y[:hi - lo] ** 2).sum(axis=1)
        segs.append((k, s, (lo, hi)))
    return stems, names, segs


def lufs(x, meter):
    if len(x) < int(0.5 * SR) or np.abs(x).max() < 1e-6:
        return -70.0
    v = meter.integrated_loudness(x.astype(np.float64))
    return float(v) if np.isfinite(v) else -70.0


def short_term(x, meter, win=3.0, hop=1.0):
    kw = x.astype(np.float64)
    for f in meter._filters.values():
        kw = signal.lfilter(f.b, f.a, kw, axis=0)
    p = (kw ** 2).sum(axis=1)
    w, h = int(win * SR), int(hop * SR)
    out = []
    for i in range(0, max(len(p) - w, 0) + 1, h):
        out.append(-0.691 + 10 * np.log10(p[i:i + w].mean() + 1e-12))
    return np.array(out)


def lra(st):
    st = st[st > -70]
    if len(st) < 3:
        return 0.0
    rel = 10 * np.log10(np.mean(10 ** (st / 10))) - 20
    st = st[st > rel]
    return float(np.percentile(st, 95) - np.percentile(st, 10)) if len(st) > 2 else 0.0


def speech_band(x):
    sos = signal.butter(4, [1000, 4000], "bandpass", fs=SR, output="sos")
    return signal.sosfilt(sos, x.mean(axis=1))


def analyse(name, wav, tj, out_json=None, png=None):
    d = json.load(open(tj))
    real, sr = sf.read(wav, dtype="float32", always_2d=True)
    assert sr == SR, sr
    secs = len(real) / SR
    meter = pyln.Meter(SR)
    stems, names, segs = render(d, secs)
    n = len(real)
    for k in stems:
        stems[k] = stems[k][:n]
    tot = sum(stems.values()) if stems else np.zeros_like(real)
    r = {"name": name, "secs": round(secs, 1)}
    # does the rebuild match the real output? (level difference and correlation over the whole)
    if len(tot) == n and np.abs(real).max() > 0:
        def env(x):
            w = int(0.1 * SR)
            p = (x ** 2).mean(axis=1)
            k = len(p) // w
            return 10 * np.log10(p[:k * w].reshape(k, w).mean(axis=1) + 1e-10)
        ea, eb = env(tot), env(real)
        live = eb > -70
        c = float(np.corrcoef(ea[live], eb[live])[0, 1]) if live.sum() > 3 else 0.0
        r["rebuild_corr"] = round(c, 3)      # (the 100 ms loudness envelopes, in dB: how well the rebuild follows)
        r["rebuild_level_db"] = round(lufs(tot, meter) - lufs(real, meter), 1)
    r["lufs"] = round(lufs(real, meter), 1)
    st = short_term(real, meter)
    r["short_term_max"] = round(float(st.max()), 1) if len(st) else -70
    r["short_term_median"] = round(float(np.median(st)), 1) if len(st) else -70
    r["lra"] = round(lra(st), 1)
    up = signal.resample_poly(real, 4, 1, axis=0)
    r["true_peak_db"] = round(20 * np.log10(np.abs(up).max() + 1e-9), 1)
    r["full_scale_samples"] = int((np.abs(real) >= 0.999).sum())
    # how much of the fight-effect track goes over full scale before anything limits it (the rebuild has no ceiling)
    r["rebuild_over_0dB_samples"] = int((np.abs(tot) > 1.0).sum())
    r["stems"] = {k: round(lufs(v, meter), 1) for k, v in sorted(stems.items())}
    # sounds at once (SFX bus, not music/ambience/band)
    grid = np.zeros(int(secs * 20) + 2, dtype=int)
    for k, s, span in segs:
        if k in ("music", "ambience", "band"):
            continue
        t0 = float(s["t0"])
        t1 = float(s["t1"]) if s["t1"] >= 0 else secs
        grid[int(t0 * 20):int(t1 * 20) + 1] += 1
    live = grid[grid > 0]
    r["at_once"] = {"median": int(np.median(grid)), "p95": int(np.percentile(grid, 95)), "most": int(grid.max())}
    # which sounds take the loudness: share of the effects' energy (all but music/ambience)
    en = {k: float(v.sum()) for k, v in names.items() if k[0] not in ("music", "ambience")}
    tote = sum(en.values()) + 1e-20
    r["top_sounds"] = [[k[1], k[0], round(100 * v / tote, 1)] for k, v in sorted(en.items(), key=lambda kv: -kv[1])[:12]]
    # masking of what the player must hear
    others = {}
    masks = []
    for k, s, span in segs:
        if k not in ("unit voices", "announcer and alerts", "dialogue") or span is None:
            continue
        lo, hi = span
        hi = min(hi, n)
        if hi - lo < int(0.2 * SR):
            continue
        mine = stems[k][lo:hi].copy()
        # the line on its own: this one segment rendered alone
        one = np.zeros_like(mine)
        x = audio(s["path"])
        if x is None:
            continue
        pitch = float(s["pitch"]) or 1.0
        m = hi - lo
        src = (np.arange(m) * pitch).astype(np.int64)
        src = src[src < len(x)]
        vt = np.array([v[0] for v in s["vols"]]); vd = np.array([v[1] for v in s["vols"]])
        g = 10 ** ((np.interp(float(s["t0"]), vt, vd) + bus_db(_buses(d), float(s["t0"]), s["bus"])) / 20)
        one[:len(src)] = x[src] * g
        rest = tot[lo:hi] - one
        a = speech_band(one)
        b = speech_band(rest)
        # the same against the fight alone (the effects, the band and the music; not the alarm or the announcer)
        fight = sum(stems[x][lo:hi] for x in ("fight effects", "band", "music", "ambience") if x in stems)
        bf = speech_band(fight) if not isinstance(fight, int) else np.zeros_like(a)
        w = int(0.1 * SR)
        ea = np.array([np.mean(a[i:i + w] ** 2) for i in range(0, len(a) - w, w)])
        eb = np.array([np.mean(b[i:i + w] ** 2) for i in range(0, len(b) - w, w)])
        act = ea > ea.max() * 0.05
        if act.sum() == 0:
            continue
        snr = 10 * np.log10(ea[act] / (eb[act] + 1e-12))
        ef = np.array([np.mean(bf[i:i + w] ** 2) for i in range(0, len(bf) - w, w)])
        snf = 10 * np.log10(ea[act] / (ef[act] + 1e-12))
        masks.append({"line": s["path"].replace("res://", ""), "kind": k, "t": round(float(s["t0"]), 1),
                      "snr_median": round(float(np.median(snr)), 1), "under3_share": round(float((snr < 3).mean()), 2),
                      "fight_snr_median": round(float(np.median(snf)), 1), "fight_under3_share": round(float((snf < 3).mean()), 2)})
    by = defaultdict(list)
    for m_ in masks:
        by[m_["kind"]].append(m_)
    r["masking"] = {k: {"n": len(v), "snr_median": round(float(np.median([x["snr_median"] for x in v])), 1),
                        "hard_to_hear_share": round(float(np.mean([x["under3_share"] for x in v])), 2),
                        "fight_snr_median": round(float(np.median([x["fight_snr_median"] for x in v])), 1),
                        "fight_hard_share": round(float(np.mean([x["fight_under3_share"] for x in v])), 2),
                        "worst": sorted(v, key=lambda x: x["snr_median"])[:3]} for k, v in by.items()}
    # music against the effects, second by second
    mus = stems.get("music")
    if mus is not None and np.abs(mus).max() > 0:
        sm = short_term(mus, meter, 3.0, 1.0)
        fx = stems.get("fight effects")
        sf_ = short_term(fx, meter, 3.0, 1.0) if fx is not None else np.full(len(sm), -70.0)
        k = min(len(sm), len(sf_))
        live_m = sm[:k] > -60
        r["music_st_median"] = round(float(np.median(sm[:k][live_m])), 1) if live_m.any() else -70
        both = live_m & (sf_[:k] > -60)
        r["effects_over_music_median_db"] = round(float(np.median(sf_[:k][both] - sm[:k][both])), 1) if both.any() else None
    tr = Counter(t[2] for t in d["trace"])
    r["tries"] = dict(tr)
    lost = Counter((t[1].split("/")[0] + "/" + t[1].split("/")[1] if "/" in t[1] else t[1], t[2]) for t in d["trace"]
                   if t[2] in ("cap", "pool", "busy", "cut_line"))
    r["lost_top"] = [[k[0], k[1], v] for k, v in lost.most_common(10)]
    tier_lost = Counter((t[4], t[2]) for t in d["trace"] if t[2] in ("cap", "pool", "busy", "cut_line"))
    r["lost_by_tier"] = {"%d:%s" % k: v for k, v in tier_lost.items()}
    rep = Counter(t[1] for t in d["trace"] if t[2] == "played")
    r["most_played"] = rep.most_common(8)
    if out_json:
        json.dump(r, open(out_json, "w"), indent=1, default=float)
    if png:
        chart(name, real, stems, meter, png)
    return r


def chart(name, real, stems, meter, png):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    fig, ax = plt.subplots(figsize=(10, 4.2))
    cols = {"music": "#2980b9", "fight effects": "#c0392b", "unit voices": "#27ae60", "announcer and alerts": "#e67e22",
            "dialogue": "#8e44ad", "band": "#b7950b", "interface": "#7f8c8d", "ambience": "#95a5a6"}
    for k, v in stems.items():
        st = short_term(v, meter, 1.0, 0.25)
        ax.plot(np.arange(len(st)) * 0.25, np.maximum(st, -60), label=k, color=cols.get(k, "#333"), lw=1.2)
    st = short_term(real, meter, 1.0, 0.25)
    ax.plot(np.arange(len(st)) * 0.25, np.maximum(st, -60), label="what is heard", color="black", lw=1.8)
    ax.set_ylim(-60, -5)
    ax.set_xlabel("seconds")
    ax.set_ylabel("loudness, 1 s windows (LUFS)")
    ax.set_title(name)
    ax.legend(fontsize=7, ncol=5, loc="lower center")
    fig.tight_layout()
    fig.savefig(png, dpi=100)
    plt.close(fig)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("name")
    ap.add_argument("wav")
    ap.add_argument("trace")
    ap.add_argument("--json")
    ap.add_argument("--png")
    a = ap.parse_args()
    r = analyse(a.name, a.wav, a.trace, a.json, a.png)
    print(json.dumps(r, indent=1, default=float)[:5000])
