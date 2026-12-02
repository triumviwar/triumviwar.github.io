#!/usr/bin/env python3
"""Stand-in art for the Clockwork build box (docs/clockwork_build_box.md): three stages of every Clockwork building going
up out of its crate, cut from the art the game already has, so the game works before the real sheets come from ChatGPT.

  assets/buildings/build_box/<kind>_1.png   the crate's iron plates (frame 4 of assets/effects/crate_unfold_<kind>.png)
                                            and the building's FRAME: its outline in brass, dashed
  assets/buildings/build_box/<kind>_2.png   the plates, the lower 45% of the construction sprite, the frame above
  assets/buildings/build_box/<kind>_3.png   the lower 80% of the construction sprite, the frame above
  (stage 4 is assets/buildings/<kind>_construction.png itself; then the built sprite)

Every stage is the construction sprite's exact size, so it sits on the same anchor (Building.body_offset).
Re-runnable; a kind whose stages were imported from real art (tools/clockwork/import_build_box.py, listed in
scripts/cw_build_box_data.gd PAINTED) is skipped unless --force.
    python3 tools/clockwork/make_build_box_standins.py [--force] [kinds...]
"""
import os
import re
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BUILD = os.path.join(ROOT, "assets", "buildings")
OUT = os.path.join(BUILD, "build_box")
EFF = os.path.join(ROOT, "assets", "effects")

# every Clockwork building with a construction sprite (the live gear-mode list first, then the shelved Line's)
KINDS = ["clocktower", "regulator", "cog_press", "mainspring", "movement_works", "ratchet_turret", "escapement",
         "heavy_works", "cuckoo_house", "spring_tower", "boiler", "ore_crusher", "ore_drill", "charging_pylon",
         "assembly_works", "engine_hall", "capacitor_works", "pressure_relay"]
CUTS = {2: 0.45, 3: 0.80}        # how much of the construction sprite stands (from the bottom) at stages 2 and 3
BRASS = (214, 160, 72)
BRASS_DARK = (92, 58, 24)


def crate_entry(kind):
    """ArtData.CRATE[kind] -> [w, h, ground_w, hold_frame] (scripts/art_data.gd)."""
    txt = open(os.path.join(ROOT, "scripts", "art_data.gd"), encoding="utf-8").read()
    m = re.search(r'"%s": \[([\d., ]+)\]' % kind, txt[txt.find("const CRATE :="):])
    return [float(v) for v in m.group(1).split(",")] if m else None


def painted():
    p = os.path.join(ROOT, "scripts", "cw_build_box_data.gd")
    if not os.path.exists(p):
        return []
    m = re.search(r"const PAINTED := \[(.*?)\]", open(p, encoding="utf-8").read(), re.S)
    return re.findall(r'"([a-z_]+)"', m.group(1)) if m else []


def plates(kind, size):
    """The crate opened flat: frame 4 of its unfold strip (iron plates, corner posts), scaled to the construction
    sprite's width, feet on the same bottom row (the strip's anchor is 6 px over its bottom, like the body's)."""
    W, H = size
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    e = crate_entry(kind)
    path = os.path.join(EFF, "crate_unfold_%s.png" % kind)
    if not e or not os.path.exists(path):
        return canvas
    strip = Image.open(path).convert("RGBA")
    fw = strip.width // 6
    fr = strip.crop((4 * fw, 0, 5 * fw, strip.height))
    bb = fr.getbbox()
    if not bb:
        return canvas
    s = W / float(e[0])
    fr = fr.resize((max(1, round(fr.width * s)), max(1, round(fr.height * s))), Image.LANCZOS)
    # the plates only: frame 4 still has the posts' tops; keep the lower 65% of the drawn part (the plates and stubs)
    bb = fr.getbbox()
    top = bb[1] + int((bb[3] - bb[1]) * 0.35)
    fr = fr.crop((0, top, fr.width, fr.height))
    canvas.alpha_composite(fr, ((W - fr.width) // 2, H - fr.height))
    return canvas


def frame_outline(con):
    """The building's outline in brass, dashed: the frame the arms build inside (its edge pixels, every other 3)."""
    a = con.split()[3].point(lambda v: 255 if v > 60 else 0)
    # the outer silhouette only: holes in the picture filled (the sky seen through a scaffold is not an edge)
    a = a.filter(ImageFilter.MaxFilter(3))
    pad = Image.new("L", (a.width + 2, a.height + 2), 0)
    pad.paste(a, (1, 1))
    ImageDraw.floodfill(pad, (0, 0), 128)
    a = pad.crop((1, 1, a.width + 1, a.height + 1)).point(lambda v: 0 if v == 128 else 255)
    inner = a.filter(ImageFilter.MinFilter(3))
    edge = ImageChops.subtract(a, inner)
    out = Image.new("RGBA", con.size, (0, 0, 0, 0))
    px, ep = out.load(), edge.load()
    W, H = con.size
    for y in range(H):
        for x in range(W):
            if ep[x, y] and ((x + y) // 3) % 2 == 0:
                px[x, y] = BRASS + (200,)
    # two upright beams inside it, a third and two thirds across (the frame's posts)
    ap = a.load()
    for fx in (W // 3, 2 * W // 3):
        for y in range(H):
            if ap[fx, y] and (y // 4) % 3 != 2:
                px[fx, y] = BRASS + (170,)
    # a dark line under it so it reads on light ground too
    shadow = Image.new("RGBA", con.size, BRASS_DARK + (0,))
    sa = out.split()[3].filter(ImageFilter.MaxFilter(3)).point(lambda v: min(150, v))
    shadow.putalpha(sa)
    shadow.alpha_composite(out)
    return shadow


def lower(con, frac):
    """The lower `frac` of the construction sprite, with a bright brass seam where it stops (the work line)."""
    W, H = con.size
    bb = con.getbbox() or (0, 0, W, H)
    cut = bb[3] - int((bb[3] - bb[1]) * frac)
    part = Image.new("RGBA", con.size, (0, 0, 0, 0))
    part.alpha_composite(con.crop((0, cut, W, H)), (0, cut))
    px = part.load()
    for x in range(W):
        for dy in (0, 1):
            y = cut + dy
            if 0 <= y < H and px[x, y][3] > 60:
                px[x, y] = (255, 214, 120, 255) if dy == 0 else BRASS + (255,)
    return part, cut


def stages(kind):
    con = Image.open(os.path.join(BUILD, "%s_construction.png" % kind)).convert("RGBA")
    W, H = con.size
    frame = frame_outline(con)
    base = plates(kind, con.size)
    out = {}
    s1 = Image.new("RGBA", con.size, (0, 0, 0, 0))
    s1.alpha_composite(frame)
    s1.alpha_composite(base)
    out[1] = s1
    for n, frac in CUTS.items():
        part, cut = lower(con, frac)
        s = Image.new("RGBA", con.size, (0, 0, 0, 0))
        top = frame.crop((0, 0, W, cut))
        s.alpha_composite(top, (0, 0))
        if n == 2:
            s.alpha_composite(base)
        s.alpha_composite(part)
        out[n] = s
    return out


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    force = "--force" in sys.argv
    os.makedirs(OUT, exist_ok=True)
    skip = [] if force else painted()
    for k in (args or KINDS):
        if k in skip:
            print("skip (real art imported):", k)
            continue
        if not os.path.exists(os.path.join(BUILD, "%s_construction.png" % k)):
            print("no construction sprite:", k)
            continue
        for n, im in stages(k).items():
            im.save(os.path.join(OUT, "%s_%d.png" % (k, n)))
        print("wrote", k)


if __name__ == "__main__":
    main()
