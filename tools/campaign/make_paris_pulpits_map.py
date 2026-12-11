#!/usr/bin/env python3
"""Writes campaign/maps/paris_pulpits.json, the map of Act 1's "The Paris Pulpits" (a06b_pulpits, the a06 slot's other
branch: docs/campaign_act1_tree.md; what was built: docs/campaign_a06b_pulpits_build.md). Rebuild:
  python3 tools/campaign/make_paris_pulpits_map.py            (add --ascii for a text picture)
The mission script (make_a06b_mission.py) imports build() for the areas and the lots: change the town here, run both.

The same Paris as a06's (make_paris_map.build: the camp, the toll wall and its one gate, the faubourg's street, the
Marais, the Grève and the Hôtel de Ville, the Seine, the Cité and Notre-Dame, the left bank), July 2769, but the city a
mission of preaching needs: THE PLACE ROYALE opened in the north of the Marais (the first of the three PULPITS: the
squares where the poor quarters gather), with the PARVIS of Notre-Dame and the PLACE MAUBERT the other two; a street
from the Bastille up to the Place Royale; the Petit Pont's approach kept open both ways.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_paris_map   # noqa: E402

NAME = "paris_pulpits"
ROYALE = [46, 7, 58, 17]          # the Place Royale (x0, y0, x1, y1): the first pulpit, in the north of the Marais
RUE_ROYALE = [58, 11, 72, 14]     # the street from the square east to the Bastille's north side
RUE_BASTILLE_N = [68, 13, 71, 24]  # and down the Bastille's north block to the Place de la Bastille
PULPITS = ["royale", "parvis", "maubert"]


def _pulpit_streets(c):
    c.square("royale", ROYALE, props=[["well", 52, 12], ["stall", 48, 9], ["banner_pole", 56, 9]])
    c.street("rue_royale", RUE_ROYALE)
    c.street("rue_bastille_n", RUE_BASTILLE_N)
    # (the Bastille's north block is cut by that street: keep only its pieces either side)
    keep = []
    for b in c.blocks:
        x0, y0, x1, y1 = b["rect"]
        r0, s0, r1, s1 = RUE_BASTILLE_N
        if b["district"] == "bastille_n" and x0 < r1 and r0 < x1 and y0 < s1 and s0 < y1:
            for piece in ([x0, y0, r0, y1], [r1, y0, x1, y1]):
                if piece[2] - piece[0] >= 2 and piece[3] - piece[1] >= 2:
                    keep.append({"rect": piece, "district": b["district"]})
        else:
            keep.append(b)
    c.blocks = keep


def build():
    return make_paris_map.build(NAME, before_houses=_pulpit_streets)


def areas_extra(c):
    """The mission's areas beyond the town's own: a06's (the camp, the bridges, the barricades' places) and the pulpits'."""
    out = make_paris_map.areas_extra(c)
    out["royale_approach"] = [58, 10, 8, 5]
    out["bastille_yard"] = [68, 26, 10, 12]
    out["parvis_west"] = [56, 54, 6, 7]
    out["maubert_north"] = [60, 66, 8, 4]
    return out


if __name__ == "__main__":
    city = build()
    probs = city.check((116, 31))
    # every pulpit, the Grève's west side and the port are reached from the camp (no barricade in)
    got = city.reach((116, 31))
    for nm in PULPITS + ["bastille", "greve_west", "port"]:
        x, y, w, h = (city.areas[nm] if nm in city.areas else areas_extra(city)[nm])
        if not any((xx, yy) in got for yy in range(y, y + h) for xx in range(x, x + w)):
            probs.append("%s is not reached from the camp" % nm)
    # the one barricade (a06's second, at x 91) shuts the street: with it in, nothing west of it from the camp
    for x, y in make_paris_map.barricade_cells("bar_2"):
        city.foot.add((x, y))
    got = city.reach((116, 31))
    for nm in ("bastille", "royale", "parvis", "maubert", "port"):
        x, y, w, h = city.areas[nm]
        if any((xx, yy) in got for yy in range(y, y + h) for xx in range(x, x + w)):
            probs.append("%s is reached round the barricade" % nm)
    for x, y in make_paris_map.barricade_cells("bar_2"):
        city.foot.discard((x, y))
    ring = make_paris_map.ring_cells(city)
    for x, y in ring:
        city.foot.add((x, y))
    got = city.reach((20, 48))
    hx, hy, hw, hh = city.areas["hall_square"]
    if any((xx, yy) in got for yy in range(hy, hy + hh) for xx in range(hx, hx + hw)):
        probs.append("the hall's square is open with its ring in")
    for x, y in ring:
        city.foot.discard((x, y))
    if probs:
        print("PROBLEMS:", probs)
        if "--ascii" in sys.argv:
            print(city.ascii())
        sys.exit(1)
    out = city.save()
    print("wrote", os.path.relpath(out), len(city.props), "props,", len(city.blocks), "blocks,", len(city.lots), "lots,",
          len(city.areas), "areas,", len(ring), "ring cells")
    if "--ascii" in sys.argv:
        print(city.ascii())
