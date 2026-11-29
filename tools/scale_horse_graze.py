"""Shrink the riderless horse's GRAZE strips to the size of its idle and walk strips (owner 2026-11-29: the horse
grazing alone sideways was drawn too big). Each 98x70 frame is scaled about the feet anchor (49, 66) by SCALE[dir]
(measured: the silhouette's area against idle, the grazing pose's lowered head kept a little larger), with
premultiplied Lanczos. Then run  python3 tools/import_horse_coats.py --only horse  for the coat masks.
Run once: the strips in assets/units/horse/ are overwritten (originals in git before 0.38.260)."""
import os
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SCALE = {"e": 0.77, "se": 0.77, "s": 0.85, "ne": 0.9, "n": 0.92}
CW, CH, AX, AY = 98, 70, 49, 66

for d, k in SCALE.items():
    p = os.path.join(ROOT, "assets/units/horse/graze_%s.png" % d)
    im = Image.open(p).convert("RGBA")
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    for i in range(im.size[0] // CW):
        f = np.array(im.crop((i * CW, 0, i * CW + CW, CH))).astype(np.float64) / 255.0
        f[:, :, :3] *= f[:, :, 3:4]                      # premultiply
        big = Image.fromarray((f * 255).round().astype(np.uint8), "RGBA")
        w, h = max(1, round(CW * k)), max(1, round(CH * k))
        sm = np.array(big.resize((w, h), Image.LANCZOS)).astype(np.float64) / 255.0
        a = np.clip(sm[:, :, 3:4], 0, 1)
        sm[:, :, :3] = np.where(a > 0.004, sm[:, :, :3] / np.maximum(a, 1e-6), 0)
        sm = Image.fromarray((np.clip(sm, 0, 1) * 255).round().astype(np.uint8), "RGBA")
        out.alpha_composite(sm, (i * CW + round(AX - AX * k), round(AY - AY * k)))
    out.save(p)
    print(d, k)
