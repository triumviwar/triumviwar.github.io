"""The Spitter's walk to the side (E) and away up-right (NE) painted again by ChatGPT (0.38.390;
art/redraws/spitter_walk_<view>_v2_chatgpt.png: one row of 6 on navy, a real stalking gait). Before, E had no real
gait and NE shuffled (docs/art_redraw_queue.md item 31). Same fitting as tools/import_mound_turtle_walk.py: one scale
for the row (its median height = the old strip's median height), each frame's middle on the old strip's middle, the
row's feet on the old feet line; team reds snapped. Run AFTER tools/import_spitter_redo.py.
  python3 tools/import_spitter_walk2.py [views...]"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import import_mound_turtle_walk as T  # noqa: E402

T.SRC = 'art/redraws/spitter_walk_%s_v2_chatgpt.png'
T.DST = 'assets/units/spitter/'
T.CW, T.CH = 74, 65
IDLE_H = {'ne'}     # (NE: the painted creature walks upright like its idle: as tall as idle_ne, not the old crouched strip)

if __name__ == '__main__':
    for v in sys.argv[1:] or [v for v in ('e', 'ne') if os.path.exists(T.SRC % v)]:
        href = None
        if v in IDLE_H:
            import numpy as np
            from PIL import Image
            href = T.M.fig_h(np.array(Image.open(T.DST + 'idle_%s.png' % v).convert('RGBA'))[:, :T.CW])
        T.one(v, href)
