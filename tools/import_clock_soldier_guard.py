"""Import the Clock Soldier's SHIELD FORWARD guard (docs/clock_soldier_shield.md), painted by ChatGPT one view at a time
(art/redraws/clock_soldier_guard_<d>_chatgpt.png: one row of 4 breathing frames on navy RGB 0,22,48, the cap pure red,
the body already brass) into assets/units/clock_soldier/guard_<d>.png (4 frames, the unit's cell 78 x 66, anchor 39, 56:
scripts/cw_art.gd SHEETS), replacing the code-built guard of tools/soldier_guide/shield.py (which still builds guard_walk).

Per view: key out the navy and cut the 4 frames (import_clock_soldier.keyed_cells), shrink them all by one scale so their
median height is the game's idle_<d> height (cap to soles), then put each frame with its FEET on the idle's feet line and
its CAP (the red) over the idle's cap, so the guard stands exactly where the soldier stood; snap the reds to the team keys
(cw_palette.snap_team). Run tools/anim_audit/fix_clockwork.py afterwards (the speck clean-up) like the other strips.
  python3 tools/import_clock_soldier_guard.py [dirs...]"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cw_palette
import import_clock_soldier as ics

SRC = 'art/redraws/clock_soldier_guard_%s_chatgpt.png'
DST = 'assets/units/clock_soldier/'
CW, CH = 78, 66
DIRS = ['s', 'se', 'e', 'ne', 'n', 'sw', 'w', 'nw']


def key_red(c):
    r, g, b = [c[..., i].astype(int) for i in range(3)]
    return (c[..., 3] > 0) & (g < 40) & (b < 40) & (r >= 60)


def game_ref(d):
    """The game idle's first frame: (median height, feet line, cap x)."""
    a = np.array(Image.open(DST + 'idle_%s.png' % d).convert('RGBA'))
    hs = []
    for i in range(a.shape[1] // CW):
        f = a[:, i * CW:(i + 1) * CW]
        ys = np.nonzero((f[..., 3] > 0).any(1))[0]
        hs.append(ys.max() - ys.min() + 1)
    f = a[:, :CW]
    ys = np.nonzero((f[..., 3] > 0).any(1))[0]
    cap = key_red(f)
    return float(np.median(hs)), float(ys.max() + 1), float(np.nonzero(cap)[1].mean())


def cap_x(o):
    r, g, b = [o[..., i].astype(int) for i in range(3)]
    red = (o[..., 3] > 0) & (r >= 150) & (g <= r * 0.3) & (b <= r * 0.35)
    if red.sum() < 4:
        xs = np.nonzero((o[..., 3] > 0).any(0))[0]
        return (xs.min() + xs.max()) * 0.5
    return float(np.nonzero(red)[1].mean())


def one(d):
    cells = ics.keyed_cells(SRC % d, 4, 1)
    fl = [cells[(0, c)] for c in range(4) if (cells[(0, c)][..., 3] > 0).any()]
    assert len(fl) == 4, 'guard %s: %d frames' % (d, len(fl))
    h, feet, cx = game_ref(d)
    k = h / float(np.median([ics.fig_h(o) for o in fl]))
    strip = np.zeros((CH, CW * 4, 4), np.uint8)
    for i, o in enumerate(fl):
        s = ics.shrink(o, k)
        ax, ay = cap_x(s), ics.bottom(s)
        dx, dy = int(round(cx - ax)), int(round(feet - ay))
        cell = np.zeros((CH, CW, 4), np.uint8)
        ys, xs = np.nonzero(s[..., 3] > 0)
        ty, tx = ys + dy, xs + dx
        ok = (ty >= 0) & (ty < CH) & (tx >= 0) & (tx < CW)
        if not ok.all():
            print('guard %s frame %d: %d px off the cell' % (d, i, (~ok).sum()))
        cell[ty[ok], tx[ok]] = s[ys[ok], xs[ok]]
        strip[:, i * CW:(i + 1) * CW] = cw_palette.snap_team(cell)
    Image.fromarray(strip, 'RGBA').save(DST + 'guard_%s.png' % d)
    print('guard %s: x%.3f, height %.0f' % (d, k, h))


if __name__ == '__main__':
    for d in sys.argv[1:] or DIRS:
        one(d)
