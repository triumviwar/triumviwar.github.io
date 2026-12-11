#!/usr/bin/env python3
"""STAND-IN stills for Act 1's "The Paris Pulpits" (a06b_pulpits; campaign/stills/a06b_01.jpg .. a06b_03.jpg, 1280 x
853), until the owner's ChatGPT paintings come (the prompts: docs/campaign_a06b_pulpits_build.md "Stills"). Drawn simply,
as the other Act 1 stand-ins (the helpers of tools/campaign/make_a01_stills.py):
  a06b_01 the catechisms = a cart of small printed books handed out in a poor street, a priest and soldiers by it
  a06b_02 the pulpit     = Father Tomasz preaching from a cart on a square, a crowd round him, a ring of purple coats
  a06b_03 the walkout    = the Hôtel de Ville's men laying their muskets down before the palisade
The rest reuse a06's stills (the barricade, the battery, the hall, the prisoner) and p01_01 (the King in Rome).
Rebuild: python3 tools/campaign/make_a06b_stills.py (replace a file by the owner's painting cut to 1280 x 853 to swap it in).
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_a01_stills import W, H, PURPLE, GREEN, BLACK, grad, glow, paint, houses, person, papers   # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "campaign", "stills")
POOR = [(120, 100, 80), (110, 96, 90), (130, 110, 90), (100, 90, 80)]


def s1():
    im = grad((220, 200, 170), (150, 140, 130))
    d = ImageDraw.Draw(im)
    houses(d, 450, 41, wall=(180, 170, 150), roof=(90, 86, 90), hmax=300)
    d.rectangle([0, 450, W, H], fill=(130, 122, 112))
    d.rectangle([480, 560, 820, 660], fill=(110, 84, 56))                    # the cart
    d.ellipse([500, 630, 580, 710], outline=(70, 56, 40), width=10)
    d.ellipse([720, 630, 800, 710], outline=(70, 56, 40), width=10)
    for i in range(12):                                                      # the books on it
        d.rectangle([500 + i * 26, 540, 520 + i * 26, 562], fill=(230, 224, 200))
    person(d, 650, 560, BLACK, 190, hat=False)                               # the priest on the cart
    for i, x in enumerate((180, 300, 400, 900, 1010, 1120)):                 # the poor with the books
        person(d, x, 760, POOR[i % 4], 170, hat=False)
    for x in (80, 1220):
        person(d, x, 780, PURPLE, 200)
    papers(d, 5, 14, (150, 600, 1150, 820))
    im.save(os.path.join(OUT, "a06b_01.jpg"), quality=88)


def s2():
    im = grad((200, 210, 230), (170, 160, 150))
    d = ImageDraw.Draw(im)
    houses(d, 420, 43, wall=(196, 186, 166), roof=(96, 92, 100), hmax=280)
    d.rectangle([0, 420, W, H], fill=(150, 140, 126))
    glow(im, 640, 380, 260, (255, 240, 210), 0.4)
    d = ImageDraw.Draw(im)
    d.rectangle([560, 520, 720, 600], fill=(110, 84, 56))                    # the cart he stands on
    person(d, 640, 520, BLACK, 200, hat=False)                               # Father Tomasz, an arm raised
    d.line([(640, 380), (700, 300)], fill=BLACK, width=14)
    for i in range(18):                                                      # the crowd
        x = 140 + i * 58
        person(d, x, 760 + (i % 3) * 18, POOR[i % 4], 150, hat=False)
    for x in (60, 200, 1080, 1220):                                          # the ring of purple coats
        person(d, x, 830, PURPLE, 210)
    im.save(os.path.join(OUT, "a06b_02.jpg"), quality=88)


def s3():
    im = grad((190, 160, 140), (110, 100, 100))
    d = ImageDraw.Draw(im)
    d.rectangle([260, 160, 1020, 500], fill=(180, 170, 150))                 # the hall's front
    for i in range(9):
        d.rectangle([300 + i * 80, 220, 340 + i * 80, 290], fill=(60, 60, 70))
    d.rectangle([0, 500, W, H], fill=(124, 116, 106))
    for i in range(20):                                                      # the palisade, its gate open
        x = i * 64
        if 560 < x < 720:
            continue
        d.rectangle([x, 540, x + 50, 650], fill=(110, 84, 56))
    for i, x in enumerate((520, 620, 720)):                                  # the men who walk out
        person(d, x, 780, (40, 60, 44), 200, hat=False)
        d.line([(x - 70, 800), (x + 40, 812)], fill=(80, 64, 48), width=8)     # their muskets on the ground
    for x in (180, 1100):
        person(d, x, 800, PURPLE, 210)
    im.save(os.path.join(OUT, "a06b_03.jpg"), quality=88)


if __name__ == "__main__":
    for i, f in enumerate([s1, s2, s3]):
        f()
        p = os.path.join(OUT, "a06b_%02d.jpg" % (i + 1))
        paint(Image.open(p), i + 31).save(p, quality=88)
        print("wrote", os.path.normpath(p))
