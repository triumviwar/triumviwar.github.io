"""(map-pool-remake, docs/map_pool_remake.md) Labelled map pictures from tools/map_pool_check.gd's output: each hall spot
outlined (white: a main, cyan: a natural, gold: the others) with its ways in and room; one picture a map and a contact
sheet of them all.
   python3 tools/study/map_pool_sheet.py <dir of map_pool_check output> <out dir> [--sheet name.jpg] [ids...]"""
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

COL = {"main": (255, 255, 255), "nat": (80, 230, 255), "third": (255, 205, 70)}


def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf"):
        if os.path.exists(p):
            return ImageFont.truetype(p, sz)
    return ImageFont.load_default()


def one(src, mid):
    d = json.load(open(os.path.join(src, mid + ".json")))
    im = Image.open(os.path.join(src, mid + ".png")).convert("RGB")
    k = im.width // d["size"][0]
    dr = ImageDraw.Draw(im)
    f = font(max(10, k * 3))
    for s in d["sites"]:
        x, y = s["c"]
        col = COL[s["kind"]]
        box = (x * k - 2, y * k - 2, (x + 5) * k + 2, (y + 4) * k + 2)
        dr.rectangle(box, outline=(0, 0, 0), width=5)
        dr.rectangle(box, outline=col, width=3)
        if s["kind"] != "main":
            t = "%dw %d%%" % (s.get("ways", 0), round(100 * s.get("room", 0)))
            dr.text((box[0], box[3] + 1), t, fill=col, font=f, stroke_width=2, stroke_fill=(0, 0, 0))
        else:
            dr.text((box[0], box[3] + 1), "P%d" % (s.get("player", 0) + 1), fill=col, font=f, stroke_width=2, stroke_fill=(0, 0, 0))
    head = "%s  (%s, %dx%d, %s)%s" % (d["name"], d["mode"], d["size"][0], d["size"][1], d["biome"],
                                      "" if not d["mirror"] else "  MIRROR DIFF %s" % d["mirror"])
    out = Image.new("RGB", (im.width, im.height + 34), (20, 20, 24))
    out.paste(im, (0, 34))
    ImageDraw.Draw(out).text((6, 6), head, fill=(235, 235, 235), font=font(20))
    return out


def main():
    a = [x for i, x in enumerate(sys.argv) if i > 0 and not x.startswith("--") and sys.argv[i - 1] != "--sheet"]
    src, dst = a[0], a[1]
    ids = a[2:] or sorted(f[:-5] for f in os.listdir(src) if f.endswith(".json"))
    sheet_name = sys.argv[sys.argv.index("--sheet") + 1] if "--sheet" in sys.argv else None
    os.makedirs(dst, exist_ok=True)
    pics = []
    for mid in ids:
        if mid == sheet_name:
            continue
        p = one(src, mid)
        p.save(os.path.join(dst, mid + ".jpg"), quality=86)
        pics.append(p)
    if sheet_name and pics:
        cell = 560
        cols = 4
        rows = (len(pics) + cols - 1) // cols
        sh = Image.new("RGB", (cols * cell, rows * cell), (14, 14, 18))
        for i, p in enumerate(pics):
            q = p.copy()
            q.thumbnail((cell - 8, cell - 8))
            sh.paste(q, ((i % cols) * cell + 4, (i // cols) * cell + 4))
        sh.save(os.path.join(dst, sheet_name), quality=84)


if __name__ == "__main__":
    main()
