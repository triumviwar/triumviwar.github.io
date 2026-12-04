"""The Labourer CARRYING (a gold sack: carry_<dir>; a powder keg: carry_keg_<dir>) in the five drawn views, from
ChatGPT sheets (2026-12-04, the art queue's item 13: before them the walk legs were pasted under the carry bodies in
code, tools/import_labourer_carry_legs.py).
  art/redraws/labourer_<kind>_<dir>_chatgpt.png   one row of six figures on navy (the walk's phases)
Cut like the Musketeer's walk (tools/import_musket_walk.py figures()): one scale a sheet, hat to soles BODY_H px,
soles on the cell's ground row. Writes assets/units/labourer/<kind>_<dir>.png and the counts in scripts/art_data.gd.
  python3 tools/import_labourer_carry.py [kind_dir ...] [--contact DIR]"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import import_musket_walk as mw  # noqa: E402
from redraw_lib import contact, save_strip, to_cell, write_counts  # noqa: E402

UNIT = "labourer"
CELL = (42, 35)
ANCHOR = (21, 34)          # soles on row 33, as his other strips
BODY_H = 31
N = 6


def run(kind, d, contacts=None):
    name = "%s_%s_%s_chatgpt" % (UNIT, kind, d)
    if not os.path.exists("art/redraws/%s.png" % name):
        return False
    figs = mw.figures(name)
    assert len(figs) == N, (name, len(figs))
    scale = BODY_H / float(np.median([h for _i, _s, h in figs]))
    extra = 0
    for img, sole, _h in figs:
        ys = np.nonzero(img[..., 3] > 0)[0]
        extra = max(extra, int(np.ceil((sole - ys.min()) * scale - (ANCHOR[1] - 1))) + 1)
    cells = [to_cell(img, scale, (CELL[0], CELL[1] + extra), (ANCHOR[0], ANCHOR[1] + extra), ground=sole)
             for img, sole, _h in figs]
    save_strip(UNIT, kind, d, cells)
    write_counts(UNIT, {"%s_%s" % (kind, d): N})
    print("%s %s %s: scale %.3f, cell height %d" % (UNIT, kind, d, scale, CELL[1] + extra))
    if contacts:
        os.makedirs(contacts, exist_ok=True)
        contact(os.path.join(contacts, "%s_%s_%s.png" % (UNIT, kind, d)), [("%s_%s" % (kind, d), cells)], CELL[0])
    return True


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    contacts = None
    if "--contact" in sys.argv:
        contacts = sys.argv[sys.argv.index("--contact") + 1]
        args = [a for a in args if a != contacts]
    jobs = [a.rsplit("_", 1) for a in args] or [(k, d) for k in ("carry", "carry_keg") for d in ("s", "se", "e", "ne", "n")]
    for k, d in jobs:
        if not run(k, d, contacts):
            print("%s %s %s: no sheet yet" % (UNIT, k, d))


if __name__ == "__main__":
    main()
