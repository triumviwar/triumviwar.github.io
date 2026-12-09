#!/usr/bin/env python3
"""Cut the ChatGPT sheet of THE GEAR TOWER (docs/clockwork_gear_links.md "The gear tower") into the game's pictures.

The sheet (prompt T1, a flat plain background that is keyed out) holds three pieces side by side, left to right:
  1. the tower's FRAME: one stretch of the lattice standing upright (two iron rails, cross braces, rungs, the brass drive
     shaft up the middle) whose top and bottom edges join, so the game repeats it up the tower;
  2. the FOOT: the riveted iron plinth with its brass bearing that stands on the bottom cog's hub;
  3. the CAP: the gearbox on top, over the top cog's hub.

    python3 tools/clockwork/import_link_tower.py art/redraws/gear_links/link_tower_chatgpt.png [--rows y0,y1]
    python3 tools/clockwork/import_link_tower.py --stub art/redraws/gear_links/link_tower_broken_chatgpt.png

--stub cuts prompt T2's single picture (the snapped tower standing on its foot, the fallen cog NOT in it: the game lays the
painted link_gear_fallen.png beside it) into assets/gear/link_tower_stub.png (54 px wide: 2x the game's 27).

--rows keeps only that band of the frame (sheet pixels, from the frame's top) when ChatGPT drew more than one clean repeat
or ragged ends: pick two rows on matching rungs so the stretch tiles.

Writes assets/gear/link_tower_frame.png, link_tower_foot.png, link_tower_cap.png at twice the game's size (the game draws
the frame 22 px wide, the foot 26 px, the cap 22 px: GearLinks.TOWER_W). With them in place scripts/gear_links.gd draws
them instead of the code-drawn tower (GearLinks._load_art); delete them to go back. Then run
`godot --headless --import --path .` and tools/shot_gear_links.gd to look.
"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WIDTH = {"link_tower_frame.png": 44, "link_tower_foot.png": 52, "link_tower_cap.png": 46, "link_tower_stub.png": 54}   # px: 2x GearLinks' sizes


def key(path):
    a = np.asarray(Image.open(path).convert("RGBA")).astype(int)
    bg = a[2, 2, :3]
    fg = (np.abs(a[:, :, :3] - bg).sum(axis=2) > 60) & (a[:, :, 3] > 32)
    fg = ndimage.binary_opening(fg, iterations=1) | (fg & ndimage.binary_dilation(ndimage.binary_opening(fg, iterations=1), iterations=1))
    return a, fg


def save(a, m, name):
    ys, xs = np.nonzero(m)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    c = a[y0:y1, x0:x1].copy()
    c[~m[y0:y1, x0:x1], 3] = 0
    img = Image.fromarray(c.astype(np.uint8), "RGBA")
    w = WIDTH[name]
    h = max(1, round(img.height * w / float(img.width)))
    img.resize((w, h), Image.LANCZOS).save(os.path.join(ROOT, "assets", "gear", name))
    print("wrote %s %dx%d" % (name, w, h))


def main():
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        sys.exit(1)
    if args[0] == "--stub":
        a, fg = key(args[1])
        lab, n = ndimage.label(fg)
        if n > 1:
            sizes = ndimage.sum(fg, lab, range(1, n + 1))
            fg = ndimage.binary_dilation(lab == (1 + int(np.argmax(sizes))), iterations=6) & fg   # (the stub, its sparks)
        save(a, fg, "link_tower_stub.png")
        return
    rows = None
    if "--rows" in args:
        rows = tuple(int(v) for v in args[args.index("--rows") + 1].split(","))
    im = Image.open(args[0]).convert("RGBA")
    a = np.asarray(im).astype(int)
    bg = a[2, 2, :3]
    fg = (np.abs(a[:, :, :3] - bg).sum(axis=2) > 60) & (a[:, :, 3] > 32)
    fg = ndimage.binary_opening(fg, iterations=1) | (fg & ndimage.binary_dilation(ndimage.binary_opening(fg, iterations=1), iterations=1))
    # the three pieces: the columns with paint, split at the two widest empty gaps
    cols = fg.any(axis=0)
    runs, x = [], 0
    W = fg.shape[1]
    while x < W:
        if cols[x]:
            x0 = x
            while x < W and cols[x]:
                x += 1
            runs.append([x0, x])
        else:
            x += 1
    while len(runs) > 3:
        gaps = [runs[i + 1][0] - runs[i][1] for i in range(len(runs) - 1)]
        i = int(np.argmin(gaps))
        runs[i] = [runs[i][0], runs[i + 1][1]]
        del runs[i + 1]
    if len(runs) != 3:
        sys.exit("expected three pieces side by side, found %d" % len(runs))
    for name, (x0, x1) in zip(["link_tower_frame.png", "link_tower_foot.png", "link_tower_cap.png"], runs):
        m = fg[:, x0:x1]
        ys = np.nonzero(m.any(axis=1))[0]
        y0, y1 = ys.min(), ys.max() + 1
        if name == "link_tower_frame.png" and rows is not None:
            y0, y1 = y0 + rows[0], y0 + rows[1]
        c = a[y0:y1, x0:x1].copy()
        c[~m[y0:y1], 3] = 0
        img = Image.fromarray(c.astype(np.uint8), "RGBA")
        w = WIDTH[name]
        h = max(1, round(img.height * w / float(img.width)))
        img.resize((w, h), Image.LANCZOS).save(os.path.join(ROOT, "assets", "gear", name))
        print("wrote %s %dx%d" % (name, w, h))


if __name__ == "__main__":
    main()
