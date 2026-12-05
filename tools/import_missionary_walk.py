"""The Missionary's WALK painted by ChatGPT one view at a time (0.38.376; art/redraws/missionary_walk_<view>_chatgpt.png:
one row of 6 on navy, the cassock swinging, the shoes showing under the hem in turn, the satchel bouncing), replacing
the code-built legs of tools/import_gait_missionary.py (which is retired from tools/rebuild_art.sh for the walk).
Per view: the 6 figures split at the empty columns, keyed off the navy; one scale for the row (its median height = the
game's idle_<view> height, hat to shoes), each frame's middle (the hat's columns) over the idle's and one feet line for
the row (the median bottom on the idle's feet), so a step's small bob stays; the team reds snapped (import_art.snap_team).
Writes assets/units/missionary/walk_<view>.png (6 frames, cell 48 x 40) and the counts in scripts/art_data.gd.
  python3 tools/import_missionary_walk.py [views...]"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from import_art import snap_team  # noqa: E402
from import_cannon2 import clean, shrink  # noqa: E402
from redraw_lib import write_counts  # noqa: E402

SRC = 'art/redraws/missionary_walk_%s_chatgpt.png'
DST = 'assets/units/missionary/'
NAVY = np.array([0, 22, 48])
TOL = 46
CW, CH = 48, 40
N = 6
VIEWS = ['s', 'se', 'e', 'ne', 'n']


def figures(path):
    rgb = np.array(Image.open(path).convert('RGB')).astype(int)
    fg = np.abs(rgb - NAVY).sum(2) >= TOL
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
    for x0, x1 in zip([0] + cuts, cuts + [rgb.shape[1]]):
        ys, xs = np.nonzero(fg[:, x0:x1])
        sl = (slice(ys.min(), ys.max() + 1), slice(x0 + xs.min(), x0 + xs.max() + 1))
        o = np.zeros((sl[0].stop - sl[0].start, sl[1].stop - sl[1].start, 4), np.uint8)
        o[..., :3] = rgb[sl]
        o[..., 3] = fg[sl] * 255
        o[o[..., 3] == 0] = 0
        out.append(o)
    return out


def fig_h(o):
    ys = np.nonzero((o[..., 3] > 0).any(1))[0]
    return ys.max() + 1 - ys.min()


def bottom(o):
    return np.nonzero((o[..., 3] > 0).any(1))[0].max() + 1


def hat_x(o):
    """The middle of his hat: the columns of the top 15% of the figure."""
    al = o[..., 3] > 0
    ys = np.nonzero(al.any(1))[0]
    y1 = int(ys.min() + (ys.max() - ys.min()) * 0.15) + 1
    xs = np.nonzero(al[ys.min():y1].any(0))[0]
    return (xs.min() + xs.max() + 1) * 0.5


def one(v, counts):
    idle = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))[:, :CW]
    h, feet, hx = fig_h(idle), bottom(idle), hat_x(idle)
    fl = figures(SRC % v)
    k = h / float(np.median([fig_h(o) for o in fl]))
    sh = [clean(shrink(o, k)) for o in fl]
    dy = int(round(feet - np.median([bottom(s) for s in sh])))
    strip = np.zeros((CH, CW * N, 4), np.uint8)
    for i, s in enumerate(sh):
        dx = int(round(hx - hat_x(s)))
        ys, xs = np.nonzero(s[..., 3] > 0)
        yy, xx = ys + dy, xs + dx
        ok = (yy >= 0) & (yy < CH) & (xx >= 0) & (xx < CW)
        if not ok.all():
            print('walk %s frame %d: %d px off the cell' % (v, i, (~ok).sum()))
        cell = np.zeros((CH, CW, 4), np.uint8)
        cell[yy[ok], xx[ok]] = s[ys[ok], xs[ok]]
        snap_team(cell)
        strip[:, i * CW:(i + 1) * CW] = cell
    Image.fromarray(strip, 'RGBA').save(DST + 'walk_%s.png' % v)
    counts['walk_%s' % v] = N
    print('walk %s: x%.3f, height %d' % (v, k, h))




# ---- his IDLE and DEATH (0.38.377; art/redraws/missionary_idle_death_<view>_chatgpt.png: one row of 7 on navy:
# 2 idle (hands folded, a breath), then the death: hit, knees buckling, kneeling, falling, lying still with the hat
# beside him). idle_<view> 2 frames, death_<view> 5 (DEATH_SKIP drops a bad frame: s frame 6 drew a second hat).
# The pieces: the 7 largest are the man, a fallen hat goes with the nearest; one scale from the idle (its height = the
# old idle's); idle frames by the hat's middle over the old idle's, the death by the man's middle on the cell's middle;
# everything's lowest pixel on the feet line.   python3 tools/import_missionary_walk.py --idle-death [views...]
ID_SRC = 'art/redraws/missionary_idle_death_%s_chatgpt.png'
DEATH_SKIP = {'s': [5]}


def pieces(path, n):
    rgb = np.array(Image.open(path).convert('RGB')).astype(int)
    fg = np.abs(rgb - NAVY).sum(2) >= TOL
    fg = ndimage.binary_opening(fg) | (fg & ndimage.binary_dilation(ndimage.binary_opening(fg), iterations=2))
    lab, k = ndimage.label(ndimage.binary_dilation(fg, iterations=3))
    sizes = ndimage.sum(fg, lab, range(1, k + 1))
    boxes = ndimage.find_objects(lab)
    men = sorted(np.argsort(sizes)[::-1][:n], key=lambda i: boxes[i][1].start)
    out = []
    groups = {j: [j] for j in men}
    for i in range(k):
        if i in men or sizes[i] < 30:
            continue
        def gap(j):
            a, b = boxes[i][1], boxes[j][1]
            return max(0, a.start - b.stop, b.start - a.stop)
        groups[min(men, key=gap)].append(i)
    for j in men:
        m = np.isin(lab, [i + 1 for i in groups[j]]) & fg
        man = (lab == j + 1) & fg
        ys, xs = np.nonzero(m)
        sl = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
        o = np.zeros((sl[0].stop - sl[0].start, sl[1].stop - sl[1].start, 4), np.uint8)
        o[..., :3] = rgb[sl]
        o[..., 3] = m[sl] * 255
        o[o[..., 3] == 0] = 0
        out.append((o, man[sl]))
    return out


def place(s, cx, feet):
    ys, xs = np.nonzero(s[..., 3] > 0)
    dx, dy = int(round(cx)), int(round(feet - (ys.max() + 1)))
    yy, xx = ys + dy, xs + dx
    ok = (yy >= 0) & (yy < CH) & (xx >= 0) & (xx < CW)
    cell = np.zeros((CH, CW, 4), np.uint8)
    cell[yy[ok], xx[ok]] = s[ys[ok], xs[ok]]
    snap_team(cell)
    return cell, int((~ok).sum())


def idle_death(v, counts):
    old = np.array(Image.open(DST + 'idle_%s.png' % v).convert('RGBA'))[:, :CW]
    h, feet, hx = fig_h(old), bottom(old), hat_x(old)
    pc = pieces(ID_SRC % v, 7)
    k = h / float(np.median([fig_h(o) for o, _ in pc[:2]]))
    idle = []
    for o, _ in pc[:2]:
        s = clean(shrink(o, k))
        idle.append(place(s, hx - hat_x(s), feet)[0])
    death = []
    for i, (o, man) in enumerate(pc[2:]):
        if i + 2 in DEATH_SKIP.get(v, []):
            continue
        s = clean(shrink(o, k))
        mo = np.zeros(o.shape, np.uint8)
        mo[..., 3] = man * 255
        mx = np.nonzero(shrink(mo, k)[..., 3] > 0)[1].mean()
        cell, lost = place(s, CW / 2.0 - mx, feet)
        if lost:
            print('death %s frame %d: %d px off the cell' % (v, i, lost))
        death.append(cell)
    for key, cells in (('idle_%s' % v, idle), ('death_%s' % v, death)):
        Image.fromarray(np.concatenate(cells, 1), 'RGBA').save(DST + key + '.png')
        counts[key] = len(cells)
    print('idle/death %s: x%.3f, %d death frames' % (v, k, len(death)))


if __name__ == '__main__':
    counts = {}
    both = '--idle-death' in sys.argv
    args = [a for a in sys.argv[1:] if a != '--idle-death']
    for v in args or [v for v in VIEWS if os.path.exists((ID_SRC if both else SRC) % v)]:
        (idle_death if both else one)(v, counts)
    write_counts('missionary', counts)
