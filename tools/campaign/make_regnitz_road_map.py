#!/usr/bin/env python3
"""Writes campaign/maps/regnitz_road.json, the map of Act 1's "The Refugee Road" (a02b_refugee_road, the other branch of
slot a02: docs/campaign_act1_tree.md "A02b"; what was built: docs/campaign_a02b_refugee_road_build.md), in the MAP
EDITOR's own format (scripts/mapgen.gd: one letter per cell, . low, h high, r ramp, w water, f ford, t tree, k rock;
props [name, x, y, flip]). Rebuild:
  python3 tools/campaign/make_regnitz_road_map.py
The mission's script (tools/campaign/make_a02b_mission.py) imports AREAS and ROAD from here: one place for the places.

The road from the Reichswald camps to Fürth, March 2768, 128 x 80 cells, the snow melting (the snow biome):
  - NUREMBERG (north-east corner): the walls, unwalkable, a WEST GATE (on the Pegnitz's north bank) and a SOUTH GATE (on
    the people's bank). The machine's first COPIES (the mission's: seeds in clearings) stand between the city and the road.
  - THE PEGNITZ comes out of the city and runs west to Fürth; a ford half way (the north bank's way over). THE REDNITZ
    comes up from the south and meets it at Fürth; together they make THE REGNITZ, flowing north past the town's west.
  - THE CAMPS (south-east, in the Reichswald): where Nuremberg's people wintered after the fall. THE ROAD runs north-west
    between the two rivers to Fürth. FÜRTH (west, in the angle of the rivers): its houses, its church, the market where
    the people are safe, and the barges on the Regnitz. THE LINE (the mission's palisades) is dug across the road east of
    the town, from the Pegnitz to the Rednitz: this map keeps its cells free.
"""
import json
import os

W, H = 128, 80
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")

LINE_X = 46                  # the line, dug at the end (the mission lays it)
ROAD_GATE = (31, 36)         # its gate cells on the road (y from, to)

# ---------------------------------------------------------------- the places (x, y, w, h in cells): the mission's areas
AREAS = {
    # the camps in the Reichswald (Nuremberg's people), the muster on the road
    "camp_1": [97, 63, 6, 4], "camp_2": [104, 50, 6, 5], "camp_3": [109, 66, 6, 5], "camp_4": [89, 72, 6, 4],
    "muster": [94, 57, 6, 5], "guild_start": [96, 59, 6, 4],
    # the road to Fürth (waypoints)
    "r1": [87, 55, 4, 4], "r2": [79, 51, 4, 4], "r3": [71, 47, 4, 4], "r4": [63, 43, 4, 4], "r5": [56, 38, 4, 4],
    "r6": [50, 33, 4, 4], "line_gate": [43, 31, 5, 6], "furth_in": [31, 25, 8, 6],
    # stretches of road (for "where is the column")
    "road_east": [76, 46, 26, 16], "road_mid": [56, 36, 22, 16], "road_west": [44, 28, 16, 14],
    # Fürth, the line, the barges
    "furth": [28, 21, 17, 16], "line": [44, 21, 5, 25], "dig_post": [38, 28, 6, 12], "barges": [24, 3, 6, 9],
    "church": [35, 32, 5, 4],
    # the machine: the city's gates, its copies in the clearings, the north bank
    "south_gate": [111, 35, 9, 5], "west_gate": [99, 9, 8, 7], "city": [110, 0, 18, 32],
    "copy_a": [96, 37, 7, 6], "copy_b": [77, 27, 7, 6], "copy_n": [63, 6, 7, 6],
    "north_ford": [60, 16, 7, 6], "north_bank": [50, 2, 56, 14],
    # the version's second way in (Campaign.version_data: one bank = the south gate again; two banks = the west gate)
    "second_gate": [111, 35, 9, 5],
    # where the hunters come at the column from (flanks of the road)
    "flank_e": [100, 44, 6, 6], "flank_m": [70, 34, 6, 6], "flank_w": [56, 26, 6, 5],
    "behind_line": [26, 20, 19, 26],
}
ROAD = ["r1", "r2", "r3", "r4", "r5", "r6", "line_gate", "furth_in"]

cells = [["."] * W for _ in range(H)]
props = []


def put(x, y, ch):
    if 0 <= x < W and 0 <= y < H:
        cells[y][x] = ch


def get(x, y):
    return cells[y][x] if 0 <= x < W and 0 <= y < H else "k"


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


def centre(a):
    x, y, w, h = AREAS[a]
    return (x + w / 2.0, y + h / 2.0)


def clear_line(p, q, half):
    """Clears trees along a straight line (a road), `half` cells either side."""
    (x0, y0), (x1, y1) = p, q
    n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
    for i in range(n + 1):
        cx = x0 + (x1 - x0) * i / n
        cy = y0 + (y1 - y0) * i / n
        for y in range(int(cy - half), int(cy + half) + 1):
            for x in range(int(cx - half), int(cx + half) + 1):
                if get(x, y) == "t":
                    put(x, y, ".")


# ---------------------------------------------------------------- the rivers
PEGNITZ = [(108, 25), (96, 23), (82, 21), (68, 19), (54, 18), (40, 19), (28, 21), (24, 22)]
REDNITZ = [(84, 80), (78, 70), (68, 62), (56, 54), (47, 47), (38, 44), (30, 36), (26, 28), (24, 23)]
REGNITZ = [(24, 22), (22, 12), (21, 0)]
river(PEGNITZ, 3.2)
river(REDNITZ, 3.0)
river(REGNITZ, 4.0)
# the fords: the north ford half way along the Pegnitz (the north bank's way over), Fürth's own bridge
for (x0, x1) in [(61, 66), (32, 36)]:
    for x in range(x0, x1):
        for y in range(12, 26):
            if cells[y][x] == "w":
                put(x, y, "f")

# ---------------------------------------------------------------- the woods: the Reichswald (east), thinner to the west
for y in range(H):
    for x in range(W):
        if cells[y][x] != ".":
            continue
        h = (x * 7 + y * 13 + (x * y) % 5) % 11
        dense = 4 if x > 70 else 2            # (the forest thins toward Fürth's fields)
        if h < dense:
            put(x, y, "t")
# the frame
for x in range(W):
    for y in (0, H - 1):
        if cells[y][x] == ".":
            put(x, y, "t")
for y in range(H):
    for x in (0, 1, W - 1):
        if cells[y][x] == ".":
            put(x, y, "t")

# ---------------------------------------------------------------- Nuremberg's walls and the city behind them (north-east)
WALL_X, WALL_Y = 108, 32
GATE_W = range(10, 16)                      # the west gate (north bank)
GATE_S = range(113, 119)                    # the south gate (the people's bank)
for y in range(0, WALL_Y + 2):
    for x in range(WALL_X, W):
        if cells[y][x] in ("w", "f"):
            continue
        put(x, y, "k")
for y in GATE_W:
    for x in range(WALL_X, WALL_X + 4):
        put(x, y, ".")
for x in GATE_S:
    for y in range(WALL_Y - 2, WALL_Y + 2):
        put(x, y, ".")
for y in range(1, WALL_Y, 4):
    if y not in GATE_W:
        props.append(["ruin_wall", WALL_X - 1, y, False])
for x in range(WALL_X + 2, W - 1, 4):
    if x not in GATE_S:
        props.append(["ruin_wall", x, WALL_Y + 1, False])
props += [["ruin_tower", 106, 6, False], ["ruin_tower", 106, 18, False], ["ruin_tower", 110, 31, False], ["ruin_tower", 121, 31, False],
          ["ruin_keep", 118, 12, False], ["chapel_tower", 122, 22, False], ["ruin_tower", 114, 4, False], ["flag", 119, 10, False]]

# ---------------------------------------------------------------- clearings: the road, the camps, the copies, Fürth, the line
pts = [centre("guild_start"), centre("muster")] + [centre(a) for a in ROAD]
for p, q in zip(pts, pts[1:]):
    clear_line(p, q, 3)
for a in ("camp_1", "camp_2", "camp_3", "camp_4"):
    clear_line(centre(a), centre("muster"), 2)
for a in AREAS:
    if a in ("city", "north_bank", "road_east", "road_mid", "road_west"):
        continue
    x, y, w, h = AREAS[a]
    for yy in range(y - 1, y + h + 1):
        for xx in range(x - 1, x + w + 1):
            if get(xx, yy) == "t":
                put(xx, yy, ".")
# the way the hunters walk out of the south gate to the road, and from the west gate to the north ford
clear_line(centre("south_gate"), centre("flank_e"), 2)
clear_line(centre("south_gate"), centre("copy_a"), 2)
clear_line(centre("copy_a"), centre("copy_b"), 2)
clear_line(centre("copy_b"), centre("flank_m"), 2)
clear_line(centre("west_gate"), centre("north_ford"), 2)
clear_line(centre("north_ford"), centre("flank_w"), 2)
clear_line(centre("copy_n"), centre("north_ford"), 2)
# Fürth and the line: open ground
for y in range(20, 46):
    for x in range(24, 50):
        if cells[y][x] == "t":
            put(x, y, ".")
for y in range(2, 13):
    for x in range(23, 31):
        if cells[y][x] == "t":
            put(x, y, ".")

# ---------------------------------------------------------------- props
# the camps: tents, fires, the charcoal burners' huts
props += [["tent_white", 98, 64, False], ["campfire", 101, 66, False], ["tent_round", 102, 63, True],
          ["tent_blue", 105, 51, False], ["campfire", 108, 53, False], ["cart_b", 106, 54, True],
          ["tent_white", 110, 67, True], ["cauldron", 113, 68, False], ["tent_round", 111, 70, False],
          ["tent_blue", 90, 72, False], ["campfire", 93, 74, False], ["log", 95, 61, False], ["stump", 92, 64, False]]
# the road: a wayside cross, a burnt farm, hedges, a cart left behind
props += [["cross_wood", 84, 54, False], ["signpost", 68, 45, False], ["cart_a", 76, 50, True], ["fence", 60, 41, False],
          ["haystack_b", 54, 41, False], ["dead_trunk", 74, 44, False], ["shed", 66, 49, False], ["scarecrow", 58, 46, False]]
# Fürth: houses, the church, the market well
for i, (x, y) in enumerate([(29, 23), (33, 22), (37, 22), (41, 23), (36, 37), (40, 38), (20, 30), (18, 36)]):
    if all(cells[yy][xx] == "." for yy in range(y, y + 2) for xx in range(x, x + 2)):
        props.append(["cottage" if i % 3 else "shed", x, y, i % 2 == 1])
props += [["chapel", 35, 32, False], ["chapel_tower", 39, 31, False], ["well", 34, 28, False], ["tent_red", 40, 26, False],
          ["banner_pole", 42, 29, False], ["crates_pair", 39, 30, False]]
# the barges on the Regnitz, by the landing north of the town
props += [["boat", 22, 4, False], ["boat", 22, 8, True], ["crate_long", 26, 6, False], ["barrel_b", 27, 9, False]]
# the north bank: a farm and pines
props += [["cottage", 80, 8, False], ["shed", 84, 9, True], ["pine", 56, 4, False], ["pine", 92, 5, False]]
# keep props off water and rock
props = [p for p in props if get(p[1], p[2]) in (".", "t")]

starts = [[98, 58], [114, 40]]
data = {
    "name": "regnitz_road", "size": [W, H], "cells": "".join("".join(r) for r in cells),
    "mirror": "off", "mix": "diag", "biome": "snow",
    "starts": starts, "teams": [0, 1], "mode": "1v1", "halls": [],
    "props": props, "checked": True,
}


def ascii_of(step=2):
    return "\n".join("".join(cells[y][x] for x in range(0, W, step)) for y in range(0, H, step))


if __name__ == "__main__":
    out = os.path.join(ROOT, "campaign", "maps", "regnitz_road.json")
    with open(out, "w") as f:
        json.dump(data, f)
    print("wrote", os.path.normpath(out), len(props), "props")
    import sys
    if "ascii" in sys.argv:
        print(ascii_of())
