"""The Winder's WIND (and REPAIR: repairing is winding) strips with a painted crank (0.38.359): ChatGPT's answers
art/redraws/winder_crank_<view>_chatgpt.png (one row of 4 frames on navy, views S SE E NE N; the west ones are the east
mirrored by the game) replace the strips tools/import_winder_v2.py builds with a CODE crank drawn on stiff arms.
Per view: key out the navy and cut the 4 frames (import_clock_soldier.keyed_cells), shrink them by one scale so their
median height is the game's idle_<view> height, put each frame's feet on the idle's feet line and the middle of its feet
on the idle's, then snap the reds to the team keys (cw_palette.snap_team). Also walk_wind_<view> (0.38.360) from
art/redraws/winder_walk_wind_<view>_chatgpt.png (walking while winding; replaces tools/winder_guide/walk_wind.py's code
paste of the wind top on the walk legs). Run it AFTER tools/import_winder_v2.py and walk_wind.py.
  python3 tools/import_winder_crank.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cw_palette
import import_clock_soldier as ics

SRC = 'art/redraws/winder_crank_%s_chatgpt.png'
WALK_SRC = 'art/redraws/winder_walk_wind_%s_chatgpt.png'   # (walking while winding, 0.38.360)
DST = 'assets/units/winder/'
CW, CH = 76, 49
VIEWS = ['s', 'se', 'e', 'ne', 'n']


def feet_x(o):
    """x of the middle of the feet: the opaque pixels of the figure's lowest 15%."""
    al = o[..., 3] > 0
    ys = np.nonzero(al.any(1))[0]
    y0 = int(ys.max() - (ys.max() - ys.min()) * 0.15)
    xs = np.nonzero(al[y0:].any(0))[0]
    return (xs.min() + xs.max()) * 0.5


def head_x(o):
    """x of the middle of the head: the opaque pixels of the figure's top 30% (the walk's feet move, the head stays)."""
    al = o[..., 3] > 0
    ys = np.nonzero(al.any(1))[0]
    y1 = int(ys.min() + (ys.max() - ys.min()) * 0.3)
    xs = np.nonzero(al[:y1 + 1].any(0))[0]
    return (xs.min() + xs.max()) * 0.5


def walk(v):
    """walk_wind_<v>: the painted walk while winding; height and head as the game's walk_<v>, feet on its feet line."""
    a = np.array(Image.open(DST + 'walk_%s.png' % v).convert('RGBA'))
    f0 = a[:, :CW]
    h = float(np.median([ics.fig_h(a[:, i * CW:(i + 1) * CW]) for i in range(a.shape[1] // CW)]))
    feet, hx = ics.bottom(f0), head_x(f0)
    cells = ics.keyed_cells(WALK_SRC % v, 4, 1)
    fl = [cells[(0, c)] for c in range(4) if (cells[(0, c)][..., 3] > 0).any()]
    assert len(fl) == 4, 'walk_wind %s: %d frames' % (v, len(fl))
    k = h / float(np.median([ics.fig_h(o) for o in fl]))
    strip = np.zeros((CH, CW * 4, 4), np.uint8)
    for i, o in enumerate(fl):
        s = ics.shrink(o, k)
        dx, dy = int(round(hx - head_x(s))), int(round(feet - ics.bottom(s)))
        ys, xs = np.nonzero(s[..., 3] > 0)
        ty, tx = ys + dy, xs + dx
        ok = (ty >= 0) & (ty < CH) & (tx >= 0) & (tx < CW)
        cell = np.zeros((CH, CW, 4), np.uint8)
        cell[ty[ok], tx[ok]] = s[ys[ok], xs[ok]]
        strip[:, i * CW:(i + 1) * CW] = cw_palette.snap_team(cell)
    Image.fromarray(strip, 'RGBA').save(DST + 'walk_wind_%s.png' % v)
    print('walk_wind %s: x%.3f, height %.0f' % (v, k, h))


def one(v):
    a = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))
    f0 = a[:, :CW]
    h = ics.fig_h(f0)
    feet, fx = ics.bottom(f0), feet_x(f0)
    cells = ics.keyed_cells(SRC % v, 4, 1)
    fl = [cells[(0, c)] for c in range(4) if (cells[(0, c)][..., 3] > 0).any()]
    assert len(fl) == 4, 'crank %s: %d frames' % (v, len(fl))
    k = h / float(np.median([ics.fig_h(o) for o in fl]))
    strip = np.zeros((CH, CW * 4, 4), np.uint8)
    for i, o in enumerate(fl):
        s = ics.shrink(o, k)
        dx, dy = int(round(fx - feet_x(s))), int(round(feet - ics.bottom(s)))
        ys, xs = np.nonzero(s[..., 3] > 0)
        ty, tx = ys + dy, xs + dx
        ok = (ty >= 0) & (ty < CH) & (tx >= 0) & (tx < CW)
        if not ok.all():
            print('crank %s frame %d: %d px off the cell' % (v, i, (~ok).sum()))
        cell = np.zeros((CH, CW, 4), np.uint8)
        cell[ty[ok], tx[ok]] = s[ys[ok], xs[ok]]
        strip[:, i * CW:(i + 1) * CW] = cw_palette.snap_team(cell)
    for anim in ('wind', 'repair'):
        Image.fromarray(strip, 'RGBA').save(DST + '%s_%s.png' % (anim, v))
    print('wind/repair %s: x%.3f, height %.0f' % (v, k, h))


if __name__ == '__main__':
    for v in sys.argv[1:] or VIEWS:
        one(v)
        walk(v)
