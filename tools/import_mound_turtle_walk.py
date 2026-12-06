"""The Mound Turtle's walk toward the viewer (S), away up-right (NE) and away (N), painted again by ChatGPT as PNGs
(0.38.389; art/redraws/mound_turtle_walk_<view>_png_chatgpt.png: one row of 6 on navy). Before, these three came from
JPEG screenshots (soft) and N was squashed to 78% in code (docs/art_redraw_queue.md item 37).
Per view: the 6 figures split at the empty columns (tools/import_missionary_walk.figures), one scale for the row (its
median height = the median height of the strip it replaces, so the creature keeps its size), each frame's middle on the
old strip's middle and its lowest pixel on the old strip's feet line; team reds snapped. Run AFTER
tools/import_brood_new.py (which still writes the old strips), before fix_brood.py.
  python3 tools/import_mound_turtle_walk.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import import_missionary_walk as M  # noqa: E402
from import_art import snap_team  # noqa: E402
from import_cannon2 import clean, shrink  # noqa: E402

SRC = 'art/redraws/mound_turtle_walk_%s_png_chatgpt.png'
DST = 'assets/units/mound_turtle/'
CW, CH, N = 94, 65, 6


def mid(o):
    xs = np.nonzero((o[..., 3] > 0).any(0))[0]
    return (xs.min() + xs.max() + 1) * 0.5


def one(v, href=None):
    old = np.array(Image.open(DST + 'walk_%s.png' % v).convert('RGBA'))
    of = [old[:, i * CW:(i + 1) * CW] for i in range(old.shape[1] // CW)]
    h = float(np.median([M.fig_h(f) for f in of])) if href is None else float(href)
    feet = int(np.median([M.bottom(f) for f in of]))
    mx = float(np.median([mid(f) for f in of]))
    M.N = N
    fl = M.figures(SRC % v)
    k = h / float(np.median([M.fig_h(o) for o in fl]))
    hb = int(np.median([M.bottom(clean(shrink(o, k))) for o in fl]))
    cells = []
    for i, o in enumerate(fl):
        s = clean(shrink(o, k))
        ys, xs = np.nonzero(s[..., 3] > 0)
        dx, dy = int(round(mx - mid(s))), feet - hb
        yy, xx = ys + dy, xs + dx
        ok = (yy >= 0) & (yy < CH) & (xx >= 0) & (xx < CW)
        if not ok.all():
            print('walk %s frame %d: %d px off the cell' % (v, i, (~ok).sum()))
        c = np.zeros((CH, CW, 4), np.uint8)
        c[yy[ok], xx[ok]] = s[ys[ok], xs[ok]]
        snap_team(c)
        cells.append(c)
    Image.fromarray(np.concatenate(cells, 1), 'RGBA').save(DST + 'walk_%s.png' % v)
    print('walk %s: x%.3f' % (v, k))


if __name__ == '__main__':
    for v in sys.argv[1:] or [v for v in ('s', 'ne', 'n') if os.path.exists(SRC % v)]:
        one(v)
