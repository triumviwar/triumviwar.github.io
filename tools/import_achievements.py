#!/usr/bin/env python3
"""Bring the owner's painted achievement badges into the game (docs/achievements.md "The badges").

Put each picture from ChatGPT at art/achievements/<id>.png (the ids are in docs/achievements.md, e.g.
art/achievements/iron_crown.png). Then run:
    python3 tools/import_achievements.py            (every picture found)
    python3 tools/import_achievements.py iron_crown  (only these ids)
It writes:
  assets/achievements/<id>.png         256 x 256, cut to a circle (the game draws it; locked = black and white in code)
  art/achievements/steam/ACH_<ID>.jpg          64 x 64 for Steamworks' "achieved" icon
  art/achievements/steam/ACH_<ID>_locked.jpg   64 x 64 black and white, darker: Steamworks' "unachieved" icon
Then open the project once in Godot (or run godot --headless --import) so the new pictures are imported.
An id with no picture keeps the stand-in badge drawn in code (scripts/ui/ach_badge.gd).
"""
import os, re, sys
from PIL import Image, ImageDraw, ImageEnhance, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, "art", "achievements")
OUT = os.path.join(ROOT, "assets", "achievements")
STEAM = os.path.join(SRC, "steam")


def ids():
    text = open(os.path.join(ROOT, "scripts", "achievements.gd"), encoding="utf-8").read()
    return re.findall(r'\{"id": "([a-z_0-9]+)"', text)


def square(im):
    w, h = im.size
    s = min(w, h)
    return im.crop(((w - s) // 2, (h - s) // 2, (w - s) // 2 + s, (h - s) // 2 + s))


def circle(im, size):
    im = square(im.convert("RGBA")).resize((size, size), Image.LANCZOS)
    mask = Image.new("L", (size * 4, size * 4), 0)
    ImageDraw.Draw(mask).ellipse((2, 2, size * 4 - 3, size * 4 - 3), fill=255)
    mask = mask.resize((size, size), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(im, (0, 0), mask)
    return out


def main():
    known = ids()
    want = sys.argv[1:] or known
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(STEAM, exist_ok=True)
    done = 0
    for aid in want:
        if aid not in known:
            print("unknown id:", aid)
            continue
        src = os.path.join(SRC, aid + ".png")
        if not os.path.exists(src):
            continue
        im = Image.open(src)
        circle(im, 256).save(os.path.join(OUT, aid + ".png"))
        name = "ACH_" + aid.upper()
        small = square(im.convert("RGB")).resize((64, 64), Image.LANCZOS)
        small.save(os.path.join(STEAM, name + ".jpg"), quality=92)
        grey = ImageEnhance.Brightness(ImageOps.grayscale(small)).enhance(0.75).convert("RGB")
        grey.save(os.path.join(STEAM, name + "_locked.jpg"), quality=92)
        done += 1
        print("imported", aid)
    print("%d badge(s) imported; %d achievements have none yet" % (done, len([a for a in known if not os.path.exists(os.path.join(OUT, a + ".png"))])))


if __name__ == "__main__":
    main()
