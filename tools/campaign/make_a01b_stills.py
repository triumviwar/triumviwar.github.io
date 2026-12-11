#!/usr/bin/env python3
"""STAND-IN stills for Act 1's "The Marseille Docks" (campaign/stills/a01b_01.jpg .. a01b_04.jpg, 1280 x 853), until the
owner's ChatGPT paintings come (the prompts: docs/campaign_a01b_marseille_build.md "Stills"). Drawn simply, as the other
Act 1 stand-ins (tools/campaign/make_a01_stills.py, whose helpers it uses):
  a01b_01 the harbour = the Vieux-Port in spring: the basin, masts, the old town on its hill, a young priest on the quay
  a01b_02 the crates  = crates marked as wine on the north quay, porters with green cockades, a lighter at the pier
  a01b_03 the mole    = the long mole at dusk, a ship at its end, a man in a dark coat running, soldiers in purple after him
  a01b_04 Lyon        = a printing house on fire at night, soldiers in purple dragging the press and the type out
The King's pages reuse p01_01 (the King lighting his pipe in Rome).
Rebuild: python3 tools/campaign/make_a01b_stills.py (replace a file by the owner's painting cut to 1280 x 853 to swap it in).
"""
import os
import random
import sys

from PIL import ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_a01_stills import grad, glow, paint, houses, W, H, PURPLE, GREEN, BLACK, OUT   # noqa: E402

SEA = (52, 92, 120)


def person(d, x, y, coat, h=90, hat=BLACK):
    d.rectangle([x - h * 0.12, y - h * 0.75, x + h * 0.12, y], fill=coat)
    d.ellipse([x - h * 0.1, y - h * 0.95, x + h * 0.1, y - h * 0.75], fill=(214, 176, 140))
    d.rectangle([x - h * 0.12, y - h * 1.0, x + h * 0.12, y - h * 0.9], fill=hat)


def ship(d, x, y, s=1.0):
    d.polygon([(x - 120 * s, y), (x + 120 * s, y), (x + 95 * s, y + 40 * s), (x - 95 * s, y + 40 * s)], fill=(70, 46, 30))
    for mx in (-60, 0, 60):
        d.line([(x + mx * s, y), (x + mx * s, y - 190 * s)], fill=(60, 40, 26), width=max(2, int(5 * s)))
        d.polygon([(x + mx * s - 40 * s, y - 170 * s), (x + mx * s + 40 * s, y - 170 * s), (x + mx * s + 34 * s, y - 70 * s),
                   (x + mx * s - 34 * s, y - 70 * s)], fill=(222, 214, 190))


def crate(d, x, y, w=60, h=44):
    d.rectangle([x, y - h, x + w, y], fill=(150, 112, 70), outline=(90, 64, 40), width=3)
    d.line([(x, y - h), (x + w, y)], fill=(90, 64, 40), width=3)


def harbour():
    im = grad((168, 200, 226), (236, 220, 190))
    d = ImageDraw.Draw(im)
    d.polygon([(0, 300), (420, 180), (700, 300)], fill=(150, 140, 110))       # the Panier's hill
    houses(d, 330, 4, hmax=160)
    d.rectangle([0, 420, W, H], fill=SEA)
    for x in (180, 520, 900):
        ship(d, x, 470, 0.8)
    d.rectangle([0, 700, W, H], fill=(170, 150, 120))                         # the quay
    person(d, 640, 820, BLACK, 150)
    return paint(im, 21)


def crates():
    im = grad((190, 210, 230), (230, 210, 170))
    d = ImageDraw.Draw(im)
    houses(d, 380, 7, hmax=200)
    d.rectangle([0, 520, W, H], fill=(176, 156, 124))
    d.rectangle([0, 470, 400, 520], fill=SEA)
    rnd = random.Random(3)
    for i in range(9):
        crate(d, 420 + i * 82, 720 - (i % 3) * 30)
    for x in (300, 520, 980):
        person(d, x, 800, GREEN, 140)
        d.ellipse([x + 4, 656, x + 16, 668], fill=(30, 140, 60))
    ship(d, 160, 470, 0.6)
    return paint(im, 22)


def mole():
    im = grad((90, 70, 110), (232, 140, 90))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 470, W, H], fill=(40, 60, 90))
    d.polygon([(0, 640), (W, 560), (W, 610), (0, 700)], fill=(120, 110, 96))   # the mole
    ship(d, 1100, 520, 0.9)
    person(d, 760, 620, BLACK, 110)
    for x in (260, 330, 400):
        person(d, x, 680, PURPLE, 120)
    glow(im, 1100, 400, 90, (255, 200, 120), 0.3)
    return paint(im, 23)


def lyon():
    im = grad((20, 18, 36), (60, 40, 50))
    d = ImageDraw.Draw(im)
    houses(d, 600, 9, wall=(80, 60, 50), roof=(60, 30, 26), hmax=300)
    glow(im, 640, 420, 300, (255, 130, 40), 0.7)
    d = ImageDraw.Draw(im)
    d.rectangle([520, 560, 760, 760], fill=(70, 50, 34))                      # the press
    for x in (440, 820, 880):
        person(d, x, 800, PURPLE, 150)
    person(d, 300, 800, BLACK, 150)
    return paint(im, 24)


if __name__ == "__main__":
    for nm, fn in (("a01b_01", harbour), ("a01b_02", crates), ("a01b_03", mole), ("a01b_04", lyon)):
        p = os.path.join(OUT, nm + ".jpg")
        fn().save(p, quality=88)
        print("wrote", os.path.relpath(p))
