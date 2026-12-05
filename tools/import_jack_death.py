"""The Jack's (Springer's) DEATH painted by ChatGPT one view at a time (0.38.379; art/redraws/jack_death_<view>_chatgpt.png:
one row of 7 frames on navy: hit with sparks, the spring buckling, the body tipping off, falling with an arm coming
loose, crashing with gears and screws flying, lying broken by the bent spring, a wisp of smoke). Replaces the death
of tools/import_springer.py, whose arm turned back into the OLD CLAW from frame 3 (Clockwork audit finding 1).
Per view: the 7 cells (import_clock_soldier.keyed_cells, which keeps each cell's own coordinates), the Springer's
palette (cw_palette.recolour 'springer'), one scale (frame 1 as tall as the game's idle_<view>) and ONE offset for the
whole row (frame 1's foot plate on the idle's), so the wreck falls and lies where it was painted; team reds snapped.
Run it AFTER tools/import_springer.py.
  python3 tools/import_jack_death.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cw_palette
import import_clock_soldier as ics
from import_jack_jump import plate_x, CW, CH, DST, VIEWS

SRC = 'art/redraws/jack_death_%s_chatgpt.png'
N = 7


def one(v):
    a = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))[:, :CW]
    h, feet, px = ics.fig_h(a), ics.bottom(a), plate_x(a)
    cells = ics.keyed_cells(SRC % v, N, 1)
    fl = [cells[(0, c)] for c in range(N)]
    k = h / ics.fig_h(fl[0])
    sh = [ics.shrink(cw_palette.recolour(o, 'springer'), k) for o in fl]
    dx, dy = int(round(px - plate_x(sh[0]))), int(round(feet - ics.bottom(sh[0])))
    strip = np.zeros((CH, CW * N, 4), np.uint8)
    for i, s in enumerate(sh):
        ys, xs = np.nonzero(s[..., 3] > 0)
        ddy = dy + max(0, int(round(feet - (ys.max() + 1 + dy))) * 0)   # (one offset for all)
        ty, tx = ys + ddy, xs + dx
        if ty.max() >= CH:     # (a piece painted lower than the plate: lift the frame onto the ground)
            ty = ty - (ty.max() - (CH - 1))
        ok = (ty >= 0) & (ty < CH) & (tx >= 0) & (tx < CW)
        if not ok.all():
            print('death %s frame %d: %d px off the cell' % (v, i, (~ok).sum()))
        cell = np.zeros((CH, CW, 4), np.uint8)
        cell[ty[ok], tx[ok]] = s[ys[ok], xs[ok]]
        strip[:, i * CW:(i + 1) * CW] = cw_palette.snap_team(cell)
    Image.fromarray(strip, 'RGBA').save(DST + 'death_%s.png' % v)
    print('death %s: x%.3f' % (v, k))


if __name__ == '__main__':
    for v in sys.argv[1:] or [v for v in VIEWS if os.path.exists(SRC % v)]:
        one(v)
