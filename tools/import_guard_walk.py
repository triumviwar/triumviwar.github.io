"""The Guardsman's (musketeer_armoured) WALK in the five drawn views from ChatGPT sheets (2026-12-04, the art queue's
item 12: before them his legs were the labourer's, pasted in code). Same cut as the Musketeer's walk
(tools/import_musket_walk.py: six figures a sheet, hat to soles BODY_H px, soles on the ground row), without the
Musketeer's sheet fixes (the stray barrel, the north hair).
  art/redraws/musketeer_armoured_walk_<dir>_chatgpt.png
  python3 tools/import_guard_walk.py [dir ...] [--contact DIR]"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import import_musket_walk as mw  # noqa: E402

mw.UNIT = "musketeer_armoured"
mw.STRAY = {}
_run = mw.run


def run(d, contacts=None):
    if d == "n":            # no hair fix: his helmet covers the back of the head
        orig = mw.north_hair
        mw.north_hair = lambda c: c
        try:
            return _run(d, contacts)
        finally:
            mw.north_hair = orig
    return _run(d, contacts)


mw.run = run

if __name__ == "__main__":
    mw.main()
