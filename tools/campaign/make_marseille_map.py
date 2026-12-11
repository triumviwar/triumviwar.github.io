#!/usr/bin/env python3
"""Writes campaign/maps/marseille_docks.json, the map of Act 1's "The Marseille Docks" (a01b_marseille, the Crown line's
other branch of slot a01: docs/campaign_act1_tree.md; what was built: docs/campaign_a01b_marseille_build.md), with THE
CITY GENERATOR (tools/campaign/city_gen.py, docs/city_generator.md). Rebuild:
  python3 tools/campaign/make_marseille_map.py            (add --ascii for a text picture)
The mission script (make_a01b_mission.py) imports build() for the areas and the lots: change the town here, run both.

Marseille in the spring of 2768, 128 x 96 cells (north up), seed 2768:
  - THE SEA on the west. THE VIEUX-PORT: the old harbour, a long basin of water running east into the town from the sea.
    ONE BRIDGE over it (the boat bridge, east of the middle) and the way round its east end (the Quai des Belges).
  - THE NORTH QUAY (Quai du Port) under LE PANIER, the old town on its hill (high ground, a stair south to the quay, one
    east to Belsunce, one west down to the Joliette). Three LANDING PIERS jut from the north quay into the basin: the
    lighters bring the Assembly's crates in there. The harbour master's office (the Capitainerie) on the quay.
  - THE JOLIETTE (the strip of quay under the Panier's west face) and THE LONG MOLE out into the sea: at its end the
    berth where the Assembly's ship waits (Part 2: the paymaster runs for it).
  - BELSUNCE (north-east): warehouses and lodging houses; the refugees' camp in the faubourg at the north-east corner.
  - THE CANEBIÈRE: the great street east from the harbour's end, with the LOGE (the merchants' exchange) on it.
  - RIVE NEUVE (south of the basin): the south quay, the arsenal's warehouses; FORT SAINT-NICOLAS at the harbour's mouth
    (the Crown's garrison: the mission places its buildings). NOAILLES (south-east): the market streets and the
    ship-chandlers.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from city_gen import City   # noqa: E402

W, H = 128, 96
SEED = 2768

PANIER = [26, 6, 62, 36]                 # the old town's hill (x0, y0, x1, y1): high ground
PIERS = {"pier_1": 28, "pier_2": 42, "pier_3": 56}    # x of each landing pier (3 cells wide) on the north quay
CANDS = [("cand_1", "belsunce", (70, 30)), ("cand_2", "belsunce", (96, 12)), ("cand_3", "belsunce", (114, 32)),
         ("cand_4", "rive_neuve", (44, 66)), ("cand_5", "rive_neuve", (66, 74)), ("cand_6", "rive_neuve", (52, 86)),
         ("cand_7", "noailles", (98, 76)), ("cand_8", "noailles", (118, 62)), ("cand_9", "belsunce", (120, 8)),
         ("cand_10", "panier_top", (36, 26)), ("cand_11", "rive_neuve", (84, 90)), ("cand_12", "noailles", (114, 88))]
HOMES = [("belsunce", (80, 8)), ("belsunce", (106, 24)), ("belsunce", (76, 18)), ("panier", (32, 10)),
         ("panier", (54, 12)), ("rive_neuve", (40, 80)), ("rive_neuve", (76, 64)), ("rive_neuve", (82, 84)),
         ("noailles", (104, 86)), ("noailles", (96, 60)), ("noailles", (120, 74)), ("belsunce", (120, 20))]


def build():
    c = City("marseille_docks", W, H, SEED, biome="grass")
    c.frame(2, "t")
    # ---- the sea (west) and the Vieux-Port (a basin of water running east from it)
    c.fill([0, 0, 18, H], "w")
    c.river("vieux_port", [(14, 50), (84, 50)], 12)
    # ---- the long mole out into the sea from the Joliette (low ground in the water), its berth at the end
    c.fill([4, 10, 18, 13], ".")
    c.fill([3, 8, 9, 15], ".")
    c.street("mole", [4, 10, 18, 13])
    c.square("berth", [3, 8, 9, 15], props=[["anchor", 4, 9], ["barrel_b", 7, 9]])
    c.street("mole_root", [14, 8, 22, 15])
    # ---- the landing piers (low ground jutting into the basin from the north quay)
    for nm, x in PIERS.items():
        c.fill([x, 44, x + 3, 49], ".")
        c.street(nm, [x, 43, x + 3, 49])
        c.area(nm + "_tip", [x - 1, 46, x + 4, 49])
    # ---- high ground: Le Panier, its stairs
    c.hill("panier", PANIER)
    c.ramp("stair_panier_s", [40, 36, 44, 37])
    c.ramp("stair_panier_e", [62, 18, 63, 22])
    c.ramp("stair_joliette", [25, 14, 26, 18])
    # ---- the districts
    c.district("panier_top", [27, 7, 61, 35], block=(4, 7), street=2)
    c.district("belsunce", [64, 4, 125, 40], block=(5, 9), street=2)
    c.district("rive_neuve", [36, 62, 90, 93], block=(5, 9), street=2)
    c.district("noailles", [92, 56, 125, 93], block=(5, 9), street=2)
    # ---- the quays and the main streets (cut through the blocks)
    c.street("joliette", [18, 3, 26, 44])
    c.street("quai_nord", [18, 37, 92, 44])
    c.street("quai_sud", [18, 56, 92, 62])
    c.street("quai_belges", [86, 37, 93, 62])
    c.street("canebiere", [86, 48, 125, 52])
    c.street("rue_belsunce", [64, 20, 125, 22])
    c.street("rue_noailles", [92, 70, 125, 72])
    c.street("rue_arsenal", [36, 74, 92, 76])
    c.street("rue_paradis", [100, 52, 102, 93])
    # ---- the squares
    c.square("fort_nicolas", [18, 62, 35, 84], props=[["banner_pole", 33, 63], ["flag", 30, 63], ["cannonballs", 33, 82]])
    c.square("fort_jean", [18, 37, 26, 44], props=[["ruin_tower", 20, 38], ["flag", 24, 38]])
    c.square("capitainerie", [46, 37, 54, 43], props=[["crates_pair", 47, 42], ["barrel_b", 53, 42]])
    c.square("place_lenche", [40, 14, 49, 21], props=[["well", 44, 17]])
    c.square("la_loge", [98, 42, 108, 48], props=[["column", 103, 44], ["bench", 100, 46]])
    c.square("chandler", [104, 62, 112, 68], props=[["sacks_pile", 105, 63], ["crate_long", 110, 63], ["barrel_b", 108, 66]])
    c.square("faubourg", [110, 4, 125, 16], props=[["tent_white", 112, 6], ["tent_white", 116, 6], ["tent_round", 120, 6],
                                                   ["tent_white", 112, 13], ["campfire", 117, 10], ["cart_b", 122, 13]])
    c.square("belsunce_sq", [80, 26, 88, 32], props=[["well", 84, 29]])
    # ---- the boat bridge over the basin
    c.bridge("pont_port", "vieux_port", x=72)
    # ---- the warehouse candidates (3 are the Assembly's depots) and the town's own houses on lots
    for nm, d, near in CANDS:
        c.lot(nm, d, near=near)
    for i, (d, near) in enumerate(HOMES):
        c.lot("home_%d" % (i + 1), "panier_top" if d == "panier" else d, near=near)
    # ---- the quays' props: boats at the quay's edge, crates and barrels
    for p in [["boat", 22, 43], ["boat", 36, 43], ["boat", 64, 43], ["boat", 80, 43], ["boat", 30, 57], ["boat", 52, 57],
              ["boat", 80, 57], ["boat", 10, 14], ["crate_long", 34, 39], ["crates_pair", 60, 39], ["sacks", 76, 39],
              ["barrel_b", 38, 59], ["crate_a", 62, 59], ["crates_pair", 84, 59], ["sacks_pile", 20, 30], ["barrel_tall", 22, 24]]:
        c.prop(p[0], p[1], p[2])
    c.prop("chapel", 46, 10)
    c.prop("chapel_tower", 49, 10)
    c.houses()
    c.starts = [[26, 72], [103, 45]]
    return c


def areas_extra(c):
    """Areas the mission wants beyond the town's own (named here so the mission and the map agree)."""
    return {
        "garrison_yard": [20, 68, 12, 12],
        "north_side": [18, 3, 108, 41],               # everything north of the basin (Part 2: the chase)
        "piers_all": [24, 41, 40, 9],
    }


if __name__ == "__main__":
    city = build()
    probs = city.check((26, 72))
    if probs:
        print("PROBLEMS:", probs)
        sys.exit(1)
    out = city.save()
    print("wrote", os.path.relpath(out), len(city.props), "props,", len(city.blocks), "blocks,", len(city.lots), "lots,",
          len(city.areas), "areas")
    if "--ascii" in sys.argv:
        print(city.ascii())
