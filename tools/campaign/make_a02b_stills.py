#!/usr/bin/env python3
"""STAND-IN stills for Act 1's "The Refugee Road" (campaign/stills/a02b_01.jpg .. a02b_05.jpg, 1280 x 853), until the
owner's ChatGPT paintings come (the prompts: docs/campaign_a02b_refugee_road_build.md "Stills"). Drawn simply, with the
helpers of tools/campaign/make_a02_stills.py (copied here):
  01 the camps   = the Reichswald in snow: charcoal huts, tents, smoke, people round a fire under tall pines
  02 the copies  = a small red-plated tower in a forest clearing, two red constructs walking out of the trees
  03 the road    = the column on the forest road, blue machines either side, a woman with a child in front
  04 the line    = dusk at Fürth: purple soldiers digging a palisade across the road, the people going in behind
  05 the barges  = night on the Regnitz: barges with lanterns, families and blue machines aboard
The King's pages reuse c01_01 (the King in Rome).
Rebuild: python3 tools/campaign/make_a02b_stills.py (replace a file by the owner's painting cut to 1280 x 853 to swap it in).
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OUT = os.path.join(ROOT, "campaign", "stills")
W, H = 1280, 853

def grad(top, bottom):
    im = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(im)
    for y in range(H):
        t = y / (H - 1)
        d.line([(0, y), (W, y)], fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return im


def glow(im, x, y, r, col, a=0.55):
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for i in range(12, 0, -1):
        rr = r * i / 12
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=col + (int(255 * a / 12),))
    im.paste(Image.alpha_composite(im.convert("RGBA"), lay).convert("RGB"))


def gear(d, cx, cy, r, col, teeth=10, plate=None):
    pts = []
    for i in range(teeth * 2):
        a = math.pi * i / teeth
        rr = r if i % 2 == 0 else r * 0.82
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    d.polygon(pts, fill=col)
    d.ellipse([cx - r * 0.55, cy - r * 0.55, cx + r * 0.55, cy + r * 0.55], fill=plate or tuple(int(c * 0.7) for c in col))
    d.ellipse([cx - r * 0.15, cy - r * 0.15, cx + r * 0.15, cy + r * 0.15], fill=col)


def snow(im, n=900, seed=3, a=150):
    rnd = random.Random(seed)
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for _ in range(n):
        x, y, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(1, 3.2)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255, a))
    im.paste(Image.alpha_composite(im.convert("RGBA"), lay).convert("RGB"))


def paint(im, seed=1):
    """A little brushwork: soften, then speckle."""
    im = im.filter(ImageFilter.GaussianBlur(1.6))
    rnd = random.Random(seed)
    px = im.load()
    for _ in range(26000):
        x, y = rnd.randrange(W), rnd.randrange(H)
        c = px[x, y]
        k = rnd.uniform(0.9, 1.1)
        px[x, y] = tuple(max(0, min(255, int(v * k))) for v in c)
    return im.filter(ImageFilter.GaussianBlur(0.6))


def houses(d, y0, seed, light=(255, 196, 110), dark=(30, 34, 52), n=11, hmax=180):
    rnd = random.Random(seed)
    x = -20
    while x < W:
        w = rnd.randint(70, 130)
        h = rnd.randint(90, hmax)
        d.rectangle([x, y0 - h, x + w, y0], fill=dark)
        d.polygon([(x - 6, y0 - h), (x + w / 2, y0 - h - w * 0.8), (x + w + 6, y0 - h)], fill=(120, 52, 40))
        d.polygon([(x - 6, y0 - h), (x + w / 2, y0 - h - w * 0.8), (x + w / 2, y0 - h - w * 0.8 + 14), (x + 4, y0 - h + 6)],
                  fill=(232, 238, 250))         # the snow on the roof
        for wy in range(y0 - h + 20, y0 - 20, 38):
            for wx in range(x + 12, x + w - 16, 30):
                if rnd.random() < 0.6:
                    d.rectangle([wx, wy, wx + 12, wy + 16], fill=light)
        x += w + rnd.randint(4, 18)




def figure(d, x, y, coat, h=110, face=(220, 190, 160)):
    """A small standing person: a coat and a head."""
    d.rectangle([x, y, x + 30, y + h], fill=coat)
    d.ellipse([x, y - 32, x + 30, y - 2], fill=face)


def machine(d, x, y, plate, s=1.0):
    """A small brass construct with its enamel plate (blue: the guild's; red: the Machine's)."""
    d.rectangle([x, y, x + 24 * s, y + 38 * s], fill=(182, 142, 70))
    d.rectangle([x + 5 * s, y + 7 * s, x + 19 * s, y + 18 * s], fill=plate)


BLUE, RED, PURPLE = (60, 96, 180), (180, 40, 36), (96, 50, 130)


def red_towers(d, y0, x0=780, n=6, seed=9, col=(120, 46, 40)):
    """Nuremberg on the skyline: red towers and the castle."""
    rnd = random.Random(seed)
    for i in range(n):
        x = x0 + i * 80 + rnd.randint(-10, 10)
        h = rnd.randint(70, 170)
        d.rectangle([x, y0 - h, x + 36, y0], fill=col)
        d.polygon([(x - 6, y0 - h), (x + 18, y0 - h - 44), (x + 42, y0 - h)], fill=(90, 32, 30))




def pines(d, y0, seed, n=14, col=(34, 52, 44), hmin=260, hmax=520, snowy=True):
    rnd = random.Random(seed)
    for _ in range(n):
        x = rnd.randint(-40, W + 40)
        h = rnd.randint(hmin, hmax)
        w = h * 0.32
        d.polygon([(x, y0 - h), (x - w / 2, y0), (x + w / 2, y0)], fill=col)
        if snowy:
            d.polygon([(x, y0 - h), (x - w * 0.18, y0 - h * 0.72), (x + w * 0.12, y0 - h * 0.78)], fill=(226, 232, 244))


def s01():
    """The camps in the Reichswald."""
    im = grad((150, 162, 186), (226, 230, 240))
    d = ImageDraw.Draw(im)
    pines(d, 560, 3, 18, (60, 76, 70), 300, 560)
    d.rectangle([0, 560, W, H], fill=(222, 226, 236))
    for x, y in [(180, 600), (420, 640), (900, 610)]:                                  # tents
        d.polygon([(x, y), (x + 90, y - 110), (x + 180, y)], fill=(176, 160, 132))
        d.polygon([(x + 70, y), (x + 90, y - 60), (x + 110, y)], fill=(70, 56, 44))
    d.polygon([(620, 600), (700, 520), (780, 600)], fill=(62, 54, 48))                  # a charcoal mound
    glow(im, 640, 720, 120, (255, 160, 70), 0.5)
    d = ImageDraw.Draw(im)
    d.polygon([(620, 740), (640, 690), (660, 740)], fill=(255, 190, 90))                # the fire
    for i, x in enumerate([520, 570, 700, 740, 800]):
        figure(d, x, 640 + (i % 2) * 20, [(90, 70, 60), (70, 76, 100), (110, 84, 60)][i % 3], 90)
    for i in range(6):                                                                  # the smoke
        d.ellipse([630 + i * 14, 560 - i * 70, 690 + i * 22, 610 - i * 70], fill=(170, 172, 180))
    snow(im, 600, 5)
    return paint(im, 1)


def s02():
    """A copy in a clearing."""
    im = grad((96, 104, 120), (196, 200, 210))
    d = ImageDraw.Draw(im)
    pines(d, 600, 7, 16, (40, 52, 48), 320, 600)
    d.ellipse([300, 520, 980, 760], fill=(214, 218, 228))                               # the clearing
    d.rectangle([570, 300, 710, 620], fill=(150, 112, 60))                              # the copy: a small tower
    d.polygon([(560, 300), (640, 220), (720, 300)], fill=(120, 40, 36))
    gear(d, 640, 380, 54, (196, 150, 76), 12, RED)
    glow(im, 640, 380, 130, (255, 80, 60), 0.35)
    d = ImageDraw.Draw(im)
    machine(d, 430, 610, RED, 2.0)
    machine(d, 820, 630, RED, 2.0)
    snow(im, 500, 9)
    return paint(im, 2)


def s03():
    """The column on the road."""
    im = grad((170, 178, 196), (228, 230, 238))
    d = ImageDraw.Draw(im)
    pines(d, 500, 11, 14, (70, 86, 80), 220, 420)
    d.polygon([(560, 500), (720, 500), (1100, H), (180, H)], fill=(170, 160, 150))      # the road
    rnd = random.Random(4)
    for i in range(16):                                                                 # the people, going away
        t = i / 16
        x = 640 + rnd.randint(-90, 90) * (1 - t * 0.6)
        y = 760 - t * 240
        s = 1.0 - t * 0.6
        figure(d, x, y, [(96, 76, 64), (70, 74, 96), (120, 96, 70), (90, 60, 60)][i % 4], 80 * s)
    for x, y in [(260, 700), (330, 620), (1000, 700), (930, 620)]:                      # the guild's machines either side
        machine(d, x, y, BLUE, 2.2)
    figure(d, 600, 700, (80, 40, 50), 120)                                              # Frau Ebner and her child
    figure(d, 640, 760, (130, 90, 60), 60)
    snow(im, 700, 13)
    return paint(im, 3)


def s04():
    """The line at Fürth, at dusk."""
    im = grad((70, 64, 92), (196, 150, 130))
    d = ImageDraw.Draw(im)
    houses(d, 520, 21, n=9, hmax=150)
    d.rectangle([0, 520, W, H], fill=(196, 190, 196))
    for x in range(80, W, 44):                                                          # the palisade, a gap on the road
        if 560 < x < 720:
            continue
        d.polygon([(x, 700), (x + 14, 560), (x + 28, 700)], fill=(110, 80, 54))
    for x in [200, 330, 900, 1040]:
        figure(d, x, 720, PURPLE, 100)
    for i in range(6):
        figure(d, 600 + i * 18, 600 - i * 6, (100, 80, 66), 60)
    machine(d, 560, 740, BLUE, 2.0)
    machine(d, 700, 740, BLUE, 2.0)
    return paint(im, 4)


def s05():
    """The barges on the Regnitz, at night."""
    im = grad((20, 24, 44), (40, 50, 76))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 520, W, H], fill=(30, 40, 62))                                      # the river
    for x, y in [(160, 600), (620, 650), (1000, 590)]:
        d.polygon([(x, y), (x + 300, y), (x + 260, y + 60), (x + 40, y + 60)], fill=(70, 52, 38))
        glow(im, x + 150, y - 20, 50, (255, 200, 120), 0.6)
        d = ImageDraw.Draw(im)
        for i in range(4):
            figure(d, x + 40 + i * 50, y - 60, (90, 76, 70), 50)
        machine(d, x + 240, y - 50, BLUE, 1.4)
    houses(d, 520, 31, light=(255, 200, 110), n=8, hmax=120)
    return paint(im, 5)


for i, fn in enumerate([s01, s02, s03, s04, s05], 1):
    p = os.path.join(OUT, "a02b_%02d.jpg" % i)
    fn().convert("RGB").save(p, quality=86)
    print("wrote", os.path.normpath(p))
