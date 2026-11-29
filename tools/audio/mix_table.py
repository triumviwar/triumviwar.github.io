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


def mask(r, k):
    m = r.get("masking", {}).get(k)
    return "%+.1f dB, %d%%" % (m["snr_median"], round(100 * m["hard_to_hear_share"])) if m else "-"


def main():
    bd, ad = sys.argv[1], sys.argv[2]
    rows = []
    print("| scenario | mix | loudness (LUFS) | true peak | samples at full scale | most at once | effects over music | "
          "unit voices: margin, hard to hear | announcer and alerts | dialogue | fight sounds dropped by the cap |")
    print("|---|---|---|---|---|---|---|---|---|---|---|")
    for s in ORDER:
        for tag, d in (("old", bd), ("new", ad)):
            r = load(d, s)
            if r is None:
                continue
            c, p, pl = cut(r)
            eom = r.get("effects_over_music_median_db")
            print("| %s | %s | %.1f | %+.1f dB | %d | %d | %s | %s | %s | %s | %d |" % (
                NAMES[s] if tag == "old" else "", tag, r["lufs"], r["true_peak_db"], r["full_scale_samples"],
                r["at_once"]["most"], "%+.1f dB" % eom if eom is not None else "-", mask(r, "unit voices"),
                mask(r, "announcer and alerts"), mask(r, "dialogue"), c))
    if "--copy" in sys.argv:
        out = sys.argv[sys.argv.index("--copy") + 1]
        for tag, d in (("old", bd), ("new", ad)):
            os.makedirs(os.path.join(out, tag), exist_ok=True)
            for s in ORDER:
                for ext in (".json", ".png"):
                    f = os.path.join(d, s + ext)
                    if os.path.exists(f):
                        shutil.copy(f, os.path.join(out, tag, s + ext))


if __name__ == "__main__":
    main()
