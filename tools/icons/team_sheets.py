#!/usr/bin/env python3
"""Contact sheets for docs/icons_team_colour.md from the icons tools/shot_icons_team_colour.gd painted in the game:
  python3 tools/icons/team_sheets.py IN_DIR OUT_DIR
IN_DIR/icons/<cb>/<kind>__<variant>.png + IN_DIR/icons/kinds.json -> OUT_DIR/sheet_<faction>_<cb>.jpg: each portrait
as painted, then Blue, Yellow and the faction's own colour (the colour-blind modes: the shown colours of those slots).
"""
import json, os, sys
from PIL import Image, ImageDraw

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
kinds = json.load(open(os.path.join(src, "icons", "kinds.json")))
VAR = ["painted", "blue", "yellow", "faction"]
HEAD = {"off": "colour-blind help OFF", "rg": "RED-GREEN", "by": "BLUE-YELLOW"}
CELL = 72
for cb in ["off", "rg", "by"]:
    for fac in ["crown", "clockwork", "brood"]:
        ks = sorted(k for k, f in kinds.items() if f == fac and os.path.exists(os.path.join(src, "icons", cb, k + "__painted.png")))
        if not ks:
            continue
        per = 3
        rows = (len(ks) + per - 1) // per
        W = per * (CELL * 4 + 16) + 8
        H = 30 + rows * (CELL + 16) + 8
        im = Image.new("RGBA", (W, H), (34, 30, 25, 255))
        dr = ImageDraw.Draw(im)
        dr.text((8, 8), "%s  -  %s  -  as painted / Blue / Yellow / the faction's own" % (fac.upper(), HEAD[cb]), fill=(240, 228, 196, 255))
        for i, k in enumerate(ks):
            ox = 8 + (i % per) * (CELL * 4 + 16)
            oy = 30 + (i // per) * (CELL + 16)
            dr.text((ox, oy), k, fill=(220, 205, 170, 255))
            for j, v in enumerate(VAR):
                p = os.path.join(src, "icons", cb, "%s__%s.png" % (k, v))
                if os.path.exists(p):
                    pic = Image.open(p).convert("RGBA").resize((CELL - 4, CELL - 4), Image.NEAREST)
                    im.alpha_composite(pic, (ox + j * CELL, oy + 12))
        im.convert("RGB").save(os.path.join(out, "sheet_%s_%s.jpg" % (fac, cb)), quality=88)
print("sheets in", out)
