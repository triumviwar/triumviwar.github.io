"""The Light Officer on foot (art "dismounted": a Horseman or Officer without his horse) standing and shooting, painted
by ChatGPT one view at a time over the NEW man of his walk (0.38.374; art/redraws/officer_pistol_<view>_chatgpt.png:
one row of 5 on navy: 2 idle, aim, fire (flash and smoke), settle). Replaces the OLD narrow man of idle / aim / fire
(the Crown audit's finding 3; docs/art_redraw_queue.md item 23):
  idle_<view>  2 frames (1, 2)     aim_<view>  1 frame (3)     fire_<view>  2 frames (4, 5)
Per view: the 5 figures split at the empty columns, keyed off the navy; one scale (the idle frames hat to boots =
BODY_H, as tall as the walk); each frame placed and recoloured by tools/import_cuirassier_dismounted.to_cell (soles
on the anchor, centred on the middle of his body so a pistol held out does not pull him sideways; reds to the team
keys and the coat to the Officers' whites below the head; the flash and smoke keep their colours). The old strips'
snapshots in art/redraws/officer_white_src/dismounted are removed (recolour_officers.py --redo would paint them back).
Then: python3 tools/import_vet_trim.py --only dismounted.
  python3 tools/import_officer_pistol.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import import_cuirassier_dismounted as C  # noqa: E402
from redraw_lib import write_counts  # noqa: E402

SRC = 'art/redraws/officer_pistol_%s_chatgpt.png'
ART = 'dismounted'
SNAPS = 'art/redraws/officer_white_src/' + ART
NAVY = np.array([0, 22, 48])
TOL = 46
N = 5
BODY_H = 33
VIEWS = ['s', 'se', 'e', 'ne', 'n']
STRIPS = [('idle', [0, 1]), ('aim', [2]), ('fire', [3, 4])]


def figures(path):
    px = np.array(Image.open(path).convert('RGBA'))
    fg = np.abs(px[..., :3].astype(int) - NAVY).sum(2) >= TOL
    fg = ndimage.binary_opening(fg) | (fg & ndimage.binary_dilation(ndimage.binary_opening(fg), iterations=2))
    col = ndimage.binary_dilation(fg, iterations=4).sum(0) > 0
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
    for x0, x1 in zip([0] + cuts, cuts + [px.shape[1]]):
        m = fg[:, x0:x1]
        img = px[:, x0:x1].copy()
        img[..., 3] = m * 255
        img[~m] = 0
        lab, n = ndimage.label(m)
        sizes = ndimage.sum(m, lab, range(1, n + 1))
        man = lab == (int(np.argmax(sizes)) + 1)     # (the man; a flash or smoke apart from him keeps its colours)
        smoke = m & ~man
        lo, hi = img[..., :3].min(-1).astype(int), img[..., :3].max(-1).astype(int)
        man &= ~((hi - lo < 25) & (lo > 90) & ndimage.binary_dilation(smoke, iterations=6))   # (grey smoke on the gun)
        ys = np.nonzero(man.any(1))[0]
        out.append({'img': img, 'man': man, 'top': int(ys.min()), 'sole': int(ys.max()), 'low': int(np.nonzero(m.any(1))[0].max())})
    return out


C.MAX_LOST = 60      # (the tips of a muzzle flash or smoke out past the cell edge)


def one(v, counts):
    fl = figures(SRC % v)
    scale = BODY_H / float(np.median([f['sole'] + 1 - f['top'] for f in fl[:2]]))
    for anim, idx in STRIPS:
        key = '%s_%s' % (anim, v)
        cells = [C.to_cell(fl[i], scale) for i in idx]
        Image.fromarray(np.concatenate(cells, 1)).save('assets/units/%s/%s.png' % (ART, key))
        counts[key] = len(cells)
        for p in (os.path.join(SNAPS, key + '.png'), os.path.join(SNAPS, key + '.png.import')):
            if os.path.exists(p):
                os.remove(p)
    print('%s: scale %.4f' % (v, scale))


if __name__ == '__main__':
    counts = {}
    for v in sys.argv[1:] or [v for v in VIEWS if os.path.exists(SRC % v)]:
        one(v, counts)
    write_counts(ART, counts)
