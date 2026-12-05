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
His DEATH the same way (0.38.375; art/redraws/officer_death_<view>_chatgpt.png: 5 frames, hit, knees buckling and
the pistol dropping, kneeling, falling, lying still with the hat beside him): the 5 largest pieces are the man, a
dropped pistol or hat goes with the nearest; scale from frame 1 (hat to boots = BODY_H); placed "fall" (the middle of
the man, the lowest of him and what lies by him inside the cell).
His RELOAD (0.38.381; art/redraws/officer_reload_<view>_chatgpt.png: 6 frames: the pistol upright before his chest,
biting the cartridge, pouring the powder, drawing the ramrod, ramming, cocking): reload_<view> 6 frames, scaled like the
pistol strips (the median frame hat to boots = BODY_H), pieces more than 8 px from the man dropped (ChatGPT's motion
marks and loose powder specks). The game shows it while he reloads by himself (Unit.pistol_t; Defs.PISTOL reload).
  python3 tools/import_officer_pistol.py [--death | --reload] [views...]"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import import_cuirassier_dismounted as C  # noqa: E402
from redraw_lib import write_counts  # noqa: E402

SRC = 'art/redraws/officer_pistol_%s_chatgpt.png'
DEATH_SRC = 'art/redraws/officer_death_%s_chatgpt.png'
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


def death_figures(path):
    px = np.array(Image.open(path).convert('RGBA'))
    fg = np.abs(px[..., :3].astype(int) - NAVY).sum(2) >= TOL
    fg = ndimage.binary_opening(fg) | (fg & ndimage.binary_dilation(ndimage.binary_opening(fg), iterations=2))
    lab, n = ndimage.label(ndimage.binary_dilation(fg, iterations=3))
    sizes = ndimage.sum(fg, lab, range(1, n + 1))
    boxes = ndimage.find_objects(lab)
    men = sorted(np.argsort(sizes)[::-1][:N], key=lambda i: boxes[i][1].start)
    owner = {}
    for i in range(n):
        if sizes[i] < 30:
            continue
        def dist(j):
            a, b = boxes[i][1], boxes[j][1]
            return max(0, a.start - b.stop, b.start - a.stop)
        owner[i] = i if i in men else min(men, key=dist)
    out = []
    for j in men:
        m = np.zeros(fg.shape, bool)
        for i, o in owner.items():
            if o == j:
                m |= (lab == i + 1) & fg
        ys, xs = np.nonzero(m)
        sl = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
        img = px[sl].copy()
        mm = m[sl]
        img[..., 3] = mm * 255
        img[~mm] = 0
        man = (lab[sl] == j + 1) & mm
        mys = np.nonzero(man.any(1))[0]
        out.append({'img': img, 'man': man, 'top': int(mys.min()), 'sole': int(mys.max()), 'low': int(mm.shape[0] - 1)})
    return out


def death(v, counts):
    fl = death_figures(DEATH_SRC % v)
    scale = BODY_H / float(fl[0]['sole'] + 1 - fl[0]['top'])
    key = 'death_%s' % v
    cells = [C.to_cell(f, scale, 'fall') for f in fl]
    Image.fromarray(np.concatenate(cells, 1)).save('assets/units/%s/%s.png' % (ART, key))
    counts[key] = len(cells)
    for p in (os.path.join(SNAPS, key + '.png'), os.path.join(SNAPS, key + '.png.import')):
        if os.path.exists(p):
            os.remove(p)
    print('death %s: scale %.4f' % (v, scale))


RELOAD_SRC = 'art/redraws/officer_reload_%s_chatgpt.png'


def reload(v, counts):
    global N
    N = 6
    fl = figures(RELOAD_SRC % v)
    N = 5
    for f in fl:
        near = ndimage.binary_dilation(f['man'], iterations=8)
        m = f['img'][..., 3] > 0
        lab, n = ndimage.label(m)
        keep = np.isin(lab, np.unique(lab[near & m]))
        f['img'][~keep] = 0
        ys = np.nonzero(keep.any(1))[0]
        f['low'] = int(ys.max())
    scale = BODY_H / float(np.median([f['sole'] + 1 - f['top'] for f in fl]))
    key = 'reload_%s' % v
    cells = [C.to_cell(f, scale) for f in fl]
    Image.fromarray(np.concatenate(cells, 1)).save('assets/units/%s/%s.png' % (ART, key))
    counts[key] = len(cells)
    print('reload %s: scale %.4f' % (v, scale))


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
    mode = 'death' if '--death' in sys.argv else 'reload' if '--reload' in sys.argv else 'pistol'
    src, fn = {'death': (DEATH_SRC, death), 'reload': (RELOAD_SRC, reload), 'pistol': (SRC, one)}[mode]
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    for v in args or [v for v in VIEWS if os.path.exists(src % v)]:
        fn(v, counts)
    write_counts(ART, counts)
