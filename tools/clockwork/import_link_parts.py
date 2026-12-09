#!/usr/bin/env python3
"""Cut the ChatGPT sheet of the cliff shaft's parts (docs/clockwork_gear_links.md "The art to paint") into the game's
pictures: row 1 = four copies of the flat gear, each turned a quarter tooth (a turning loop), row 2 = the brass drive
shaft lying flat. Background: flat navy (keyed out).

    python3 tools/clockwork/import_link_parts.py art/redraws/gear_links/link_parts_chatgpt.png

Writes assets/gear/link_gear_0..3.png (the gear, GEAR_W px wide) and assets/gear/link_shaft.png (SHAFT_W px long);
GearLinks.draw_shaft uses them when they exist (else its code drawing). Run the Godot import after.
"""
import os, sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GEAR_W = 64
SHAFT_W = 128


def keyed(im, tol=70):
    im = im.convert("RGBA")
    px = im.load()
    bg = px[2, 2]
    for y in range(im.height):
        for x in range(im.width):
            p = px[x, y]
            if abs(p[0] - bg[0]) + abs(p[1] - bg[1]) + abs(p[2] - bg[2]) <= tol:
                px[x, y] = (0, 0, 0, 0)
    return im


def spans(mask, n):
    """Runs of True in a list (columns or rows that hold something)."""
    out, start = [], None
    for i, v in enumerate(mask + [False]):
        if v and start is None:
            start = i
        elif not v and start is not None:
            if i - start >= n:
                out.append((start, i))
            start = None
    return out


def main():
    im = keyed(Image.open(sys.argv[1]))
    a = im.split()[3]
    W, H = im.size
    rows = spans([any(a.getpixel((x, y)) > 40 for x in range(0, W, 2)) for y in range(H)], 8)
    if len(rows) < 2:
        raise SystemExit("expected two rows (gears, shaft), found %d" % len(rows))
    gy0, gy1 = rows[0]
    sy0, sy1 = rows[-1]
    gear_row = im.crop((0, gy0, W, gy1))
    cols = spans([any(gear_row.split()[3].getpixel((x, y)) > 40 for y in range(gear_row.height)) for x in range(W)], 8)
    if len(cols) != 4:
        raise SystemExit("expected four gears in row 1, found %d" % len(cols))
    out = os.path.join(ROOT, "assets", "gear")
    gw = max(c[1] - c[0] for c in cols)
    for i, (x0, x1) in enumerate(cols):
        g = gear_row.crop((x0, 0, x1, gear_row.height))
        g = g.crop(g.getbbox())
        # every frame on the same canvas, centred, so the loop doesn't wobble
        canvas = Image.new("RGBA", (gw, g.height), (0, 0, 0, 0))
        canvas.alpha_composite(g, ((gw - g.width) // 2, 0))
        k = GEAR_W / float(gw)
        canvas.resize((GEAR_W, max(1, round(canvas.height * k))), Image.LANCZOS).save(os.path.join(out, "link_gear_%d.png" % i))
    s = im.crop((0, sy0, W, sy1))
    s = s.crop(s.getbbox())
    k = SHAFT_W / float(s.width)
    s.resize((SHAFT_W, max(1, round(s.height * k))), Image.LANCZOS).save(os.path.join(out, "link_shaft.png"))
    print("wrote link_gear_0..3 and link_shaft; now run tools/clockwork/match_link_brass.py (the rings' brass)")


if __name__ == "__main__":
    main()
