"""Act 3's ground looks, the owner's ChatGPT pictures (docs/act3_terrain_art.md): SAVANNA, MONSOON,
MANGROVE and ICE. Like tools/import_act2_terrain.py, but there are no stand-ins: every set and
decoration comes from the pictures in art/redraws/act3_terrain/.

  (the pictures' names -> the game's set names: SOURCE below)
  <set>.png          a seamless ground picture: evened out (light gradient taken out, colours calmed a
                     little so soldiers read on it), shrunk to 128 x 128 and cut into 6 variants
                     (64 x 64, each laid over 2 x 2 cells; the picture wraps, so the cuts stay seamless)
  <biome>_face.png   a cliff face strip: shrunk to 64 x 32, two faces of 32 x 32
  <prop>.png         a decoration on a plain grey backdrop: the backdrop is taken out, the picture
                     trimmed and shrunk to the height in PROPS (the game's scale)

   python3 tools/import_act3_terrain.py              (import everything, write scripts/terrain_act3.gd)
   python3 tools/import_act3_terrain.py --check      (only say what is there and what isn't)
   python3 tools/import_act3_terrain.py --sheet out.png   (also a contact sheet)

-> assets/terrain/<set>_<n>.png, assets/props/<name>.png, scripts/terrain_act3.gd (TerrainAct3: counts,
   the variants that tile best, average colours, the props' sizes and kinds). Then the game's import:
   godot --headless --import."""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_act2_terrain as act2  # noqa: E402  (save_tile, seam_score, the folders)
import import_act2_terrain as imp2  # noqa: E402  (even_light, key_out)

ROOT = act2.ROOT
TER = act2.TER
PROPS_DIR = act2.PROPS_DIR
SRC = os.path.join(ROOT, "art", "redraws", "act3_terrain")
DATA = os.path.join(ROOT, "scripts", "terrain_act3.gd")

# ground set -> [variants, how much its colours are calmed (0 = as painted), brightness, (blur px: softens a busy
# picture so units read on it), (a colour and how far toward it: the mangrove's water made cooler so it reads as water)]
GROUND = {
    "sav_grass": [6, 0.30, 0.92], "sav_earth": [6, 0.45, 0.84], "sav_rock": [6, 0.15, 0.95],
    "mon_grass": [6, 0.30, 0.90], "mon_earth": [6, 0.30, 0.86], "mon_paddy": [6, 0.15, 0.95],
    "mgv_mud": [6, 0.25, 0.98, 0.8], "mgv_sand": [6, 0.20, 0.95, 0.7], "mgv_water": [6, 0.0, 0.85, 0.0, (52, 88, 92), 0.35],
    "polar_snow": [6, 0.0, 0.94], "polar_ice": [6, 0.45, 0.9], "polar_rock": [6, 0.0, 1.05], "polar_sea": [6, 0.0, 1.0],
}
# the game's set name -> the picture it comes from (the older atlases already have "ice" and "savanna" sets,
# so Act 3's take their own names)
SOURCE = {
    "sav_grass": "savanna", "sav_earth": "savanna_earth", "sav_rock": "savanna_rock", "sav_face": "savanna_face",
    "mon_grass": "monsoon", "mon_earth": "monsoon_earth", "mon_paddy": "paddy", "mon_face": "monsoon_face",
    "mgv_mud": "mangrove", "mgv_sand": "mangrove_sand", "mgv_water": "mangrove_water", "mgv_face": "mangrove_face",
    "polar_snow": "ice", "polar_ice": "ice_blue", "polar_rock": "ice_rock", "polar_sea": "polar_water",
    "polar_face": "ice_face",
}
EDGES = ["sav", "mon", "mgv", "polar"]      # each gets <name>_face_0/1

# prop name -> [solid cells, kind for the map editor's palette, height px in the game]
PROPS = {
    "acacia": [1, "trees", 54], "baobab": [1, "trees", 90], "termite_mound": [1, "rocks", 38],
    "savanna_grass": [0, "plants", 24], "savanna_boulder": [1, "rocks", 28],
    "coconut_palm": [1, "trees", 84], "banyan": [1, "trees", 62], "banana_plant": [0, "plants", 32],
    "mangrove_tree": [1, "trees", 78], "nipa_palm": [0, "plants", 34], "mangrove_roots": [0, "plants", 18],
    "driftwood": [0, "plants", 14],
    "ice_spire": [1, "rocks", 42], "ice_boulder": [1, "rocks", 28], "snow_drift": [0, "plants", 13],
}

CUTS = imp2.CUTS


def load(name):
    p = os.path.join(SRC, SOURCE.get(name, name) + ".png")
    return Image.open(p) if os.path.exists(p) else None


def calm(a, k, bright):
    """Less saturation (k: share taken toward the grey of each pixel) and a brightness factor:
    ChatGPT's grounds come out loud next to the game's other sets."""
    grey = a.mean(-1, keepdims=True)
    return (a * (1 - k) + grey * k) * bright


def ground(set_name, n, k, bright, blur=0.0, tint=None, share=0.0):
    im = load(set_name)
    if im is None:
        return False
    im = im.convert("RGB")
    side = min(im.size)
    im = im.crop(((im.width - side) // 2, (im.height - side) // 2,
                  (im.width - side) // 2 + side, (im.height - side) // 2 + side))
    a = np.asarray(im.resize((128, 128), Image.LANCZOS), dtype=float)
    a = calm(imp2.even_light(a), k, bright)
    if tint is not None:
        a = a * (1 - share) + np.array(tint, dtype=float) * share
    if blur > 0:
        from PIL import ImageFilter
        # (the picture wraps: blurred as a 3 x 3 tiling so its edges stay seamless)
        big = Image.fromarray(np.clip(np.tile(a, (3, 3, 1)), 0, 255).astype(np.uint8))
        a = np.asarray(big.filter(ImageFilter.GaussianBlur(blur)), dtype=float)[128:256, 128:256]
    for v in range(n):
        x, y = CUTS[v % len(CUTS)]
        t = np.roll(np.roll(a, -y, 0), -x, 1)[:64, :64]
        act2.save_tile(t, "%s_%d" % (set_name, v))
    return True


def strip(name):
    im = load(name + "_face")
    if im is None:
        return False
    # the ChatGPT strip is 2:1; the game's face is a 64 x 32 strip cut in two
    a = np.asarray(im.convert("RGB").resize((64, 32), Image.LANCZOS), dtype=float)
    a = calm(a, 0.12, 0.95)
    for v in range(2):
        act2.save_tile(a[:, v * 32:(v + 1) * 32], "%s_face_%d" % (name, v))
    return True


def key_out(im):
    """The backdrop out (imp2.key_out floods it in from the border), then the pockets of backdrop
    shut inside a crown or between branches (the acacia's, the baobab's): close to the backdrop's
    grey and big enough not to be a highlight."""
    from scipy import ndimage
    border = np.asarray(im.convert("RGB"))
    border = np.concatenate([border[0], border[-1], border[:, 0], border[:, -1]]).astype(float)
    bg = np.median(border, 0)
    out = np.asarray(imp2.key_out(im)).copy()
    dist = np.sqrt(((out[:, :, :3].astype(float) - bg) ** 2).sum(-1))
    lab, n = ndimage.label((dist < 22) & (out[:, :, 3] > 0))
    if n:
        sizes = ndimage.sum(np.ones_like(dist), lab, range(1, n + 1))
        big = [i + 1 for i, a in enumerate(sizes) if a >= 60]
        out[np.isin(lab, big), 3] = 0
    return Image.fromarray(out, "RGBA")


def prop(name, th):
    im = load(name)
    if im is None:
        return False
    im = key_out(im)
    box = im.getbbox()
    if box:
        im = im.crop(box)
    tw = max(4, round(im.width * th / im.height))
    # shrink in two steps (a cleaner small picture than one big jump)
    mid = im.resize((tw * 4, th * 4), Image.LANCZOS)
    im = mid.resize((tw, th), Image.LANCZOS)
    a = np.asarray(im).copy()
    a[:, :, 3] = np.where(a[:, :, 3] > 110, 255, 0)      # crisp edges like the painted props
    Image.fromarray(a, "RGBA").save(os.path.join(PROPS_DIR, name + ".png"))
    return True


def write_data():
    sets = {s: v[0] for s, v in GROUND.items()}
    for e in EDGES:
        sets[e + "_face"] = 2
    counts, good, cols = {}, {}, {}
    for s in sets:
        have = []
        k = 0
        while os.path.exists(os.path.join(TER, "%s_%d.png" % (s, k))):
            have.append(k)
            k += 1
        if not have:
            continue
        counts[s] = len(have)
        if s.endswith("_face"):
            good[s] = have
        else:
            good[s] = sorted(have, key=lambda v: act2.seam_score(os.path.join(TER, "%s_%d.png" % (s, v))))
            arr = np.concatenate([np.asarray(Image.open(os.path.join(TER, "%s_%d.png" % (s, v))).convert("RGB"),
                                             dtype=float).reshape(-1, 3) for v in have])
            cols[s] = arr.mean(0) / 255.0
    props = {}
    for name, (solid, kind, _h) in PROPS.items():
        p = os.path.join(PROPS_DIR, name + ".png")
        if os.path.exists(p):
            w, h = Image.open(p).size
            props[name] = (w, h, solid, kind)
    with open(DATA, "w") as f:
        f.write("class_name TerrainAct3\n")
        f.write("## Act 3's ground looks (SAVANNA, MONSOON, MANGROVE, ICE): written by\n")
        f.write("## tools/import_act3_terrain.py from the owner's pictures (docs/act3_terrain_art.md).\n")
        f.write("## Read beside TerrainData / TerrainData2 / TerrainAct2 / PropData.\n\n")
        f.write("## Ground sets and how many variants each has (the plain grounds are 64 x 64, laid\n## over 2 x 2 cells; faces 32 x 32).\nconst COUNTS := {\n")
        for s, n in counts.items():
            f.write('\t"%s": %d,\n' % (s, n))
        f.write("}\n\n## The variants that tile best, best first.\nconst GOOD := {\n")
        for s, g in good.items():
            f.write('\t"%s": [%s],\n' % (s, ", ".join(str(v) for v in g)))
        f.write("}\n\n## Average colour of each ground set (minimap, lobby preview).\nconst COLOURS := {\n")
        for s, c in cols.items():
            f.write('\t"%s": Color(%.3f, %.3f, %.3f),\n' % (s, c[0], c[1], c[2]))
        f.write("}\n\n## The decorations: [width px, height px, cells their foot blocks (0 = walked through)].\nconst PROPS := {\n")
        for name, (w, h, solid, kind) in props.items():
            f.write('\t"%s": [%d, %d, %d],\n' % (name, w, h, solid))
        f.write("}\n\n## The map editor's palette group of each decoration.\nconst KIND := {\n")
        for name, (w, h, solid, kind) in props.items():
            f.write('\t"%s": "%s",\n' % (name, kind))
        f.write("}\n\n\n## A ground set of this file is laid over 2 x 2 cells (its plain grounds, not faces).\n")
        f.write("static func is_macro(set_name: String) -> bool:\n")
        f.write('\treturn COUNTS.has(set_name) and not set_name.ends_with("_face")\n')


def contact_sheet(path):
    rows = []
    for s, v in GROUND.items():
        rows.append([os.path.join(TER, "%s_%d.png" % (s, k)) for k in range(v[0])])
    rows.append([os.path.join(TER, "%s_face_%d.png" % (e, k)) for e in EDGES for k in range(2)])
    cell = 96
    sheet = Image.new("RGB", (cell * 8 + 10, cell * (len(rows) + 3)), (24, 24, 30))
    for r, row in enumerate(rows):
        for c, p in enumerate(row):
            im = Image.open(p).convert("RGB").resize((cell - 4, cell - 4), Image.NEAREST)
            sheet.paste(im, (c * cell, r * cell))
    x, y = 4, len(rows) * cell + 4
    for name in PROPS:
        im = Image.open(os.path.join(PROPS_DIR, name + ".png")).convert("RGBA")
        im = im.resize((im.width * 2, im.height * 2), Image.NEAREST)
        if x + im.width > sheet.width:
            x, y = 4, y + 184
        bg = Image.new("RGBA", im.size, (90, 96, 80, 255))
        bg.alpha_composite(im)
        sheet.paste(bg, (x, y))
        x += im.width + 6
    sheet.save(path)


def main():
    wanted = list(GROUND) + [e + "_face" for e in EDGES] + list(PROPS)
    if "--check" in sys.argv:
        for w in wanted:
            print(("HAVE   " if load(w) is not None else "absent ") + w)
        return
    done = []
    for s, v in GROUND.items():
        if ground(s, *v):
            done.append(s)
    for e in EDGES:
        if strip(e):
            done.append(e + "_face")
    for p, (_s, _k, h) in PROPS.items():
        if prop(p, h):
            done.append(p)
    write_data()
    if "--sheet" in sys.argv:
        contact_sheet(sys.argv[sys.argv.index("--sheet") + 1])
    print("imported %d of %d pictures: %s" % (len(done), len(wanted), ", ".join(done) or "none"))
    print("(then run the game's import: godot --headless --import)")


if __name__ == "__main__":
    main()
