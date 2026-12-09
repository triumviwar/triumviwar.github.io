"""The Springer's GROUND SHOT with the arm RAISED and pointed at the target (owner, 2026-12-08: "its ground shot keeps the
arms hanging"; ChatGPT sheets 2026-12-09): art/redraws/springer_shoot_{s,se,e,ne,n}_chatgpt.png, 1536 x 1024, light
checker / white background, 2 rows x 6 frames: one row the arm on the viewer's one side raises, fires, lowers; the other row
the other arm. They replace assets/units/springer/attack_r_<dir>.png / attack_l_<dir>.png (6 frames, 108 x 94 cells, the
feet at (54, 83): scripts/cw_art.gd SHEETS "springer"); the west views are the east ones mirrored by the game.

Which row is which arm: the game's "r" / "l" (Defs.SPRINGER_SHOT "tips") are the ROBOT's right and left; each sheet's row is
put on the strip whose arm is on the same side of the screen as the old strip's tip (ROW_ARM below).

Per frame: the background is flood-filled from the sheet's edges (light, unsaturated pixels joined to the border: the white
clock face, ringed by its dark outline, stays), small specks and the stray mouse-pointer arrows are dropped; the anchor is the
foot plate's bottom middle (its lowest 3 rows); the scale makes the row's resting frames (0 and 5) as tall as the Springer's
idle in that view (the old strips' height), so the robot keeps its size; then the Clockwork palette (tools/cw_palette.py:
recolour 'springer' + snap_team, like every other Springer strip), the plate's middle on the anchor column (53.5, the
other strips' place).

The screw still leaves on frame 1 (9 fps, the aim 0.11 s: unchanged); the frames are reordered (ORDER) so that frame is the
sheet's 3rd, where every view has the arm all the way out (on the sheets' 2nd frame some arms are still coming up).
The drill tip on frame 1 (the pixel of the raised arm farthest from the body, game px from the feet) is printed for
Defs.SPRINGER_SHOT "tips".

KEEP: views listed in KEEP_OLD keep their old strips (none today; see docs/art_wagon_springer.md for the judgement).
  python3 tools/import_springer_shoot.py [--sheet OUT.png]   (OUT: a before/after contact sheet)
"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cw_palette
from import_springer import shrink

SRC = 'art/redraws/springer_shoot_%s_chatgpt.png'
DST = 'assets/units/springer/'
DIRS = ['s', 'se', 'e', 'ne', 'n']
CW, CH, AX, AY = 108, 94, 54, 83
PLATE_X = 53.5           # the plate's middle in the other strips (idle, walk, jump)
SHOT_FRAME = 1
# sheet row -> the game's arm, per view (the row whose raised arm is on the old "r" tip's side of the screen is "r")
ROW_ARM = {'s': ['r', 'l'], 'se': ['l', 'r'], 'e': ['r', 'l'], 'ne': ['r', 'l'], 'n': ['r', 'l']}
# the strip's frames from the sheet's: the sheet's 2nd frame (the arm half up) first, so the strip's frame 1 (the shot) is
# the sheet's 3rd, the arm all the way out in every view; the resting frame 0 goes last (it holds until the next shot)
ORDER = [1, 2, 3, 4, 5, 0]
KEEP_OLD = []


def key(rgb):
    """The figure's mask: everything but the light unsaturated background joined to the sheet's border."""
    mx = rgb.max(2)
    mn = rgb.min(2)
    bg = (mn > 200) & (mx - mn < 28)
    lab, n = ndi.label(bg)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    border = np.isin(lab, list(edge))
    fig = ~border
    # a light fringe left round the figure (antialiased checker): drop pixels that are still near-white and touch the border
    fig &= ~(bg & ndi.binary_dilation(border, iterations=2))
    lab, n = ndi.label(fig)
    sizes = ndi.sum(fig, lab, range(1, n + 1))
    keep = np.zeros(n + 1, bool)
    keep[1:] = sizes >= 400
    return keep[lab]


def frames_of(path):
    rgb = np.array(Image.open(path).convert('RGB')).astype(int)
    H, W = rgb.shape[:2]
    m = key(rgb)
    lab, n = ndi.label(m)
    cells = {}
    for i, sl in enumerate(ndi.find_objects(lab)):
        part = lab[sl] == i + 1
        ys, xs = np.nonzero(part)
        cy, cx = ys.mean() + sl[0].start, xs.mean() + sl[1].start
        r, c = min(1, int(cy / (H / 2))), min(5, int(cx / (W / 6)))
        cells.setdefault((r, c), []).append((sl, part))
    out = {}
    for (r, c), parts in cells.items():
        # the biggest piece and what lies close to it (a detached drill tip, the key); far pieces (pointer arrows) go
        parts.sort(key=lambda p: -p[1].sum())
        main = parts[0][0]
        keep = [parts[0]]
        for sl, p in parts[1:]:
            if p.sum() < 600 and (sl[0].start > main[0].stop + 20 or sl[0].stop < main[0].start - 20
                                  or sl[1].start > main[1].stop + 20 or sl[1].stop < main[1].start - 20):
                continue
            keep.append((sl, p))
        y0 = min(sl[0].start for sl, p in keep)
        y1 = max(sl[0].stop for sl, p in keep)
        x0 = min(sl[1].start for sl, p in keep)
        x1 = max(sl[1].stop for sl, p in keep)
        mm = np.zeros((y1 - y0, x1 - x0), bool)
        for sl, p in keep:
            mm[sl[0].start - y0:sl[0].stop - y0, sl[1].start - x0:sl[1].stop - x0] |= p
        o = np.zeros((y1 - y0, x1 - x0, 4), np.uint8)
        o[..., :3] = rgb[y0:y1, x0:x1]
        o[..., 3] = mm * 255
        out[(r, c)] = o
    return out


def plate(o):
    al = o[..., 3] > 0
    rows = np.nonzero(al.any(1))[0]
    b = rows.max()
    xs = np.nonzero(al[b - 2:b + 1].any(0))[0]
    return (xs.min() + xs.max() + 1) * 0.5, float(b + 1)


def old_height(d):
    im = np.array(Image.open(DST + 'idle_%s.png' % d))[:, :CW, 3] > 0
    ys = np.nonzero(im.any(1))[0]
    return ys.max() - ys.min() + 1


def place(o, scale):
    fx, fy = plate(o)
    o = cw_palette.recolour(o, 'springer')
    BW, BH = int(round(CW / scale)), int(round(CH / scale))
    big = Image.new('RGBA', (BW, BH), (0, 0, 0, 0))
    big.paste(Image.fromarray(o, 'RGBA'), (int(round((PLATE_X + 0.5) / scale - fx)), int(round(AY / scale - fy))))
    s = shrink(np.array(big), CW / BW)[:CH, :CW]
    s = cw_palette.snap_team(s)
    cell = np.zeros((CH, CW, 4), np.uint8)
    cell[:s.shape[0], :s.shape[1]] = s
    # the plate exactly on the anchor row and column (rounding of the shrink)
    al = cell[..., 3] > 0
    rows = np.nonzero(al.any(1))[0]
    dy = (AY - 1) - rows.max()
    xs = np.nonzero(al[rows.max() - 2:rows.max() + 1].any(0))[0]
    dx = int(round(PLATE_X - (xs.min() + xs.max()) * 0.5))
    return np.roll(np.roll(cell, dy, 0), dx, 1)


def tip(f1, f0):
    """The raised arm's tip on the fire frame: of the pixels frame 1 has and frame 0 has not, the one farthest from the
    body's middle; game px from the feet."""
    new = (f1[..., 3] > 0) & ~ndi.binary_dilation(f0[..., 3] > 0, iterations=1)
    lab, n = ndi.label(new)
    if n == 0:
        return None
    sz = ndi.sum(new, lab, range(1, n + 1))
    m = lab == int(np.argmax(sz)) + 1
    ys, xs = np.nonzero(m)
    cx, cy = AX, AY - 38
    d = (xs - cx) ** 2 + (ys - cy) ** 2
    i = int(np.argmax(d))
    return int(xs[i]) - AX, int(ys[i]) - AY


def main():
    sheet = sys.argv[sys.argv.index('--sheet') + 1] if '--sheet' in sys.argv else None
    before = {}
    tips = {'r': {}, 'l': {}}
    for d in DIRS:
        for arm in 'rl':
            before[(d, arm)] = np.array(Image.open(DST + 'attack_%s_%s.png' % (arm, d)))
        if d in KEEP_OLD:
            continue
        figs = frames_of(SRC % d)
        hs = []
        for r in range(2):
            for c in (0, 5):
                al = figs[(r, c)][..., 3] > 0
                ys = np.nonzero(al.any(1))[0]
                hs.append(ys.max() - ys.min() + 1)
        scale = old_height(d) / float(np.median(hs))
        for r in range(2):
            arm = ROW_ARM[d][r]
            cells = [place(figs[(r, c)], scale) for c in range(6)]
            strip = [cells[c] for c in ORDER]
            Image.fromarray(np.concatenate(strip, 1), 'RGBA').save(DST + 'attack_%s_%s.png' % (arm, d))
            tips[arm][d] = tip(strip[SHOT_FRAME], cells[0])
        print('%s: scale %.4f (sheet rest height %.0f px)' % (d, scale, np.median(hs)))
    print('tips:', tips)
    if sheet:
        rows = []
        for d in DIRS:
            for arm in 'rl':
                rows.append(before[(d, arm)])
                rows.append(np.array(Image.open(DST + 'attack_%s_%s.png' % (arm, d))))
        W = max(r.shape[1] for r in rows)
        img = Image.new('RGBA', (W, CH * len(rows)), (88, 96, 80, 255))
        for i, r in enumerate(rows):
            img.alpha_composite(Image.fromarray(r, 'RGBA'), (0, i * CH))
        img = img.resize((W * 2, CH * len(rows) * 2), Image.NEAREST)
        img.save(sheet)


if __name__ == '__main__':
    main()
