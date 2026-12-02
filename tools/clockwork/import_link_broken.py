#!/usr/bin/env python3
"""Cut the ChatGPT sheet of the broken cliff shaft and the empty socket (docs/clockwork_gear_links.md "The art to paint")
into the game's pictures. The sheet (flat navy, keyed out): left the snapped shaft's stump in its bearing block (with
smoke and sparks) and the fallen cracked gear beside it, right the empty socket plate.

    python3 tools/clockwork/import_link_broken.py art/redraws/gear_links/link_broken_socket_chatgpt.png [--gear cx,cy,rx,ry]

ChatGPT drew the fallen gear touching the stump's block, so the gear is told apart by an ellipse round it (--gear, in
the sheet's pixels; the default fits link_broken_socket_chatgpt.png): left-hand pixels inside it are the gear, the rest
(block, stump, smoke, sparks) the stump.

Writes assets/gear/link_stump.png, link_gear_fallen.png and link_socket.png, scaled by the same factor as the gear
frames (the fallen gear as wide as link_gear_0.png), so the parts keep their sizes to each other.
"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def main():
    args = sys.argv[1:]
    gear_e = (342.0, 391.0, 130.0, 106.0)
    if "--gear" in args:
        gear_e = tuple(float(v) for v in args[args.index("--gear") + 1].split(","))
    im = Image.open(args[0]).convert("RGBA")
    a = np.asarray(im).astype(int)
    bg = a[2, 2, :3]
    fg = np.abs(a[:, :, :3] - bg).sum(axis=2) > 70
    fg = ndimage.binary_opening(fg, iterations=1) | (fg & ndimage.binary_dilation(ndimage.binary_opening(fg, iterations=1), iterations=1))
    H, W = fg.shape
    yy, xx = np.mgrid[0:H, 0:W]
    cx, cy, rx, ry = gear_e
    in_gear = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0
    right = xx > W * 0.55
    masks = {
        "link_gear_fallen.png": fg & in_gear & ~right,
        "link_stump.png": fg & ~in_gear & ~right,
        "link_socket.png": fg & right,
    }
    ref = Image.open(os.path.join(ROOT, "assets", "gear", "link_gear_0.png"))
    k = None
    for name in ["link_gear_fallen.png", "link_stump.png", "link_socket.png"]:
        m = masks[name]
        ys, xs = np.nonzero(m)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        c = a[y0:y1, x0:x1].copy()
        c[~m[y0:y1, x0:x1], 3] = 0
        img = Image.fromarray(c.astype(np.uint8), "RGBA")
        if k is None:
            k = ref.width / float(img.width)   # the fallen gear as wide as the turning gear's frames
        img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS).save(os.path.join(ROOT, "assets", "gear", name))
    print("wrote link_stump, link_gear_fallen, link_socket (scale %.3f)" % k)


if __name__ == "__main__":
    main()
