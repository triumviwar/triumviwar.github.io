"""The cliff shafts' painted parts (assets/gear/link_*.png) in the ground gears' brass (owner 2026-12-09: "not matching
the gears, it's a different colour"). Each channel is scaled so the bright brass of the link parts matches the bright
brass of the gear rings (assets/gear/band_small.png); the dark iron is darkened a little to match the rings' darker
look. Run after tools/clockwork/import_link_parts.py. Running it again changes nothing (it checks the colours first).

    python3 tools/clockwork/match_link_brass.py
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GEAR = os.path.join(ROOT, "assets", "gear")
PARTS = ["link_gear_0", "link_gear_1", "link_gear_2", "link_gear_3", "link_shaft", "link_socket", "link_stump",
         "link_gear_fallen"]
DARK = 0.85          # the iron and shadows, a little darker (the rings are darker overall)


def bright_mean(a):
    m = a[..., 3] > 200
    px = a[m][:, :3]
    b = px[px.sum(1) > 250]
    return b.mean(0) if len(b) else None


def main():
    ring = np.asarray(Image.open(os.path.join(GEAR, "band_small.png")).convert("RGBA")).astype(float)
    target = bright_mean(ring)
    ref = np.asarray(Image.open(os.path.join(GEAR, "link_gear_0.png")).convert("RGBA")).astype(float)
    src = bright_mean(ref)
    k = target / src
    if np.all(np.abs(k - 1.0) < 0.04):
        print("the link parts already match the rings' brass: nothing to do")
        return
    for name in PARTS:
        p = os.path.join(GEAR, name + ".png")
        if not os.path.exists(p):
            continue
        a = np.asarray(Image.open(p).convert("RGBA")).astype(float)
        rgb = a[..., :3] * k
        lum = a[..., :3].sum(-1, keepdims=True)
        rgb = np.where(lum < 200, rgb * DARK, rgb)
        a[..., :3] = np.clip(rgb, 0, 255)
        Image.fromarray(a.astype(np.uint8), "RGBA").save(p)
        print("recoloured", name)
    print("scale per channel", k.round(3))


if __name__ == "__main__":
    main()
