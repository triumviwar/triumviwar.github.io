"""The Spring Ballista's RELOAD, painted by ChatGPT (0.38.369; art/redraws/ballista_reload_<view>_chatgpt.png: one row of 6
machines on navy, from just fired (string slack, groove empty) to loaded: the crank turns, the string is drawn back, the
screw bolt goes in). Written as attack_<view>.png (6 frames), the strip the game shows while the machine is not loaded;
Unit._animate picks the frame by how far the spring is wound (cooldown against a full reload), so it ends on the loaded
picture as the bolt is in. Views without a sheet keep tools/import_ballista.py's single fired frame.
Run it AFTER tools/import_ballista.py (which writes a 1-frame attack_<view>.png).

Per view: the 6 machines cut by tools/import_ballista.py's own keying, split at the empty columns, its recolour (brass + player colour,
the blue steel kept steel); one scale for the row (the last, loaded frame as tall as the game's loaded idle) and each frame's anchor
(the middle of its wheels, its bottom: import_ballista.anchor_of) on the cell's anchor, so the wheels stand still.
  python3 tools/import_ballista_reload.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cw_palette
import import_ballista as B

SRC = 'art/redraws/ballista_reload_%s_chatgpt.png'
DST = 'assets/units/ballista/'
CW, CH, CAX, CAY = 176, 96, 88, 92      # (scripts/cw_art.gd SHEETS "ballista")
N = 6
VIEWS = ['s', 'se', 'e', 'ne', 'n']


def machines(path):
    """The 6 machines: the row split at its 5 widest empty column gaps (the crank and string are thin, apart from the
    body: grouping by blobs would drop them)."""
    a = np.array(Image.open(path).convert('RGB')).astype(int)
    fg, _ = B.keyed(a)
    fg = ndi.binary_opening(fg, iterations=1) | (fg & ndi.binary_dilation(ndi.binary_opening(fg, iterations=1), iterations=3))
    col = fg.sum(0) > 0
    gaps, x = [], 0
    while x < len(col):
        if not col[x]:
            x0 = x
            while x < len(col) and not col[x]:
                x += 1
            if x0 > 0 and x < len(col):
                gaps.append((x - x0, (x0 + x) // 2))
        x += 1
    cuts = sorted(c for _, c in sorted(gaps, reverse=True)[:N - 1])
    assert len(cuts) == N - 1, '%s: %d gaps' % (path, len(cuts))
    out = []
    for x0, x1 in zip([0] + cuts, cuts + [a.shape[1]]):
        m = fg[:, x0:x1]
        ys, xs = np.nonzero(m)
        sl = (slice(ys.min(), ys.max() + 1), slice(x0 + xs.min(), x0 + xs.max() + 1))
        m = fg[sl]
        o = np.zeros(m.shape + (4,), np.uint8)
        o[..., :3] = a[sl]
        o[..., 3] = m * 255
        o[~m] = 0
        out.append(o)
    return out


def width(o):
    xs = np.nonzero((o[..., 3] > 0).any(0))[0]
    return xs.max() + 1 - xs.min()


def height(o):
    ys = np.nonzero((o[..., 3] > 0).any(1))[0]
    return ys.max() + 1 - ys.min()


def one(v):
    fl = machines(SRC % v)
    if v == 's':
        fl = [o[:, ::-1].copy() for o in fl]      # (the crank on the same side as the other views: import_ballista)
    fired = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))[:, :CW]
    s = min(height(fired) / float(height(fl[-1])),     # (the last frame is the loaded machine: as tall as the game's,
            width(fired) / float(width(fl[-1])))       # and no wider)
    strip = []
    for o in fl:
        ax, ay = B.anchor_of(o)
        strip.append(cw_palette.snap_team(B.place(B.recolour(o), ax, ay, CW, CH, CAX, CAY, s)))
    Image.fromarray(np.concatenate(strip, 1), 'RGBA').save(DST + 'attack_%s.png' % v)
    print('reload %s: x%.3f' % (v, s))


if __name__ == '__main__':
    for v in sys.argv[1:] or [v for v in VIEWS if os.path.exists(SRC % v)]:
        one(v)
