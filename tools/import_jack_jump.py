"""The Jack's (Springer's) JUMP, painted by ChatGPT one view at a time (0.38.361; art/redraws/jack_jump_<view>_chatgpt.png:
one row of 8 frames on navy, views S SE E NE N, the west ones mirrored by the game): crouch 1-3, launch 4, in the air
5-6 (the spring stretched out under him), landing 7-8. Replaces the jump that tools/import_springer.py builds from
jack_jump_twin.png (made in code from the idle: it barely moved). Every frame is drawn on its own foot plate; the game
flies the unit along its arc itself.
Per view: cut the 8 frames (import_clock_soldier.keyed_cells), the Springer's palette (cw_palette.recolour 'springer'),
one scale for the row (its first, standing frame as tall as the game's idle_<view>), each frame's foot plate (the
bottom of the figure, the middle of its lowest rows) on the idle's, then the team reds snapped. Run it AFTER
tools/import_springer.py.
  python3 tools/import_jack_jump.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cw_palette
import import_clock_soldier as ics

SRC = 'art/redraws/jack_jump_%s_chatgpt.png'
DST = 'assets/units/springer/'
CW, CH = 108, 94   # (scripts/cw_art.gd: 14 px more on top than import_springer.py makes, for the stretched spring)
VIEWS = ['s', 'se', 'e', 'ne', 'n']


def plate_x(o):
    al = o[..., 3] > 0
    ys = np.nonzero(al.any(1))[0]
    y0 = ys.max() - max(2, int((ys.max() - ys.min()) * 0.06))
    xs = np.nonzero(al[y0:].any(0))[0]
    return (xs.min() + xs.max()) * 0.5


def one(v):
    a = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))
    f0 = a[:, :CW]
    h, feet, px = ics.fig_h(f0), ics.bottom(f0), plate_x(f0)
    cells = ics.keyed_cells(SRC % v, 8, 1)
    fl = [cells[(0, c)] for c in range(8)]
    assert all((o[..., 3] > 0).any() for o in fl), 'jump %s: an empty frame' % v
    k = h / ics.fig_h(fl[0])
    strip = np.zeros((CH, CW * 8, 4), np.uint8)
    for i, o in enumerate(fl):
        s = ics.shrink(cw_palette.recolour(o, 'springer'), k)
        dx, dy = int(round(px - plate_x(s))), int(round(feet - ics.bottom(s)))
        ys, xs = np.nonzero(s[..., 3] > 0)
        ty, tx = ys + dy, xs + dx
        ok = (ty >= 0) & (ty < CH) & (tx >= 0) & (tx < CW)
        if not ok.all():
            print('jump %s frame %d: %d px off the cell' % (v, i, (~ok).sum()))
        cell = np.zeros((CH, CW, 4), np.uint8)
        cell[ty[ok], tx[ok]] = s[ys[ok], xs[ok]]
        strip[:, i * CW:(i + 1) * CW] = cw_palette.snap_team(cell)
    Image.fromarray(strip, 'RGBA').save(DST + 'jump_%s.png' % v)
    print('jump %s: x%.3f, height %.0f' % (v, k, h))


if __name__ == '__main__':
    for v in sys.argv[1:] or VIEWS:
        one(v)
