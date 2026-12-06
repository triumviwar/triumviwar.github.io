"""Two Brood Challenger walks painted again by ChatGPT (0.38.391; docs/art_redraw_queue.md item 34): the Tyrant
Challenger running away (N, art/redraws/tyrant_walk_n_v2_chatgpt.png) and the Venom Challenger walking away up-right
(NE, art/redraws/venom_walk_ne_v2_chatgpt.png), each one row of 6 on navy. Before, both barely moved. Same fitting as
tools/import_mound_turtle_walk.py (one scale for the row, each frame's middle on the old strip's middle, the row's feet
on the old feet line; team reds snapped). The height: the old strip's (Tyrant N) or the unit's idle in that view
(Venom NE: the new walk is upright like its idle). Run AFTER tools/import_brood_mature.py.
  python3 tools/import_challenger_walk2.py"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import import_mound_turtle_walk as T  # noqa: E402

JOBS = [  # unit, view, sheet, cell, height from idle?
    ('tyrant_challenger', 'n', 'art/redraws/tyrant_walk_n_v2_chatgpt.png', (88, 64), False),
    ('venom_challenger', 'ne', 'art/redraws/venom_walk_ne_v2_chatgpt.png', (90, 82), True),
]

if __name__ == '__main__':
    for unit, v, src, (cw, ch), from_idle in JOBS:
        if not os.path.exists(src):
            continue
        T.SRC = src.replace('_%s_' % v, '_%s_', 1)
        T.DST = 'assets/units/%s/' % unit
        T.CW, T.CH = cw, ch
        href = None
        if from_idle:
            href = T.M.fig_h(np.array(Image.open(T.DST + 'idle_%s.png' % v).convert('RGBA'))[:, :cw])
        print(unit, end=': ')
        T.one(v, href)
