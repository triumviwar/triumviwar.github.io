"""The Jack's (Springer's) SHOT UP AT A FLYER painted by ChatGPT one view at a time (0.38.380;
art/redraws/jack_attack_up_<view>_chatgpt.png: one row of 6 frames on navy: standing, the launcher arm raised straight up,
the shot (flash and the bolt flying up), recoil with smoke, the arm lowering, standing again). Replaces the attack_up of
tools/import_springer.py, whose raised arm was still the OLD CLAW (Clockwork audit; docs/art_redraw_queue.md item 20).
The painted flash, flying bolt and smoke are dropped (only the robot's own piece is kept, and nothing above the raised
tip of the fire frame in the frames after it): the game draws its muzzle
burst and the screw in flight itself, from the raised arm's tip on the fire frame (the 2nd, as before).
Per view: the 6 cells (import_clock_soldier.keyed_cells), the Springer's palette (cw_palette.recolour 'springer'), one
scale (frame 1 as tall as the game's idle_<view>), each frame's foot plate on the idle's and its bottom on the feet
line; team reds snapped. Prints the raised arm's tip on the fire frame (game px from the feet) and the barrel's
direction for Defs.SPRINGER_SHOT_UP.   Run it AFTER tools/import_springer.py.
  python3 tools/import_jack_attack_up.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cw_palette
import import_clock_soldier as ics
from import_jack_jump import plate_x, CW, CH, DST, VIEWS

SRC = 'art/redraws/jack_attack_up_%s_chatgpt.png'
N = 6
AX, AY = 54, 83          # (scripts/cw_art.gd SHEETS "springer": the feet)
FIRE = 1
ORDER = {'ne': [0, 2, 3, 4, 5, 0]}
LIFT = {'e': 9}       # (E fires with the arm straight up, higher than its raised frame: keep the drill)   # (NE painted the arm half way up as its 2nd frame and no standing frame at the end)


def robot(o):
    """Only the robot: the biggest piece (dilated a little so a wind key or a joint drawn apart stays with it)."""
    al = o[..., 3] > 0
    lab, n = ndi.label(ndi.binary_dilation(al, iterations=2))
    if n <= 1:
        return o
    sz = ndi.sum(al, lab, range(1, n + 1))
    keep = (lab == int(np.argmax(sz)) + 1) & al
    out = o.copy()
    out[~keep] = 0
    return out


def tip(cell, px):
    """The raised arm's tip: the top of the figure; the barrel from the arm's top 14 px."""
    al = cell[..., 3] > 0
    ys, xs = np.nonzero(al)
    ty = ys.min()
    tx = xs[ys == ty].mean()
    band = (ys <= ty + 14)
    bx = xs[band & (ys >= ty + 10)].mean() if (band & (ys >= ty + 10)).any() else tx
    d = np.array([tx - bx, -10.0])
    d /= np.linalg.norm(d)
    return tx - AX, ty - AY, d


def one(v):
    a = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))[:, :CW]
    h, feet, px = ics.fig_h(a), ics.bottom(a), plate_x(a)
    cells = ics.keyed_cells(SRC % v, N, 1)
    fl = [robot(cells[(0, c)]) for c in ORDER.get(v, range(N))]
    k = h / ics.fig_h(fl[0])
    sh = [ics.shrink(cw_palette.recolour(o, 'springer'), k) for o in fl]
    strip = np.zeros((CH, CW * N, 4), np.uint8)
    top = None
    for i, s in enumerate(sh):
        dx, dy = int(round(px - plate_x(s))), int(round(feet - ics.bottom(s)))
        ys, xs = np.nonzero(s[..., 3] > 0)
        ty, tx = ys + dy, xs + dx
        ok = (ty >= 0) & (ty < CH) & (tx >= 0) & (tx < CW)
        if not ok.all():
            print('attack_up %s frame %d: %d px off the cell' % (v, i, (~ok).sum()))
        cell = np.zeros((CH, CW, 4), np.uint8)
        cell[ty[ok], tx[ok]] = s[ys[ok], xs[ok]]
        if i == FIRE:
            top = int(np.nonzero((cell[..., 3] > 0).any(1))[0].min()) - LIFT.get(v, 0)
        if top is not None and i > FIRE:
            cell[:top] = 0      # (the painted flash and smoke rise above the raised tip: the game draws its own)
        strip[:, i * CW:(i + 1) * CW] = cw_palette.snap_team(cell)
        if i == FIRE:
            x, y, d = tip(cell, px)
            print('attack_up %s: x%.3f  tip Vector2(%d, %d)  barrel Vector2(%.3f, %.3f)' % (v, k, round(x), round(y), d[0], d[1]))
    Image.fromarray(strip, 'RGBA').save(DST + 'attack_up_%s.png' % v)


if __name__ == '__main__':
    for v in sys.argv[1:] or [v for v in VIEWS if os.path.exists(SRC % v)]:
        one(v)
