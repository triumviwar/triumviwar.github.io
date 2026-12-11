#!/usr/bin/env python3
"""STAND-IN stills for Act 1's "The Barge Workshops" (a04b_barges; campaign/stills/a04b_01.jpg .. a04b_05.jpg, 1280 x 853),
until the owner's ChatGPT paintings come (the prompts: docs/campaign_a04b_build.md "Stills"). Drawn simply; the helpers are
copied from tools/campaign/make_a04_stills.py (that script draws a04's own stills when run):
  01 the arrival      = Bamberg's harbour in autumn: barges at piers with workshops on their decks, the cathedral's towers on
                        the hill; Ferrer in black with two lay brothers stepping onto a plank, Hollweg on the deck
  02 aboard           = a cramped barge deck under a canvas roof: a Winder winding another; Ferrer writing, Hollweg beside
  03 along the banks  = night: a stone bridge over dark water, a small brass Winder crossing it alone; the watchers behind
  04 the riot         = dawn at the town's south gate: automata turning red, purple muskets in the gateway, the Pendulum
  05 the broken ones  = the quay: stopped automata laid in rows by the barges; Ferrer and Hollweg face to face over them
The King's pages reuse c01_01 (the King in Rome).
Rebuild: python3 tools/campaign/make_a04b_stills.py (replace a file by the owner's painting cut to 1280 x 853 to swap it in).
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OUT = os.path.join(ROOT, "campaign", "stills")
W, H = 1280, 853
BLUE, RED, PURPLE, BLACK = (60, 96, 180), (180, 40, 36), (96, 50, 130), (28, 26, 30)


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


def paint(im, seed=1):
    im = im.filter(ImageFilter.GaussianBlur(1.6))
    rnd = random.Random(seed)
    px = im.load()
    for _ in range(26000):
        x, y = rnd.randrange(W), rnd.randrange(H)
        c = px[x, y]
        k = rnd.uniform(0.9, 1.1)
        px[x, y] = tuple(max(0, min(255, int(v * k))) for v in c)
    return im.filter(ImageFilter.GaussianBlur(0.6))


def figure(d, x, y, coat, h=110, face=(220, 190, 160)):
    d.rectangle([x, y, x + 30, y + h], fill=coat)
    d.ellipse([x, y - 32, x + 30, y - 2], fill=face)


def machine(d, x, y, plate, s=1.0):
    d.rectangle([x, y, x + 24 * s, y + 38 * s], fill=(182, 142, 70))
    d.rectangle([x + 5 * s, y + 7 * s, x + 19 * s, y + 18 * s], fill=plate)


def leaves(im, n=500, seed=4):
    rnd = random.Random(seed)
    d = ImageDraw.Draw(im)
    for _ in range(n):
        x, y, r = rnd.uniform(0, W), rnd.uniform(H * 0.55, H), rnd.uniform(2, 5)
        d.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=rnd.choice([(196, 110, 40), (220, 150, 50), (160, 70, 30)]))



WATER = (60, 84, 110)


def barge(d, x, y, w=260, h=50, deck=(120, 90, 60)):
    d.polygon([(x, y), (x + w, y), (x + w - 30, y + h), (x + 30, y + h)], fill=(80, 56, 36))
    d.rectangle([x + 30, y - 70, x + w - 40, y], fill=deck)                               # the workshop on its deck
    d.polygon([(x + 20, y - 70), (x + w / 2, y - 110), (x + w - 30, y - 70)], fill=(150, 112, 56))


def a01():
    """The arrival: Bamberg's harbour, barges with workshops at piers, the cathedral's towers; Ferrer at a plank."""
    im = grad((170, 150, 130), (220, 196, 160))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 300, W, 420], fill=(120, 110, 90))                                     # the hill
    for x in (180, 260):
        d.rectangle([x, 120, x + 40, 300], fill=(150, 130, 110))                           # the cathedral's towers
        d.polygon([(x - 6, 120), (x + 20, 60), (x + 46, 120)], fill=(90, 110, 100))
    d.rectangle([0, 520, W, H], fill=WATER)
    for i, x in enumerate((420, 720, 1000)):
        barge(d, x, 560 + (i % 2) * 20)
        gear(d, x + 130, 480, 34, (190, 150, 74), 10, BLUE)
    leaves(im, 300, 51)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 600, 380, H], fill=(130, 110, 80))                                     # the quay
    d.line([(330, 640), (460, 600)], fill=(150, 120, 80), width=12)                         # the plank
    figure(d, 300, 520, BLACK, 140)
    figure(d, 240, 540, (90, 70, 50), 120)
    figure(d, 190, 540, (90, 70, 50), 120)
    for i in range(4):
        figure(d, 20 + i * 34, 570, PURPLE, 100)
    figure(d, 520, 450, (110, 60, 40), 120)                                                # Hollweg on the deck
    return paint(im, 51)


def a02():
    """Aboard: a cramped deck under canvas, a Winder winding another; Ferrer writes, Hollweg beside him."""
    im = grad((90, 80, 66), (130, 110, 84))
    d = ImageDraw.Draw(im)
    d.polygon([(0, 0), (W, 0), (W, 160), (0, 220)], fill=(190, 176, 140))                  # the canvas roof
    d.rectangle([0, 640, W, H], fill=(96, 70, 46))                                         # the deck planks
    for y in range(650, H, 30):
        d.line([(0, y), (W, y)], fill=(80, 58, 38), width=3)
    machine(d, 520, 470, BLUE, 3.4)
    machine(d, 720, 500, BLUE, 3.0)
    d.line([(600, 560), (720, 560)], fill=(220, 190, 110), width=10)
    glow(im, 680, 560, 60, (255, 220, 140), 0.5)
    d = ImageDraw.Draw(im)
    figure(d, 220, 460, BLACK, 170)
    d.rectangle([248, 530, 282, 556], fill=(236, 230, 210))
    figure(d, 1000, 470, (110, 60, 40), 160)
    d.rectangle([0, 780, W, H], fill=WATER)                                                # the river past the rail
    return paint(im, 52)


def a03():
    """Along the banks: night, a stone bridge over dark water, a lone brass Winder crossing; watchers in shadow."""
    im = grad((12, 16, 34), (30, 36, 66))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 560, W, H], fill=(30, 42, 70))                                         # the river
    d.rectangle([200, 460, 1080, 520], fill=(70, 66, 70))                                  # the bridge
    for x in range(260, 1080, 200):
        d.ellipse([x, 500, x + 140, 640], fill=(22, 30, 52))                               # its arches
    machine(d, 760, 400, BLUE, 1.6)
    glow(im, 780, 430, 60, (120, 150, 255), 0.25)
    d = ImageDraw.Draw(im)
    figure(d, 260, 380, BLACK, 90)
    figure(d, 310, 390, (60, 50, 40), 80)
    glow(im, 350, 420, 36, (255, 190, 90), 0.6)
    return paint(im, 53)


def a04():
    """The riot: dawn at the south gate; automata turning red; purple muskets in the gateway; the Pendulum."""
    im = grad((170, 120, 110), (226, 190, 160))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 480, W, H], fill=(120, 116, 80))
    d.rectangle([0, 260, W, 480], fill=(140, 120, 100))                                    # the town wall
    d.rectangle([520, 300, 760, 480], fill=(60, 50, 44))                                   # the gateway
    rnd = random.Random(54)
    for i in range(14):
        machine(d, 80 + i * 70 + rnd.randint(-10, 10), 560 + rnd.randint(0, 120), RED if i % 3 else BLUE, 1.1)
    for i in range(6):
        figure(d, 540 + i * 34, 380, PURPLE, 80)
    d.rectangle([900, 260, 950, 560], fill=(180, 140, 70))
    d.line([(925, 280), (1060, 450)], fill=(160, 120, 60), width=12)
    glow(im, 640, 420, 80, (255, 240, 200), 0.35)
    return paint(im, 54)


def a05():
    """The broken ones on the quay by the barges; Ferrer and Hollweg face to face over them."""
    im = grad((190, 180, 170), (230, 220, 200))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 360, W, 480], fill=WATER)
    barge(d, 200, 420, 300)
    barge(d, 760, 430, 300)
    d.rectangle([0, 500, W, H], fill=(140, 120, 90))
    for r in range(3):
        for i in range(8):
            x, y = 260 + i * 100 + r * 20, 600 + r * 70
            d.rectangle([x, y, x + 70, y + 26], fill=(170, 130, 64))
            d.rectangle([x + 20, y + 6, x + 40, y + 20], fill=RED if (i + r) % 2 else BLUE)
    figure(d, 160, 420, BLACK, 180)
    figure(d, 1080, 420, (110, 60, 40), 180)
    return paint(im, 55)


for i, fn in enumerate([a01, a02, a03, a04, a05], 1):
    p = os.path.join(OUT, "a04b_%02d.jpg" % i)
    fn().convert("RGB").save(p, quality=86)
    print("wrote", os.path.normpath(p))
