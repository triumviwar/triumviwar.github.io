#!/usr/bin/env python3
"""Cut a ChatGPT sheet of a Clockwork building's build-box stages into the game's stage files
(docs/clockwork_build_box.md, the prompts there).

The sheet: N panels side by side, left to right stage 1, 2, 3 (a 4th panel, if drawn, is ignored: stage 4 is the
existing construction sprite). Background transparent or flat (the corner colour is keyed out).
Each stage is scaled by ONE factor (the widest panel's drawn width -> the construction sprite's width: the crate's
footprint does not change between stages) and put feet down on a canvas the construction sprite's size, so it shares
its anchor (Building.body_offset).

    python3 tools/clockwork/import_build_box.py <kind> art/redraws/build_box/<kind>_stages_chatgpt.png [--panels 3]
        [--no-arms]   the sheet has no brass arms painted in: the code keeps drawing its own (kind not added to PAINTED)
        [--tol 40]    background key tolerance
Writes assets/buildings/build_box/<kind>_1..3.png and adds <kind> to scripts/cw_build_box_data.gd PAINTED
(then the stand-in script leaves it alone). Run the Godot import (godot --headless --import) after.
"""
import argparse
import os
import re

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def key_out(im, tol):
    im = im.convert("RGBA")
    px = im.load()
    W, H = im.size
    corners = [px[0, 0], px[W - 1, 0], px[0, H - 1], px[W - 1, H - 1]]
    bg = max(set(corners), key=corners.count)
    if bg[3] < 20:
        return im
    for y in range(H):
        for x in range(W):
            p = px[x, y]
            if abs(p[0] - bg[0]) + abs(p[1] - bg[1]) + abs(p[2] - bg[2]) <= tol:
                px[x, y] = (0, 0, 0, 0)
    return im


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("kind")
    ap.add_argument("sheet")
    ap.add_argument("--panels", type=int, default=3)
    ap.add_argument("--no-arms", action="store_true")
    ap.add_argument("--tol", type=int, default=40)
    a = ap.parse_args()
    con = Image.open(os.path.join(ROOT, "assets", "buildings", "%s_construction.png" % a.kind))
    CW, CH = con.size
    sheet = key_out(Image.open(a.sheet), a.tol)
    pw = sheet.width // a.panels
    crops = []
    for i in range(min(3, a.panels)):
        p = sheet.crop((i * pw, 0, (i + 1) * pw, sheet.height))
        bb = p.getbbox()
        if not bb:
            raise SystemExit("panel %d is empty" % (i + 1))
        crops.append(p.crop(bb))
    s = CW / float(max(c.width for c in crops))
    out = os.path.join(ROOT, "assets", "buildings", "build_box")
    os.makedirs(out, exist_ok=True)
    crops = [c.resize((max(1, round(c.width * s)), max(1, round(c.height * s))), Image.LANCZOS) for c in crops]
    # a stage taller than the construction sprite grows its canvas upward (the sprite is anchored by its feet:
    # Building.body_offset), so nothing is cut
    TH = max([CH] + [c.height for c in crops])
    for i, c in enumerate(crops):
        canvas = Image.new("RGBA", (CW, TH), (0, 0, 0, 0))
        canvas.alpha_composite(c, ((CW - c.width) // 2, TH - c.height))
        canvas.save(os.path.join(out, "%s_%d.png" % (a.kind, i + 1)))
    print("wrote", a.kind, "stages 1-%d" % len(crops))
    if not a.no_arms:
        p = os.path.join(ROOT, "scripts", "cw_build_box_data.gd")
        txt = open(p, encoding="utf-8").read()
        m = re.search(r"const PAINTED := \[(.*?)\]", txt, re.S)
        have = re.findall(r'"([a-z_]+)"', m.group(1))
        if a.kind not in have:
            have.append(a.kind)
            txt = txt[:m.start()] + "const PAINTED := [%s]" % ", ".join('"%s"' % k for k in sorted(have)) + txt[m.end():]
            open(p, "w", encoding="utf-8").write(txt)
            print("PAINTED +", a.kind)


if __name__ == "__main__":
    main()
