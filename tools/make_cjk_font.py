#!/usr/bin/env python3
"""Make the CJK fallback fonts assets/fonts/CJKFallback-Regular.otf and -Bold.otf (more-languages, 0.38.350).

The game's own fonts (Cinzel, Alegreya Sans) have no Chinese, Japanese or Korean glyphs; UiStyle._with_cjk
(scripts/ui/style.gd) adds these two files as a fallback to every game font. They are Noto Sans CJK SC (SIL Open
Font License 1.1, assets/fonts/OFL.txt) cut down to the characters the game really shows: every CJK character in the
generated translations of the CJK languages of the list (scripts/lang/lang_<code>.gd and patch_<code>.gd for zh, ja,
ko when they exist) and in the scripts (the language list's own names), plus CJK punctuation and full-width forms.
RERUN after the translations change (a character not in the subset shows as a box):
    python3 tools/make_cjk_font.py        (then let Godot import: godot --headless --import)
Source: the system's Noto Sans CJK (fonts-noto-cjk: /usr/share/fonts/opentype/noto/NotoSansCJK-*.ttc, face SC);
NOTO_CJK_DIR=<dir> to point elsewhere. Needs fontTools (pyftsubset).

LOCAL FORMS (lang-ja, 0.38.352): some characters are written differently in Japanese (and Korean) than in Chinese
(直 骨 角 今 ...). For each language in LOCAL_FACES the script also writes assets/fonts/CJKFallback-<code>-<Weight>.otf:
that language's own Noto face (JP, KR) cut down to ONLY the characters of its translations whose glyph differs from
the SC face (a few hundred, small files). UiStyle puts it in front of the SC fallback while that language is on
(UiStyle.set_cjk_lang, called by Loc.set_lang); every other character falls through to the SC file, the same glyph."""
import glob, os, subprocess, sys, tempfile
from fontTools.ttLib import TTCollection

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.environ.get("NOTO_CJK_DIR", "/usr/share/fonts/opentype/noto")
CJK_LANGS = ["zh", "ja", "ko"]
FACE = "Noto Sans CJK SC"
# A language that needs its own glyph forms: code -> the Noto Sans CJK face (one entry a line, other jobs add theirs).
LOCAL_FACES = {
    "ja": "Noto Sans CJK JP",
}
# Korean (lang-ko): the Hangul goes in its own pair of files from the KR face (Korean glyph shapes), kept OUT of the
# SC files: assets/fonts/CJKFallbackKR-Regular.otf / -Bold.otf, behind the SC ones (UiStyle._with_cjk).
KR_FACE = "Noto Sans CJK KR"


def is_hangul(cp):
    return 0xAC00 <= cp <= 0xD7AF or 0x1100 <= cp <= 0x11FF or 0x3130 <= cp <= 0x318F or 0xA960 <= cp <= 0xA97F or 0xD7B0 <= cp <= 0xD7FF


def is_cjk(cp):
    return (0x2E80 <= cp <= 0x9FFF or 0xAC00 <= cp <= 0xD7AF or 0xF900 <= cp <= 0xFAFF or 0xFE30 <= cp <= 0xFE4F
            or 0xFF00 <= cp <= 0xFFEF or 0x20000 <= cp <= 0x2FA1F or 0x1100 <= cp <= 0x11FF or 0x3130 <= cp <= 0x318F)


def chars():
    cs = set(range(0x3000, 0x3040)) | set(range(0xFF01, 0xFF5F)) | set(range(0xFF61, 0xFF66))   # punctuation, full-width forms
    cs |= {0x2014, 0x2026, 0x2018, 0x2019, 0x201C, 0x201D, 0x00B7, 0x2022, 0x30FB}
    files = []
    for c in CJK_LANGS:
        files += glob.glob(os.path.join(ROOT, "scripts", "lang", "*_%s.gd" % c))
    files += [os.path.join(ROOT, "scripts", "lang", "languages.gd")]
    for f in files:
        for ch in open(f, encoding="utf-8").read():
            if is_cjk(ord(ch)):
                cs.add(ord(ch))
    return cs, files


def lang_chars(code):
    """The CJK characters of one language's generated files."""
    cs = set()
    for f in glob.glob(os.path.join(ROOT, "scripts", "lang", "*_%s.gd" % code)):
        for ch in open(f, encoding="utf-8").read():
            if is_cjk(ord(ch)):
                cs.add(ord(ch))
    return cs


def face_of(coll, name):
    face = [f for f in coll.fonts if f["name"].getDebugName(1) == name]
    return face[0] if face else None


def local_forms(tmp):
    """CJKFallback-<code>-<Weight>.otf: the characters of <code> whose glyph in its own face differs from SC's."""
    for code, fname in sorted(LOCAL_FACES.items()):
        want = lang_chars(code)
        if not want:
            continue
        for weight in ("Regular", "Bold"):
            coll = TTCollection(os.path.join(SRC, "NotoSansCJK-%s.ttc" % weight))
            sc, loc = face_of(coll, FACE), face_of(coll, fname)
            if loc is None:
                sys.exit("no %s in NotoSansCJK-%s.ttc" % (fname, weight))
            scm, lcm = sc.getBestCmap(), loc.getBestCmap()
            diff = sorted(c for c in want if c in lcm and scm.get(c) != lcm[c])
            uni = os.path.join(tmp, "u_%s.txt" % code)
            open(uni, "w").write(",".join("U+%04X" % c for c in diff))
            whole = os.path.join(tmp, "%s-%s.otf" % (code, weight))
            loc.save(whole)
            out = os.path.join(ROOT, "assets", "fonts", "CJKFallback-%s-%s.otf" % (code, weight))
            subprocess.check_call(["pyftsubset", whole, "--unicodes-file=" + uni, "--output-file=" + out,
                                   "--no-hinting", "--layout-features=vert,vrt2,ccmp",
                                   "--name-IDs=0,1,2,3,4,5,6,13,14", "--name-languages=*", "--drop-tables+=VORG,DSIG"])
            print("%s: %d characters with %s forms, %.0f KB" % (os.path.relpath(out, ROOT), len(diff), code,
                                                                os.path.getsize(out) / 1024.0))


def main():
    cs, files = chars()
    print("%d characters from %s" % (len(cs), ", ".join(os.path.relpath(f, ROOT) for f in files)))
    hangul = set(c for c in cs if is_hangul(c))
    subset(cs - hangul, FACE, "CJKFallback")
    if hangul:
        print("%d Hangul characters -> the KR files" % len(hangul))
        subset(hangul, KR_FACE, "CJKFallbackKR")
    with tempfile.TemporaryDirectory() as tmp:
        local_forms(tmp)


def subset(cs, face_name, stem):
    with tempfile.TemporaryDirectory() as tmp:
        uni = os.path.join(tmp, "u.txt")
        open(uni, "w").write(",".join("U+%04X" % c for c in sorted(cs)))
        for weight in ("Regular", "Bold"):
            ttc = os.path.join(SRC, "NotoSansCJK-%s.ttc" % weight)
            coll = TTCollection(ttc)
            face = [f for f in coll.fonts if f["name"].getDebugName(1) == face_name]
            if not face:
                sys.exit("no %s in %s" % (face_name, ttc))
            whole = os.path.join(tmp, "face-%s.otf" % weight)
            face[0].save(whole)
            out = os.path.join(ROOT, "assets", "fonts", "%s-%s.otf" % (stem, weight))
            subprocess.check_call(["pyftsubset", whole, "--unicodes-file=" + uni, "--output-file=" + out,
                                   "--no-hinting", "--layout-features=vert,vrt2,locl,ccmp",
                                   "--name-IDs=0,1,2,3,4,5,6,13,14", "--name-languages=*", "--drop-tables+=VORG,DSIG"])
            print("%s: %.0f KB" % (os.path.relpath(out, ROOT), os.path.getsize(out) / 1024.0))


if __name__ == "__main__":
    main()
