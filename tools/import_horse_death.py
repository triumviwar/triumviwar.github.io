"""The riderless horse's DEATH painted by ChatGPT one view at a time (0.38.388; art/redraws/horse_death_<view>_chatgpt.png:
one row of 5 on navy: hit, head thrown back, still standing; front legs buckling; on its knees; rolling onto its side;
lying still). Before, every frame of the old death was already lying down (docs/art_redraw_queue.md item 28).
Per view: the 5 figures split at the empty columns (tools/import_missionary_walk.figures), one scale for the row (frame 1,
still standing, as tall as the game's idle_<view>), each frame's middle on the idle's middle and its lowest pixel on the
idle's feet line; team reds snapped. Writes assets/units/horse/death_<view>.png (5 frames) and the counts.
Run AFTER tools/import_horse_units.py, then python3 tools/import_horse_coats.py --only horse.
  python3 tools/import_horse_death.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import import_missionary_walk as M  # noqa: E402
from import_art import snap_team  # noqa: E402
from import_cannon2 import clean, shrink  # noqa: E402
from redraw_lib import write_counts  # noqa: E402

SRC = 'art/redraws/horse_death_%s_chatgpt.png'
DST = 'assets/units/horse/'
CW, CH, N = 98, 70, 5
VIEWS = ['s', 'se', 'e', 'ne', 'n']


def mid(o):
    xs = np.nonzero((o[..., 3] > 0).any(0))[0]
    return (xs.min() + xs.max() + 1) * 0.5


def one(v, counts):
    idle = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))[:, :CW]
    M.N = N
    fl = M.figures(SRC % v)
    k = M.fig_h(idle) / float(M.fig_h(fl[0]))
    feet, mx = M.bottom(idle), mid(idle)
    cells = []
    for i, o in enumerate(fl):
        s = clean(shrink(o, k))
        ys, xs = np.nonzero(s[..., 3] > 0)
        dx, dy = int(round(mx - mid(s))), int(feet - (ys.max() + 1))
        yy, xx = ys + dy, xs + dx
        ok = (yy >= 0) & (yy < CH) & (xx >= 0) & (xx < CW)
        if not ok.all():
            print('death %s frame %d: %d px off the cell' % (v, i, (~ok).sum()))
        c = np.zeros((CH, CW, 4), np.uint8)
        c[yy[ok], xx[ok]] = s[ys[ok], xs[ok]]
        snap_team(c)
        cells.append(c)
    Image.fromarray(np.concatenate(cells, 1), 'RGBA').save(DST + 'death_%s.png' % v)
    counts['death_%s' % v] = N
    print('death %s: x%.3f' % (v, k))


if __name__ == '__main__':
    counts = {}
    for v in sys.argv[1:] or [v for v in VIEWS if os.path.exists(SRC % v)]:
        one(v, counts)
    write_counts('horse', counts)
