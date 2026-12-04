"""The Jack's (Springer's) JUMP, painted by ChatGPT one view at a time (0.38.361; art/redraws/jack_jump_<view>_chatgpt.png:
one row of 8 frames on navy, views S SE E NE N, the west ones mirrored by the game): crouch 1-3, launch 4, in the air
5-6 (the spring stretched out under him), landing 7-8. Replaces the jump that tools/import_springer.py builds from
jack_jump_twin.png (made in code from the idle: it barely moved). Every frame is drawn on its own foot plate; the game
flies the unit along its arc itself. Also the WALK (a hop, 6 frames, 0.38.362) from art/redraws/jack_hop_<view>_chatgpt.png:
there the painted lift is kept (the plate leaves the ground in the strip; the game does not lift a walking Jack).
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
HOP_SRC = 'art/redraws/jack_hop_%s_chatgpt.png'   # (the walk, a hop: 6 frames, 0.38.362)
DST = 'assets/units/springer/'
CW, CH = 108, 94   # (scripts/cw_art.gd: 14 px more on top than import_springer.py makes, for the stretched spring)
VIEWS = ['s', 'se', 'e', 'ne', 'n']


def plate_x(o):
    al = o[..., 3] > 0
    ys = np.nonzero(al.any(1))[0]
    y0 = ys.max() - max(2, int((ys.max() - ys.min()) * 0.06))
    xs = np.nonzero(al[y0:].any(0))[0]
    return (xs.min() + xs.max()) * 0.5


def cw_palette_key(c):
    r, g, b = [c[..., i].astype(int) for i in range(3)]
    return (c[..., 3] > 0) & (g < 20) & (b < 20) & (r > 100)


def fig_w(o):
    xs = np.nonzero((o[..., 3] > 0).any(0))[0]
    return float(xs.max() - xs.min() + 1)


def body_h(o):
    """Height of the body over the spring (the cap's top to the red body's bottom): it never squashes, the spring
    does, so the hop is scaled by it."""
    r, g, b = [o[..., i].astype(int) for i in range(3)]
    al = o[..., 3] > 0
    m = al & (r >= 90) & (g <= r * 0.45) & (b <= r * 0.45)
    ys = np.nonzero(m.any(1))[0]
    return float(ys.max() - np.nonzero(al.any(1))[0].min() + 1)


def one(v, hop=False, fix=1.0):
    n = 6 if hop else 8
    a = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))
    f0 = a[:, :CW]
    h, feet, px = ics.fig_h(f0), ics.bottom(f0), plate_x(f0)
    cells = ics.keyed_cells((HOP_SRC if hop else SRC) % v, n, 1)
    fl = [cells[(0, c)] for c in range(n)]
    assert all((o[..., 3] > 0).any() for o in fl), 'jump %s: an empty frame' % v
    k = h / ics.fig_h(fl[0])
    if hop:     # (its first frame is squashed: the jump's scale, carried over by the two answers' first frames' widths,
        # arms down in both)
        jc = ics.keyed_cells(SRC % v, 8, 1)
        k = h / ics.fig_h(jc[(0, 0)]) * fig_w(jc[(0, 0)]) / fig_w(fl[0]) * fix
    strip = np.zeros((CH, CW * n, 4), np.uint8)
    base = ics.bottom(fl[0])
    for i, o in enumerate(fl):
        s = ics.shrink(cw_palette.recolour(o, 'springer'), k)
        lift = max(0.0, (base - ics.bottom(o)) * k) if hop else 0.0   # (the hop keeps its painted lift)
        dx, dy = int(round(px - plate_x(s))), int(round(feet - lift - ics.bottom(s)))
        ys, xs = np.nonzero(s[..., 3] > 0)
        ty, tx = ys + dy, xs + dx
        ok = (ty >= 0) & (ty < CH) & (tx >= 0) & (tx < CW)
        if not ok.all():
            print('%s %s frame %d: %d px off the cell' % ('walk' if hop else 'jump', v, i, (~ok).sum()))
        cell = np.zeros((CH, CW, 4), np.uint8)
        cell[ty[ok], tx[ok]] = s[ys[ok], xs[ok]]
        strip[:, i * CW:(i + 1) * CW] = cw_palette.snap_team(cell)
    name = ('walk_%s' if hop else 'jump_%s') % v
    Image.fromarray(strip, 'RGBA').save(DST + name + '.png')
    print('%s: x%.3f, height %.0f' % (name, k, h))
    return strip


if __name__ == '__main__':
    for v in sys.argv[1:] or VIEWS:
        one(v)
        hop = one(v, True)
        # second pass: the hop's body (its team-red pixels) as big as the idle's, the same pipeline both sides
        idle = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))
        def reds(st):
            return float(np.median([(cw_palette_key(st[:, i * CW:(i + 1) * CW])).sum() for i in range(st.shape[1] // CW)]))
        one(v, True, (reds(idle) / max(1.0, reds(hop))) ** 0.5)
