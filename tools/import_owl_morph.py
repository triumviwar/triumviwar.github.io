"""The Swift turning into a Ticking Owl, painted by ChatGPT (0.38.370; art/redraws/cuckoo_morph_<view>_chatgpt.png: one row
of 6 on navy: the Swift, its red case splitting open on its gears, brass plates sliding out and the wings growing, the
owl's head unfolding with the clock face turning, the weight dropping out on its chain, the Owl). Written as
assets/units/cuckoo/morph_<view>.png (6 frames); Unit._anim_name shows it while the Swift is being rebuilt (owl_t) and
Unit._animate picks the frame by how far the rebuild has gone (CwAir.morph_frac), replacing the code clock hand's
shiver as the only picture of it (the ring and the bar stay).

The Owl is bigger than the Swift's cell (74 x 55), so every Swift strip gets a bigger cell, CELL (padded round the old
one, the anchor moved with it: the game draws them exactly as before; scripts/cw_art.gd SHEETS "cuckoo"). Run it AFTER
tools/import_cuckoo.py (which writes the 74 x 55 strips): it pads them once (a strip already CELL tall is left alone).

Per view: the 6 figures cut at the empty columns, keyed like the fly sheets (tools/import_cuckoo.keyed), recoloured
(brass + player colour), one scale for the row (the last frame, the Owl, as wide as the game's Owl in that view), and
each frame's BODY (the red case and dial: import_cuckoo.body_centre) put where the Swift's body is on frame 1 and the
Owl's on frame 6, moving evenly in between, so it starts and ends on the game's own birds.
  python3 tools/import_owl_morph.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cw_palette
import import_cuckoo as C

SRC = 'art/redraws/cuckoo_morph_%s_chatgpt.png'
SW = 'assets/units/cuckoo/'
OW = 'assets/units/ticking_owl/'
OLD = (74, 55, 37, 44)        # the Swift's cell before (w, h, anchor x, anchor y)
OWL = (94, 81, 47, 69)        # the Owl's (scripts/cw_art.gd SHEETS "ticking_owl")
CELL = (96, 104, 48, 69)      # the Swift's cell now: room for the Owl and its chain (pads 11 left and right, 25 on top, 24 under)
N = 6
VIEWS = ['s', 'se', 'e', 'ne', 'n']


def pad_swift():
    """Every Swift strip into the bigger cell, the anchor kept on its spot."""
    ow, oh, ox, oy = OLD
    cw, ch, cx, cy = CELL
    for f in sorted(os.listdir(SW)):
        if not f.endswith('.png') or f.startswith('morph_'):
            continue
        a = np.array(Image.open(SW + f).convert('RGBA'))
        if a.shape[0] == ch:
            continue
        assert a.shape[0] == oh and a.shape[1] % ow == 0, f
        n = a.shape[1] // ow
        out = np.zeros((ch, cw * n, 4), np.uint8)
        for i in range(n):
            out[cy - oy:cy - oy + oh, i * cw + cx - ox:i * cw + cx - ox + ow] = a[:, i * ow:(i + 1) * ow]
        Image.fromarray(out, 'RGBA').save(SW + f)
        print('padded', f)


def figures(path):
    rgb = np.array(Image.open(path).convert('RGB')).astype(int)
    m = C.keyed(rgb)
    col = m.sum(0) > 2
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
    for x0, x1 in zip([0] + cuts, cuts + [rgb.shape[1]]):
        mm = m[:, x0:x1]
        ys, xs = np.nonzero(mm)
        sl = (slice(ys.min(), ys.max() + 1), slice(x0 + xs.min(), x0 + xs.max() + 1))
        o = np.zeros((sl[0].stop - sl[0].start, sl[1].stop - sl[1].start, 4), np.uint8)
        o[..., :3] = rgb[sl]
        o[..., 3] = m[sl] * 255
        o[o[..., 3] == 0] = 0
        out.append(o)
    return out


def width(o):
    xs = np.nonzero((o[..., 3] > 0).any(0))[0]
    return xs.max() + 1 - xs.min()


def game_body(path, cell, anchor_to):
    """(width, body centre) of a game strip's first frame, the centre in CELL coordinates (anchors matched)."""
    a = np.array(Image.open(path).convert('RGBA'))[:, :cell[0]]
    bx, by = C.body_centre(a)
    return width(a), (bx - cell[2] + anchor_to[2], by - cell[3] + anchor_to[3])


def one(v):
    fl = figures(SRC % v)
    _, sb = game_body(SW + 'idle_%s.png' % v, CELL, CELL)
    ow, ob = game_body(OW + 'idle_%s.png' % v, OWL, CELL)
    s = ow / float(width(fl[-1]))
    cw, ch = CELL[0], CELL[1]
    strip = np.zeros((ch, cw * N, 4), np.uint8)
    for i, o in enumerate(fl):
        k = i / float(N - 1)
        tx, ty = sb[0] + (ob[0] - sb[0]) * k, sb[1] + (ob[1] - sb[1]) * k
        g = cw_palette.snap_team(C.shrink(cw_palette.recolour(o, 'ticking_owl' if i >= N // 2 else 'cuckoo'), s))
        bc = C.body_centre(g)
        if bc is None:
            bc = (g.shape[1] / 2.0, g.shape[0] / 2.0)
        dx, dy = int(round(tx - bc[0])), int(round(ty - bc[1]))
        ys, xs = np.nonzero(g[..., 3] > 0)
        yy, xx = ys + dy, xs + dx
        ok = (yy >= 0) & (yy < ch) & (xx >= 0) & (xx < cw)
        if not ok.all():
            print('morph %s frame %d: %d px off the cell' % (v, i, (~ok).sum()))
        strip[yy[ok], i * cw + xx[ok]] = g[ys[ok], xs[ok]]
    Image.fromarray(strip, 'RGBA').save(SW + 'morph_%s.png' % v)
    print('morph %s: x%.3f' % (v, s))


if __name__ == '__main__':
    pad_swift()
    for v in sys.argv[1:] or [v for v in VIEWS if os.path.exists(SRC % v)]:
        one(v)
