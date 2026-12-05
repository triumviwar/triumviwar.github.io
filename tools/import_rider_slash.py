"""The Horseman's SABRE BLOW AT THE GALLOP, painted by ChatGPT (0.38.371; art/redraws/<unit>_slash_<view>_chatgpt.png: one
row of 8 on navy: the horse galloping as in its walk strip while the rider raises the sabre, cuts down and across in
front of the horse, follows through and brings it back up). Written as assets/units/<unit>/slash_<view>.png (8 frames);
Unit._anim_name plays it when he strikes in passing (scripts/ride_by.gd, ride_n), in place of the code sabre arc
(RideBy.Slash draws no arc for a rider whose strip exists).

The strip is taller than the unit's cell (TOP px more on top, for the raised sabre: Unit._set_anim keeps the feet where
they were for a taller strip), the cell's width otherwise.
Per view: the 8 figures cut at the empty columns (dilated, so a sabre drawn apart joins its rider), keyed off the navy,
one scale for the row (frames 5-7, the sabre low, as tall as the walk strip, hat to hooves), each frame's horse (the lower 55% of the
figure) centred where the walk's first frame has it, and the row's median bottom on the walk's feet line; specks
cleaned, the coat reds snapped to the team keys (tools/import_cannon2.py).
Then run tools/import_horse_coats.py (the horse's coat masks for the new strips).
  python3 tools/import_rider_slash.py [unit] [views...]      (unit: horseman, the default)"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from import_cannon2 import clean, shrink, snap_team  # noqa: E402

SRC = 'art/redraws/%s_slash_%s_chatgpt.png'
NAVY = np.array([0, 22, 48])
TOL = 46
CW, CH = 98, 70
TOP = 24
N = 8
VIEWS = ['s', 'se', 'e', 'ne', 'n']


def figures(path):
    rgb = np.array(Image.open(path).convert('RGB')).astype(int)
    fg = np.abs(rgb - NAVY).sum(2) >= TOL
    fg = ndimage.binary_opening(fg) | (fg & ndimage.binary_dilation(ndimage.binary_opening(fg), iterations=2))
    col = ndimage.binary_dilation(fg, iterations=4).sum(0) > 0
    gaps, x = [], 0
    while x < len(col):
        if not col[x]:
            x0 = x
            while x < len(col) and not col[x]:
                x += 1
            if x0 > 0 and x < len(col):
                gaps.append((x - x0, (x0 + x) // 2))
        x += 1
    cuts = sorted(c for _, c in sorted(gaps, reverse=True)[:N - 1])
    assert len(cuts) == N - 1, '%s: %d gaps' % (path, len(cuts))
    out = []
    for x0, x1 in zip([0] + cuts, cuts + [rgb.shape[1]]):
        ys, xs = np.nonzero(fg[:, x0:x1])
        sl = (slice(ys.min(), ys.max() + 1), slice(x0 + xs.min(), x0 + xs.max() + 1))
        o = np.zeros((sl[0].stop - sl[0].start, sl[1].stop - sl[1].start, 4), np.uint8)
        o[..., :3] = rgb[sl]
        o[..., 3] = fg[sl] * 255
        o[o[..., 3] == 0] = 0
        out.append(o)
    return out


def fig_h(o):
    ys = np.nonzero((o[..., 3] > 0).any(1))[0]
    return ys.max() + 1 - ys.min()


def bottom(o):
    ys = np.nonzero((o[..., 3] > 0).any(1))[0]
    return ys.max() + 1


def horse_w(o):
    """The width of the horse: the figure's lower 40% (the sabre is up high or out front, not down there)."""
    al = o[..., 3] > 0
    ys = np.nonzero(al.any(1))[0]
    y0 = int(ys.max() - (ys.max() - ys.min()) * 0.4)
    xs = np.nonzero(al[y0:].any(0))[0]
    return xs.max() + 1 - xs.min()


def horse_x(o):
    """The middle of the horse: the figure's lower 55%."""
    al = o[..., 3] > 0
    ys = np.nonzero(al.any(1))[0]
    y0 = int(ys.max() - (ys.max() - ys.min()) * 0.55)
    xs = np.nonzero(al[y0:].any(0))[0]
    return (xs.min() + xs.max() + 1) * 0.5


def one(unit, v):
    walk = np.array(Image.open('assets/units/%s/walk_%s.png' % (unit, v)).convert('RGBA'))
    wf = [walk[:, i * CW:(i + 1) * CW] for i in range(walk.shape[1] // CW)]
    feet = float(np.median([bottom(f) for f in wf])) + TOP
    hx = horse_x(wf[0])
    fl = figures(SRC % (unit, v))
    k = float(np.median([fig_h(f) for f in wf])) / float(np.median([fig_h(o) for o in fl[4:7]]))     # (frames 5-7: the sabre low)
    sh = [shrink(o, k) for o in fl]
    dy = int(round(feet - np.median([bottom(s) for s in sh])))
    ch = CH + TOP
    strip = np.zeros((ch, CW * N, 4), np.uint8)
    for i, s in enumerate(sh):
        dx = int(round(hx - horse_x(s)))
        ys, xs = np.nonzero(s[..., 3] > 0)
        yy, xx = ys + dy, xs + dx
        ok = (yy >= 0) & (yy < ch) & (xx >= 0) & (xx < CW)
        if not ok.all():
            print('%s slash %s frame %d: %d px off the cell' % (unit, v, i, (~ok).sum()))
        cell = np.zeros((ch, CW, 4), np.uint8)
        cell[yy[ok], xx[ok]] = s[ys[ok], xs[ok]]
        strip[:, i * CW:(i + 1) * CW] = snap_team(clean(cell))
    Image.fromarray(strip, 'RGBA').save('assets/units/%s/slash_%s.png' % (unit, v))
    print('%s slash %s: x%.3f' % (unit, v, k))


if __name__ == '__main__':
    args = sys.argv[1:]
    unit = args.pop(0) if args and args[0] in ('horseman', 'cuirassier') else 'horseman'
    for v in args or [v for v in VIEWS if os.path.exists(SRC % (unit, v))]:
        one(unit, v)
