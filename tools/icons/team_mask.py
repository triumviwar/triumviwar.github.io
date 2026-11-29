#!/usr/bin/env python3
"""THE ICONS' TEAM COLOUR (job icons-team-colour, docs/icons_team_colour.md).

The unit and building portraits (assets/icons/<kind>.png) are paintings: their "team red" is a shaded red (a Musketeer's
coat, a Raptor's crest), not the sprites' flat key red (#ff0000 / #960000). So the game cannot swap them the way the
team shader swaps a sprite. This tool writes, beside each portrait, a MASK of the pixels that are the team's red:
assets/icons/team_mask/<kind>.png, R = how much of the pixel is team red (0..255, soft at the edges); the game
(scripts/ui/team_icon.gd) paints those pixels in the owner's colour, keeping the painting's light and shade.

Which pixels: a red hue (within ~15 degrees), saturated, not too dark; minus the hand fixes in team_mask_fix.json
(a Raptor's open mouth, blood, fire: reds that are NOT the team's), and icons listed there as "skip" get no mask.

  python3 tools/icons/team_mask.py              write every mask
  python3 tools/icons/team_mask.py --sheet DIR  also contact sheets (original / mask / two team colours)
Rerun after an icon is redrawn. Keep recolour() in step with TeamIcon.recolour (scripts/ui/team_icon.gd).
"""
import colorsys, json, os, sys
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
ICONS = os.path.join(ROOT, "assets", "icons")
OUT = os.path.join(ICONS, "team_mask")
FIX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "team_mask_fix.json")


def kinds() -> list:
    """The portraits: every icon named after a unit or building (team_mask_fix.json "kinds", written from Defs by
    tools/test_icons_team_colour.gd --list)."""
    return json.load(open(FIX))["kinds"]


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def mask_of(rgba: np.ndarray) -> np.ndarray:
    rgb = rgba[..., :3]
    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    # hue distance from red, in degrees (red is the largest channel)
    d = np.maximum(mx - mn, 1e-6)
    hue = np.where(mx == r, ((g - b) / d) * 60.0, 180.0)
    dh = np.abs(hue)
    w = (1 - smooth(8, 11.5, dh)) * smooth(0.74, 0.84, s) * smooth(0.07, 0.15, mx) * (rgba[..., 3] > 0.3)
    return w


def recolour(rgba: np.ndarray, w: np.ndarray, team) -> np.ndarray:
    """The same sum as TeamIcon.recolour: the red's brightness kept, its colour the team's, its paleness (a highlight)
    kept as white."""
    rgb = rgba[..., :3]
    v = rgb.max(axis=2)[..., None]
    mn = rgb.min(axis=2)[..., None]
    s = np.where(v > 0, (v - mn) / np.maximum(v, 1e-6), 0)
    t = np.array(team, dtype=float)
    lift = np.clip(1.0 / max(t.max(), 0.3), 1.0, 1.6)      # (a dark team colour: its key red as bright as the colour)
    out = (t * np.minimum(v * lift, 1.0)) * s + v * (1 - s)
    o = rgba.copy()
    o[..., :3] = rgb * (1 - w[..., None]) + np.clip(out, 0, 1) * w[..., None]
    return o


def apply_fixes(name, w, fix, shape):
    h, wd = shape
    yy, xx = np.mgrid[0:h, 0:wd]
    for z in fix.get("keep", {}).get(name, []):
        # [x, y, w, h] in 64-px icon units: those pixels keep their own red (not the team's)
        k = wd / 64.0
        x0, y0, x1, y1 = z[0] * k, z[1] * k, (z[0] + z[2]) * k, (z[1] + z[3]) * k
        w[(xx >= x0) & (xx < x1) & (yy >= y0) & (yy < y1)] = 0
    return w


def main():
    fix = json.load(open(FIX))
    os.makedirs(OUT, exist_ok=True)
    sheet = sys.argv[sys.argv.index("--sheet") + 1] if "--sheet" in sys.argv else ""
    rows = []
    written = set()
    for name in kinds():
        p = os.path.join(ICONS, name + ".png")
        if not os.path.exists(p):
            continue
        a = np.asarray(Image.open(p).convert("RGBA")).astype(float) / 255
        w = mask_of(a)
        if name in fix.get("skip", []):
            w[:] = 0
        w = apply_fixes(name, w, fix, a.shape[:2])
        n = int((w > 0.5).sum())
        mp = os.path.join(OUT, name + ".png")
        if n >= 4:
            Image.fromarray(np.uint8(np.round(w * 255)), "L").save(mp, optimize=True)
            written.add(name + ".png")
        rows.append((name, a, w))
    for f in os.listdir(OUT):
        if f.endswith(".png") and f not in written:
            os.remove(os.path.join(OUT, f))
            if os.path.exists(os.path.join(OUT, f + ".import")):
                os.remove(os.path.join(OUT, f + ".import"))
    print("masks:", len(written), "of", len(rows), "portraits")
    if sheet:
        os.makedirs(sheet, exist_ok=True)
        make_sheets(rows, sheet)


TEAMS = {"blue": (0x3a / 255, 0x78 / 255, 0xe8 / 255), "green": (0x3f / 255, 0xae / 255, 0x4a / 255),
         "purple": (0x9a / 255, 0x4f / 255, 0xd6 / 255)}


def make_sheets(rows, out, per=24, cell=96):
    from PIL import ImageDraw
    cols = ["original", "mask", "blue", "green"]
    for si in range(0, len(rows), per):
        part = rows[si:si + per]
        W = Image.new("RGBA", (cell * len(cols) * 2 + 8, (cell + 14) * ((len(part) + 1) // 2) + 4), (40, 36, 30, 255))
        dr = ImageDraw.Draw(W)
        for i, (name, a, w) in enumerate(part):
            ox = (i % 2) * (cell * len(cols) + 8)
            oy = (i // 2) * (cell + 14)
            ims = [a, None, recolour(a, w, TEAMS["blue"]), recolour(a, w, TEAMS["green"])]
            for j, im in enumerate(ims):
                if im is None:
                    m = np.zeros(a.shape, float)
                    m[..., 0] = w
                    m[..., 1] = a[..., :3].mean(axis=2) * 0.35
                    m[..., 2] = m[..., 1]
                    m[..., 3] = 1
                    im = m
                pic = Image.fromarray(np.uint8(np.clip(im, 0, 1) * 255), "RGBA").resize((cell, cell), Image.NEAREST)
                W.alpha_composite(pic, (ox + j * cell, oy + 12))
            dr.text((ox + 2, oy), name, fill=(240, 230, 200, 255))
        W.convert("RGB").save(os.path.join(out, "masks_%02d.jpg" % (si // per + 1)), quality=88)


if __name__ == "__main__":
    main()
