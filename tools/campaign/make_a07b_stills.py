#!/usr/bin/env python3
"""STAND-IN stills for Act 1's "The Porta Pia" (campaign/stills/a07b_01.jpg .. a07b_03.jpg, 1280 x 853), until the
owner's ChatGPT paintings come (the prompts: docs/campaign_a07b_porta_pia_build.md "Stills"). Drawn simply, as
tools/campaign/make_a07_stills.py (whose helpers it borrows); the other pages reuse a07's stills.
  a07b_01 the furnace  = a foundry's furnace glowing, a priest in black and an old clockmaker watching brass go in
  a07b_02 the Porta Pia = a city gate at night, fire on the walls, tall brass figures coming through it
  a07b_03 the martyr   = a stone bridge at grey dawn, a priest in black standing alone on it, smoke behind
Rebuild: python3 tools/campaign/make_a07b_stills.py (replace a file by the owner's painting cut to 1280 x 853 to swap it in).
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_a01_stills import W, H, BLACK, grad, glow, paint, person   # noqa: E402
from make_a07_stills import BRASS, STONE, OUT   # noqa: E402


def s1():
    im = grad((40, 30, 26), (90, 60, 40))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 620, W, H], fill=(60, 44, 34))                       # the floor
    d.rectangle([700, 240, 1080, 640], fill=(70, 60, 56))                # the furnace
    d.rectangle([800, 380, 980, 560], fill=(250, 150, 60))               # its mouth
    glow(im, 890, 470, 300, (255, 140, 50), 0.7)
    d = ImageDraw.Draw(im)
    for i in range(3):                                                   # brass pieces going in
        d.ellipse([820 + i * 50, 420 + i * 20, 860 + i * 50, 460 + i * 20], outline=BRASS, width=8)
    person(d, 330, 760, BLACK, 250, hat=False)                           # Ferrer
    person(d, 500, 760, (70, 60, 50), 240, hat=False)                    # Hollweg
    im.save(os.path.join(OUT, "a07b_01.jpg"), quality=88)


def s2():
    im = grad((24, 20, 36), (70, 44, 44))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 300, W, 640], fill=(90, 80, 70))                     # the wall
    d.rectangle([480, 260, 800, 640], fill=(110, 98, 86))                # the gate's front
    d.rectangle([570, 380, 710, 640], fill=(20, 16, 20))                 # the gateway
    d.rectangle([0, 640, W, H], fill=(50, 44, 40))                       # the road
    for x in (180, 1100):                                                # fire on the walls
        glow(im, x, 320, 180, (255, 130, 50), 0.75)
    d = ImageDraw.Draw(im)
    for i in range(3):                                                   # brass figures in the gateway
        x = 600 + i * 40
        d.rectangle([x - 14, 470 - i * 10, x + 14, 640], fill=BRASS)
        d.ellipse([x - 12, 440 - i * 10, x + 12, 470 - i * 10], fill=BRASS)
    im.save(os.path.join(OUT, "a07b_02.jpg"), quality=88)


def s3():
    im = grad((150, 150, 160), (110, 104, 100))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 600, W, H], fill=(70, 80, 90))                       # the river
    d.polygon([(0, 560), (W, 520), (W, 600), (0, 640)], fill=STONE)     # the bridge
    for i in range(5):
        d.arc([i * 260 - 40, 560, i * 260 + 200, 760], 180, 360, fill=(120, 110, 100), width=10)
    glow(im, 1000, 300, 260, (200, 190, 180), 0.5)                       # smoke over the east bank
    glow(im, 640, 200, 200, (250, 240, 220), 0.35)                       # first light
    d = ImageDraw.Draw(im)
    person(d, 640, 585, BLACK, 220, hat=False)                           # Ferrer, alone
    im.save(os.path.join(OUT, "a07b_03.jpg"), quality=88)


if __name__ == "__main__":
    for i, f in enumerate([s1, s2, s3]):
        f()
        p = os.path.join(OUT, "a07b_%02d.jpg" % (i + 1))
        paint(Image.open(p), i + 41).save(p, quality=88)
        print("wrote", os.path.normpath(p))
