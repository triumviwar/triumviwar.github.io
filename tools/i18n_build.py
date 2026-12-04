#!/usr/bin/env python3
"""Build scripts/lang/lang_<code>.gd for every language of the list (scripts/lang/languages.gd) but English.

BASE files tools/i18n/*.txt and tools/i18n/campaign/*.txt hold the keys with pt and es (strict: both must be there):
    > English text, \\n for a line break
    pt Portuguese
    es Spanish
Every OTHER language lives in its own folder, tools/i18n/<code>/ (any *.txt below it; README*/glossary* and patch.txt, the patch notes, skipped):
    > English text (a key of the base files)
    zh 中文
A key the base files don't have is an error; a missing entry only counts (the game shows the English).
The English text is the key. Placeholders (%d %s %.1f ...) must match, in the same order.
Usage: python3 tools/i18n_build.py   (add a language: see docs/more_languages.md)
"""
import glob, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
LANGS = {"pt": ("LangPt", "Brazilian Portuguese"), "es": ("LangEs", "Spanish (Spain)")}   # the BASE languages


def language_list():
    """The list in scripts/lang/languages.gd (the JSON lines between the markers)."""
    import json
    src = open(os.path.join(ROOT, "scripts", "lang", "languages.gd"), encoding="utf-8").read()
    body = src.split("# LANGUAGES-BEGIN", 1)[1].split("# LANGUAGES-END", 1)[0]
    return json.loads("[" + body + "]")


def extra_files(code):
    out = []
    for dp, _dn, fns in os.walk(os.path.join(HERE, "i18n", code)):
        for fn in fns:
            if fn.endswith(".txt") and fn != "patch.txt" and not fn.lower().startswith(("readme", "glossary")):
                out.append(os.path.join(dp, fn))
    return sorted(out)


def parse_extra(code, entries, errors):
    """{english key: text} of one non-base language from tools/i18n/<code>/."""
    got = {}
    pre = code + " "
    for path in extra_files(code):
        key = None
        for n, line in enumerate(open(path, encoding="utf-8").read().split("\n"), 1):
            where = "%s:%d" % (os.path.relpath(path, HERE), n)
            if line.startswith("#") or not line.strip():
                continue
            if line.startswith("> "):
                key = unesc(line[2:])
                if key not in entries:
                    errors.append("%s: not a key of the base files: %s" % (where, key[:60]))
                    key = None
            elif line.startswith(pre) and key is not None:
                txt = unesc(line[len(pre):])
                if sorted(PH.findall(txt)) != sorted(PH.findall(key)) or PH.findall(txt) != PH.findall(key):
                    errors.append("%s: placeholders differ (or are in another order) in %s: %s" % (where, code, key[:60]))
                elif key in got and got[key] != txt:
                    errors.append("%s: duplicate key with a different text: %s" % (where, key[:60]))
                elif txt.strip():
                    got[key] = txt
                key = None
            elif line.startswith(pre):
                continue      # (an entry whose key was refused above)
            else:
                errors.append("%s: cannot read line: %s" % (where, line[:60]))
    return got
PH = re.compile(r"%[-+0#]*\d*(?:\.\d+)?[sdfxXc]|%%")


def unesc(s):
    return s.replace("\\n", "\n")


def gd(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t") + '"'


def parse():
    entries = {}
    errors = []
    # (the campaign's texts: one file per mission or for the campaign itself, tools/i18n/campaign/*.txt)
    for path in sorted(glob.glob(os.path.join(HERE, "i18n", "*.txt"))) + sorted(glob.glob(os.path.join(HERE, "i18n", "campaign", "*.txt"))):
        if os.path.basename(path).lower().startswith(("readme", "glossary")):
            continue
        cur = None
        for n, line in enumerate(open(path, encoding="utf-8").read().split("\n"), 1):
            where = "%s:%d" % (os.path.basename(path), n)
            if line.startswith("#") or not line.strip():
                if cur is not None:
                    finish(cur, entries, errors)
                    cur = None
                continue
            if line.startswith("> "):
                if cur is not None:
                    finish(cur, entries, errors)
                cur = {"en": unesc(line[2:]), "where": where}
            elif line[:3] in ("pt ", "es ") and cur is not None:
                cur[line[:2]] = unesc(line[3:])
            else:
                errors.append("%s: cannot read line: %s" % (where, line[:60]))
        if cur is not None:
            finish(cur, entries, errors)
    return entries, errors


def finish(cur, entries, errors):
    en = cur["en"]
    for l in LANGS:
        if l not in cur:
            errors.append("%s: no %s for: %s" % (cur["where"], l, en[:60]))
            return
    ph = sorted(PH.findall(en))
    for l in LANGS:
        if sorted(PH.findall(cur[l])) != ph:
            errors.append("%s: placeholders differ in %s: %s" % (cur["where"], l, en[:60]))
    if en in entries:
        if any(entries[en][l] != cur[l] for l in LANGS):
            errors.append("%s: duplicate key with a different text: %s" % (cur["where"], en[:60]))
        return
    entries[en] = cur


def main():
    entries, errors = parse()
    extra = {}
    for lg in language_list():
        c = lg["code"]
        if c == "en" or c in LANGS:
            continue
        extra[c] = parse_extra(c, entries, errors)
    for e in errors:
        print("ERROR", e)
    if errors:
        sys.exit(1)
    # UPPER-CASE twins: the menus show many names upper-cased in code (name.to_upper())
    for en in list(entries):
        up = en.upper()
        if up != en and up not in entries and "\n" not in en and len(en) <= 60 and "%" not in en:
            e = entries[en]
            entries[up] = {"en": up, "pt": e["pt"].upper(), "es": e["es"].upper(), "where": e["where"], "twin": en}
    for l, (cls, name) in LANGS.items():
        out = ["class_name %s" % cls,
               "## %s. Generated by tools/i18n_build.py from tools/i18n/*.txt: edit those, not this." % name,
               "const T := {"]
        for en, e in entries.items():
            out.append("\t%s: %s," % (gd(en), gd(e[l])))
        out.append("}")
        open(os.path.join(ROOT, "scripts", "lang", "lang_%s.gd" % l), "w", encoding="utf-8").write("\n".join(out) + "\n")
    print("%d entries" % len(entries))
    for c, got in extra.items():
        for up, e in entries.items():
            if "twin" in e and e["twin"] in got and up not in got:
                got[up] = got[e["twin"]].upper()       # (the generated upper-case twin)
        name = [lg["name"] for lg in language_list() if lg["code"] == c][0]
        out = ["class_name Lang%s" % c.capitalize(),
               "## %s (%s). Generated by tools/i18n_build.py from tools/i18n/%s/: edit those, not this." % (name, c, c),
               "const T := {"]
        for en in entries:
            if en in got:
                out.append("\t%s: %s," % (gd(en), gd(got[en])))
        out.append("}")
        open(os.path.join(ROOT, "scripts", "lang", "lang_%s.gd" % c), "w", encoding="utf-8").write("\n".join(out) + "\n")
        miss = [en for en in entries if en not in got]
        print("%s: %d of %d entries translated (%d missing: the English shows)" % (c, len(entries) - len(miss), len(entries), len(miss)))
    font_check()


def font_check():
    """Warn when a CJK character of the translations is missing from assets/fonts/CJKFallback-Regular.otf (it would
    show as a box): rerun tools/make_cjk_font.py."""
    try:
        from fontTools.ttLib import TTFont
        sys.path.insert(0, HERE)
        import make_cjk_font
    except Exception:
        return
    path = os.path.join(ROOT, "assets", "fonts", "CJKFallback-Regular.otf")
    if not os.path.exists(path):
        return
    have = set(TTFont(path).getBestCmap())
    kr = os.path.join(ROOT, "assets", "fonts", "CJKFallbackKR-Regular.otf")     # (the Hangul: lang-ko)
    if os.path.exists(kr):
        have |= set(TTFont(kr).getBestCmap())
    need, _files = make_cjk_font.chars()
    miss = [chr(c) for c in need if c not in have and make_cjk_font.is_cjk(c)]
    if miss:
        print("WARNING: %d characters are not in the CJK font (%s...): run python3 tools/make_cjk_font.py" % (len(miss), "".join(miss[:10])))


if __name__ == "__main__":
    main()
