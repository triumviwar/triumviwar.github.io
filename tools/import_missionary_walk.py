"""The Missionary's WALK painted by ChatGPT one view at a time (0.38.376; art/redraws/missionary_walk_<view>_chatgpt.png:
one row of 6 on navy, the cassock swinging, the shoes showing under the hem in turn, the satchel bouncing), replacing
the code-built legs of tools/import_gait_missionary.py (which is retired from tools/rebuild_art.sh for the walk).
Per view: the 6 figures split at the empty columns, keyed off the navy; one scale for the row (its median height = the
game's idle_<view> height, hat to shoes), each frame's middle (the hat's columns) over the idle's and one feet line for
the row (the median bottom on the idle's feet), so a step's small bob stays; the team reds snapped (import_art.snap_team).
Writes assets/units/missionary/walk_<view>.png (6 frames, cell 48 x 40) and the counts in scripts/art_data.gd.
  python3 tools/import_missionary_walk.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from import_art import snap_team  # noqa: E402
from import_cannon2 import clean, shrink  # noqa: E402
from redraw_lib import write_counts  # noqa: E402

SRC = 'art/redraws/missionary_walk_%s_chatgpt.png'
DST = 'assets/units/missionary/'
NAVY = np.array([0, 22, 48])
TOL = 46
CW, CH = 48, 40
N = 6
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
    return np.nonzero((o[..., 3] > 0).any(1))[0].max() + 1


def hat_x(o):
    """The middle of his hat: the columns of the top 15% of the figure."""
    al = o[..., 3] > 0
    ys = np.nonzero(al.any(1))[0]
    y1 = int(ys.min() + (ys.max() - ys.min()) * 0.15) + 1
    xs = np.nonzero(al[ys.min():y1].any(0))[0]
    return (xs.min() + xs.max() + 1) * 0.5


def one(v, counts):
    idle = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))[:, :CW]
    h, feet, hx = fig_h(idle), bottom(idle), hat_x(idle)
    fl = figures(SRC % v)
    k = h / float(np.median([fig_h(o) for o in fl]))
    sh = [clean(shrink(o, k)) for o in fl]
    dy = int(round(feet - np.median([bottom(s) for s in sh])))
    strip = np.zeros((CH, CW * N, 4), np.uint8)
    for i, s in enumerate(sh):
        dx = int(round(hx - hat_x(s)))
        ys, xs = np.nonzero(s[..., 3] > 0)
        yy, xx = ys + dy, xs + dx
        ok = (yy >= 0) & (yy < CH) & (xx >= 0) & (xx < CW)
        if not ok.all():
            print('walk %s frame %d: %d px off the cell' % (v, i, (~ok).sum()))
        cell = np.zeros((CH, CW, 4), np.uint8)
        cell[yy[ok], xx[ok]] = s[ys[ok], xs[ok]]
        snap_team(cell)
        strip[:, i * CW:(i + 1) * CW] = cell
    Image.fromarray(strip, 'RGBA').save(DST + 'walk_%s.png' % v)
    counts['walk_%s' % v] = N
    print('walk %s: x%.3f, height %d' % (v, k, h))


if __name__ == '__main__':
    counts = {}
    for v in sys.argv[1:] or [v for v in VIEWS if os.path.exists(SRC % v)]:
        one(v, counts)
    write_counts('missionary', counts)
