"""The Pendulum's WALK, painted by ChatGPT one view at a time (0.38.367; art/redraws/pendulum_walk_<view>_chatgpt.png: one
row of 8 frames on navy, the legs stepping in turn, the body bobbing, the weights swinging), replacing the code-built walk
of tools/import_tier3.py (stiff, the legs barely lifted).
Per view: cut the 8 frames (import_clock_soldier.keyed_cells), one scale for the row (its median height = the game's
idle_<view> height), the head of every frame over the idle's head (ChatGPT's frames wander sideways in their cells) and one
feet line for the row (the median bottom on the idle's feet), so the bob stays; the team reds snapped (cw_palette.snap_team).
Run it AFTER tools/import_tier3.py.
  python3 tools/import_pendulum_walk.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cw_palette
import import_clock_soldier as ics
from import_pendulum_sweep import head_x

SRC = 'art/redraws/pendulum_walk_%s_chatgpt.png'
DST = 'assets/units/pendulum/'
CW, CH = 130, 91
N = 8
VIEWS = ['s', 'se', 'e', 'ne', 'n']


def one(v):
    a = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))
    f0 = a[:, :CW]
    h, feet, hx = ics.fig_h(f0), ics.bottom(f0), head_x(f0)
    cells = ics.keyed_cells(SRC % v, N, 1)
    fl = [cells[(0, c)] for c in range(N)]
    assert all((o[..., 3] > 0).any() for o in fl), 'walk %s: an empty frame' % v
    k = h / float(np.median([ics.fig_h(o) for o in fl]))
    sh = [ics.shrink(o, k) for o in fl]
    dy = int(round(feet - np.median([ics.bottom(s) for s in sh])))
    strip = np.zeros((CH, CW * N, 4), np.uint8)
    for i, s in enumerate(sh):
        dx = int(round(hx - head_x(s)))
        ys, xs = np.nonzero(s[..., 3] > 0)
        ty, tx = ys + dy, xs + dx
        ok = (ty >= 0) & (ty < CH) & (tx >= 0) & (tx < CW)
        if not ok.all():
            print('walk %s frame %d: %d px off the cell' % (v, i, (~ok).sum()))
        cell = np.zeros((CH, CW, 4), np.uint8)
        cell[ty[ok], tx[ok]] = s[ys[ok], xs[ok]]
        strip[:, i * CW:(i + 1) * CW] = cw_palette.snap_team(cell)
    Image.fromarray(strip, 'RGBA').save(DST + 'walk_%s.png' % v)
    print('walk %s: x%.3f, height %.0f' % (v, k, h))


if __name__ == '__main__':
    for v in sys.argv[1:] or VIEWS:
        one(v)
