#!/usr/bin/env python3
"""UNIT SIZES, step 2 (docs/unit_sizes.md): what each unit draws, from the picture pairs tools/shot_unit_sizes.gd saved.

    python3 tools/unit_sizes_measure.py <out dir>

For each pair (out/raw/<id>_<face>_a.png without the unit, _b.png with it) the pixels that changed by more than a
little are the unit; pixels that only got DARKER by one even factor are its shadow and are left out. Only one blob of
changed pixels counts (grown across gaps of up to 3 px): on the ground the biggest one that comes near its feet, for a
flyer the biggest one, so a musician's ring or a flicker far off is not taken. The box is turned into game px (screen px / z) measured from its feet: top = how far above the feet it
reaches, bottom = how far above the feet its lowest pixel is (0 for one standing; a flyer's gap), left/right of the
feet, w/h. Writes out/unit_sizes.json (unit_sizes_raw.json + the numbers) and out/unit_sizes.tsv.
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage


def measure(a_path, b_path, cx, cy, z, air=False, radius=10.0):
    a = np.asarray(Image.open(a_path).convert("RGB"), dtype=np.float32) / 255.0
    b = np.asarray(Image.open(b_path).convert("RGB"), dtype=np.float32) / 255.0
    d = np.abs(a - b).sum(axis=2)
    changed = d >= 0.12
    ma = a.mean(axis=2)
    mb = b.mean(axis=2)
    k = np.where(ma > 0.02, mb / np.maximum(ma, 1e-6), 1.0)
    shadow = changed & (mb < ma) & (k > 0.25) & (k < 0.97)
    for ch in range(3):
        shadow &= np.abs(b[:, :, ch] - a[:, :, ch] * k) < 0.035
    body = changed & ~shadow
    out = {"shadow_px": int(shadow.sum())}
    if not body.any():
        out["n"] = 0
        return out
    grown = ndimage.binary_dilation(body, iterations=1, structure=np.ones((3, 3), bool))
    lab, n = ndimage.label(grown, structure=np.ones((3, 3), bool))
    ys, xs = np.nonzero(body)
    if air:
        # a flyer: its biggest blob (the one nearest its feet can be a speck of its shadow's edge or a hanging bomb)
        sizes = ndimage.sum(body, lab, range(1, n + 1))
        keep = (lab == int(np.argmax(sizes)) + 1) & body
    else:
        # on the ground: the biggest blob that comes near its feet (within 1.6 x its radius, 30 px at least): its own
        # body, not a ring drawn round it (a musician's, the Brood Mother's) or a marker over it
        near = (xs - cx) ** 2 + (ys - cy) ** 2 <= (max(30.0, 1.6 * radius) * z) ** 2
        cand = set(int(v) for v in lab[ys[near], xs[near]])
        if not cand:
            i = np.argmin((xs - cx) ** 2 + (ys - cy) ** 2)
            cand = {int(lab[ys[i], xs[i]])}
        sizes = {c: float(((lab == c) & body).sum()) for c in cand}
        keep = (lab == max(sizes, key=sizes.get)) & body
    ys, xs = np.nonzero(keep)
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    out.update({
        "n": int(keep.sum()),
        "top": round((cy - y0) / z, 1),
        "bottom": round((cy - y1) / z, 1),
        "left": round((cx - x0) / z, 1),
        "right": round((x1 - cx) / z, 1),
        "w": round((x1 - x0 + 1) / z, 1),
        "h": round((y1 - y0 + 1) / z, 1),
        "area": round(keep.sum() / (z * z), 0),
    })
    return out


def main():
    out = sys.argv[1]
    res = json.load(open(os.path.join(out, "unit_sizes_raw.json")))
    for uid, o in res.items():
        for face in ("e", "s", "se"):
            f = o.get(face, {})
            if "raw" not in f:
                continue
            m = measure(os.path.join(out, "raw", f["raw"] + "_a.png"), os.path.join(out, "raw", f["raw"] + "_b.png"),
                        f["cx"], f["cy"], f["z"], bool(o.get("air")), float(o.get("radius", 10) or 10))
            f.update(m)
    json.dump(res, open(os.path.join(out, "unit_sizes.json"), "w"), indent=1)
    cols = ["id", "label", "faction", "air", "radius", "art_scale", "E_top", "E_bottom", "E_w", "E_h", "S_w", "S_top",
            "SE_w", "SE_top", "E_area", "sprite_e_h", "sprite_e_w"]
    lines = ["\t".join(cols)]
    for uid, o in res.items():
        E, S, SE = o.get("e", {}), o.get("s", {}), o.get("se", {})
        sp = o.get("sprite_e", {}) or {}
        row = [uid, o["label"], o["faction"], "air" if o.get("air") else "", o.get("radius", ""), o.get("art_scale", ""),
               E.get("top", ""), E.get("bottom", ""), E.get("w", ""), E.get("h", ""), S.get("w", ""), S.get("top", ""),
               SE.get("w", ""), SE.get("top", ""), E.get("area", ""),
               round(sp.get("h", 0), 1) if sp else "", round(sp.get("w", 0), 1) if sp else ""]
        lines.append("\t".join(str(x) for x in row))
    open(os.path.join(out, "unit_sizes.tsv"), "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))


if __name__ == "__main__":
    main()
