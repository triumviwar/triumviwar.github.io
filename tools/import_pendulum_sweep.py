"""The Pendulum's LOW SWEEP, painted by ChatGPT one view at a time (0.38.366; art/redraws/pendulum_attack_r_<view>_chatgpt.png:
one row of 6 frames on navy: ready, swung back, sweeping down, the blade low across at knee height, follow-through, ready),
replacing the code-built sweeps of tools/import_tier3.py (the arm barely moved).
attack_r_<view> = the painted row. attack_l_<view>: the S and N views mirror it (the other arm); the side views (SE, E, NE)
use the same row, the near arm swinging (the far arm's sweep was the code one).
Per view: cut the 6 frames (import_clock_soldier.keyed_cells), one scale (the first, ready frame as tall as the game's
idle_<view>) and one shift for the row (that frame's feet on the idle's feet line and its head over the idle's head), so
the swing moves out from where it stands; the team reds snapped (cw_palette.snap_team). Run it AFTER tools/import_tier3.py.
  python3 tools/import_pendulum_sweep.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cw_palette
import import_clock_soldier as ics

SRC = 'art/redraws/pendulum_attack_r_%s_chatgpt.png'
DST = 'assets/units/pendulum/'
CW, CH = 130, 91
VIEWS = ['s', 'se', 'e', 'ne', 'n']


def head_x(o):
    al = o[..., 3] > 0
    ys = np.nonzero(al.any(1))[0]
    y1 = int(ys.min() + (ys.max() - ys.min()) * 0.12)
    xs = np.nonzero(al[:y1 + 1].any(0))[0]
    return (xs.min() + xs.max()) * 0.5


def one(v):
    a = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))
    f0 = a[:, :CW]
    h, feet, hx = ics.fig_h(f0), ics.bottom(f0), head_x(f0)
    cells = ics.keyed_cells(SRC % v, 6, 1)
    fl = [cells[(0, c)] for c in range(6)]
    assert all((o[..., 3] > 0).any() for o in fl), 'sweep %s: an empty frame' % v
    k = h / ics.fig_h(fl[0])
    s0 = ics.shrink(fl[0], k)
    dx, dy = int(round(hx - head_x(s0))), int(round(feet - ics.bottom(s0)))
    strip = np.zeros((CH, CW * 6, 4), np.uint8)
    for i, o in enumerate(fl):
        s = ics.shrink(o, k)
        ys, xs = np.nonzero(s[..., 3] > 0)
        ty, tx = ys + dy, xs + dx
        ok = (ty >= 0) & (ty < CH) & (tx >= 0) & (tx < CW)
        if not ok.all():
            print('sweep %s frame %d: %d px off the cell' % (v, i, (~ok).sum()))
        cell = np.zeros((CH, CW, 4), np.uint8)
        cell[ty[ok], tx[ok]] = s[ys[ok], xs[ok]]
        strip[:, i * CW:(i + 1) * CW] = cw_palette.snap_team(cell)
    Image.fromarray(strip, 'RGBA').save(DST + 'attack_r_%s.png' % v)
    if v in ('s', 'n'):     # (the other arm: the row mirrored, frame by frame)
        mir = np.concatenate([strip[:, i * CW:(i + 1) * CW][:, ::-1] for i in range(6)], axis=1)
        Image.fromarray(mir, 'RGBA').save(DST + 'attack_l_%s.png' % v)
    else:
        Image.fromarray(strip, 'RGBA').save(DST + 'attack_l_%s.png' % v)
    print('sweep %s: x%.3f, height %.0f' % (v, k, h))


if __name__ == '__main__':
    for v in sys.argv[1:] or VIEWS:
        one(v)
