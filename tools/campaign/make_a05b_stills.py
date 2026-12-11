#!/usr/bin/env python3
"""STAND-IN stills for Act 1's "The Long Way Down" (campaign/stills/a05b_01.jpg, a05b_02.jpg, 1280 x 853), until the
owner's ChatGPT paintings come (the prompts: docs/campaign_a05b_long_way_build.md "Stills"). Drawn simply; the small
helpers are copied from tools/campaign/make_a05_stills.py (importing it would redraw a05's stills):
  a05b_01 the village = Santa Luzia by day: thatched houses on stilts, a chapel, villagers pulling palm thatch over a
                        cage cart
  a05b_02 the ford    = cage carts wading a forest stream, musketeers on the bank, eyes in the trees
The other pages reuse a05's (a05_01 camp, a05_02 taking, a05_04 landing, a05_05 the Sire) and b01_08 (the King).
Rebuild: python3 tools/campaign/make_a05b_stills.py (replace a file by the owner's painting cut to 1280 x 853 to swap it in).
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OUT = os.path.join(ROOT, "campaign", "stills")
W, H = 1280, 853
PURPLE = (92, 50, 120)
YELLOW = (190, 160, 70)        # the party's touch of the station's yellow
GREEN = (88, 200, 70)          # the Brood's venom green
SCALE = (92, 82, 52)           # olive-brown scales
ROCK = (150, 112, 86)          # the tepui's sandstone


def grad(top, bottom, h=H):
    im = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(im)
    for y in range(H):
        t = min(1.0, y / max(1, h - 1))
        d.line([(0, y), (W, y)], fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return im


def glow(im, x, y, r, col, a=0.55):
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for i in range(12, 0, -1):
        rr = r * i / 12
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=col + (int(255 * a / 12),))
    im.paste(Image.alpha_composite(im.convert("RGBA"), lay).convert("RGB"))


def mist(im, n=40, seed=5, a=60, y0=0, y1=H):
    rnd = random.Random(seed)
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for _ in range(n):
        x, y = rnd.uniform(-100, W + 100), rnd.uniform(y0, y1)
        r = rnd.uniform(120, 300)
        d.ellipse([x - r, y - r * 0.35, x + r, y + r * 0.35], fill=(225, 228, 232, a))
    lay = lay.filter(ImageFilter.GaussianBlur(30))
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


def trees(d, y0, seed, col=(36, 66, 40), n=40, hmin=120, hmax=300):
    rnd = random.Random(seed)
    for _ in range(n):
        x = rnd.uniform(-40, W + 40)
        h = rnd.uniform(hmin, hmax)
        d.rectangle([x - 5, y0 - h, x + 5, y0], fill=tuple(max(0, c - 8) for c in col))
        for k in range(4):
            r = rnd.uniform(36, 70)
            cx, cy = x + rnd.uniform(-40, 40), y0 - h + rnd.uniform(-30, 20)
            d.ellipse([cx - r, cy - r * 0.7, cx + r, cy + r * 0.7], fill=tuple(min(255, c + rnd.randint(-6, 10)) for c in col))


def person(d, x, y, h, coat, head=(214, 176, 140), hat=None):
    d.polygon([(x - h * 0.16, y), (x - h * 0.12, y - h * 0.62), (x + h * 0.12, y - h * 0.62), (x + h * 0.16, y)], fill=coat)
    d.ellipse([x - h * 0.08, y - h * 0.8, x + h * 0.08, y - h * 0.63], fill=head)
    if hat:
        d.ellipse([x - h * 0.16, y - h * 0.8, x + h * 0.16, y - h * 0.74], fill=hat)


def creature(d, x, y, s, frill=True, col=SCALE):
    d.ellipse([x - 80 * s, y - 34 * s, x + 60 * s, y + 14 * s], fill=col)
    d.polygon([(x - 70 * s, y - 10 * s), (x - 190 * s, y + 10 * s), (x - 70 * s, y + 6 * s)], fill=col)
    d.polygon([(x + 40 * s, y - 24 * s), (x + 90 * s, y - 80 * s), (x + 110 * s, y - 70 * s), (x + 70 * s, y - 10 * s)], fill=col)
    d.ellipse([x + 80 * s, y - 100 * s, x + 140 * s, y - 64 * s], fill=col)
    if frill:
        for i in range(7):
            a = math.radians(150 + i * 22)
            px, py = x + 92 * s, y - 80 * s
            d.polygon([(px, py), (px + math.cos(a) * 46 * s, py + math.sin(a) * 46 * s),
                       (px + math.cos(a + 0.2) * 22 * s, py + math.sin(a + 0.2) * 22 * s)], fill=GREEN)


def tepui(d, x0, x1, top, base, col=ROCK):
    """A flat-topped mountain with sheer sides."""
    d.polygon([(x0, base), (x0 + 40, top + 20), (x0 + 70, top), (x1 - 70, top), (x1 - 40, top + 20), (x1, base)], fill=col)
    for i in range(14):
        x = x0 + 60 + i * (x1 - x0 - 120) / 14
        d.line([(x, top + 10), (x - 8, base)], fill=tuple(c - 22 for c in col), width=3)




def cart(d, x, y, s, beast=True):
    """A cage cart: a wooden bed on two wheels, iron bars, an ox in front (to the left)."""
    d.rectangle([x - 90 * s, y - 20 * s, x + 90 * s, y], fill=(96, 66, 40))
    for wx in (x - 60 * s, x + 60 * s):
        d.ellipse([wx - 26 * s, y - 14 * s, wx + 26 * s, y + 38 * s], outline=(60, 40, 24), width=max(2, int(6 * s)))
    if beast:
        d.ellipse([x - 60 * s, y - 90 * s, x + 50 * s, y - 24 * s], fill=SCALE)
        d.polygon([(x + 30 * s, y - 70 * s), (x + 60 * s, y - 100 * s), (x + 50 * s, y - 60 * s)], fill=GREEN)
    for i in range(9):
        bx = x - 80 * s + i * 20 * s
        d.line([(bx, y - 110 * s), (bx, y - 20 * s)], fill=(50, 50, 54), width=max(2, int(5 * s)))
    d.line([(x - 84 * s, y - 110 * s), (x + 84 * s, y - 110 * s)], fill=(50, 50, 54), width=max(2, int(7 * s)))
    d.ellipse([x - 200 * s, y - 70 * s, x - 100 * s, y - 10 * s], fill=(120, 96, 70))       # the ox
    d.rectangle([x - 190 * s, y - 20 * s, x - 180 * s, y + 20 * s], fill=(100, 80, 60))
    d.rectangle([x - 120 * s, y - 20 * s, x - 110 * s, y + 20 * s], fill=(100, 80, 60))


def gear(d, x, y, r, col):
    for i in range(10):
        a = i * math.pi / 5
        d.line([(x, y), (x + math.cos(a) * r * 1.25, y + math.sin(a) * r * 1.25)], fill=col, width=max(2, int(r * 0.3)))
    d.ellipse([x - r, y - r, x + r, y + r], fill=col)
    d.ellipse([x - r * 0.35, y - r * 0.35, x + r * 0.35, y + r * 0.35], fill=(150, 120, 80))


def hut(d, x, y, s):
    """A house on stilts with a thatched roof."""
    for px in (x - 60 * s, x - 20 * s, x + 20 * s, x + 60 * s):
        d.rectangle([px - 4 * s, y - 60 * s, px + 4 * s, y], fill=(90, 66, 40))
    d.rectangle([x - 80 * s, y - 140 * s, x + 80 * s, y - 60 * s], fill=(150, 118, 76))
    d.polygon([(x - 110 * s, y - 130 * s), (x, y - 230 * s), (x + 110 * s, y - 130 * s)], fill=(176, 150, 86))
    d.rectangle([x - 20 * s, y - 120 * s, x + 20 * s, y - 60 * s], fill=(60, 44, 30))


def s01():
    im = grad((230, 200, 150), (110, 120, 80), 520)
    d = ImageDraw.Draw(im)
    trees(d, 520, 61, n=30, hmin=160, hmax=360)
    d.rectangle([0, 520, W, H], fill=(140, 120, 80))                                       # the village's beaten earth
    hut(d, 200, 600, 1.0)
    hut(d, 1080, 610, 1.1)
    d.rectangle([520, 330, 660, 560], fill=(214, 204, 180))                                # the chapel
    d.polygon([(500, 340), (590, 250), (680, 340)], fill=(150, 90, 60))
    d.line([(590, 200), (590, 250)], fill=(60, 44, 30), width=6)
    d.line([(570, 216), (610, 216)], fill=(60, 44, 30), width=6)
    cart(d, 760, 760, 1.0)
    d.polygon([(640, 640), (900, 600), (900, 700), (640, 730)], fill=(176, 150, 86))         # the thatch going over it
    for x in (620, 940):
        person(d, x, 800, 220, (200, 190, 160), hat=(170, 150, 90))                        # villagers
    person(d, 380, 790, 230, (60, 60, 64), hat=(30, 30, 30))                               # the doctor
    for x in (130, 1180):
        person(d, x, 820, 200, YELLOW, hat=(40, 40, 30))
    return paint(im, 61)


def s02():
    im = grad((200, 200, 180), (60, 80, 56), 520)
    d = ImageDraw.Draw(im)
    trees(d, 560, 62, n=40, hmin=220, hmax=480)
    d.polygon([(0, 600), (W, 560), (W, 760), (0, 800)], fill=(80, 100, 96))               # the stream
    for i in range(10):
        y = 620 + i * 16
        d.line([(0, y + 20), (W, y - 10)], fill=(120, 140, 130), width=2)
    cart(d, 560, 700, 0.9)
    cart(d, 900, 650, 0.7)
    d.rectangle([0, 780, W, H], fill=(110, 96, 66))                                        # the near bank
    for x, y in ((180, 840), (320, 830), (1060, 830)):
        person(d, x, y, 220, YELLOW, hat=(40, 40, 30))
    rnd = random.Random(62)
    for _ in range(8):                                                                      # eyes in the trees
        x, y = rnd.uniform(60, 1220), rnd.uniform(380, 540)
        d.ellipse([x, y, x + 10, y + 6], fill=(230, 210, 60))
        d.ellipse([x + 18, y, x + 28, y + 6], fill=(230, 210, 60))
    mist(im, 25, 62, 60, 420, 640)
    return paint(im, 62)


os.makedirs(OUT, exist_ok=True)
for i, fn in enumerate([s01, s02], 1):
    p = os.path.join(OUT, "a05b_%02d.jpg" % i)
    fn().save(p, quality=88)
    print("wrote", os.path.normpath(p))
