"""The Labourer burying a powder keg seen from BEHIND (bury_n), painted by ChatGPT (0.38.386;
art/redraws/labourer_bury_n_chatgpt.png: one row of 6 on navy: carrying the keg, digging, placing the keg, shovelling
earth back, behind the mound, standing with the shovel). Replaces the code repair of tools/import_labourer_v2.py
(its sheet's north row repeated the standing back view; docs/art_redraw_queue.md item 22).
One scale for the row (the last, standing frame as tall as the game's idle_n), each frame's hat over the idle's hat,
every frame's lowest pixel on the idle's feet line; team reds snapped.   Run AFTER tools/import_labourer_v2.py.
  python3 tools/import_labourer_bury_n.py"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import import_missionary_walk as M  # noqa: E402
from import_art import snap_team  # noqa: E402
from import_cannon2 import clean, shrink  # noqa: E402

SRC = 'art/redraws/labourer_bury_n_chatgpt.png'
DST = 'assets/units/labourer/'
CW, CH, N = 42, 35, 6

idle = np.array(Image.open(DST + 'idle_n.png').convert('RGBA'))[:, :CW]
h, feet, hx = M.fig_h(idle), M.bottom(idle), M.hat_x(idle)
M.N = N
fl = M.figures(SRC)
k = h / float(M.fig_h(fl[-1]))
cells = []
for o in fl:
    s = clean(shrink(o, k))
    ys, xs = np.nonzero(s[..., 3] > 0)
    dx, dy = int(round(hx - M.hat_x(s))), int(feet - (ys.max() + 1))
    yy, xx = ys + dy, xs + dx
    ok = (yy >= 0) & (yy < CH) & (xx >= 0) & (xx < CW)
    if not ok.all():
        print('bury n: %d px off the cell' % (~ok).sum())
    c = np.zeros((CH, CW, 4), np.uint8)
    c[yy[ok], xx[ok]] = s[ys[ok], xs[ok]]
    snap_team(c)
    cells.append(c)
Image.fromarray(np.concatenate(cells, 1), 'RGBA').save(DST + 'bury_n.png')
print('bury n: x%.3f' % k)
