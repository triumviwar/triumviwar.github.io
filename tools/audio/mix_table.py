"""The before/after table of the mix in play (docs/audio_study.md): reads the <scenario>.json files tools/audio/mix_play.sh
wrote for the old mix and the study's mix, prints markdown, and copies the small results to docs/audio_study/mix/.

    python3 tools/audio/mix_table.py <before_dir> <after_dir> [--copy docs/audio_study/mix]
"""
import json, os, shutil, sys

ORDER = ["skirmish", "big_battle", "brood_swarm", "clock_spam", "band", "dialogue", "menu"]
NAMES = {"skirmish": "small skirmish (16 a side)", "big_battle": "big battle (Crown v Clockwork, 100 a side)",
         "brood_swarm": "Brood swarm (100 a side v Crown)", "clock_spam": "Clock Soldier mirror (100 a side)",
         "band": "band playing (Crown v Crown, 60 a side)", "dialogue": "campaign dialogue over a battle",
         "menu": "main menu"}


def load(d, s):
    p = os.path.join(d, s + ".json")
    return json.load(open(p)) if os.path.exists(p) else None


def cut(r):
    t = r.get("tries", {})
    n = sum(t.values()) or 1
    return t.get("cap", 0), t.get("pool", 0), t.get("played", 0)


def mask(r, k, fight=True):
    """A voice's margin over the rest in the speech band and the share of its time under +3 dB: against the fight alone
    (effects, band, music) or against everything (the alarm and the announcer too)."""
    m = r.get("masking", {}).get(k)
    if not m:
        return "-"
    if fight:
        return "%+.1f dB, %d%%" % (m["fight_snr_median"], round(100 * m["fight_hard_share"]))
    return "%+.1f dB, %d%%" % (m["snr_median"], round(100 * m["hard_to_hear_share"]))


def main():
    bd, ad = sys.argv[1], sys.argv[2]
    rows = []
    print("| scenario | mix | loudness (LUFS) | true peak | samples at full scale | most at once | effects over music | "
          "unit voices over the fight: margin, hard to hear | unit voices over everything | announcer over the fight | "
          "dialogue over the fight | fight sounds dropped by the cap |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|")
    for s in ORDER:
        for tag, d in (("old", bd), ("new", ad)):
            r = load(d, s)
            if r is None:
                continue
            c, p, pl = cut(r)
            eom = r.get("effects_over_music_median_db")
            print("| %s | %s | %.1f | %+.1f dB | %d | %d | %s | %s | %s | %s | %s | %d |" % (
                NAMES[s] if tag == "old" else "", tag, r["lufs"], r["true_peak_db"], r["full_scale_samples"],
                r["at_once"]["most"], "%+.1f dB" % eom if eom is not None else "-", mask(r, "unit voices"),
                mask(r, "unit voices", False), mask(r, "announcer and alerts"), mask(r, "dialogue"), c))
    if "--chart" in sys.argv:
        chart(bd, ad, sys.argv[sys.argv.index("--chart") + 1])
    if "--copy" in sys.argv:
        out = sys.argv[sys.argv.index("--copy") + 1]
        for tag, d in (("old", bd), ("new", ad)):
            os.makedirs(os.path.join(out, tag), exist_ok=True)
            for s in ORDER:
                for ext in (".json", ".png"):
                    f = os.path.join(d, s + ext)
                    if os.path.exists(f):
                        shutil.copy(f, os.path.join(out, tag, s + ext))


def chart(bd, ad, png):
    """Old against new: the unit voices' margin over the fight, the announcer's, and the clipped samples."""
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    import numpy as np
    sc = [s for s in ORDER if load(bd, s) and load(ad, s) and s != "menu"]
    fig, axs = plt.subplots(1, 3, figsize=(13, 4.2))
    def val(r, k, key):
        m = r.get("masking", {}).get(k)
        return m[key] if m else np.nan
    for ax, (title, f) in zip(axs, [
            ("unit voices over the fight (dB, median)", lambda r: val(r, "unit voices", "fight_snr_median")),
            ("announcer and alerts over the fight (dB)", lambda r: val(r, "announcer and alerts", "fight_snr_median")),
            ("samples at full scale a minute", lambda r: r["full_scale_samples"])]):
        x = np.arange(len(sc))
        ax.bar(x - 0.2, [f(load(bd, s)) for s in sc], 0.4, label="old mix", color="#999999")
        ax.bar(x + 0.2, [f(load(ad, s)) for s in sc], 0.4, label="the study's mix", color="#2e7d32")
        ax.set_xticks(x, [s.replace("_", "\n") for s in sc], fontsize=8)
        ax.set_title(title, fontsize=10)
        ax.axhline(0, color="#444", lw=0.8)
    axs[0].legend(fontsize=8)
    fig.tight_layout()
    fig.savefig(png, dpi=105)
    plt.close(fig)


if __name__ == "__main__":
    main()
