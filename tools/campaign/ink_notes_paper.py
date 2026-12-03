#!/usr/bin/env python3
"""THE NATURALIST'S INK MAPS (owner 2026-12-03): ChatGPT draws each chart in black ink on white paper (fitted to the
game's coasts first: art/campaign/warmap_skins/ink_<view>_fit.jpg); this lays the ink on old cream paper (stains, worn
edges, the fold) and makes the coffee marks brown so they read as marks on the page, not part of the drawing.
    python3 tools/campaign/ink_notes_paper.py <view>      (writes campaign/warmap_art/painted_chart_<view>.jpg)
Views and their coffee: "world" recolours the coffee ring ChatGPT drew; the others get a ring and drops added here."""
import sys, cv2, numpy as np

R = __file__.rsplit("/tools/", 1)[0] + "/"
H, W = 1024, 1536
# view -> (ChatGPT's own coffee marks to turn brown [(x, y, r)], a coffee ring to add (x, y, r) or None, drops to add)
COFFEE = {
    "world": ([(810, 895, 150), (675, 860, 26), (700, 885, 26), (725, 910, 26), (1395, 170, 26), (1505, 180, 26),
               (1525, 250, 26)], None, []),
    "europe": ([], (330, 470, 78), [(430, 430, 8), (410, 545, 6), (250, 400, 5)]),
    "virginia": ([], (1240, 560, 85), [(1120, 520, 8), (1135, 640, 6), (1340, 470, 5)]),
    "amazon": ([], (1180, 170, 85), [(1060, 150, 8), (1090, 250, 6), (1290, 260, 5)]),
    "brazil": ([], (1215, 560, 78), [(1105, 600, 7), (1300, 650, 6), (1290, 470, 5)]),
}


def noise(rng, scale, octaves=4):
    n = np.zeros((H, W), np.float32)
    for o in range(octaves):
        s = scale / (2 ** o)
        small = rng.random((int(H / s) + 2, int(W / s) + 2)).astype(np.float32)
        n += cv2.resize(small, (W, H), interpolation=cv2.INTER_CUBIC) / (2 ** o)
    return n / n.max()


def build(view):
    rng = np.random.default_rng(7)
    ink = cv2.imread(R + "art/campaign/warmap_skins/ink_%s_fit.jpg" % view).astype(np.float32) / 255
    if ink.shape[:2] != (H, W):
        ink = cv2.resize(ink, (W, H))
    a = np.clip((0.90 - ink.mean(2)) / 0.80, 0, 1)          # ink strength (ChatGPT's paper is ~0.93)
    base = np.array([150, 205, 232], np.float32) / 255      # cream (BGR)
    stain = np.array([60, 120, 180], np.float32) / 255      # tea brown (BGR)
    s = np.clip((noise(rng, 220) - 0.55) * 2.2, 0, 1) * 0.35 + (noise(rng, 40, 3) - 0.5) * 0.06
    yy, xx = np.mgrid[0:H, 0:W]
    ex = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)).astype(np.float32)
    s = np.clip(s + np.clip(1 - ex / 90, 0, 1) ** 1.6 * 0.55, 0, 1)
    paper = np.ones((H, W, 3), np.float32) * base
    paper = paper * (1 - s[..., None] * 0.55) + stain * s[..., None] * 0.33
    paper = np.clip(paper - s[..., None] * 0.12, 0, 1)
    paper[:, 766:770] *= 0.86          # the fold down the middle
    paper[510:514, :] *= 0.95
    coffee = np.array([45, 95, 150], np.float32) / 255
    zones, ring, drops = COFFEE.get(view, ([], None, []))
    cm = np.zeros((H, W), np.float32)
    for x, y, r in zones:
        cv2.circle(cm, (x, y), r, 1, -1)
    cm = cv2.GaussianBlur(cm, (31, 31), 0)
    # coffee added here: a ring (stronger on one side, a faint fill) and drops
    add = np.zeros((H, W), np.float32)
    if ring:
        x, y, r = ring
        d = np.hypot(xx - x, yy - y)
        ang = np.arctan2(yy - y, xx - x)
        width = 5 + 3 * np.sin(ang * 3 + 1) + 2 * np.cos(ang * 5)
        rim = np.exp(-((d - r) / np.maximum(width, 2)) ** 2) * (0.55 + 0.35 * np.cos(ang - 0.8))
        fill = (d < r) * 0.10
        add = np.maximum(add, np.clip(rim + fill, 0, 1) * (0.75 + 0.25 * noise(rng, 30, 2)))
    for x, y, r in drops:
        dm = np.zeros((H, W), np.float32)
        cv2.circle(dm, (x, y), r, 0.85, -1)
        add = np.maximum(add, cv2.GaussianBlur(dm, (5, 5), 0))
    paper = paper * (1 - add[..., None] * 0.7) + coffee * add[..., None] * 0.7
    inkcol = np.array([20, 26, 32], np.float32) / 255
    col = inkcol * (1 - cm[..., None]) + coffee * cm[..., None]
    aa = a * (1 - cm * 0.35)
    out = paper * (1 - aa[..., None]) + col * aa[..., None]
    out = (np.clip(out, 0, 1) * 255).astype(np.uint8)
    cv2.imwrite(R + "art/campaign/warmap_skins/ink_%s_paper.jpg" % view, out, [cv2.IMWRITE_JPEG_QUALITY, 92])
    cv2.imwrite(R + "campaign/warmap_art/painted_chart_%s.jpg" % view, out, [cv2.IMWRITE_JPEG_QUALITY, 90])
    print("written", view)


if __name__ == "__main__":
    for v in sys.argv[1:]:
        build(v)
