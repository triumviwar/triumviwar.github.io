"""The Pendulum's WALK and IDLE, painted by ChatGPT one view at a time (0.38.367; art/redraws/pendulum_walk_<view>_chatgpt.png: one
row of 8 frames on navy, the legs stepping in turn, the body bobbing, the weights swinging), replacing the code-built walk
of tools/import_tier3.py (stiff, the legs barely lifted). The IDLE the same way (0.38.368;
art/redraws/pendulum_idle_<view>_chatgpt.png: 4 frames, the feet planted, the body breathing, the weights swinging),
replacing the code-built sway: --idle.
Per view: cut the 8 frames (import_clock_soldier.keyed_cells), one scale for the row (its median height = the game's
idle_<view> height), the head of every frame over the idle's head (ChatGPT's frames wander sideways in their cells) and one
feet line for the row (the median bottom on the idle's feet), so the bob stays; the team reds snapped (cw_palette.snap_team).
Run it AFTER tools/import_tier3.py.
Run the idle FIRST: the walk (and tools/import_pendulum_sweep.py) take their height, feet and head from idle_<view>.
  python3 tools/import_pendulum_walk.py [--idle] [views...]"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cw_palette
import import_clock_soldier as ics
from import_pendulum_sweep import head_x

SRC = 'art/redraws/pendulum_%s_%s_chatgpt.png'
DST = 'assets/units/pendulum/'
CW, CH = 130, 91
VIEWS = ['s', 'se', 'e', 'ne', 'n']


def one(v, anim='walk'):
    N = 4 if anim == 'idle' else 8
    a = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))
    f0 = a[:, :CW]
    h, feet, hx = ics.fig_h(f0), ics.bottom(f0), head_x(f0)
    cells = ics.keyed_cells(SRC % (anim, v), N, 1)
    fl = [cells[(0, c)] for c in range(N)]
    assert all((o[..., 3] > 0).any() for o in fl), '%s %s: an empty frame' % (anim, v)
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
            print('%s %s frame %d: %d px off the cell' % (anim, v, i, (~ok).sum()))
        cell = np.zeros((CH, CW, 4), np.uint8)
        cell[ty[ok], tx[ok]] = s[ys[ok], xs[ok]]
        strip[:, i * CW:(i + 1) * CW] = cw_palette.snap_team(cell)
    Image.fromarray(strip, 'RGBA').save(DST + '%s_%s.png' % (anim, v))
    print('%s %s: x%.3f, height %.0f' % (anim, v, k, h))


if __name__ == '__main__':
    anim = 'idle' if '--idle' in sys.argv else 'walk'
    for v in [a for a in sys.argv[1:] if a != '--idle'] or VIEWS:
        one(v, anim)
