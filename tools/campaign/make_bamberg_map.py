#!/usr/bin/env python3
"""Writes campaign/maps/bamberg_barges.json, the map of Act 1's "The Barge Workshops" (a04b_barges, the story tree's other
a04: docs/campaign_act1_tree.md "a04"; what was built: docs/campaign_a04b_build.md), in the MAP EDITOR's own format (see
scripts/mapgen.gd: one letter per cell, . low, h high, r ramp, w water, f ford, t tree, k rock; props [name, x, y, flip]).
To edit by hand: copy it to <user folder>/maps/, open it in the MAP EDITOR, save, copy it back. Rebuild:
  python3 tools/campaign/make_bamberg_map.py

Bamberg on the Regnitz, autumn 2769, 112 x 72 cells (the autumn biome). Smaller than Fürth and cramped: the river is
everywhere. North is up; the Regnitz comes in from the south and splits round the town island.
  - THE WEST ARM (narrow) and THE EAST ARM (wide, the boats' arm) round THE ISLAND (the burghers' town: houses, the parish
    church, the Dominicans' house where Father Ferrer lodges, north).
  - THE DOMBERG (west bank): the cathedral hill, high ground, its ramp down to the town hall bridge.
  - THE BARGE HARBOUR (east arm): a wide basin with SIX PIERS; the guild's six workshops stand on the barges moored at
    them (the mission places the buildings on the piers' ends). The east bank's QUAY runs along them.
  - THE GUILD'S GARDENS (east bank, the market gardeners' ground the guild leased): the Honest One and its presses (the
    mission's standard start), the gardeners' plots round it.
  - THE BRIDGES: the upper bridge (east arm, north), the town hall bridge (west arm), the lower bridge (east arm, south).
  - THE OLD TIMBER YARD (the island's south tip) and THE SALVAGE QUAY (east bank, north): where the night shift goes
    (which one: the mission's version).
  - THE TOWN WALL across the east bank's south end with ONE GATE (the south gate), then THE MEADOWS up the valley where
    the machine's ground has crept down the river (the mission's seed and links).
"""
import json
import os

W, H = 112, 72
cells = [["."] * W for _ in range(H)]
props = []


def put(x, y, ch):
    if 0 <= x < W and 0 <= y < H:
        cells[y][x] = ch


def get(x, y):
    return cells[y][x] if 0 <= x < W and 0 <= y < H else "#"


def rect(x0, y0, x1, y1, ch):
    for y in range(y0, y1):
        for x in range(x0, x1):
            put(x, y, ch)


def river(points, width, ch="w"):
    """Water along a polyline, `width` cells across (a disc stamped every half cell)."""
    r = width / 2.0
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for i in range(n + 1):
            cx = x0 + (x1 - x0) * i / n
            cy = y0 + (y1 - y0) * i / n
            for y in range(int(cy - r) - 1, int(cy + r) + 2):
                for x in range(int(cx - r) - 1, int(cx + r) + 2):
                    if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                        put(x, y, ch)


# ---------------------------------------------------------------- woods round the edges (the map's frame)
for x in range(W):
    put(x, 0, "t")
    put(x, H - 1, "t")
for y in range(H):
    put(0, y, "t")
    put(W - 1, y, "t")
    put(W - 2, y, "t")

# ---------------------------------------------------------------- the Domberg, the cathedral hill (west bank, high ground)
rect(3, 6, 26, 38, "h")
for y in range(19, 24):                                   # its ramp down to the town hall bridge
    put(26, y, "r")
    put(27, y, "r")
rect(3, 2, 26, 6, "t")                                     # the bishop's garden woods above it
for y in range(40, H - 1):                                 # the west bank's south: gardens and orchards
    for x in range(2, 30):
        if (x * 7 + y * 11) % 9 < 2:
            put(x, y, "t")

# ---------------------------------------------------------------- the rivers
SPLIT = (57, 58)
MAIN = [(61, 72), (59, 64), SPLIT]
WEST_ARM = [SPLIT, (47, 53), (39, 44), (36, 32), (35, 16), (35, 0)]
EAST_ARM = [SPLIT, (66, 53), (71, 45), (73, 32), (73, 14), (74, 0)]
river(MAIN, 6.5)
river(WEST_ARM, 3.6)
river(EAST_ARM, 5.0)

# ---------------------------------------------------------------- the barge harbour: a basin on the east arm, six piers
BASIN = (71, 11, 82, 43)                                   # x0, y0, x1, y1 (water)
rect(BASIN[0], BASIN[1], BASIN[2], BASIN[3], "w")
PIER_X = (74, 82)                                          # a pier's land, from its end (x 74) to the quay (x 81)
PIERS = [12, 17, 22, 27, 32, 37]                           # each pier's top row; 4 rows of land, a row of water between
for y0 in PIERS:
    rect(PIER_X[0], y0, PIER_X[1], y0 + 4, ".")
# the quay along the harbour (x 82-84) is land already; keep it clear
rect(82, 8, 85, 52, ".")

# ---------------------------------------------------------------- the bridges (fords)
FORDS = [(range(5, 9), range(66, 82)),                     # the upper bridge, east arm
         (range(26, 30), range(30, 42)),                   # the town hall bridge, west arm
         (range(45, 49), range(62, 80))]                   # the lower bridge, east arm
for ys, xs in FORDS:
    for y in ys:
        for x in xs:
            if cells[y][x] == "w":
                put(x, y, "f")

# ---------------------------------------------------------------- the town wall across the east bank's south end, ONE gate
WALL_Y = (53, 55)
GATE_X = range(84, 90)
for y in range(*WALL_Y):
    for x in range(60, W - 2):
        if x in GATE_X or cells[y][x] in ("w", "f"):
            continue
        put(x, y, "k")

# ---------------------------------------------------------------- woods east of the gardens and up the valley's sides
for y in range(1, H - 1):
    for x in range(104, W - 2):
        if cells[y][x] == "." and (x + y) % 3 != 0:
            put(x, y, "t")
for y in range(56, H - 1):
    for x in range(64, 104):
        if cells[y][x] == "." and ((x * 5 + y * 13) % 11 == 0) and not (70 <= x <= 100 and 57 <= y <= 68):
            put(x, y, "t")


# ---------------------------------------------------------------- props
def free(x, y, n=1):
    return all(0 <= xx < W and 0 <= yy < H and cells[yy][xx] == "." for yy in range(y, y + n) for xx in range(x, x + n))


# the places the mission builds on or walks through: no props there
CLEAR = [
    (74, 11, 11, 33),           # the piers' ends, the quay
    (85, 12, 18, 32),           # the guild's gardens round the Honest One (the standard start's presses)
    (74, 43, 16, 10),           # the timber quay and the way to the gate
    (82, 2, 8, 8),              # the salvage quay
    (66, 56, 38, 14),           # the machine's meadow ground
    (48, 2, 14, 8),             # the Dominicans' house (Ferrer's start)
    (42, 38, 10, 14),           # the old timber yard on the island's tip
]


def in_clear(x, y):
    return any(x0 <= x < x0 + w and y0 <= y < y0 + h for (x0, y0, w, h) in CLEAR)


def add(name, x, y, flip=False, n=1):
    if free(x, y, n) and not in_clear(x, y):
        props.append([name, x, y, flip])


def add_any(name, x, y, flip=False):
    props.append([name, x, y, flip])


# the island: the burghers' town, close houses, the parish church
for y in range(3, 52, 4):
    for x in range(40, 70, 4):
        if free(x, y, 2) and not in_clear(x, y) and (x * 3 + y) % 7 != 0:
            props.append(["cottage" if (x + y) % 3 else "shed", x, y, (x // 4) % 2 == 1])
add_any("chapel", 52, 24)
add_any("chapel_tower", 56, 23)
add_any("well", 50, 30)
add_any("chapel", 53, 3)                                   # the Dominicans' house (Ferrer lodges here)
# the town hall on its bridge (the bridge's middle) and the fishermen's houses on the west arm ("Little Venice")
add_any("chapel_tower", 35, 25)
for y in (12, 16, 20, 34, 38):
    add("cottage", 40, y, True, 2)
for (x, y) in [(39, 14), (39, 22), (40, 36)]:
    add_any("boat", x, y, x % 2 == 0)
# the Domberg: the cathedral and the bishop's residence
props += [["chapel", 12, 14, False], ["chapel_tower", 9, 12, False], ["chapel_tower", 16, 12, False],
          ["ruin_keep", 18, 26, False], ["flag", 14, 10, False], ["banner_pole", 21, 22, False]]
for (x, y) in [(6, 30), (10, 32), (6, 20), (22, 32)]:
    add("cottage", x, y, False, 2)
# the harbour: barges and boats between the piers, crates and capstans on the quay
for i, y0 in enumerate(PIERS):
    add_any("boat", 72, y0 + 1, i % 2 == 0)
    add_any("crate_long" if i % 2 else "crates_pair", 83, y0 + 1)
    add_any("barrel_b" if i % 3 else "barrel_tall", 84, y0 + 3)
props += [["anchor", 82, 10, False], ["sacks_pile", 83, 43, False], ["boat", 72, 9, True], ["boat", 75, 42, False]]
# the gardens round the guild's ground (the gardeners' plots and sheds)
for (x, y) in [(88, 8), (94, 8), (100, 9), (88, 46), (96, 47), (101, 45), (102, 30), (102, 18)]:
    add("haybales" if (x + y) % 2 else "shed", x, y, False, 2)
for (x, y) in [(90, 6), (97, 6), (93, 48), (99, 50), (103, 38), (103, 24)]:
    add("fence", x, y)
# the timber quay and the salvage quay
props += [["log", 76, 50, False], ["log", 78, 51, False], ["crate_open", 80, 50, False], ["drying_rack", 74, 44, False],
          ["wagon", 91, 3, False], ["cart_b", 92, 6, False], ["crate_small", 90, 8, False], ["barrel_open", 81, 9, False]]
# the south gate and the wall's towers
props += [["ruin_tower", 82, 52, False], ["ruin_tower", 90, 52, False], ["signpost", 87, 56, False]]
for x in range(62, 104, 8):
    if cells[53][x] == "k":
        props.append(["ruin_wall", x, 52, False])
# the meadows up the valley: hedges, a mill's ruin, dead trees where the gear ground came
for (n, x, y) in [("ruin_wall", 72, 66), ("ruin_pillar", 74, 67), ("dead_tree", 68, 62), ("dead_trunk", 102, 64),
                  ("stone_block", 98, 58), ("rocks_moss", 66, 68), ("dead_tree", 100, 68), ("fence", 70, 58)]:
    props.append([n, x, y, False])
# the west bank's south: orchards' edge, a wayside cross
props += [["cross_wood", 30, 44, False], ["signpost", 28, 40, False], ["pine", 10, 50, False], ["pine", 20, 60, False]]

starts = [[90, 22], [86, 62]]
data = {
    "name": "bamberg_barges", "size": [W, H], "cells": "".join("".join(r) for r in cells),
    "mirror": "off", "mix": "diag", "biome": "autumn",
    "starts": starts, "teams": [0, 1], "mode": "1v1", "halls": [],
    "props": props, "checked": True,
}
out = os.path.join(os.path.dirname(__file__), "..", "..", "campaign", "maps", "bamberg_barges.json")
with open(out, "w") as f:
    json.dump(data, f)
print("wrote", os.path.normpath(out), len(props), "props")
if __name__ == "__main__" and os.environ.get("ASCII"):
    for y in range(H):
        print("%2d " % y + "".join(cells[y]))
