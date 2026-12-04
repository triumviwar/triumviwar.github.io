Cinzel (c) The Cinzel Project Authors; Alegreya Sans (c) The Alegreya Sans Project Authors.
Both under the SIL Open Font License 1.1 (OFL.txt). From github.com/google/fonts.
SymbolsFallback.ttf: a subset of DejaVu Sans Bold (arrows, box drawing, geometric shapes, dingbats; Bitstream Vera / DejaVu
licence, free to use and redistribute), the fallback for symbols the other fonts lack (the web build has no system fonts:
"▸ ▾ ❚❚" showed as boxes there, the owner 2026-11-13). Made with: pyftsubset DejaVuSans-Bold.ttf
--unicodes="U+2190-21FF,U+2500-25FF,U+2600-26FF,U+2700-27BF,U+2022,U+2026,U+00B7".
CJKFallback-Regular.otf / CJKFallback-Bold.otf (more-languages, 0.38.350): Noto Sans CJK SC (c) Adobe and Google,
SIL Open Font License 1.1 (OFL.txt; Reserved Font Name "Source"), from the fonts-noto-cjk package; the fallback for
Chinese (later Japanese and Korean) on every game font, cut down to the characters the translations use by
tools/make_cjk_font.py (rerun it after the translations change, else new characters show as boxes).
CyrillicTitle-Bold.ttf (lang-ru): Cormorant SC Bold (c) the Cormorant Project Authors, SIL Open Font License 1.1
(OFL-Cormorant.txt), from github.com/google/fonts (ofl/cormorantsc); the Cyrillic fallback behind the title font Cinzel
(which has no Cyrillic), cut down to U+0400-04FF and the numero sign by tools/make_cyrillic_font.py. Alegreya Sans has
Cyrillic of its own.
