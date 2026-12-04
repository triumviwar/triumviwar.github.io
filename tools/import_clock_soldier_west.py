"""The Clock Soldier's WEST deaths and sword attacks (SW, W, NW), painted by ChatGPT one view at a time (deaths 0.38.357,
attacks 0.38.358; art/redraws/clock_soldier_<anim>_<d>_chatgpt.png: one row of frames on navy, the cap pure red, the body
brass), into assets/units/clock_soldier/<anim>_<d>.png (death 7 frames, attack 6, cell 78 x 66), replacing the
code-built west strips of tools/soldier_guide/west.py (the deaths were 20-30% bigger than the east ones, nothing came loose).
Each row is shrunk by one scale (its first, standing frame as tall as the game's idle_<d>) and shifted by one offset
(that frame's feet on the idle's feet line, its cap over the idle's cap): the fall and the swing move on purpose, so every frame keeps
its place in the row. Then the reds snap to the team keys (cw_palette.snap_team).
  python3 tools/import_clock_soldier_west.py [dirs...]"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cw_palette
import import_clock_soldier as ics
import import_clock_soldier_guard as icg

SRC = 'art/redraws/clock_soldier_%s_%s_chatgpt.png'
FRAMES = {'death': 7, 'attack': 6}
DST = 'assets/units/clock_soldier/'
CW, CH = 78, 66


def one(anim, d):
    n = FRAMES[anim]
    cells = ics.keyed_cells(SRC % (anim, d), n, 1)
    fl = [cells[(0, c)] for c in range(n)]
    assert all((o[..., 3] > 0).any() for o in fl), '%s %s: an empty frame' % (anim, d)
    h, feet, cx = icg.game_ref(d)
    k = h / ics.fig_h(fl[0])
    s0 = ics.shrink(fl[0], k)
    dx, dy = int(round(cx - icg.cap_x(s0))), int(round(feet - ics.bottom(s0)))
    strip = np.zeros((CH, CW * n, 4), np.uint8)
    for i, o in enumerate(fl):
        s = ics.shrink(o, k)
        ys, xs = np.nonzero(s[..., 3] > 0)
        ty, tx = ys + dy, xs + dx
        ok = (ty >= 0) & (ty < CH) & (tx >= 0) & (tx < CW)
        if not ok.all():
            print('%s %s frame %d: %d px off the cell' % (anim, d, i, (~ok).sum()))
        cell = np.zeros((CH, CW, 4), np.uint8)
        cell[ty[ok], tx[ok]] = s[ys[ok], xs[ok]]
        strip[:, i * CW:(i + 1) * CW] = cw_palette.snap_team(cell)
    Image.fromarray(strip, 'RGBA').save(DST + '%s_%s.png' % (anim, d))
    print('%s_%s: x%.3f' % (anim, d, k))


if __name__ == '__main__':
    for anim in ('death', 'attack'):
        for d in sys.argv[1:] or ['sw', 'w', 'nw']:
            one(anim, d)
