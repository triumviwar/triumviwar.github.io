"""The Netter's WALK in the SE, E, NE and N views, painted by ChatGPT one view at a time (0.38.363;
art/redraws/netter_walk_<view>_chatgpt.png: one row of 8 frames on navy, a scuttling trot on six legs), replacing the
code-built trot of tools/import_tier3.py (the S walk was redrawn in 0.38.135). The idle stays as it is.
Per view: cut the 8 frames (import_clock_soldier.keyed_cells), one scale for the row (its median height as the game's
walk_<view>), each frame's feet on the game walk's feet line and its drum (the middle of its top 40%) over the game's,
then the team reds snapped (cw_palette.snap_team). Run it AFTER tools/import_tier3.py.
  python3 tools/import_netter_walk.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cw_palette
import import_clock_soldier as ics

SRC = 'art/redraws/netter_walk_%s_chatgpt.png'
FIRE_SRC = 'art/redraws/netter_attack_%s_chatgpt.png'   # (the fire, 6 frames, 0.38.364)
DST = 'assets/units/netter/'
CW, CH = 84, 58
VIEWS = ['se', 'e', 'ne', 'n']


def fig_w(o):
    xs = np.nonzero((o[..., 3] > 0).any(0))[0]
    return float(xs.max() - xs.min() + 1)


def top_x(o):
    al = o[..., 3] > 0
    ys = np.nonzero(al.any(1))[0]
    y1 = int(ys.min() + (ys.max() - ys.min()) * 0.4)
    xs = np.nonzero(al[:y1 + 1].any(0))[0]
    return (xs.min() + xs.max()) * 0.5


def one(v, fire=False):
    n = 6 if fire else 8
    a = np.array(Image.open(DST + ('attack_%s.png' if fire else 'walk_%s.png') % v).convert('RGBA'))
    n0 = a.shape[1] // CW
    h = float(np.median([ics.fig_h(a[:, i * CW:(i + 1) * CW]) for i in range(n0)]))
    f0 = a[:, :CW]
    feet, tx0 = ics.bottom(f0), top_x(f0)
    cells = ics.keyed_cells((FIRE_SRC if fire else SRC) % v, n, 1)
    fl = [cells[(0, c)] for c in range(n)]
    assert all((o[..., 3] > 0).any() for o in fl), 'walk %s: an empty frame' % v
    k = h / float(np.median([ics.fig_h(o) for o in fl]))
    if fire:    # (the smoke puff makes some frames taller: the walk answer's scale, carried over by the body's width,
        # and one shift for the row, from its first frame)
        wc = ics.keyed_cells(SRC % v, 8, 1)
        wl = [wc[(0, c)] for c in range(8)]
        wa = np.array(Image.open(DST + 'walk_%s.png' % v).convert('RGBA'))
        hw = float(np.median([ics.fig_h(wa[:, i * CW:(i + 1) * CW]) for i in range(wa.shape[1] // CW)]))
        kw = hw / float(np.median([ics.fig_h(o) for o in wl]))
        k = kw * float(np.median([fig_w(o) for o in wl])) / fig_w(fl[0])
    strip = np.zeros((CH, CW * n, 4), np.uint8)
    s0 = ics.shrink(fl[0], k)
    row = (int(round(tx0 - top_x(s0))), int(round(feet - ics.bottom(s0))))
    for i, o in enumerate(fl):
        s = ics.shrink(o, k)
        dx, dy = row if fire else (int(round(tx0 - top_x(s))), int(round(feet - ics.bottom(s))))
        ys, xs = np.nonzero(s[..., 3] > 0)
        ty, tx = ys + dy, xs + dx
        ok = (ty >= 0) & (ty < CH) & (tx >= 0) & (tx < CW)
        if not ok.all():
            print('walk %s frame %d: %d px off the cell' % (v, i, (~ok).sum()))
        cell = np.zeros((CH, CW, 4), np.uint8)
        cell[ty[ok], tx[ok]] = s[ys[ok], xs[ok]]
        strip[:, i * CW:(i + 1) * CW] = cw_palette.snap_team(cell)
    name = ('attack_%s' if fire else 'walk_%s') % v
    Image.fromarray(strip, 'RGBA').save(DST + name + '.png')
    print('%s: x%.3f, height %.0f' % (name, k, h))


if __name__ == '__main__':
    for v in sys.argv[1:] or VIEWS:
        one(v)
        if os.path.exists(FIRE_SRC % v):
            one(v, True)
