"""The Powder Wagon at FULL SIZE (owner, 2026-12-06 "too small next to other units"; docs/unit_sizes.md; ChatGPT sheets
2026-12-09, docs/art_wagon_springer.md). Replaces the round 6 wagon (tools/import_round6.py, drawn at about half the
game's scale) in assets/units/powder_wagon/ and its "powder_wagon" entry in scripts/art_data.gd.

Sources (navy background):
  art/redraws/powder_wagon_big_side_chatgpt.png         row 0 EAST walk (8: a true side view), row 1 SOUTH-EAST walk (8)
  art/redraws/powder_wagon_big_sn_chatgpt.png           SOUTH, NORTH, NORTH-EAST walk (8 each; labels on the left, no idle)
  art/redraws/powder_wagon_big_unload_death_chatgpt.png per labelled row an unload picture and 4 death frames; messy: the
                                                        NORTH row twice, no south-west, and every death drawn from the same
                                                        side (the horse up and to the right)

What makes each strip:
  walk    the 8 frames as drawn (feet kept steady on the first frame's wagon: round4.align "high")
  idle    walk frame 0, and the same with the horse's head a pixel lower (a nod)
  unload  walk frame 0 with the man holding a keg (cut from the last NORTH row's unload picture, the one that stands apart
          from its wagon) standing at the wagon's tail: the sheet's own unload pictures turn the wagon to another view than
          the walk and unhitch the horse, so they would jump
  death   SE, E, NE: their own rows' 4 frames (the burning wagon, the blast, the wreck); S and N: the death frames are all
          drawn from the side, so their first two frames are the S / N wagon itself (walk frame 0) with that row's flames
          laid over it (round6's trick), then the blast and the wreck as drawn
The west views are the east ones mirrored by the game.

SCALE: the horse at full size (about 47 px tall, as the Field Cannon's and the riders' horses), which puts the canopy's top
at 50-55 px, a rider's head (docs/unit_sizes.md). One scale for every sheet (they are drawn at one size).

Then run tools/import_horse_coats.py --only powder_wagon (its "powder_wagon" boxes are for this art) and refresh the
team-horse table in scripts/unit.gd (TEAM_LOOK "powder_wagon": printed below as "own").
  python3 tools/import_powder_wagon_big.py [--contact DIR]
"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import import_round4 as r4  # noqa: E402
import import_round6 as r6  # noqa: E402
from import_art import load  # noqa: E402
from import_cannon2 import bg_mask  # noqa: E402

SIDE = "art/redraws/powder_wagon_big_side_chatgpt.png"
SN = "art/redraws/powder_wagon_big_sn_chatgpt.png"
UD = "art/redraws/powder_wagon_big_unload_death_chatgpt.png"
DIRS = ["s", "se", "e", "ne", "n"]
SCALE = 0.56
DEATH_SCALE = SCALE * 1.35   # the unload / death sheet draws its wagons smaller (115 sheet px long in SE v 160 on the walk sheet)
MAN_H = 33                   # the keg man as tall as a Musketeer (game px)
DEPTH = {"s": 14, "se": 10, "e": 5, "ne": 9, "n": 12}   # the anchor this far above the lowest pixel (the footprint's middle)
CONTACT = sys.argv[sys.argv.index("--contact") + 1] if "--contact" in sys.argv else None

# where the drawings are: (sheet, y0, y1, x0) per walk row; frames are the big pieces of the band right of x0
WALK = {"e": (SIDE, 200, 420, 0), "se": (SIDE, 600, 840, 0),
        "s": (SN, 80, 265, 230), "n": (SN, 350, 520, 230), "ne": (SN, 630, 800, 230)}
# the unload / death sheet's rows (y0, y1) and its death columns (x0, x1)
UD_ROWS = {"s": (20, 215), "se": (222, 370), "e": (380, 530), "ne": (538, 672), "n1": (680, 815), "n": (818, 975)}
UD_DEATH = [(500, 690), (690, 865), (865, 1040), (1040, 1220)]
UD_UNLOAD = (320, 500)
MAN = (412, 826, 440, 908)     # the keg man: a box on the UD sheet (the last NORTH row; his keg touches the wagon at x 405-411)
# where the keg man stands at the wagon's tail, his feet from the anchor (game px), and whether he is mirrored
MAN_AT = {"s": (22, -18, False), "se": (-30, 2, False), "e": (-50, 0, False), "ne": (-30, 4, False), "n": (24, 2, False)}
# the horse's head box for the idle nod, from the anchor (x0, y0, x1, y1), game px; N: the head is behind the canopy
HEADS = {"s": (-9, -18, 9, -4), "se": (26, -40, 46, -22), "e": (36, -44, 58, -26), "ne": (32, -50, 50, -32), "n": (-6, -78, 8, -64)}


_SHEETS = {}


def sheet(path):
    if path not in _SHEETS:
        px = load(path)
        bg, bgc = bg_mask(px)
        fg = ~bg
        lab, n = ndimage.label(fg, structure=np.ones((3, 3)))
        _SHEETS[path] = (px, fg, lab, n, bgc)
    return _SHEETS[path]


def pieces(path, y0, y1, x0, x1=10 ** 6, min_px=40):
    """[(src dict, centre x)] of the connected pieces whose centre lies in the box, grouped into drawings (pieces of one
    drawing overlap in x)."""
    px, fg, lab, n, bgc = sheet(path)
    objs = ndimage.find_objects(lab)
    found = []
    for i, sl in enumerate(objs):
        if sl is None:
            continue
        m = lab[sl] == i + 1
        sz = int(m.sum())
        if sz < min_px:
            continue
        ys, xs = np.nonzero(m)
        cy, cx = ys.mean() + sl[0].start, xs.mean() + sl[1].start
        if y0 <= cy < y1 and x0 <= cx < x1:
            found.append([sl[1].start, sl[1].stop, sl[0].start, sl[0].stop, i + 1, sz])
    # big pieces first; small ones join the drawing they overlap (or the nearest)
    found.sort(key=lambda f: -f[5])
    groups = []
    for f in found:
        best = None
        for g in groups:
            if f[0] < g[1] + 6 and f[1] > g[0] - 6:
                best = g
                break
        if best is None and f[5] < 1500 and groups:
            best = min(groups, key=lambda g: min(abs(f[0] - g[1]), abs(f[1] - g[0])))
        if best is None:
            groups.append([f[0], f[1], f[2], f[3], [f[4]]])
        else:
            best[0], best[1] = min(best[0], f[0]), max(best[1], f[1])
            best[2], best[3] = min(best[2], f[2]), max(best[3], f[3])
            best[4].append(f[4])
    groups.sort(key=lambda g: g[0])
    out = []
    for xa, xb, ya, yb, ids in groups:
        mm = np.isin(lab[ya:yb, xa:xb], ids)
        img = px[ya:yb, xa:xb].copy()
        img[~mm] = 0
        img[..., 3] = np.where(mm, 255, 0)
        out.append(dict(img=img.astype(np.uint8), x0=xa, y0=ya, x1=xb, y1=yb))
    return out, bgc


def conv(src, bgc, d, blast=False, scale=SCALE):
    f = r6.keep_main(r6.frame_of(src, scale, bgc, blast))
    x0, x1, y0, y1 = r6.bbox(f)
    return r6.anchored_at(f, (x0 + x1) / 2.0, y1 - DEPTH[d])


def plan():
    A = {}
    for d in DIRS:
        path, y0, y1, x0 = WALK[d]
        srcs, bgc = pieces(path, y0, y1, x0)
        assert len(srcs) == 8, (d, len(srcs))
        w = [conv(s, bgc, d) for s in srcs]
        w = [w[0]] + [r4.align(w[0], f, "high", 6) for f in w[1:]]
        A["walk", d] = w
    # the keg man
    px, fg, lab, n, ubgc = sheet(UD)
    bx0, by0, bx1, by1 = MAN
    mm = fg[by0:by1, bx0:bx1].copy()
    ml, mn = ndimage.label(mm, structure=np.ones((3, 3)))
    mm = ml == 1 + int(np.argmax(ndimage.sum(mm, ml, range(1, mn + 1))))
    img = px[by0:by1, bx0:bx1].copy()
    img[~mm] = 0
    img[..., 3] = np.where(mm, 255, 0)
    mh = int(np.ptp(np.nonzero(mm.any(1))[0])) + 1
    man = r6.trim(r6.keep_main(r6.frame_of(dict(img=img.astype(np.uint8)), MAN_H / mh, ubgc)))
    mx_0, mx_1, my_0, my_1 = r6.bbox(man)
    man = r6.anchored_at(man, (mx_0 + mx_1) / 2.0, float(my_1))
    for d in DIRS:
        w0 = A["walk", d][0]
        dx, dy, flip = MAN_AT[d]
        A["unload", d] = [r6.lay(w0, r4.mirror(man) if flip else man, dx=dx, dy=dy)]
        A["idle", d] = [w0.copy(), r6.bob_rect(w0, HEADS[d], 1)]
    # deaths
    for d in DIRS:
        y0, y1 = UD_ROWS[d]
        dd = []
        for i, (x0, x1) in enumerate(UD_DEATH):
            srcs, bgc = pieces(UD, y0, y1, x0, x1, min_px=12)
            big = sorted(srcs, key=lambda s: -int((s["img"][..., 3] > 0).sum()))
            # one drawing per column: every piece found there (sparks, smoke) together
            if len(big) > 1:
                xa = min(s["x0"] for s in big)
                xb = max(s["x1"] for s in big)
                ya = min(s["y0"] for s in big)
                yb = max(s["y1"] for s in big)
                img = np.zeros((yb - ya, xb - xa, 4), np.uint8)
                for s in big:
                    m = s["img"][..., 3] > 0
                    img[s["y0"] - ya:s["y1"] - ya, s["x0"] - xa:s["x1"] - xa][m] = s["img"][m]
                src = dict(img=img, x0=xa, y0=ya, x1=xb, y1=yb)
            else:
                src = big[0]
            dd.append(conv(src, bgc, "e", blast=i >= 1, scale=DEATH_SCALE))
        w0 = A["walk", d][0]
        if d in ("s", "n"):
            burn = []
            wx0, wx1, wy0, wy1 = r6.bbox(w0)
            tx = (wx0 + wx1) / 2.0 - w0.ax
            ty = wy0 + (wy1 - wy0) * 0.4 - w0.ay
            for k in (0, 1):
                fl = r6.fire_layer(dd[k])
                if (fl.img[..., 3] > 0).sum() == 0:
                    burn.append(w0.copy())
                    continue
                cx, cy = r6.mass_centre(fl.img, r6.fire_px(fl.img))
                burn.append(r6.lay(w0, fl, dx=tx - (cx - fl.ax), dy=ty - (cy - fl.ay)))
            A["death", d] = burn + [dd[2], dd[3]]
        else:
            first = r4.align(w0, dd[0], "low", 6)
            A["death", d] = [first, r4.align(first, dd[1], "low", 6), dd[2], dd[3]]
    return A


def main():
    A = plan()
    A = {k: [r6.trim(f) for f in fr] for k, fr in A.items()}
    strips, cell, anchor = r4.assemble(A)
    r6.write_strips("powder_wagon", strips)
    counts = {k: s.shape[1] // cell[0] for k, s in strips.items()}
    r4.write_units_data({"powder_wagon": (cell, anchor, counts)})
    print(f"powder_wagon: cell {cell[0]}x{cell[1]}, anchor {anchor}")
    print("  " + ", ".join(f"{k} {n}" for k, n in sorted(counts.items())))
    for d in DIRS:
        f = A["walk", d][0]
        x0, x1, y0, y1 = r6.bbox(f)
        print(f"  walk_{d}: {x1 - x0} x {y1 - y0} px, from the anchor x {x0 - f.ax:.0f}..{x1 - f.ax:.0f}, y {y0 - f.ay:.0f}..{y1 - f.ay:.0f}")
    if CONTACT:
        os.makedirs(CONTACT, exist_ok=True)
        rows = []
        for a in ("walk", "idle", "unload", "death"):
            for d in DIRS:
                rows.append(strips[f"{a}_{d}"])
        W = max(r.shape[1] for r in rows)
        img = Image.new("RGBA", (W, cell[1] * len(rows)), (88, 110, 70, 255))
        for i, r in enumerate(rows):
            img.alpha_composite(Image.fromarray(r, "RGBA"), (0, i * cell[1]))
            for k in range(r.shape[1] // cell[0]):
                img.putpixel((k * cell[0] + anchor[0], i * cell[1] + anchor[1]), (255, 255, 0, 255))
        img.resize((W * 2, cell[1] * len(rows) * 2), Image.NEAREST).save(os.path.join(CONTACT, "powder_wagon_new.png"))


if __name__ == "__main__":
    main()
