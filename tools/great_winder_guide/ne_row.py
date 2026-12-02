"""THE GREAT WINDER'S NORTH-EAST VIEW (job great-winder-ne, 2026-12-02; docs/great_winder_ne.md).

ChatGPT's direction sheet (art/redraws/great_winder_dirs.png) painted its NE row as a second SE: the clock face and
the brush rollers toward us (docs/sprite_hallucination_audit.md item 42). A machine going north-east shows us its BACK
and its RIGHT side: the hopper and the riveted back plate nearest (lower left), the right flank running away up to the
right, the brushes at the far end. This script makes that row and puts it where anim.py reads it:

  art/redraws/great_winder_ne.png    the NE row (sheet px, the full sheet width, rows NE_Y0.. of the sheet), both
                                     columns (arm folded / arm out). anim.py lays it over the sheet's own NE row when
                                     it loads (the painted sheet itself is never changed).
  art/redraws/great_winder_ne.json   what anim.py needs to know about that row: where it is, and (a ChatGPT repaint
                                     only) the arm's root, tip and key-bow box and the body's box, measured here.

Two sources, the first that exists:
  1. art/redraws/great_winder_ne_chatgpt.png: the owner's ChatGPT repaint (the prompt: docs/great_winder_ne.md). Two
     machines side by side on the sheet's navy, arm folded (left) and arm out (right). Each is found, scaled so its
     body is as tall as the derived body, and laid with its feet where the derived body's are; the arm is measured.
  2. otherwise DERIVED from the sheet's own paint: the E row's right flank (the clock face replaced by a bolted
     hatch cut from the N row's back panel), squashed to 3/4 and sheared so it runs away up to the right, shaded (it
     faces away from the light); the N row's back plate squashed and sheared the other way, nearest us; the round
     hopper and the top key from the E row laid on unsheared; the arm (column 2) is the sheet's own NE arm, behind.

  python3 tools/great_winder_guide/ne_row.py            (writes the row, then runs tools/import_great_winder.py)
  python3 tools/great_winder_guide/ne_row.py --no-import
  python3 tools/great_winder_guide/ne_row.py --derived  (ignore a ChatGPT repaint: rebuild the derived row)"""
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..')
os.chdir(ROOT)
sys.path.insert(0, HERE)

OUT_PNG = 'art/redraws/great_winder_ne.png'
OUT_JSON = 'art/redraws/great_winder_ne.json'
CHATGPT = 'art/redraws/great_winder_ne_chatgpt.png'
NE_Y0, NE_Y1 = 846, 1134          # the sheet's NE band (empty rows above and below it)
COL2 = 384                        # column 2 = column 1 moved this far right (anim.ARM's 'off' for the NE row)

# ---- the derived body: where each piece comes from (sheet px) and where it goes
E_REAR = 236                      # the E flank is taken from here forward (its rear hides behind the back plate)
E_BOT = 828                       # the E body's ground line
FLANK_SX = 0.74                   # the flank seen at ~45 deg: 3/4 of its side-on length
FLANK_K = 0.27                    # ... and running up the screen this much per px along it (anim.FWD NE: 0.72, -0.25)
CORNER = (268, 1118)              # the rear-right corner on the ground (the flank's start lands here)
FLANK_SHADE = 0.84                # the flank faces south-east, away from the painting's top-left light
# the E row's hopper: its rim (an ellipse: centre, half axes) and the bowl under it down to its brass foot ring (a
# quadrilateral); cut along that outline, so the pipes it hid end where it stood
HOPPER_RIM = ((225, 659), 47, 18)
HOPPER_BOWL = [(178, 659), (272, 659), (258, 713), (192, 713)]
HOPPER_AT = ((221, 712), (242, 1004))     # ... its foot (E) laid here (NE): at the rear, over the back plate's top
# the E row's top key: its bow (box) and its brass block (box); its foot goes where the flank takes that point,
# squashed to KEY_SX (its bow turned ~45 deg from us), unsheared
KEY_E = [(264, 624, 302, 672), (270, 668, 300, 702)]
KEY_FOOT = (284, 702)
KEY_SX = 0.8
BACK_N = (252, 1300, 384, 1422)   # the N row's back plate (under its hopper)
BACK_SX = 0.70                    # ... squashed and sheared the other way (its far, left edge higher)
BACK_K = 0.30
BACK_AT = (272, 1096)              # its bottom-right corner (N 384, 1418) goes here: above the ground as in the N row
CLOCK_E = (318, 736, 18)          # the E flank's clock face (centre, radius of the white face)
HATCH_N = (294, 1334, 334, 1374)  # the N back panel's bolted plate: the hatch that covers it
SPECK = 40                        # bits of paint smaller than this (sheet px) left by the cuts are dropped
# the sheet's own NE arm (column 2: anim.ARM's NE row before this job) and how far it moves to meet the new body's top
SHEET_ARM = dict(root=(768, 984), tip=(879, 951), width=28, bow=(876, 918, 920, 978))
ARM_SHIFT = (-10, 8)

YY = XX = None


def _grid(H, W):
    global YY, XX
    if YY is None or YY.shape != (H, W):
        YY, XX = np.mgrid[0:H, 0:W]
    return YY, XX


def full(A, rgba, org):
    o = np.zeros(A.SHEET.shape[:2] + (4,), np.uint8)
    A._paste(o, rgba, int(org[0]), int(org[1]))
    return o


def box_cut(img, box, inv=False):
    x0, y0, x1, y1 = box
    m = np.zeros(img.shape[:2], bool)
    m[y0:y1, x0:x1] = True
    if inv:
        m = ~m
    o = img.copy()
    o[~m] = 0
    return o


def affine(img, M, c, c2):
    """img moved so that point c lands on c2 and the rest follows the 2x2 matrix M about it (premultiplied bilinear,
    alpha cut at half: the paint keeps hard edges, as the rest of the pipeline wants)"""
    Mi = np.linalg.inv(np.array(M, float))
    a, b = Mi[0]
    d, e = Mi[1]
    cx = c[0] - (a * c2[0] + b * c2[1])
    cy = c[1] - (d * c2[0] + e * c2[1])
    al = img[..., 3:4].astype(float) / 255.0
    pre = np.concatenate([img[..., :3] * al, img[..., 3:4]], -1).astype(np.uint8)
    im = Image.fromarray(pre, 'RGBA')
    t = np.array(im.transform(im.size, Image.AFFINE, (a, b, cx, d, e, cy), resample=Image.BILINEAR)).astype(float)
    alpha = t[..., 3:4] / 255.0
    o = np.zeros_like(img)
    o[..., :3] = np.where(alpha > 0.01, t[..., :3] / np.maximum(alpha, 0.01), 0).clip(0, 255)
    o[..., 3] = np.where(t[..., 3] >= 128, 255, 0)
    o[o[..., 3] == 0] = 0
    return o


def hatch(A, flank):
    """the clock face covered by a bolted plate (the N back panel's, scaled into the clock's brass bezel)"""
    cx, cy, r = CLOCK_E
    x0, y0, x1, y1 = HATCH_N
    plate = A.SHEET_PAINTED[y0:y1, x0:x1].astype(np.uint8)
    d = 2 * r + 2
    plate = np.array(Image.fromarray(plate).resize((d, d), Image.LANCZOS)).astype(int)
    H, W = flank.shape[:2]
    yy, xx = _grid(H, W)
    disc = np.hypot(xx - cx, yy - cy) <= r + 0.5
    ys, xs = np.nonzero(disc)
    flank[ys, xs, :3] = plate[ys - (cy - r - 1), xs - (cx - r - 1)]
    flank[ys, xs, 3] = 255
    # its rim in shadow: a dark ring just inside the bezel, so it reads as set into it
    ring = disc & (np.hypot(xx - cx, yy - cy) > r - 1.6)
    flank[ring, :3] = (flank[ring, :3] * 0.55).astype(np.uint8)
    return flank


def mask_cut(img, m, inv=False):
    o = img.copy()
    o[(~m) if not inv else m] = 0
    return o


def hopper_mask(H, W):
    yy, xx = _grid(H, W)
    (cx, cy), rx, ry = HOPPER_RIM
    m = ((xx - cx) / float(rx)) ** 2 + ((yy - cy) / float(ry)) ** 2 <= 1.0
    poly = Image.new('L', (W, H), 0)
    from PIL import ImageDraw
    ImageDraw.Draw(poly).polygon(HOPPER_BOWL, fill=1)
    return m | (np.array(poly) > 0)


def key_mask(H, W):
    m = np.zeros((H, W), bool)
    for x0, y0, x1, y1 in KEY_E:
        m[y0:y1, x0:x1] = True
    return m


def despeck(img):
    m = img[..., 3] > 0
    lab, n = ndi.label(m)
    if n > 1:
        sz = ndi.sum(m, lab, range(1, n + 1))
        small = np.isin(lab, [i + 1 for i, s_ in enumerate(sz) if s_ < SPECK])
        img[small] = 0
    return img


def derived_col1(A):
    """column 1 (the arm folded) of the true NE view, made of the E and N rows' paint (full-sheet RGBA)"""
    PE, PN = A.PARTS[2], A.PARTS[4]
    E = full(A, PE['body'], PE['org'])
    N = full(A, PN['body'], PN['org'])
    H, W = E.shape[:2]
    hm, km = hopper_mask(H, W), key_mask(H, W)
    hop = mask_cut(E, hm)
    key = mask_cut(E, km)
    flank = mask_cut(E, hm | km, inv=True)
    flank = hatch(A, flank)
    flank[..., :3] = (flank[..., :3] * FLANK_SHADE).astype(np.uint8)
    M = np.array([[FLANK_SX, 0.0], [-FLANK_K * FLANK_SX, 1.0]])
    fl = affine(flank, M, (E_REAR, E_BOT), CORNER)
    back = box_cut(N, BACK_N)
    bk = affine(back, [[BACK_SX, 0.0], [BACK_K * BACK_SX, 1.0]], (BACK_N[2], BACK_N[3] - 4), BACK_AT)
    hp = affine(hop, np.eye(2), HOPPER_AT[0], HOPPER_AT[1])
    kfoot = M @ (np.array(KEY_FOOT, float) - (E_REAR, E_BOT)) + CORNER
    ky = affine(key, [[KEY_SX, 0.0], [0.0, 1.0]], KEY_FOOT, tuple(kfoot))
    out = np.zeros_like(E)
    for L in (ky, fl, bk, hp):
        A.over(out, L)
    return despeck(out)


def sheet_arm(A):
    """the sheet's own NE arm and key bow (column 2, full-sheet RGBA): the paint along the arm clear of column 1"""
    R = SHEET_ARM
    S_ = A.SHEET_PAINTED
    H, W = S_.shape[:2]
    yy, xx = _grid(H, W)
    CM = A.fg(S_)
    LM = np.zeros_like(CM)
    LM[:, COL2:] = CM[:, :W - COL2]                  # column 1, laid where column 2 is
    bow = CM & (xx >= R['bow'][0]) & (xx < R['bow'][2]) & (yy >= R['bow'][1]) & (yy < R['bow'][3])
    arm = CM & (A.seg_dist(xx, yy, R['root'], R['tip']) <= R['width'] / 2.0) & ~ndi.binary_dilation(LM, iterations=1)
    m = (arm | bow) & (yy >= NE_Y0) & (yy < NE_Y1)
    return A.shift(A.rgba(S_, m), *ARM_SHIFT)


def derived(A):
    c1 = derived_col1(A)
    c2 = np.zeros_like(c1)
    A.over(c2, sheet_arm(A))
    A.over(c2, A.shift(c1, COL2, 0))
    both = np.zeros_like(c1)
    A.over(both, c1)
    A.over(both, c2)
    return both, {}


# ---------------------------------------------------------------- a ChatGPT repaint dropped in

def _figures(rgb):
    """the two biggest painted figures (left to right): masks"""
    m = A_.solid(rgb)
    m = ndi.binary_opening(m, iterations=1)
    lab, n = ndi.label(ndi.binary_closing(m, iterations=3))
    sz = ndi.sum(m, lab, range(1, n + 1))
    keep = [i + 1 for i in np.argsort(sz)[::-1][:2]]
    figs = [(lab == i) & m for i in keep]
    return sorted(figs, key=lambda f: np.nonzero(f)[1].min())


def from_chatgpt(A, path):
    """the owner's repaint fitted into the row: each figure scaled so column 1 is as tall as the derived body and laid
    with its feet (bottom middle of the column-1 body) where the derived body's are; the arm measured"""
    rgb = np.array(Image.open(path).convert('RGB')).astype(int)
    f1, f2 = _figures(rgb)
    ref = derived_col1(A)
    ry, rx = np.nonzero(ref[..., 3])
    ys, xs = np.nonzero(f1)
    k = (ry.max() - ry.min()) / float(ys.max() - ys.min())
    target = ((rx.min() + rx.max()) / 2.0, float(ry.max()))
    src1 = ((xs.min() + xs.max()) / 2.0, float(ys.max()))
    ys2, xs2 = np.nonzero(f2)
    # column 2's body: its left edge and its feet line match column 1's (the arm reaches out to the right)
    src2 = (xs2.min() + (src1[0] - xs.min()), float(ys2.max()))
    out = np.zeros(A.SHEET.shape[:2] + (4,), np.uint8)
    masks = []
    for f, src, dx in ((f1, src1, 0), (f2, src2, COL2)):
        lay = np.zeros(rgb.shape[:2] + (4,), np.uint8)
        lay[..., :3] = rgb.clip(0, 255)
        lay[..., 3] = f * 255
        big = np.zeros((max(rgb.shape[0], out.shape[0]), max(rgb.shape[1], out.shape[1]) + COL2, 4), np.uint8)
        big[:rgb.shape[0], :rgb.shape[1]] = lay
        t = affine(big, k * np.eye(2), src, (target[0] + dx, target[1]))
        t = t[:out.shape[0], :out.shape[1]]
        A.over(out, t)
        masks.append(t[..., 3] > 0)
    # the arm: what column 2 has that column 1 (moved over) has not, to the right of the body
    H, W = out.shape[:2]
    c1, c2 = masks
    L = np.zeros_like(c1)
    L[:, COL2:] = c1[:, :W - COL2]
    armm = c2 & ~ndi.binary_dilation(L, iterations=3)
    lab, n = ndi.label(armm)
    if n:
        sz = ndi.sum(armm, lab, range(1, n + 1))
        armm = lab == int(np.argmax(sz)) + 1
    ys, xs = np.nonzero(armm)
    meta = {}
    if len(xs) > 50:
        tipx = xs.max()
        bowm = armm & (XX_(H, W) >= tipx - 45)
        by, bx = np.nonzero(bowm)
        near = np.argmin(xs)
        root = (int(xs[near]) - 6, int(ys[near]))
        bow = (int(bx.min()), int(by.min()), int(bx.max()) + 1, int(by.max()) + 1)
        tip = (int(bx.min()), int((by.min() + by.max()) / 2))
        meta['arm'] = dict(root=root, tip=tip, bow=bow)
    ys, xs = np.nonzero(c1)
    meta['box'] = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
    return out, meta


def XX_(H, W):
    return _grid(H, W)[1]


A_ = None


def build(use_chatgpt=True):
    global A_
    import anim as A
    A_ = A
    if use_chatgpt and os.path.exists(CHATGPT):
        both, meta = from_chatgpt(A, CHATGPT)
        meta['source'] = CHATGPT
    else:
        both, meta = derived(A)
        meta['source'] = 'derived'
    band = np.zeros((NE_Y1 - NE_Y0, both.shape[1], 3), np.uint8)
    band[:] = A.NAVY
    sub = both[NE_Y0:NE_Y1]
    m = sub[..., 3] > 0
    band[m] = sub[m][:, :3]
    Image.fromarray(band, 'RGB').save(OUT_PNG)
    meta['y0'] = NE_Y0
    with open(OUT_JSON, 'w') as f:
        json.dump(meta, f, indent=1, sort_keys=True)
        f.write('\n')
    print('great_winder_ne: %s -> %s, %s' % (meta['source'], OUT_PNG, OUT_JSON))


if __name__ == '__main__':
    build(use_chatgpt='--derived' not in sys.argv)
    if '--no-import' not in sys.argv:
        subprocess.check_call([sys.executable, 'tools/import_great_winder.py'])
