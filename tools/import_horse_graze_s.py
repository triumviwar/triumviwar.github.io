"""The riderless horse GRAZING seen from the FRONT (graze_s), painted by ChatGPT (0.38.387;
art/redraws/horse_graze_s_chatgpt.png: one row of 3 on navy, the head lowered toward the viewer, nibbling). Before,
graze_s's middle frame showed the horse from BEHIND (docs/art_redraw_queue.md item 28).
The 3 figures split at the empty columns (tools/import_missionary_walk.figures), one scale for the row (the median
figure as wide as the horse in idle_s, the shape this view has), each frame's middle on the idle's middle and its lowest
pixel on the idle's feet line; team reds snapped. Run AFTER tools/import_horse_units.py and scale_horse_graze.py,
then python3 tools/import_horse_coats.py --only horse.
  python3 tools/import_horse_graze_s.py"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import import_missionary_walk as M  # noqa: E402
from import_art import snap_team  # noqa: E402
from import_cannon2 import clean, shrink  # noqa: E402

SRC = 'art/redraws/horse_graze_s_chatgpt.png'
DST = 'assets/units/horse/'
CW, CH, N = 98, 70, 3


def width(o):
    xs = np.nonzero((o[..., 3] > 0).any(0))[0]
    return xs.max() + 1 - xs.min()


def mid(o):
    xs = np.nonzero((o[..., 3] > 0).any(0))[0]
    return (xs.min() + xs.max() + 1) * 0.5


idle = np.array(Image.open(DST + 'idle_s.png').convert('RGBA'))[:, :CW]
M.N = N
fl = M.figures(SRC)
k = width(idle) / float(np.median([width(o) for o in fl]))
feet, mx = M.bottom(idle), mid(idle)
cells = []
for o in fl:
    s = clean(shrink(o, k))
    ys, xs = np.nonzero(s[..., 3] > 0)
    dx, dy = int(round(mx - mid(s))), int(feet - (ys.max() + 1))
    yy, xx = ys + dy, xs + dx
    ok = (yy >= 0) & (yy < CH) & (xx >= 0) & (xx < CW)
    c = np.zeros((CH, CW, 4), np.uint8)
    c[yy[ok], xx[ok]] = s[ys[ok], xs[ok]]
    snap_team(c)
    cells.append(c)
Image.fromarray(np.concatenate(cells, 1), 'RGBA').save(DST + 'graze_s.png')
print('graze s: x%.3f' % k)
