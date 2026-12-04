#!/usr/bin/env python3
"""Make assets/fonts/CyrillicTitle-Bold.ttf: the Cyrillic fallback behind the title font Cinzel (which has no Cyrillic).
Source: Cormorant SC Bold (SIL Open Font License 1.1, github.com/google/fonts/tree/main/ofl/cormorantsc), small caps
like Cinzel's. Cut down to the Cyrillic block (U+0400-04FF) and the numero sign; Latin stays Cinzel's.
Alegreya Sans (the body and bold fonts) has Cyrillic of its own.
Usage: python3 tools/make_cyrillic_font.py <path to CormorantSC-Bold.ttf>   (lang-ru, docs/more_languages.md)"""
import os, sys
from fontTools import subset
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = sys.argv[1]
out = os.path.join(ROOT, "assets", "fonts", "CyrillicTitle-Bold.ttf")
opts = subset.Options()
opts.layout_features = ["kern", "liga", "smcp", "c2sc"]
opts.name_IDs = ["*"]
opts.notdef_outline = True
f = subset.load_font(src, opts)
s = subset.Subsetter(opts)
s.populate(unicodes=list(range(0x400, 0x500)) + [0x2116])
s.subset(f)
subset.save_font(f, out, opts)
print(out, os.path.getsize(out), "bytes")
