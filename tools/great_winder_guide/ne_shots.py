"""Contact sheets for the Great Winder's NE view, before and after (job great-winder-ne, docs/great_winder_ne.md).

  python3 tools/great_winder_guide/ne_shots.py [REV]     (REV: the git revision for "before", default origin/main)

Writes docs/shots/great_winder_ne/:
  turn_before.png / turn_after.png   idle frame 0 in the five views S SE E NE N (the turn the player sees), 3x
  ne_before.png / ne_after.png       every NE strip (walk, wind, sweep, idle, death), 3x
  sheet_row_before.png / sheet_row_after.png   the direction sheet's NE row (both columns) as the importer reads it"""
import io
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
OUT = 'docs/shots/great_winder_ne/'
SRC = 'assets/units/great_winder/'
REV = sys.argv[1] if len(sys.argv) > 1 else 'origin/main'
BG = (38, 58, 40)
CELL = (182, 103)
K = 3


def load(path, before):
    if before:
        data = subprocess.check_output(['git', 'show', '%s:%s' % (REV, path)])
        return Image.open(io.BytesIO(data)).convert('RGBA')
    return Image.open(path).convert('RGBA')


def label(im, text):
    d = ImageDraw.Draw(im)
    d.text((6, 4), text, fill=(235, 235, 210))
    return im


def turn(before):
    out = Image.new('RGB', (CELL[0] * 5, CELL[1] + 14), BG)
    for i, v in enumerate(['s', 'se', 'e', 'ne', 'n']):
        f = load(SRC + 'idle_%s.png' % v, before).crop((0, 0) + CELL)
        out.paste(f, (i * CELL[0], 14), f)
        ImageDraw.Draw(out).text((i * CELL[0] + 80, 2), v.upper(), fill=(235, 235, 210))
    return out.resize((out.width * K, out.height * K), Image.NEAREST)


def strips(before):
    rows = []
    for a in ('walk', 'wind', 'sweep', 'idle', 'death'):
        im = load(SRC + '%s_ne.png' % a, before)
        rows.append((a, im))
    W = max(im.width for _, im in rows)
    out = Image.new('RGB', (W, CELL[1] * len(rows)), BG)
    for i, (a, im) in enumerate(rows):
        out.paste(im, (0, i * CELL[1]), im)
        ImageDraw.Draw(out).text((4, i * CELL[1] + 2), a, fill=(235, 235, 210))
    return out.resize((out.width * 2, out.height * 2), Image.NEAREST)


def sheet_row(before):
    if before:
        a = load('art/redraws/great_winder_dirs.png', True).convert('RGB')
        return a.crop((100, 846, 1000, 1134))
    sys.path.insert(0, 'tools/great_winder_guide')
    import anim
    return Image.fromarray(anim.SHEET[846:1134, 100:1000].astype(np.uint8), 'RGB')


def main():
    os.makedirs(OUT, exist_ok=True)
    for before, tag in ((True, 'before'), (False, 'after')):
        turn(before).save(OUT + 'turn_%s.png' % tag)
        strips(before).save(OUT + 'ne_%s.png' % tag)
        sheet_row(before).save(OUT + 'sheet_row_%s.png' % tag)
    print('wrote', OUT)


if __name__ == '__main__':
    main()
