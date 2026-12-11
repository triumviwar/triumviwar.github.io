#!/usr/bin/env python3
"""Writes campaign/maps/long_way_down.json, the map of Act 1's "The Long Way Down" (a05b_long_way, the other branch of
the a05 slot: docs/campaign_act1_tree.md; what was built: docs/campaign_a05b_long_way_build.md), in the MAP EDITOR's own
format (scripts/mapgen.gd: one letter per cell, . low, h high, r ramp, w water, f ford, t tree, k rock, K high rock,
T scrub on the high ground; props [name, x, y, flip]). Rebuild:
  python3 tools/campaign/make_long_way_map.py

The cloud mountain again (the dry season 2769), but with no map: a03's `map` was kept back, so nobody knows the
commission's short path. 128 x 150 cells, the jungle biome:
  - NORTH, THE TOP: the same top as the Specimens' map (tools/campaign/make_plateau_descent_map.py): THE NEST'S HOLLOW,
    THE EGG BED, the three beds of young in THE FERNS and THE EXPEDITION'S CAMP. The top's south edge is a cliff with no
    way down but ONE OLD RAMP at the far west (Benedito's memory).
  - THE MOUNTAIN'S SPUR: below the camp the high ground runs on south to row 100, cliffs all round: the carts must go
    ROUND it, west, then south, then east.
  - THE WEST: the forest village of SANTA LUZIA at the ramp's foot; the IGARAPÉ PRETO (a stream) across the way with ONE
    FORD; the village of BOM JARDIM below it.
  - THE SOUTH: the trail runs east under the spur to the RIO DAS PEDRAS (a stream coming down from the spur to the
    river) and its ONE FORD; the village of TRÊS PONTES on its east bank.
  - THE SOUTH-EAST: the river and BENEDITO'S CANOES at a sand quay; the Sire's lair in the forest to the east.
  - The pack waits in small clearings along the way (the mission's raid areas), with paths to the trail.
"""
import json
import math
import os
import random

W, H = 128, 150
cells = [["."] * W for _ in range(H)]
props = []
rnd = random.Random(2769 * 7)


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


def stroke(points, r):
    """The cells within r of a polyline."""
    out = set()
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for i in range(n + 1):
            cx, cy = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
            for yy in range(int(cy - r) - 1, int(cy + r) + 2):
                for xx in range(int(cx - r) - 1, int(cx + r) + 2):
                    if (xx + 0.5 - cx) ** 2 + (yy + 0.5 - cy) ** 2 <= r * r:
                        out.add((xx, yy))
    return out


# ---------------------------------------------------------------- the top (as the Specimens' map) and the spur
TOP = 4
EDGE = 52                   # the top's south edge (the cliff)
OLD_X = (11, 17)            # the one old ramp, far west (6 wide)
SPUR = (38, 100)            # the spur's x range at its root (the high ground runs on south)
SPUR_END = 100              # ... to this row


def spur_left(y):
    return SPUR[0] + int(1.5 * math.sin(y * 0.19)) + max(0, (y - 80) // 4)


def spur_right(y):
    return SPUR[1] - int(1.5 * math.sin(y * 0.23 + 1.1)) - max(0, (y - 84) // 4)


def bottom_edge(x):
    if OLD_X[0] - 3 <= x < OLD_X[1] + 3:
        return EDGE
    return EDGE - 1 + int(2 * math.sin(x * 0.23) + 1.5 * math.sin(x * 0.08 + 0.7))


def left_edge(y):
    return 6 + int(1.5 * math.sin(y * 0.21))


def right_edge(y):
    return W - 7 - int(1.5 * math.sin(y * 0.17 + 0.4))


for y in range(H):
    for x in range(W):
        if TOP + int(1.2 * math.sin(x * 0.15)) <= y < bottom_edge(x) and left_edge(y) <= x < right_edge(y):
            put(x, y, "h")
        elif EDGE - 2 <= y < SPUR_END + int(1.5 * math.sin(x * 0.2)) and spur_left(y) <= x < spur_right(y):
            put(x, y, "h")

# ---------------------------------------------------------------- THE NEST'S HOLLOW (as the Specimens' map)
HOLLOW = (44, 8, 86, 31)
for y in range(HOLLOW[1], HOLLOW[3]):
    for x in range(HOLLOW[0], HOLLOW[2]):
        dx = min(x - HOLLOW[0], HOLLOW[2] - 1 - x)
        dy = min(y - HOLLOW[1], HOLLOW[3] - 1 - y)
        if dx + dy >= 3:
            put(x, y, ".")
for x0, x1 in [(47, 53), (77, 83)]:
    rect(x0, HOLLOW[3] - 1, x1, HOLLOW[3], "r")

# ---------------------------------------------------------------- the one old ramp down (far west)
rect(OLD_X[0], EDGE, OLD_X[1], EDGE + 1, "r")

# ---------------------------------------------------------------- black pools and sandstone towers on the top
# (no pool on the way west along the top: the carts' only road; a sim jammed three carts there)
for cx, cy, r in [(28, 18, 2.6), (104, 16, 2.4), (96, 46, 1.8), (70, 76, 2.2), (52, 88, 1.6)]:
    blob(cx, cy, r, "w", "h")
KEEP_OFF = [(64, 44, 13), (32, 38, 6), (64, 38, 5), (96, 38, 6), (40, 47, 6), (32, 46, 6), (24, 47, 6), (14, 48, 6), (50, 34, 5),
            (80, 34, 5), (88, 47, 6)]
for cx, cy, r in [(16, 24, 1.8), (22, 34, 1.5), (40, 20, 1.6), (92, 22, 1.8), (112, 30, 1.6), (110, 44, 1.5),
                  (100, 8, 1.3), (20, 10, 1.4), (74, 46, 1.2), (52, 46, 1.2), (118, 14, 1.4), (12, 40, 1.4),
                  (60, 66, 1.8), (84, 82, 1.6), (48, 72, 1.4), (76, 94, 1.3)]:
    if all((cx - kx) ** 2 + (cy - ky) ** 2 > kr * kr for kx, ky, kr in KEEP_OFF):
        blob(cx, cy, r, "K", "h")

# ---------------------------------------------------------------- the river (south) and the quay (south-east)
for x in range(W):
    for y in range(H - 6 + int(1.3 * math.sin(x * 0.09)), H):
        put(x, y, "w")
QUAY = (90, 114)
for x in range(QUAY[0], QUAY[1]):
    for y in range(H - 13, H - 5):
        put(x, y, ".")

# ---------------------------------------------------------------- the two streams and their fords
S1_Y = 84                   # the Igarapé Preto: west to east across the west strip, into the spur's cliff foot
FORD1 = (13, 22)
for x in range(0, 44):
    if get(x, S1_Y) == "h":
        break
    yy = S1_Y + int(1.2 * math.sin(x * 0.4))
    for y in range(yy - 1, yy + 2):
        if get(x, y) == ".":
            put(x, y, "f" if FORD1[0] <= x < FORD1[1] else "w")
S2_X = 58                   # the Rio das Pedras: from the spur's foot south into the river
FORD2 = (113, 121)
for y in range(96, H):
    xx = S2_X + int(1.2 * math.sin(y * 0.33))
    for x in range(xx - 1, xx + 2):
        if get(x, y) == ".":
            put(x, y, "f" if FORD2[0] <= y < FORD2[1] else "w")

# ---------------------------------------------------------------- the trail round the mountain, the pack's paths
TRAIL = [(14, EDGE + 1), (15, 58), (20, 66), (17, 76), (17, 85), (18, 94), (20, 104), (30, 114), (46, 117), (58, 117),
         (74, 118), (86, 126), (98, H - 12)]
PACK = [[(8, 74), (17, 76)], [(30, 92), (18, 94)], [(40, 130), (34, 120), (30, 114)], [(70, 106), (70, 112), (66, 117)],
        [(96, 110), (90, 120), (86, 126)], [(118, 128), (110, 134), (104, H - 12)], [(30, 60), (20, 62)]]
VILLAGES = [(21, 66), (21, 103), (75, 120)]       # Santa Luzia, Bom Jardim, Três Pontes (their squares)
trail = stroke(TRAIL, 2.2)
for pk in PACK:
    trail |= stroke(pk, 1.3)
for cx, cy in [(8, 74), (30, 92), (40, 130), (70, 106), (96, 110), (118, 128), (30, 60)]:
    trail |= stroke([(cx - 2, cy), (cx + 2, cy)], 2.6)
for cx, cy in VILLAGES:
    trail |= {(x, y) for y in range(cy - 7, cy + 8) for x in range(cx - 8, cx + 9) if (x - cx) ** 2 / 64 + (y - cy) ** 2 / 49 <= 1}
for y in range(H):
    for x in range(W):
        if cells[y][x] != ".":
            continue
        if (x, y) in trail or (QUAY[0] - 2 <= x < QUAY[1] + 2 and y >= H - 15):
            continue
        if not (y >= EDGE + 1 or x < 4 or x >= W - 4 or y < 3):
            continue            # (the top's own low ground, the nest's hollow, stays open as in the Specimens' map)
        near_cliff = any(get(x + dx, y + dy) == "h" for dx, dy in ((0, -2), (2, 0), (-2, 0), (0, 2)))
        p = 0.34 if near_cliff else 0.6
        if (x // 9 + y // 9) % 7 == 0:
            p = 0.15
        if rnd.random() < p:
            put(x, y, "t")
# fallen rock along the top's cliff foot (not in front of the ramp)
for x in range(W):
    y = bottom_edge(x)
    if get(x, y - 1) == "h" and get(x, y) in (".", "t") and not (OLD_X[0] - 1 <= x < OLD_X[1] + 1):
        if rnd.random() < 0.5:
            put(x, y, "k")
# low scrub on the top and the spur, off the paths
for y in range(TOP, SPUR_END):
    for x in range(W):
        if cells[y][x] == "h" and rnd.random() < 0.045 and all((x - kx) ** 2 + (y - ky) ** 2 > kr * kr for kx, ky, kr in KEEP_OFF):
            put(x, y, "T")

# ---------------------------------------------------------------- props
TRAIL_CELLS = stroke(TRAIL, 3.4)
props += [["boat", 96, H - 5, False], ["boat", 100, H - 5, True], ["boat", 104, H - 5, False], ["boat", 108, H - 6, True],
          ["campfire", 94, H - 10, False], ["sacks_pile", 110, H - 11, False], ["anchor", 112, H - 8, False]]
props += [["tent_white", 56, 43, False], ["tent_white", 72, 43, True], ["campfire", 64, 47, False],
          ["crates_pair", 58, 47, False], ["sacks_pile", 70, 47, False]]               # the expedition's camp
props += [["reeds", 46, 19, False], ["reeds", 48, 23, True], ["reeds", 45, 22, False]]  # the egg bed
for x, y in [(52, 12), (78, 12), (52, 26), (78, 26), (65, 10)]:
    props.append(["nest", x, y, False])
for x, y in [(32, 38), (64, 37), (96, 38)]:
    props.append(["shrub_dark", x, y, False])
# Santa Luzia: a chapel, the cross, houses on stilts, the square's fire
props += [["chapel", 26, 61, False], ["chapel_tower", 29, 60, False], ["cross_wood", 24, 64, False], ["campfire", 22, 68, False]]
for i, (x, y) in enumerate([(26, 70), (12, 62), (11, 69), (27, 66)]):
    props.append(["cottage", x, y, i % 2 == 1])
# Bom Jardim: houses, gardens, a fence
props += [["planter", 25, 100, False], ["fence", 26, 106, False], ["basket_grain", 24, 104, False], ["drying_rack", 15, 99, False]]
for i, (x, y) in enumerate([(27, 98), (13, 104), (26, 109), (14, 109)]):
    props.append(["cottage", x, y, i % 2 == 0])
# Três Pontes: a chapel by the stream, houses, the boats of the crossing
props += [["chapel", 80, 114, True], ["cross_wood", 77, 117, False], ["campfire", 74, 122, False], ["boat", 61, 124, False]]
for i, (x, y) in enumerate([(82, 122), (70, 114), (69, 125), (83, 117)]):
    props.append(["cottage", x, y, i % 2 == 1])
for x, y in [(40, 70), (8, 90), (100, 70), (112, 96), (48, 134), (84, 136)]:
    props.append(["log_moss", x, y, False])
# the Lisbon crates on the quay (the act's one crate hint, as in the Specimens)
props += [["crates_pair", 108, H - 10, False], ["barrel_b", 111, H - 10, False]]
# (each village's SQUARE, where a man stands to ask, is kept clear: the mission's areas sq1..sq3)
SQUARES = [(24, 64), (24, 101), (79, 122)]
props = [p for p in props if get(p[1], p[2]) in (".", "h") and (p[1], p[2]) not in TRAIL_CELLS
         and all((p[1] - sx) ** 2 + (p[2] - sy) ** 2 > 16 for sx, sy in SQUARES)]

# the starts the mission places its teams on (one per team: expedition, convoy, creatures, pack, villages)
starts = [[64, 45], [62, 45], [64, 16], [120, 80], [21, 66]]
data = {
    "name": "long_way_down", "size": [W, H], "cells": "".join("".join(r) for r in cells),
    "mirror": "off", "mix": "diag", "biome": "jungle",
    "starts": starts, "teams": list(range(len(starts))), "mode": "1v1", "halls": [],
    "props": props, "checked": True,
}
out = os.path.join(os.path.dirname(__file__), "..", "..", "campaign", "maps", "long_way_down.json")
with open(out, "w") as f:
    json.dump(data, f)
print("wrote", os.path.normpath(out), len(props), "props")
if __name__ == "__main__" and os.environ.get("SHOW"):
    for row in cells:
        print("".join(row))
