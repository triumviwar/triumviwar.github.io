#!/usr/bin/env python3
"""Writes campaign/maps/smugglers_face.json, the map of Act 1's "The Smugglers' River" (a03b_smugglers, the other branch
of the a03 slot: docs/campaign_act1_tree.md; what was built: docs/campaign_a03b_smugglers_build.md), in the MAP EDITOR's
own format (scripts/mapgen.gd: one letter per cell, . low, h high, r ramp, w water, t tree, k rock, K high rock; props
[name, x, y, flip]). Rebuild:
  python3 tools/campaign/make_smugglers_face_map.py

The same cloud mountain as a03_plateau (campaign:cloud_plateau), seen from its BACK: the north face, 128 x 112 cells,
the jungle biome:
  - NORTH: the SMUGGLERS' RIVER across the top (impassable) and MENDONCA'S COVE, a sand bar where the smugglers' boat
    waits (the party's way home: Part 3's exit). The forest at the foot below it, with the smugglers' camp by the cove
    and trails to the two ways up.
  - THE BACK FACE: the plateau is the high ground, its north edge a cliff climbed by TWO WAYS: THE CHIMNEY in the
    north-west (a narrow ramp, 4 wide, between two sandstone walls) and THE LEDGE in the north-east (a ramp 5 wide).
  - THE TOP (in the mission's mist, at night): sandstone towers, black pools, low scrub; THE COLD SPRING (a black pool
    in the east), the WATCH ROCK on the west edge.
  - THE NEST: the hollow, here in the SOUTH-middle of the plateau (the same hollow a03 climbs to from the other side),
    two ramps down into it from the north.
  - Three SURVEY MARKS (the mission's areas): the COLD SPRING, the NEST'S RIM (north of the hollow) and the WATCH ROCK.
"""
import json
import math
import os
import random

W, H = 128, 112
cells = [["."] * W for _ in range(H)]
props = []
rnd = random.Random(2767 * 13)


def put(x, y, ch):
    if 0 <= x < W and 0 <= y < H:
        cells[y][x] = ch


def get(x, y):
    return cells[y][x] if 0 <= x < W and 0 <= y < H else "#"


def rect(x0, y0, x1, y1, ch):
    for y in range(y0, y1):
        for x in range(x0, x1):
            put(x, y, ch)


def blob(cx, cy, r, ch, only=None):
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r and (only is None or get(x, y) in only):
                put(x, y, ch)


# ---------------------------------------------------------------- the plateau (high ground), its north edge noisy
PLATEAU_TOP, PLATEAU_BOTTOM = 45, 106
CHIMNEY_X = (30, 34)        # the chimney's ramp (4 wide: the Sire must fit), at the plateau's north edge
LEDGE_X = (94, 99)          # the ledge's ramp (5 wide)


def top_edge(x):
    if CHIMNEY_X[0] - 4 <= x < CHIMNEY_X[1] + 4 or LEDGE_X[0] - 4 <= x < LEDGE_X[1] + 4:
        return PLATEAU_TOP
    return PLATEAU_TOP + 2 - int(3 * math.sin(x * 0.19 + 0.4) + 2 * math.sin(x * 0.06 + 2.1))


def left_edge(y):
    return 9 + int(2 * math.sin(y * 0.21) + 1.5 * math.sin(y * 0.05 + 1.0))


def right_edge(y):
    return W - 10 - int(2 * math.sin(y * 0.15 + 0.9) + 1.5 * math.sin(y * 0.07))


for y in range(H):
    for x in range(W):
        if top_edge(x) <= y < PLATEAU_BOTTOM - int(1.5 * math.sin(x * 0.13)) and left_edge(y) <= x < right_edge(y):
            put(x, y, "h")

# ---------------------------------------------------------------- THE NEST'S HOLLOW (low ground, south of the top)
HOLLOW = (40, 76, 88, 100)
for y in range(HOLLOW[1], HOLLOW[3]):
    for x in range(HOLLOW[0], HOLLOW[2]):
        dx = min(x - HOLLOW[0], HOLLOW[2] - 1 - x)
        dy = min(y - HOLLOW[1], HOLLOW[3] - 1 - y)
        if dx + dy >= 3:
            put(x, y, ".")
for x0, x1 in ((46, 51), (77, 82)):          # its two ramps, on the NORTH side
    rect(x0, HOLLOW[1], x1, HOLLOW[1] + 1, "r")

# ---------------------------------------------------------------- the two ways up the back face
rect(CHIMNEY_X[0], PLATEAU_TOP - 1, CHIMNEY_X[1], PLATEAU_TOP, "r")      # the chimney
rect(LEDGE_X[0], PLATEAU_TOP - 1, LEDGE_X[1], PLATEAU_TOP, "r")          # the ledge
# the chimney: two sandstone walls either side of a narrow cleft on the top, 9 cells long
for y in range(PLATEAU_TOP, PLATEAU_TOP + 9):
    for x in range(CHIMNEY_X[0] - 3, CHIMNEY_X[0]):
        put(x, y, "K")
    for x in range(CHIMNEY_X[1], CHIMNEY_X[1] + 3):
        put(x, y, "K")
# the ledge: one wall on its east side (the path runs along the cliff)
for y in range(PLATEAU_TOP, PLATEAU_TOP + 6):
    for x in range(LEDGE_X[1], LEDGE_X[1] + 3):
        put(x, y, "K")

# ---------------------------------------------------------------- the cold spring and black pools on the top
SPRING = (106, 62)
blob(SPRING[0], SPRING[1], 2.8, "w", "h")
for cx, cy, r in [(40, 60, 2.2), (72, 56, 2.4), (24, 92, 2.0), (60, 66, 1.4), (110, 90, 2.2)]:
    blob(cx, cy, r, "w", "h")

# ---------------------------------------------------------------- sandstone towers on the top (kept off the paths)
KEEP_OFF = [(31, 50, 7), (96, 50, 7), (SPRING[0], SPRING[1], 6), (63, 69, 8), (18, 84, 7), (48, 72, 5), (79, 72, 5),
            (64, 60, 10), (40, 52, 6), (86, 52, 6), (30, 66, 8), (100, 74, 8), (64, 104, 6)]
TOWERS = [(20, 58, 1.8), (50, 56, 1.6), (82, 62, 1.8), (116, 70, 1.6), (14, 70, 1.4), (34, 80, 1.6), (92, 84, 1.6),
          (110, 100, 1.5), (16, 100, 1.5), (70, 48, 1.3), (54, 48, 1.2), (118, 56, 1.4), (26, 74, 1.2)]
for cx, cy, r in TOWERS:
    if all((cx - kx) ** 2 + (cy - ky) ** 2 > kr * kr for kx, ky, kr in KEEP_OFF):
        blob(cx, cy, r, "K", "h")

# ---------------------------------------------------------------- the smugglers' river and Mendonca's cove (north)
for x in range(W):
    for y in range(0, 6 + int(1.2 * math.sin(x * 0.13 + 0.5))):
        put(x, y, "w")
COVE = (58, 70)
for x in range(COVE[0], COVE[1]):
    for y in range(3, 8):
        put(x, y, ".")

# ---------------------------------------------------------------- the forest at the foot (and round the edges)
TRAILS = [
    [(64, 8), (58, 16), (46, 24), (36, 34), (32, PLATEAU_TOP - 2)],         # the cove to the chimney
    [(64, 8), (72, 16), (84, 24), (92, 34), (96, PLATEAU_TOP - 2)],         # the cove to the ledge
    [(36, 34), (52, 30), (70, 28), (84, 24)],                               # along the foot
]
trail_cells = set()
for tr in TRAILS:
    r = 2.1
    for (x0, y0), (x1, y1) in zip(tr, tr[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for i in range(n + 1):
            cx, cy = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
            for yy in range(int(cy - r) - 1, int(cy + r) + 2):
                for xx in range(int(cx - r) - 1, int(cx + r) + 2):
                    if (xx + 0.5 - cx) ** 2 + (yy + 0.5 - cy) ** 2 <= r * r:
                        trail_cells.add((xx, yy))
# clearings where the trails meet the foot of each way up (the Sire comes home through them)
for cx, cy in ((37, 33), (89, 26), (32, 40), (96, 40)):
    for yy in range(cy - 4, cy + 5):
        for xx in range(cx - 4, cx + 5):
            if (xx - cx) ** 2 + (yy - cy) ** 2 <= 16:
                trail_cells.add((xx, yy))
CAMP = (56, 8, 16, 9)            # the smugglers' camp by the cove (kept clear)
for y in range(H):
    for x in range(W):
        if cells[y][x] != ".":
            continue
        if (x, y) in trail_cells or (CAMP[0] <= x < CAMP[0] + CAMP[2] and CAMP[1] <= y < CAMP[1] + CAMP[3]):
            continue
        if HOLLOW[0] <= x < HOLLOW[2] and HOLLOW[1] <= y < HOLLOW[3]:
            continue
        if y < PLATEAU_TOP or x < 6 or x >= W - 6 or y >= PLATEAU_BOTTOM:
            near_cliff = PLATEAU_TOP - 4 <= y < PLATEAU_TOP
            p = 0.36 if near_cliff else 0.62
            if rnd.random() < p:
                put(x, y, "t")
# fallen rock along the foot of the back face (not in front of the ways up)
for x in range(W):
    y = top_edge(x) - 1
    if get(x, y + 1) == "h" and get(x, y) in (".", "t") and not (CHIMNEY_X[0] - 1 <= x < CHIMNEY_X[1] + 1 or LEDGE_X[0] - 1 <= x < LEDGE_X[1] + 1):
        if rnd.random() < 0.45:
            put(x, y, "k")

# low scrub on the top, off the paths and the marks
for y in range(PLATEAU_TOP, PLATEAU_BOTTOM):
    for x in range(W):
        if cells[y][x] == "h" and rnd.random() < 0.05 and all((x - kx) ** 2 + (y - ky) ** 2 > kr * kr for kx, ky, kr in KEEP_OFF):
            put(x, y, "T")

# ---------------------------------------------------------------- props
props += [["boat", 61, 4, False], ["boat", 66, 4, True], ["campfire", 63, 12, False], ["tent_blue", 58, 10, False],
          ["crate_long", 67, 11, False], ["barrel_a", 69, 13, False], ["sacks_pile", 60, 14, False], ["crates_pair", 70, 10, False]]
props += [["reeds", 103, 59, False], ["reeds", 109, 65, True], ["rocks_moss", 102, 64, False]]   # the cold spring
props += [["highland_boulder", 15, 82, False], ["stones", 19, 86, False]]                       # the watch rock
props += [["boulder_moss", 60, 72, False], ["stones", 68, 71, False]]                            # the rim
for x, y in [(44, 96), (82, 97), (46, 82), (84, 82), (64, 98)]:
    props.append(["nest", x, y, False])
for x, y, k in [(42, 64, "ruin_pillar"), (88, 66, "stone_block"), (22, 64, "dead_tree"), (112, 80, "dead_tree"),
                (56, 52, "rocks_moss"), (76, 52, "boulder_moss"), (30, 98, "boulder_moss"), (100, 98, "stones")]:
    props.append([k, x, y, False])
for x, y in [(40, 24), (86, 30), (20, 20), (104, 18), (50, 38), (78, 38)]:
    props.append(["log_moss", x, y, False])
for x, y in [(30, 40), (98, 40), (60, 26)]:
    props.append(["mist_wisp", x, y, False])
props = [p for p in props if get(p[1], p[2]) in (".", "h")]

# the starts the mission places its teams on (one per team: party, nest, kin, patrol, rival, sentries)
starts = [[63, 12], [64, 90], [70, 88], [40, 58], [86, 30], [36, 54]]
data = {
    "name": "smugglers_face", "size": [W, H], "cells": "".join("".join(r) for r in cells),
    "mirror": "off", "mix": "diag", "biome": "jungle",
    "starts": starts, "teams": list(range(len(starts))), "mode": "1v1", "halls": [],
    "props": props, "checked": True,
}
out = os.path.join(os.path.dirname(__file__), "..", "..", "campaign", "maps", "smugglers_face.json")
with open(out, "w") as f:
    json.dump(data, f)
print("wrote", os.path.normpath(out), len(props), "props")
if __name__ == "__main__" and os.environ.get("SHOW"):
    for row in cells:
        print("".join(row))
