#!/usr/bin/env python3
"""STAND-IN stills for Act 1's "The Smugglers' River" (a03b_smugglers; campaign/stills/a03b_01.jpg .. a03b_05.jpg,
1280 x 853), until the owner's ChatGPT paintings come (the prompts: docs/campaign_a03b_smugglers_build.md "Stills").
Drawn simply, with the small helpers of tools/campaign/make_a03_stills.py (copied here):
  a03b_01 the river   = a smugglers' boat under a dark sheer mountain at night, a lantern shuttered, the moon in cloud
  a03b_02 the chimney = men climbing a narrow cleft in the rock at night, hand over hand, a rope
  a03b_03 the sentry  = a sleeping creature curled on a rock in the moonlight, the men creeping past below it
  a03b_04 the map     = the mapmaker drawing by a hooded lantern on the plateau before dawn
  a03b_05 the flight  = the boat pulling away into the grey dawn, the mountain behind, a huge shape on the cliff edge
The King's pages reuse b01_01 (the King with the mapmaker's letter).
Rebuild: python3 tools/campaign/make_a03b_stills.py (replace a file by the owner's painting cut to 1280 x 853 to swap it in).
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



NIGHT_TOP, NIGHT_BOT = (22, 26, 48), (40, 48, 60)
SMUG = (96, 60, 44)            # the smugglers' brown coats


def lantern(im, x, y, a=0.5):
    glow(im, x, y, 90, (255, 200, 120), a)


def b01():
    im = grad(NIGHT_TOP, NIGHT_BOT, 560)
    d = ImageDraw.Draw(im)
    glow(im, 1040, 120, 60, (220, 226, 240), 0.6)                                          # the moon in cloud
    d = ImageDraw.Draw(im)
    tepui(d, 160, 980, 110, 600, col=(70, 60, 64))
    trees(d, 650, 41, col=(20, 34, 26), n=36, hmin=100, hmax=240)
    d.rectangle([0, 680, W, H], fill=(18, 22, 30))                                          # the river
    d.polygon([(480, 740), (820, 724), (850, 770), (500, 790)], fill=(70, 50, 34))          # the boat
    person(d, 560, 760, 150, SMUG, hat=(30, 26, 20))
    person(d, 640, 752, 150, (70, 80, 60), hat=(60, 50, 30))
    person(d, 760, 748, 140, SMUG, hat=(30, 26, 20))
    lantern(im, 700, 720, 0.3)
    mist(im, 30, 41, 60, 300, 600)
    return paint(im, 41)


def b02():
    im = grad(NIGHT_TOP, (50, 50, 60))
    d = ImageDraw.Draw(im)
    d.polygon([(0, 0), (520, 0), (560, H), (0, H)], fill=(70, 56, 52))                     # the chimney's walls
    d.polygon([(760, 0), (W, 0), (W, H), (720, H)], fill=(64, 52, 50))
    d.polygon([(560, H), (520, 0), (760, 0), (720, H)], fill=(40, 36, 40))                  # the cleft
    d.line([(640, 0), (636, H)], fill=(150, 130, 100), width=4)                              # the rope
    for i, (x, y) in enumerate([(640, 820), (620, 680), (660, 540), (630, 400)]):
        person(d, x, y, 150 - i * 15, SMUG if i % 2 else (70, 80, 60), hat=(30, 26, 20))
    glow(im, 640, 60, 80, (200, 210, 230), 0.3)
    return paint(im, 42)


def b03():
    im = grad(NIGHT_TOP, (54, 62, 60))
    d = ImageDraw.Draw(im)
    d.polygon([(0, 560), (W, 500), (W, H), (0, H)], fill=(60, 54, 52))                    # the top
    d.polygon([(700, 520), (1080, 500), (1120, 600), (680, 620)], fill=(84, 74, 70))       # the rock
    creature(d, 880, 500, 0.8, frill=True, col=(60, 56, 40))                               # a sentry, asleep
    for i, x in enumerate((160, 280, 400)):
        person(d, x, 760, 200, SMUG if i else (70, 80, 60), hat=(30, 26, 20))
    glow(im, 900, 100, 140, (210, 220, 240), 0.25)
    mist(im, 40, 43, 70, 500, 800)
    return paint(im, 43)


def b04():
    im = grad((36, 40, 70), (120, 100, 110), 560)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 560, W, H], fill=(70, 62, 60))
    mist(im, 50, 44, 110, 470, 620)
    d = ImageDraw.Draw(im)
    d.polygon([(380, 640), (760, 620), (780, 700), (400, 720)], fill=(96, 84, 78))         # the drawing rock
    d.polygon([(470, 640), (680, 630), (690, 680), (480, 690)], fill=(214, 204, 180))      # the map
    person(d, 760, 760, 260, (70, 80, 60), hat=(60, 50, 30))
    for x in (980, 1060):
        person(d, x, 780, 200, SMUG, hat=(30, 26, 20))
    lantern(im, 600, 660, 0.45)
    return paint(im, 44)


def b05():
    im = grad((150, 156, 170), (90, 96, 100), 560)
    d = ImageDraw.Draw(im)
    tepui(d, 200, 1100, 120, 600, col=(110, 92, 86))
    d.ellipse([760, 70, 860, 140], fill=SCALE)                                              # a shape on the cliff edge
    d.polygon([(800, 120), (740, 200), (860, 140)], fill=SCALE)
    d.rectangle([0, 640, W, H], fill=(70, 78, 86))                                          # the river at dawn
    d.polygon([(420, 760), (760, 744), (790, 790), (440, 808)], fill=(70, 50, 34))          # the boat
    for x, c in ((480, SMUG), (560, (70, 80, 60)), (640, SMUG), (700, SMUG)):
        person(d, x, 780, 130, c, hat=(30, 26, 20))
    mist(im, 40, 45, 90, 500, 700)
    return paint(im, 45)


os.makedirs(OUT, exist_ok=True)
for i, fn in enumerate([b01, b02, b03, b04, b05], 1):
    p = os.path.join(OUT, "a03b_%02d.jpg" % i)
    fn().save(p, quality=88)
    print("wrote", os.path.normpath(p))
