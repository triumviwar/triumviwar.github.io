#!/usr/bin/env python3
"""Writes campaign/missions/a05b_long_way.json: Act 1's "The Long Way Down", the other branch of the a05 slot (the
Naturalist line after a03_plateau, the dry season 2769; the story tree: docs/campaign_act1_tree.md "a05"; what was
built: docs/campaign_a05b_long_way_build.md). Opened when a03's `map` was KEPT BACK: nobody knows the commission's short
path, so the cage carts go ROUND THE MOUNTAIN through the forest villages, who either hide them or don't.
  python3 tools/campaign/make_a05b_mission.py
EVERY LINE IS A PLACEHOLDER for the owner to rewrite. After changing a text: add its Portuguese and Spanish to
tools/i18n/campaign/a05b_long_way.txt (texts shared with a05_specimens are already in a05_specimens.txt) and run
python3 tools/i18n_build.py (tools/test_campaign_a05b.gd checks every text has both).

"branch_of": "a05_specimens": its flags are read under a05's id ("a05_specimens.cages" holds whichever branch was played),
and Rome's "needs" counts it.
Played by default as THE EXPEDITION (YELLOW), as a05:
  PART 1, THE TAKING (night, the nest ASLEEP): as a05 (the same top of the mountain): net the sleeping young, Lindqvist
    takes the eggs, walk softly; dawn wakes the nest.
  THE NIGHT (the slot's choice, as a05): rest for the wounded, or push on.
  PART 2, THE LONG WAY: no map: the carts go west along the top to ONE OLD RAMP, then round the mountain: SANTA LUZIA, the
    ford of the IGARAPÉ PRETO, BOM JARDIM, the ford of the RIO DAS PEDRAS, TRÊS PONTES. THE VILLAGES: a man of the
    expedition who stands 5 s in a village's square before the carts come ASKS it to hide them: when the carts reach it
    the villagers cover them and mend them (healed), and the pack loses the scent (the next raid is half). A village
    nobody asked shuts its doors. THE RAIDS come where the road is open: at the ramp's foot, the first ford, below Bom
    Jardim, the second ford, past Três Pontes.
  PART 3, THE LANDING: as a05 (the canoes, the room, the Sire, Lindqvist last).
THE MIRROR (solo side pick, or versus): THE CREATURES, as a05 (the scripted expedition asks no village).
THE VERSIONS (b01's `clutch` x `saved`, cut to three; as a05): STOCK (canon), FRESH (two of Nazaré's hunters come along),
  THIN (few paddlers: the canoes hold two and leave sooner, and Três Pontes, whose men did not come home from the
  station, will not hide the carts). With b01's `saved` many, Santa Luzia (Benedito's cousins) hides them unasked.
FLAGS SET: as a05 (`cages`, `cages_n`, `eggs`, `pieter`, `night`, `grace_l_rest`, `crates`, `way` long) and `villages`
  none / some / all (`villages_n`: how many hid the carts).
"""
import json
import os
import sys

MID = "a05b_long_way"
STILL = "res://campaign/stills/%s.jpg"
HERE = os.path.dirname(__file__)
ROOT = os.path.join(HERE, "..", "..")

EXP = {"playing": "expedition"}
CRE = {"playing": "creatures"}
NO_EXP = {"not": {"playing": "expedition"}}
NO_CRE = {"not": {"playing": "creatures"}}


def past(mission, flag, value):
    return {"past": {mission + "." + flag: value}}


def notpast(mission, flag, value):
    return {"not": past(mission, flag, value)}


SAVED_CLUTCH = notpast("b01_specimen", "clutch", "burned")
BURNED = past("b01_specimen", "clutch", "burned")
FEW = past("b01_specimen", "saved", "few")
MANY = past("b01_specimen", "saved", "many")
SOME = {"all": [{"not": FEW}, {"not": MANY}]}
PIETER = past("b01_specimen", "pieter", "alive")
TAKEN = past("b01_specimen", "eggs", "taken")
FRESH_V = {"version": "fresh"}
THIN_V = {"version": "thin"}

# THE VERSIONS: as a05_specimens' (the same pick; THIN's words add Três Pontes)
VERSIONS = {
    "pick": [{"if": BURNED, "id": "fresh"}, {"if": FEW, "id": "thin"}],
    "default": "stock",
    "labels": {
        "stock": "A BREEDING STOCK: the eggs Lindqvist saved at the station have hatched. Three beds of young, the young Sire among them.",
        "fresh": "A FRESH START: the clutch burned at the station. Two beds of young, and two of Nazaré's hunters with the expedition.",
        "thin": "FEW PADDLERS: few of Nazaré came home from the station. The canoes hold two cages and leave sooner, and Três Pontes will not hide the carts.",
    },
}

AWAKE_KINDS = ["brood_mother", "rootmaw", "mound_turtle", "dilophosaurus", "pterodactyl", "tyrannosaur", "grub",
               "brood_egg", "food_pile"]
DAWN = 600                  # Part 1: the nest wakes at dawn (10:00)
CANOES = 180                # Part 3: the canoes leave 3:00 after the first cart reaches the river
CANOES_THIN = 150           # THIN: the few paddlers will not wait as long
ROUTE = ["top_w", "top_ww", "long_top", "l1", "v1", "f1", "l3", "v2", "l4", "l5", "f2", "v3", "l6", "quay"]
CART_FREE = {"caged": "caged", "freed": "freed", "freed_tag": "freed"}
BURNED_RAIDS = 0.6          # a fresh start: smaller raids (as a05)
HIDDEN_RAIDS = 0.5          # a village hid the carts: the pack lost the scent, the next raid is half
REST_SECS = 40              # THE NIGHT (as a05)
REST_RAID = 3
CART_PACE = 0.4
ASK_SECS = 5                # a man stands this long in a village's square to ask it

# the raids: where the road is open. (id, the carts reach this area, the pack comes from this clearing, its kit, the
# village before it whose hiding halves it)
RAIDS = [
    ("raid0", "top_w", "rv_top", [("raptor", 4)], None),           # (the nest's hunters follow the carts along the top)
    ("raid1", "l1", "rv_a", [("raptor", 8)], None),
    ("raid2", "f1", "rv_b", [("raptor", 6), ("tyrant_challenger", 2)], 1),
    ("raid3", "l4", "rv_c", [("raptor", 8), ("tyrant_challenger", 2), ("spitter", 2)], 2),
    ("raid4", "f2", "rv_d", [("raptor", 6), ("tyrant_challenger", 3), ("venom_challenger", 1)], None),
    ("raid5", "l6", "rv_e", [("raptor", 8), ("tyrant_challenger", 3), ("spitter", 2)], 3),
]
# the villages: (number, its area (the carts reach it), its square (a man asks there), its speaker)
VILLAGES = [(1, "v1", "sq1", "luzia"), (2, "v2", "sq2", "jardim"), (3, "v3", "sq3", "pontes")]


def asked(i):
    """The village was asked (or, Santa Luzia with b01's saved many, needed no asking)."""
    a = [{"fired": "ask%d" % i}]
    if i == 1:
        a.append({"fired": "kin1"})
    return {"any": a}


def raid(i):
    rid, area, at, kit, vil = RAIDS[i]
    do = []
    hid = [{"fired": "hid%d" % vil}] if vil else []
    variants = [([SAVED_CLUTCH], 1.0), ([BURNED], BURNED_RAIDS)]
    for conds, k in variants:
        for hid_on in ([False, True] if vil else [False]):
            hk = HIDDEN_RAIDS if hid_on else 1.0
            cond = conds + (hid if hid_on else ([{"not": hid[0]}] if vil else []))
            for kind, n in kit:
                cnt = n if (k == 1.0 and hk == 1.0) else max(1, round(n * k * hk))
                do.append({"spawn": {"team": "pack", "kind": kind, "count": cnt, "at": at, "tag": "raiders", "if": {"all": cond}}})
    do += [{"order": {"tag": "raiders", "do": "hunt", "prey": "carts", "within": 45}},
           {"sound": {"name": "campaign/forest_answer", "vol": -6}}, {"ping": {"area": at}}]
    if rid == "raid0":
        do.append({"say": ["l_raid1"]})
    if rid == "raid2":
        do.append({"say": ["l_grown"]})
    return {"id": rid, "when": {"all": [{"fired": "part2_go"}, NO_CRE, {"not": {"fired": "part3"}},
                                         {"count": {"tag": "carts", "area": area, "at_least": 1}}]}, "do": do}


def young_triggers(w):
    """Netting the young in bed `w` (the men stand by it 4 s): its cart comes and cages it (as a05)."""
    return [
        {"id": "net_" + w, "when": {"all": [{"stay": {"side": "expedition", "area": "young_" + w, "secs": 4}},
                                            {"count": {"tag": "young_" + w, "at_least": 1}}, {"not": {"fired": "part2"}}]}, "do": [
            {"say": ["l_net_" + w]}, {"order": {"tag": "cart_" + w, "do": "move", "to": "young_" + w}}]},
        {"id": "load_" + w, "when": {"all": [{"fired": "net_" + w}, {"near": {"tag": "cart_" + w, "to": "young_" + w, "within": 2}}]}, "do": [
            {"cart": dict({"tag": "young_" + w, "cart": "cart_" + w}, **CART_FREE)},
            {"order": {"tag": "cart_" + w, "do": "move", "to": "cartpark"}}, {"say": ["l_caged"]}]},
    ]


def village_triggers(i, area, sq, who):
    """Asking a village (a man of the expedition 5 s in its square before the carts come) and what it does when the
    carts reach it: hides them (they are mended, the pack loses the scent) or shuts its doors."""
    out = []
    ask_when = [{"stay": {"team": "expedition", "area": sq, "secs": ASK_SECS}}, {"not": {"fired": "arrive%d" % i}}]
    if i == 3:
        out.append({"id": "ask3_no", "when": {"all": ask_when + [THIN_V]}, "do": [{"say": ["h3_no"]}, {"ping": {"area": sq}}]})
        ask_when = ask_when + [{"not": THIN_V}]
    out += [
        {"id": "ask%d" % i, "when": {"all": ask_when}, "do": [{"say": ["h%d_yes" % i]}, {"counter": {"name": "asked", "add": 1}}]},
        {"id": "arrive%d" % i, "when": {"all": [{"fired": "part2_go"}, {"count": {"tag": "carts", "area": area, "at_least": 1}}]}, "do": []},
        {"id": "hid%d" % i, "when": {"all": [{"fired": "arrive%d" % i}, asked(i)]}, "do": [
            {"heal": {"tag": "carts", "share": 1.0}}, {"counter": {"name": "hidden", "add": 1}}]},
        {"id": "hid%d_line" % i, "when": {"all": [{"fired": "hid%d" % i}, EXP]}, "do": [{"say": ["l_hid"]}]},
        {"id": "shut%d" % i, "when": {"all": [{"fired": "arrive%d" % i}, {"not": asked(i)}]}, "delay": 1, "do": []},
        {"id": "shut%d_line" % i, "when": {"all": [{"fired": "shut%d" % i}, EXP, {"not": {"fired": "hid%d" % i}}]}, "do": [{"say": ["l_shut"]}]},
    ]
    return out


M = {
    "id": MID,
    "title": "The Long Way Down",
    "branch_of": "a05_specimens",
    "summary": "The cloud mountain, the dry season 2769. No map: Lindqvist must take the cage carts the long way round the mountain, through forest villages that may hide them.",
    "map": "campaign:long_way_down",
    "voice": "a05b",
    "light": "jungle_night",
    "floor": [0.7, 0.74, 0.68],
    "mist": {"sight": 0.75, "weather": False},
    "expansion_spots": False,
    "manual_end": True,
    "versions": VERSIONS,
    "mend_allies": True,
    "difficulty": {"easy": {"clocks": 1.25, "spawns": 0.75}, "hard": {"clocks": 0.9, "spawns": 1.2}},
    "modes": ["solo", "versus"],
    "solo_sides": ["expedition", "creatures"],
    "sides": [
        {"id": "expedition", "name": "The Academy's Expedition", "about": "Dr. Lindqvist with the Academy's hired guns, porters and cage carts, and Benedito's canoes at the river."},
        {"id": "creatures", "name": "The Creatures", "about": "The nest on the cloud mountain: the Mother in her hollow, her hunters and her grown young."},
    ],
    "teams": [
        {"id": "expedition", "side": "expedition", "faction": "crown", "colour": 3, "start": "none", "camera": "camp", "powder": 60,
         "gold": 150, "roster": {"deny": ["town_hall", "cottage", "wall", "gate", "barracks", "armoury", "foundry", "farm", "powder_mill", "horse_breeder", "church"]},
         "control": {"solo": "p1", "versus": "p1", "foe": "script"}},
        {"id": "convoy", "side": "expedition", "faction": "crown", "colour": 3, "start": "none", "camera": "camp",
         "control": {"solo": "script", "versus": "script"}},
        {"id": "creatures", "side": "creatures", "faction": "brood", "colour": 2, "start": "standard", "hall": [64, 16],
         "hall_tag": "mother", "camera": "hollow", "gold": 500, "powder": 40,
         "control": {"solo": "script", "versus": "p2"}},
        {"id": "pack", "side": "creatures", "faction": "brood", "colour": 2, "start": "none", "camera": "hollow",
         "control": {"solo": "script", "versus": "script"}},
        {"id": "villages", "side": "expedition", "faction": "crown", "colour": 4, "start": "none", "camera": "v1", "gold": 0,
         "control": {"solo": "script", "versus": "script"}},
    ],
    "areas": {
        # the top (as a05's map): the camp, the ferns where the young sleep, the hollow
        "camp": [55, 41, 18, 8], "cartpark": [58, 44, 12, 4],
        "young_w": [30, 36, 5, 4], "young_m": [62, 36, 5, 4], "young_e": [94, 36, 5, 4],
        "hollow": [44, 8, 42, 23], "nest_core": [56, 11, 18, 10], "egg_bed": [45, 19, 4, 5], "hollow_w": [47, 27, 6, 4],
        # the long way: west along the top to the old ramp, then round the mountain
        "top_w": [37, 44, 6, 4], "top_ww": [21, 44, 6, 4], "long_top": [11, 45, 6, 4], "l1": [12, 55, 6, 5],
        "v1": [12, 60, 18, 13], "sq1": [22, 62, 4, 4],
        "f1": [13, 82, 8, 5], "l3": [15, 92, 6, 4],
        "v2": [12, 97, 18, 13], "sq2": [22, 99, 4, 4],
        "l4": [27, 111, 6, 6], "l5": [43, 115, 6, 4], "f2": [55, 114, 7, 6],
        "v3": [64, 113, 20, 13], "sq3": [77, 120, 4, 4], "l6": [83, 123, 6, 5],
        # where the pack waits along the way
        "rv_a": [6, 72, 5, 5], "rv_b": [28, 90, 5, 5], "rv_c": [38, 128, 5, 5], "rv_d": [68, 104, 5, 5],
        "rv_e": [94, 108, 5, 5], "rv_f": [28, 58, 5, 5], "rv_top": [34, 26, 5, 4],
        # the river
        "landing_near": [84, 128, 30, 9], "quay": [92, 137, 20, 5], "crates": [106, 138, 6, 3], "sire_lair": [116, 126, 5, 5],
    },
    "counters": {"young0": {"start": 0}, "caged": {"start": 0}, "cages0": {"start": 0}, "freed": {"start": 0},
                 "cages": {"start": 0}, "room": {"start": 3}, "asked": {"start": 0}, "hidden": {"start": 0}, "vill": {"start": 3}},
    "exits": [
        {"area": "quay", "tag": "carts", "cargo": True, "max": "room", "counter": "cages", "after": "part3"},
    ],
    "units": [
        # ---- the expedition's camp on the top's south edge (as a05; no map, so no extra guns)
        {"team": "expedition", "kind": "musketeer", "as": "lindqvist", "count": 1, "at": [64, 44], "tag": "lindqvist"},
        {"team": "expedition", "kind": "labourer", "as": "pieter", "count": 1, "at": [66, 45], "tag": "pieter", "if": PIETER},
        {"team": "expedition", "kind": "musketeer", "as": "hired_gun", "count": 6, "at": "camp", "tag": "guns", "if": SAVED_CLUTCH},
        {"team": "expedition", "kind": "musketeer", "as": "hired_gun", "count": 4, "at": "camp", "tag": "guns", "if": BURNED},
        {"team": "expedition", "kind": "musketeer", "as": "hired_gun", "count": 4, "at": "camp", "tag": "guns", "fixed": True, "if": {"all": [CRE, {"difficulty": "normal"}]}},
        {"team": "expedition", "kind": "musketeer", "as": "hired_gun", "count": 8, "at": "camp", "tag": "guns", "fixed": True, "if": {"all": [CRE, {"difficulty": "hard"}]}},
        {"team": "expedition", "kind": "labourer", "as": "porter", "count": 4, "at": "camp", "tag": "porters", "if": SAVED_CLUTCH, "fixed": True},
        {"team": "expedition", "kind": "labourer", "as": "porter", "count": 2, "at": "camp", "tag": "porters", "if": BURNED, "fixed": True},
        # (FRESH: so few men that Benedito sent two of Nazaré's hunters along)
        {"team": "expedition", "kind": "musketeer", "as": "hired_gun", "name": "Nazaré hunter", "count": 2, "at": "camp", "tag": "nazare", "fixed": True, "if": FRESH_V},
        # ---- the convoy
        {"team": "convoy", "kind": "powder_wagon", "as": "cage_cart", "count": 1, "at": [60, 46], "tags": ["carts", "cart_w"], "fixed": True},
        {"team": "convoy", "kind": "powder_wagon", "as": "cage_cart", "count": 1, "at": [64, 47], "tags": ["carts", "cart_m"], "fixed": True, "if": SAVED_CLUTCH},
        {"team": "convoy", "kind": "powder_wagon", "as": "cage_cart", "count": 1, "at": [68, 46], "tags": ["carts", "cart_e"], "fixed": True},
        # ---- Benedito with the canoes at the river
        {"team": "expedition", "kind": "labourer", "as": "benedito", "count": 1, "at": [100, 140], "tag": "benedito"},
        # ---- the forest villages' people (spared, standing by their houses, off the trail: pinned men block a cart)
        {"team": "villages", "kind": "labourer", "as": "villager", "count": 3, "at": [27, 68], "tags": ["folk", "folk1"], "fixed": True},
        {"team": "villages", "kind": "labourer", "as": "villager", "count": 3, "at": [27, 101], "tags": ["folk", "folk2"], "fixed": True},
        {"team": "villages", "kind": "labourer", "as": "villager", "count": 3, "at": [70, 124], "tags": ["folk", "folk3"], "fixed": True},
        # ---- the nest (as a05)
        {"team": "creatures", "kind": "raptor", "count": 6, "at": "nest_core", "tag": "nest_guard"},
        {"team": "creatures", "kind": "raptor", "count": 4, "at": "nest_core", "tag": "nest_guard", "name": "Young", "if": TAKEN},
        {"team": "creatures", "kind": "spitter", "count": 2, "at": "nest_core", "tag": "nest_guard"},
        {"team": "creatures", "kind": "tyrant_challenger", "count": 2, "at": "nest_core", "tag": "nest_guard"},
        {"team": "creatures", "kind": "venom_challenger", "count": 1, "at": "nest_core", "tag": "nest_guard"},
        {"team": "creatures", "kind": "mound_turtle", "count": 1, "at": [80, 22], "tag": "turtles"},
        {"team": "creatures", "kind": "brood_egg", "count": 5, "at": "egg_bed", "tag": "egg_bed", "fixed": True},
        {"team": "creatures", "kind": "raptor", "count": 1, "at": "young_w", "tags": ["young", "young_w"], "name": "Young", "fixed": True},
        {"team": "creatures", "kind": "tyrannosaur", "as": "young_sire", "count": 1, "at": "young_m", "tags": ["young", "young_m"], "fixed": True, "if": SAVED_CLUTCH},
        {"team": "creatures", "kind": "spitter", "count": 1, "at": "young_e", "tags": ["young", "young_e"], "name": "Young", "fixed": True},
    ],
    "buildings": [],
    "objectives": [
        # ---- the expedition
        {"id": "lindqvist", "side": "expedition", "primary": True, "kind": "protect", "tag": "lindqvist", "text": "Dr. Lindqvist must live."},
        {"id": "dawn", "side": "expedition", "primary": True, "kind": "countdown", "clock": "dawn",
         "text": "Dawn in {clock:dawn}: the nest wakes with the sun."},
        {"id": "take", "side": "expedition", "primary": True, "kind": "manual",
         "text": "THE TAKING: stand by each sleeping young one to net it; its cart comes for it ({caged} of {young0} caged)."},
        {"id": "eggs", "side": "expedition", "primary": False, "kind": "manual",
         "text": "The eggs: Lindqvist stands 8 seconds at the swamp's edge in the hollow, then carries them."},
        {"id": "softly", "side": "expedition", "primary": False, "kind": "manual",
         "text": "Walk softly: keep away from the sleeping nest."},
        {"id": "villages", "side": "expedition", "primary": False, "kind": "manual",
         "text": "THE VILLAGES: send a man ahead to stand 5 seconds in each village's square (marked on the map). A village you ask hides the carts when they come: it mends them, and the pack loses the scent ({hidden} of 3 hid you)."},
        {"id": "trail", "side": "expedition", "primary": True, "kind": "manual", "hidden": True,
         "text": "THE LONG WAY: guard the cage carts round the mountain to the river ({freed} broken). Porters mend a hurt cart."},
        {"id": "landing", "side": "expedition", "primary": True, "kind": "manual", "hidden": True,
         "text": "THE LANDING: bring the carts onto the quay ({cages} loaded, room for {room}). Lindqvist goes last."},
        {"id": "canoes", "side": "expedition", "primary": True, "kind": "countdown", "clock": "canoes", "hidden": True,
         "text": "The canoes leave in {clock:canoes}."},
        # ---- the creatures (as a05)
        {"id": "c_mother", "side": "creatures", "primary": True, "kind": "protect", "tag": "mother", "hidden": True, "text": "The Mother must live."},
        {"id": "c_sleep", "side": "creatures", "primary": True, "kind": "manual", "hidden": True,
         "text": "THE NEST SLEEPS: strangers are in the ferns. Your hunters sleep until they come close. Root the Mother and GROW her; MATURE your young ones."},
        {"id": "c_free", "side": "creatures", "primary": True, "kind": "manual", "hidden": True,
         "text": "FREE THE YOUNG: break the cage carts ({freed} of {cages0} freed: half will do), or kill the doctor, before the canoes leave."},
    ],
    "triggers": [
        # ================================================================ THE START (both sides)
        {"id": "start", "when": {"time": 0}, "do": [
            {"cage": {"tag": "egg_bed", "on": True}}, {"spare": {"tag": "egg_bed", "on": True}},
            {"spare": {"tag": "young", "on": True}},
            {"pin": {"tag": "benedito", "on": True}}, {"spare": {"tag": "benedito", "on": True}},
            {"pin": {"tag": "folk", "on": True}}, {"spare": {"tag": "folk", "on": True}},
            {"name": {"tag": "mother", "name": "The Mother"}},
            {"counter": {"name": "young0", "count": {"tag": "young"}}},
            {"clock": {"name": "dawn", "secs": DAWN}}]},
        {"id": "room_few", "when": {"all": [{"time": 0}, FEW]}, "do": [{"counter": {"name": "room", "set": 2}}]},
        {"id": "room_many", "when": {"all": [{"time": 0}, MANY]}, "do": [{"counter": {"name": "room", "set": 4}}]},
        # Santa Luzia: Benedito's cousins (b01's saved many) hide the carts with no asking
        {"id": "kin1", "when": {"all": [{"time": 1}, MANY]}, "do": []},
        {"id": "asleep", "when": {"all": [{"time": 0.25}, NO_CRE]}, "do": [
            {"sleep": {"tag": "nest_guard", "name": "nest", "within": 6, "by": "expedition"}},
            {"sleep": {"tag": "young", "name": "young", "within": 0, "hurt": False}},
            {"spare": {"tag": "mother", "on": True}}]},
        {"id": "asleep_p", "when": {"all": [{"time": 0.25}, CRE]}, "do": [
            {"sleep": {"tag": "young", "name": "young", "within": 0, "hurt": False}},
            {"sleep": {"team": "creatures", "name": "nest", "within": 6, "by": "expedition", "keep": True, "except_kinds": AWAKE_KINDS, "except_tags": ["young"]}},
            {"objective": {"id": "c_mother", "set": "active"}}, {"objective": {"id": "c_sleep", "set": "active"}}]},
        # ---- the expedition's start
        {"id": "intro", "when": {"all": [{"time": 1}, EXP]}, "do": [
            {"say": ["l_1", "l_2", "tip_1"]}, {"ping": {"area": "young_w"}}, {"ping": {"area": "young_e"}},
            {"ping": {"area": "egg_bed"}}]},
        {"id": "intro_sire", "when": {"all": [{"time": 2}, EXP, SAVED_CLUTCH]}, "delay": 10, "do": [
            {"say": ["l_sire"]}, {"ping": {"area": "young_m"}}]},
        {"id": "intro_fresh", "when": {"all": [{"time": 2}, EXP, BURNED]}, "delay": 10, "do": [{"say": ["l_fresh"]}]},
        {"id": "way_long", "when": {"all": [{"time": 3}, EXP]}, "delay": 18, "do": [
            {"say": ["l_way", "tip_villages"]}, {"ping": {"area": "long_top"}}, {"ping": {"area": "sq1"}}, {"ping": {"area": "sq2"}}, {"ping": {"area": "sq3"}}]},
        {"id": "pieter_book", "when": {"all": [{"time": 3}, EXP, PIETER]}, "delay": 30, "do": [{"say": ["p_book"]}]},
        {"id": "pieter_lost", "when": {"all": [{"time": 3}, EXP, {"not": PIETER}]}, "delay": 30, "do": [{"say": ["l_pieter"]}]},
        {"id": "taken_eggs", "when": {"all": [{"time": 3}, EXP, TAKEN]}, "delay": 38, "do": [{"say": ["l_taken"]}]},
        {"id": "v_fresh", "when": {"all": [{"time": 3}, EXP, FRESH_V]}, "delay": 46, "do": [{"say": ["l_v_fresh"]}]},
        {"id": "v_thin", "when": {"all": [{"time": 3}, EXP, THIN_V]}, "delay": 46, "do": [{"say": ["b_v_thin"]}]},
        {"id": "kin1_line", "when": {"all": [{"fired": "kin1"}, EXP]}, "delay": 52, "do": [{"say": ["h1_kin"]}, {"ping": {"area": "v1"}}]},
        {"id": "porter_tip", "when": {"all": [{"time": 60}, EXP]}, "do": [{"say": ["tip_porters"]}]},
        {"id": "intro_c", "when": {"all": [{"time": 1}, CRE]}, "do": [
            {"ping": {"area": "camp"}}, {"sound": {"name": "campaign/linnea_call", "area": "hollow", "vol": -8}}]},
        # ================================================================ PART 1: THE TAKING (as a05)
        *young_triggers("w"), *young_triggers("m"), *young_triggers("e"),
        {"id": "pieter_count", "when": {"all": [{"fired": "load_w"}, PIETER, EXP]}, "delay": 4, "do": [{"say": ["p_count"]}]},
        {"id": "eggs_taken", "when": {"all": [{"stay": {"tag": "lindqvist", "area": "egg_bed", "secs": 8}}, {"not": {"fired": "part2"}}]}, "do": [
            {"remove": {"tag": "egg_bed"}}, {"carry": {"tag": "lindqvist", "on": True, "pace": 0.75}},
            {"name": {"tag": "lindqvist", "name": "Dr. Lindqvist (the eggs)"}}, {"flag": {"eggs": "taken"}},
            {"objective": {"id": "eggs", "set": "done"}}, {"say": ["l_eggs"]}]},
        # ================================================================ THE VILLAGES (asked any time before the carts come)
        *[t for (i, area, sq, who) in VILLAGES for t in village_triggers(i, area, sq, who)],
        # ================================================================ PART 2: THE LONG WAY
        {"id": "part2", "when": {"any": [{"fired": "caged_all"}, {"awake": "nest"}, {"clock_out": "dawn"}]}, "delay": 2, "do": [
            {"wake": {"name": "young"}}, {"spare": {"tag": "young", "on": False}},
            {"counter": {"name": "cages0", "set": 0}}, {"counter": {"name": "cages0", "add_counter": "caged"}},
            {"clock": {"name": "dawn", "stop": True}}, {"objective": {"id": "dawn", "set": "hidden"}},
            {"mist": {"sight": 1.0, "weather": False}},
            {"light": {"to": "grey_dawn", "secs": 20}}]},
        {"id": "caged_all", "when": {"all": [{"fired": "start"}, {"time": 1}, {"not": {"fired": "part2"}}, {"any": [
            {"all": [SAVED_CLUTCH, {"counter": {"name": "caged", "at_least": 3}}]},
            {"all": [BURNED, {"counter": {"name": "caged", "at_least": 2}}]}]}]}, "do": [{"say": ["l_all"]}]},
        {"id": "woke_early", "when": {"all": [{"awake": "nest"}, {"not": {"fired": "caged_all"}}, {"not": {"fired": "part2"}}]}, "do": [
            {"say": ["l_woke"]}, {"objective": {"id": "softly", "set": "failed"}}]},
        {"id": "nest_wakes", "when": {"all": [{"fired": "part2"}, NO_CRE]}, "do": [{"wake": {"name": "nest"}}]},
        {"id": "nest_wakes_c", "when": {"all": [{"fired": "part2"}, CRE]}, "delay": 45, "do": [
            {"wake": {"name": "nest"}}, {"sound": {"name": "campaign/linnea_call", "area": "hollow", "vol": -4}}]},
        {"id": "softly_kept", "when": {"all": [{"fired": "part2"}, {"not": {"fired": "woke_early"}}]}, "do": [
            {"objective": {"id": "softly", "set": "done"}}]},
        {"id": "eggs_missed", "when": {"all": [{"fired": "part2"}, {"not": {"fired": "eggs_taken"}}]}, "do": [
            {"objective": {"id": "eggs", "set": "failed"}}, {"flag": {"eggs": "left"}}]},
        {"id": "empty", "when": {"all": [{"fired": "part2"}, {"counter": {"name": "caged", "below": 1}}]}, "do": [
            {"say": ["l_empty"]}, {"objective": {"id": "take", "set": "failed"}}]},
        # ---- THE NIGHT (the slot's choice: the same id, flag, options and default as a05_specimens)
        {"id": "night_ask", "when": {"all": [{"fired": "part2"}, {"counter": {"name": "caged", "at_least": 1}}]}, "delay": 1, "do": [
            {"say": ["pi_night"]},
            {"choice": {"id": "night", "side": "expedition", "title": "THE NIGHT", "line": "l_night", "default": "pushed", "time": 45,
                        "options": [
                            {"id": "rested", "label": "REST FOR THE WOUNDED", "about": "Pieter: an hour to bind the wounded and water the porters. The nest is waking behind us.",
                             "do": [{"say": ["l_rested"]}, {"flag": {"grace_l_rest": "yes"}}]},
                            {"id": "pushed", "label": "PUSH ON", "about": "The carts roll now and reach the river sooner. The porters walk on as they are.",
                             "do": [{"say": ["l_pushed"]}]}]}}]},
        {"id": "night_rest", "when": {"flag": {"night": "rested"}}, "delay": REST_SECS, "do": [
            {"heal": {"tag": "porters", "share": 1.0}}, {"heal": {"tag": "guns", "share": 1.0}}, {"heal": {"tag": "lindqvist", "share": 1.0}},
            {"heal": {"tag": "pieter", "share": 1.0}}, {"heal": {"tag": "nazare", "share": 1.0}}, {"heal": {"tag": "carts", "share": 1.0}},
            {"say": ["pi_rested"]}]},
        {"id": "night_closes", "when": {"all": [{"fired": "night_rest"}, NO_CRE]}, "delay": 12, "do": [
            {"spawn": {"team": "pack", "kind": "raptor", "count": REST_RAID, "at": "rv_f", "tag": "raiders"}},
            {"order": {"tag": "raiders", "do": "hunt", "prey": "carts", "within": 45}}, {"say": ["l_closes"]}]},
        {"id": "part2_go", "when": {"all": [{"fired": "part2"}, {"counter": {"name": "caged", "at_least": 1}},
                                            {"any": [{"flag": {"night": "pushed"}}, {"fired": "night_rest"}]}]}, "delay": 1, "do": [
            {"objective": {"id": "take", "set": "done"}}, {"objective": {"id": "trail", "set": "active"}},
            {"remove": {"tag": "carts", "empty": True}}, {"carry": {"tag": "carts", "on": True, "pace": CART_PACE}},
            {"order": {"tag": "carts", "do": "route", "route": ROUTE, "name": "trail"}}, {"flag": {"way": "long"}},
            {"ping": {"area": "long_top"}}, {"light": {"to": "jungle_day", "secs": 60}}]},
        {"id": "trail_lines", "when": {"all": [{"fired": "part2_go"}, EXP]}, "delay": 2, "do": [{"say": ["l_trail_b", "tip_trail"]}]},
        {"id": "trail_c", "when": {"all": [{"fired": "part2_go"}, CRE]}, "do": [
            {"objective": {"id": "c_sleep", "set": "done"}}, {"objective": {"id": "c_free", "set": "active"}},
            {"ping": {"area": "cartpark"}}, {"sound": {"name": "campaign/linnea_call", "area": "hollow", "vol": -4}}]},
        *[raid(i) for i in range(len(RAIDS))],
        {"id": "raid_hunt", "when": {"all": [{"fired": "part2_go"}, NO_CRE, {"not": {"fired": "the_end"}}]}, "every": 3, "do": [
            {"order": {"tag": "raiders", "do": "hunt", "prey": "carts", "within": 45}}]},
        {"id": "raid_left", "when": {"all": [{"fired": "part2_go"}, NO_CRE, {"cargo": {"tag": "carts", "below": 1}}, {"not": {"fired": "the_end"}}]}, "every": 3, "do": [
            {"order": {"tag": "raiders", "do": "hunt", "prey_team": "expedition", "within": 40}}]},
        {"id": "freed_hunt", "when": {"all": [{"counter": {"name": "freed", "at_least": 1}}, NO_CRE, {"not": {"fired": "the_end"}}]}, "every": 3, "do": [
            {"order": {"tag": "freed", "do": "hunt", "prey_team": "expedition", "within": 20}}]},
        {"id": "guard_hunt", "when": {"all": [{"fired": "part2"}, NO_CRE, {"not": {"fired": "the_end"}}]}, "every": 4, "do": [
            {"order": {"tag": "nest_guard", "do": "hunt", "prey_team": "expedition", "within": 14}}]},
        {"id": "first_freed", "when": {"all": [{"counter": {"name": "freed", "at_least": 1}}, EXP]}, "do": [{"say": ["l_freed"]}]},
        {"id": "all_lost", "when": {"all": [{"fired": "part2_go"}, {"cargo": {"tag": "carts", "below": 1}}, {"counter": {"name": "cages", "below": 1}},
                                             {"not": {"fired": "the_end"}}]}, "delay": 1, "do": [
            {"say": ["l_lost"]}, {"objective": {"id": "trail", "set": "failed"}}, {"objective": {"id": "landing", "set": "failed"}}]},
        # ================================================================ PART 3: THE LANDING (as a05)
        {"id": "part3", "when": {"all": [{"fired": "part2_go"}, {"count": {"tag": "carts", "area": "landing_near", "at_least": 1}}]}, "do": [
            {"objective": {"id": "trail", "set": "done"}}, {"objective": {"id": "landing", "set": "active"}},
            {"objective": {"id": "canoes", "set": "active"}}, {"clock": {"name": "canoes", "secs": CANOES}},
            {"ping": {"area": "quay"}}, {"ping": {"area": "crates"}}]},
        {"id": "canoes_thin", "when": {"all": [{"fired": "part3"}, THIN_V]}, "do": [{"clock": {"name": "canoes", "secs": CANOES_THIN}}]},
        {"id": "landing_lines", "when": {"all": [{"fired": "part3"}, EXP]}, "do": [{"say": ["b_1", "l_crates", "b_crates"]}]},
        {"id": "room_line", "when": {"all": [{"fired": "part3"}, EXP, FEW]}, "delay": 12, "do": [{"say": ["b_room_few"]}]},
        {"id": "room_line_many", "when": {"all": [{"fired": "part3"}, EXP, MANY]}, "delay": 12, "do": [{"say": ["b_room_many"]}]},
        {"id": "sire", "when": {"fired": "part3"}, "delay": 20, "do": [
            {"spawn": {"team": "creatures", "kind": "tyrannosaur", "count": 1, "at": "sire_lair", "tag": "sire", "name": "The Tyrant Sire"}},
            {"sound": {"name": "campaign/sire_roar", "area": "sire_lair"}}, {"ping": {"area": "sire_lair"}}]},
        {"id": "sire_line", "when": {"all": [{"fired": "sire"}, EXP]}, "do": [{"say": ["n_roar", "l_sire_comes"]}]},
        {"id": "sire_hunt", "when": {"all": [{"fired": "sire"}, NO_CRE, {"not": {"fired": "the_end"}}]}, "every": 3, "do": [
            {"order": {"tag": "sire", "do": "hunt", "prey": "carts", "within": 60}}]},
        {"id": "sire_left", "when": {"all": [{"fired": "sire"}, NO_CRE, {"cargo": {"tag": "carts", "below": 1}}, {"not": {"fired": "the_end"}}]}, "every": 3, "do": [
            {"order": {"tag": "sire", "do": "hunt", "prey_team": "expedition", "within": 60}}]},
        {"id": "loaded_line", "when": {"all": [{"counter": {"name": "cages", "at_least": 1}}, EXP]}, "do": [{"say": ["b_load"]}]},
        {"id": "full", "when": {"all": [{"fired": "part3"}, {"counter": {"name": "cages", "at_least": 1}}, {"cargo": {"tag": "carts", "at_least": 1}},
                                         {"not": {"fired": "the_end"}}, {"count": {"tag": "carts", "area": "quay", "at_least": 1}}]}, "delay": 3, "do": [
            {"say": ["b_full"]}]},
        {"id": "the_end", "when": {"all": [{"fired": "part3"}, {"stay": {"tag": "lindqvist", "area": "quay", "secs": 2}},
                                            {"counter": {"name": "cages", "at_least": 1}},
                                            {"any": [{"cargo": {"tag": "carts", "below": 1}}, {"clock_out": "canoes"},
                                                     {"all": [{"counter": {"name": "cages", "at_least": 1}}, {"fired": "room_full"}]}]}]}, "do": [
            {"tally": {"flag": "cages", "counter": "cages", "of": "cages0", "bands": [[0, "few"], [0.5, "some"], [1, "all"]]}},
            {"tally": {"flag": "villages", "counter": "hidden", "of": "vill", "bands": [[0, "none"], [0.3, "some"], [1, "all"]]}},
            {"say": ["b_push", "l_end"]}, {"objective": {"id": "landing", "set": "done"}},
            {"spare": {"tag": "lindqvist", "on": True}}, {"pin": {"tag": "lindqvist", "on": True}},
            {"light": {"to": "jungle_dusk", "secs": 8}}, {"flag": {"crates": "seen"}}]},
        {"id": "villages_done", "when": {"all": [{"fired": "the_end"}, {"counter": {"name": "hidden", "at_least": 1}}]}, "do": [
            {"objective": {"id": "villages", "set": "done"}}]},
        {"id": "villages_none", "when": {"all": [{"fired": "the_end"}, {"counter": {"name": "hidden", "below": 1}}]}, "do": [
            {"objective": {"id": "villages", "set": "failed"}}]},
        {"id": "room_full", "when": {"all": [{"fired": "part3"}, {"counter": {"name": "cages", "at_least": 1}}, {"any": [
            {"all": [FEW, {"counter": {"name": "cages", "at_least": 2}}]},
            {"all": [SOME, {"counter": {"name": "cages", "at_least": 3}}]},
            {"all": [MANY, {"counter": {"name": "cages", "at_least": 4}}]}]}]}, "do": []},
        {"id": "pieter_alive", "when": {"all": [{"fired": "the_end"}, {"count": {"tag": "pieter", "at_least": 1}}]}, "do": [{"flag": {"pieter": "alive"}}]},
        {"id": "pieter_gone", "when": {"all": [{"fired": "the_end"}, {"count": {"tag": "pieter", "below": 1}}]}, "do": [{"flag": {"pieter": "lost"}}]},
        {"id": "won", "when": {"fired": "the_end"}, "delay": 5, "do": [{"win": "expedition"}]},
        {"id": "canoes_gone", "when": {"all": [{"clock_out": "canoes"}, {"not": {"fired": "the_end"}},
                                                {"not": {"count": {"tag": "lindqvist", "area": "quay", "at_least": 1}}}]}, "do": [
            {"say": ["b_gone"]}, {"objective": {"id": "landing", "set": "failed"}}]},
        {"id": "hurt_l", "when": {"all": [{"hp": {"tag": "lindqvist", "below": 0.5}}, EXP]}, "do": [{"say": ["l_hurt"]}]},
        # ---- the creatures' win (as a05)
        {"id": "c_count", "when": {"all": [{"fired": "part2_go"}, CRE, {"not": {"fired": "the_end"}}]}, "every": 1, "do": [
            {"tally": {"flag": "share", "counter": "freed", "of": "cages0", "bands": [[0, "under"], [0.5, "half"]]}}]},
        {"id": "c_freed", "when": {"all": [CRE, {"flag": {"share": "half"}}, {"not": {"fired": "the_end"}}]}, "do": [
            {"objective": {"id": "c_free", "set": "done"}}, {"flag": {"specimens": "freed", "cages": "none", "cages_n": 0}}, {"win": "creatures"}]},
        {"id": "c_killed", "when": {"all": [CRE, {"dead": "lindqvist"}]}, "do": [
            {"objective": {"id": "c_free", "set": "done"}}, {"flag": {"specimens": "freed", "cages": "none", "cages_n": 0}}, {"win": "creatures"}]},
        {"id": "c_escaped", "when": {"all": [CRE, {"fired": "the_end"}]}, "do": [{"objective": {"id": "c_free", "set": "failed"}}]},
        # ================================================================ THE SCRIPTED EXPEDITION (a person leads the creatures)
        {"id": "x_eggs", "when": {"all": [{"time": 3}, NO_EXP]}, "do": [
            {"order": {"tag": "lindqvist", "do": "route", "route": ["hollow_w", "egg_bed"], "name": "x1"}},
            {"order": {"tag": "guns", "do": "follow", "leader": "lindqvist", "within": 3}},
            {"order": {"tag": "porters", "do": "follow", "leader": "lindqvist", "within": 3}},
            {"order": {"tag": "pieter", "do": "follow", "leader": "lindqvist", "within": 2}},
            {"order": {"tag": "nazare", "do": "follow", "leader": "lindqvist", "within": 3}}]},
        {"id": "x_w", "when": {"all": [{"fired": "eggs_taken"}, NO_EXP]}, "delay": 1, "do": [
            {"order": {"tag": "lindqvist", "do": "route", "route": ["hollow_w", "young_w"], "name": "x2"}}]},
        {"id": "x_m", "when": {"all": [{"fired": "load_w"}, NO_EXP, SAVED_CLUTCH, {"not": {"fired": "part2"}}]}, "delay": 1, "do": [
            {"order": {"tag": "lindqvist", "do": "route", "route": ["young_m"], "name": "x3"}}]},
        {"id": "x_e", "when": {"all": [NO_EXP, {"not": {"fired": "part2"}}, {"any": [{"all": [{"fired": "load_m"}, SAVED_CLUTCH]},
                                                                               {"all": [{"fired": "load_w"}, BURNED]}]}]}, "delay": 1, "do": [
            {"order": {"tag": "lindqvist", "do": "route", "route": ["young_e"], "name": "x4"}}]},
        {"id": "x_down", "when": {"all": [{"fired": "part2_go"}, NO_EXP]}, "delay": 2, "do": [
            {"order": {"tag": "lindqvist", "do": "follow", "leader": "carts", "within": 3}},
            {"order": {"tag": "guns", "do": "follow", "leader": "carts", "within": 4}},
            {"order": {"tag": "porters", "do": "follow", "leader": "carts", "within": 3}},
            {"order": {"tag": "pieter", "do": "follow", "leader": "lindqvist", "within": 2}},
            {"order": {"tag": "nazare", "do": "follow", "leader": "carts", "within": 4, "fight": 7}}]},
        {"id": "x_fight", "when": {"all": [{"fired": "part2_go"}, NO_EXP, {"not": {"fired": "the_end"}}, {"difficulty": "easy"}]}, "every": 2, "do": [
            {"order": {"tag": "guns", "do": "follow", "leader": "carts", "within": 4}},
            {"order": {"tag": "guns", "do": "hunt", "prey_team": "creatures", "within": 7}}]},
        {"id": "x_escort", "when": {"all": [{"fired": "part2_go"}, NO_EXP, {"not": {"difficulty": "easy"}}]}, "delay": 2, "do": [
            {"order": {"tag": "guns", "do": "follow", "leader": "carts", "within": 4, "fight": 7}}]},
        {"id": "x_escort1", "when": {"all": [{"fired": "x_eggs"}, NO_EXP, {"not": {"difficulty": "easy"}}]}, "delay": 1, "do": [
            {"order": {"tag": "guns", "do": "follow", "leader": "lindqvist", "within": 3, "fight": 6}}]},
        {"id": "x_quay", "when": {"all": [{"fired": "part3"}, NO_EXP]}, "every": 4, "do": [
            {"order": {"tag": "lindqvist", "do": "move", "to": "quay"}}]},
    ],
    "speakers": {
        "king": {"name": "The King", "side": "expedition"},
        "lindqvist": {"name": "Dr. Lindqvist", "side": "expedition"},
        "pieter": {"name": "Pieter", "side": "expedition"},
        "benedito": {"name": "Benedito", "side": "expedition"},
        "narrator": {"name": "The Mountain", "side": "expedition"},
        "luzia": {"name": "The headman of Santa Luzia", "side": "expedition"},
        "jardim": {"name": "The headwoman of Bom Jardim", "side": "expedition"},
        "pontes": {"name": "The ferryman of Três Pontes", "side": "expedition"},
    },
    "lines": {
        # the opening (shared with a05 where the words are the same)
        "k_open1": {"who": "king", "text": "The doctor came before me in chains, an old man. He asked to tell it himself."},
        "k_open2": {"who": "king", "text": "I let him. He tells it as his finest hour. I will say where it was not."},
        "l_open1": {"who": "lindqvist", "text": "Majesty. Two years after the station burned, the Academy gave me money again."},
        "l_open_saved": {"who": "lindqvist", "text": "The eggs I carried out of the fire had hatched. I needed a father for them."},
        "l_open_burned": {"who": "lindqvist", "text": "I had nothing left but my notes. I needed eggs, and young ones."},
        "l_open2b": {"who": "lindqvist", "text": "Valadares never gave us his map. We would have to go round the mountain."},
        "k_open_c": {"who": "king", "text": "Nothing in that nest can tell a story. Here is what it did when the doctor came."},
        "k_open_c2": {"who": "king", "text": "That dry season men came with cages while the nest slept."},
        # part 1 (as a05)
        "l_1": {"who": "lindqvist", "to": "expedition", "text": "Quietly. The young sleep apart from the nest, in the ferns."},
        "l_2": {"who": "lindqvist", "to": "expedition", "text": "Stand by each one a moment and net it. The carts will come for them."},
        "tip_1": {"who": "lindqvist", "to": "expedition", "text": "The eggs lie at the swamp's edge in the hollow. I will fetch those myself."},
        "l_sire": {"who": "lindqvist", "to": "expedition", "text": "And the young Sire in the middle. A father for my line."},
        "l_fresh": {"who": "lindqvist", "to": "expedition", "text": "Two young and a clutch of eggs. Enough to begin again."},
        "l_way": {"who": "lindqvist", "to": "expedition", "text": "No map, and no road. Benedito knows one old ramp in the far west. From there we go round the mountain."},
        "tip_villages": {"who": "lindqvist", "to": "expedition", "text": "Three villages lie on the way. Send a man ahead to each square to ask them to hide us, before the carts come."},
        "p_book": {"who": "pieter", "to": "expedition", "text": "I have the specimen book, Doctor. I will count every cage."},
        "l_pieter": {"who": "lindqvist", "to": "expedition", "text": "I keep the book myself now. Pieter used to."},
        "l_taken": {"who": "lindqvist", "to": "expedition", "text": "So many young. The pack carried my clutch up here after all."},
        "l_v_fresh": {"who": "lindqvist", "to": "expedition", "text": "We were so few that Benedito sent two of Nazaré's hunters with us."},
        "b_v_thin": {"who": "benedito", "to": "expedition", "text": "Few of Nazaré came home from the station, Doctor. My paddlers will not wait long."},
        "tip_porters": {"who": "lindqvist", "to": "expedition", "text": "The porters can mend a cart. Keep them close to the cages."},
        "l_net_w": {"who": "lindqvist", "to": "expedition", "text": "The net is on it. Bring the cart."},
        "l_net_m": {"who": "lindqvist", "to": "expedition", "text": "Gently. He weighs more than three men already. The cart!"},
        "l_net_e": {"who": "lindqvist", "to": "expedition", "text": "Mind its mouth, it spits even asleep. The cart."},
        "l_caged": {"who": "lindqvist", "to": "expedition", "text": "Caged."},
        "p_count": {"who": "pieter", "to": "expedition", "text": "One in the book."},
        "l_eggs": {"who": "lindqvist", "to": "expedition", "text": "The eggs. Warm. I carry them myself."},
        "l_all": {"who": "lindqvist", "to": "expedition", "text": "All of them. Now down, before the sun."},
        "l_woke": {"who": "lindqvist", "to": "expedition", "text": "They are awake! The carts, now! Down the mountain!"},
        "l_empty": {"who": "lindqvist", "to": "expedition", "text": "Nothing. We go down with empty cages."},
        # the villages
        "h1_yes": {"who": "luzia", "to": "expedition", "text": "Bring your carts under our roofs, sir. We will cover them with thatch."},
        "h1_kin": {"who": "luzia", "to": "expedition", "text": "Benedito's cousins live in Santa Luzia. We will hide your carts. No need to ask."},
        "h2_yes": {"who": "jardim", "to": "expedition", "text": "Come through the gardens. Our dogs will lead the beasts the other way."},
        "h3_yes": {"who": "pontes", "to": "expedition", "text": "Cross at the ford and come to the chapel. We will hide you."},
        "h3_no": {"who": "pontes", "to": "expedition", "text": "Our men paddled for you at the station and never came home. Go round us."},
        "l_hid": {"who": "lindqvist", "to": "expedition", "text": "They covered the carts and mended the wheels. The pack has lost our smell."},
        "l_shut": {"who": "lindqvist", "to": "expedition", "text": "The doors are shut. Nobody asked them for us."},
        # the night (as a05)
        "pi_night": {"who": "lindqvist", "text": "Pieter came to me at first light. Three of the guns were bleeding, and the porters could hardly stand."},
        "l_night": {"who": "lindqvist", "text": "Rest an hour and lose the start we had, or roll now with what we had left."},
        "l_rested": {"who": "lindqvist", "to": "expedition", "text": "An hour, then. Bind them and water the porters. Keep the guns facing the trees."},
        "pi_rested": {"who": "pieter", "to": "expedition", "text": "They're on their feet, Doctor. Something's moving in the ferns."},
        "l_closes": {"who": "lindqvist", "to": "expedition", "text": "They found us while we rested. Get the carts moving."},
        "l_pushed": {"who": "lindqvist", "to": "expedition", "text": "No rest. The carts roll now; the wounded ride on the shafts."},
        # part 2
        "l_trail_b": {"who": "lindqvist", "to": "expedition", "text": "The carts are rolling, west to the old ramp. Keep the guns round them."},
        "tip_trail": {"who": "lindqvist", "to": "expedition", "text": "The carts carry our powder too. A man who has fired his shots refills beside one."},
        "l_raid1": {"who": "lindqvist", "to": "expedition", "text": "In the trees! They are coming at the cages!"},
        "l_grown": {"who": "lindqvist", "to": "expedition", "text": "Last year's young, full grown in one season. Look at them. A new species, and the fastest I have ever described."},
        "l_freed": {"who": "lindqvist", "to": "expedition", "text": "A cage is broken! It is loose!"},
        "l_lost": {"who": "lindqvist", "to": "expedition", "text": "Every cage broken. Two years for nothing."},
        # part 3 (as a05)
        "b_1": {"who": "benedito", "to": "expedition", "text": "Here, Doctor! The canoes are ready. Load the cages."},
        "l_crates": {"who": "lindqvist", "to": "expedition", "text": "Whose crates are those on the quay?"},
        "b_crates": {"who": "benedito", "to": "expedition", "text": "From Lisbon, for the mines in the south. Heavy. A gear stamped on the wood."},
        "b_room_few": {"who": "benedito", "to": "expedition", "text": "Few paddlers came from Nazaré, Doctor. Two cages, no more."},
        "b_room_many": {"who": "benedito", "to": "expedition", "text": "All of Nazaré came to paddle. There is room for every cage."},
        "n_roar": {"who": "narrator", "to": "expedition", "text": "Up the river bank something roared, and the forest went quiet."},
        "l_sire_comes": {"who": "lindqvist", "to": "expedition", "text": "The Sire, on the last cart! Hold him off!"},
        "b_load": {"who": "benedito", "to": "expedition", "text": "One aboard! Bring the next!"},
        "b_full": {"who": "benedito", "to": "expedition", "text": "No more room, Doctor! The canoes are full!"},
        "b_push": {"who": "benedito", "to": "expedition", "text": "Push off! Paddle!"},
        "l_end": {"who": "lindqvist", "to": "expedition", "text": "We went down the river with the cages rattling."},
        "b_gone": {"who": "benedito", "to": "expedition", "text": "The canoes are going, Doctor! We cannot wait!"},
        "l_hurt": {"who": "lindqvist", "to": "expedition", "text": "I am hurt. Keep them off me!"},
        # the ending: the expedition's
        "l_end_all": {"who": "lindqvist", "text": "Every cage came down to the river. The finest expedition of my life."},
        "l_end_some": {"who": "lindqvist", "text": "Not every cage came down, but enough."},
        "l_end_few": {"who": "lindqvist", "text": "Only a few cages came down. It was enough for me."},
        "l_end_saved": {"who": "lindqvist", "text": "The young Sire was for the eggs I saved. In a year I had a breeding stock."},
        "l_end_burned": {"who": "lindqvist", "text": "The eggs I took that night were my new beginning."},
        "l_end_eggs": {"who": "lindqvist", "text": "I carried the eggs down myself, all the way to the river."},
        "l_end_pieter": {"who": "lindqvist", "text": "Pieter wrote every cage in the book."},
        "l_end_v_all": {"who": "lindqvist", "text": "Every village on the way took us in."},
        "l_end_v_some": {"who": "lindqvist", "text": "Some of the villages took us in."},
        "l_end_v_none": {"who": "lindqvist", "text": "No village took us in. We went round them in the open."},
        "k_end1b": {"who": "king", "text": "His finest hour, he calls it. He brought the danger round the mountain in cages."},
        "k_end_v": {"who": "king", "text": "The villages that hid him did not know what was in the cages. They took in strangers at night, as Christians do."},
        "k_end2": {"who": "king", "text": "And the crates on that quay went south to the mines. Nobody opened them."},
        # the ending: the creatures'
        "k_end_c1": {"who": "king", "text": "That is not how it went. The carts came down to the river."},
        "k_end_c2": {"who": "king", "text": "If the cages had broken, the doctor would have come home with nothing, and I would have slept better since."},
    },
    "stills": {
        "rome": {"image": STILL % "b01_08", "caption": "Rome, the present. The King and his prisoner, the doctor."},
        "camp": {"image": STILL % "a05_01", "caption": "The cloud mountain, the dry season 2769. The Academy's camp by night."},
        "taking": {"image": STILL % "a05_02", "caption": "The taking: the young netted in the ferns."},
        "village": {"image": STILL % "a05b_01", "caption": "Santa Luzia: the cage carts hidden under the thatch."},
        "ford": {"image": STILL % "a05b_02", "caption": "The long way: the carts at the ford."},
        "landing": {"image": STILL % "a05_04", "caption": "The river landing, the canoes and the Lisbon crates."},
        "sire": {"image": STILL % "a05_05", "caption": "The Sire falls on the last cart."},
    },
    "opening": {
        "expedition": [
            {"still": "rome", "lines": ["k_open1", "k_open2"]},
            {"still": "camp", "lines": ["l_open1", {"id": "l_open_saved", "if": SAVED_CLUTCH}, {"id": "l_open_burned", "if": BURNED}]},
            {"still": "ford", "lines": ["l_open2b"]},
        ],
        "creatures": [
            {"still": "rome", "lines": ["k_open_c"]},
            {"still": "taking", "lines": ["k_open_c2"]},
        ],
    },
    "ending": {
        "expedition": [
            {"still": "landing", "lines": [{"id": "l_end_all", "if": {"flag": {"cages": "all"}}},
                                          {"id": "l_end_some", "if": {"flag": {"cages": "some"}}},
                                          {"id": "l_end_few", "if": {"flag": {"cages": "few"}}},
                                          {"id": "l_end_eggs", "if": {"flag": {"eggs": "taken"}}},
                                          {"id": "l_end_pieter", "if": {"flag": {"pieter": "alive"}}}]},
            {"still": "village", "lines": [{"id": "l_end_v_all", "if": {"flag": {"villages": "all"}}},
                                          {"id": "l_end_v_some", "if": {"flag": {"villages": "some"}}},
                                          {"id": "l_end_v_none", "if": {"flag": {"villages": "none"}}},
                                          {"id": "l_end_saved", "if": SAVED_CLUTCH}, {"id": "l_end_burned", "if": BURNED}]},
            {"still": "rome", "lines": ["k_end1b", {"id": "k_end_v", "if": {"not": {"flag": {"villages": "none"}}}}, "k_end2"]},
        ],
        "creatures": [
            {"still": "sire", "lines": ["k_end_c1"]},
            {"still": "rome", "lines": ["k_end_c2"]},
        ],
    },
    "briefing": {
        "expedition": {"still": "ford", "text": [
            "The cloud mountain, the dry season 2769. You are Dr. Lindqvist, with the Academy's hired guns, porters and cage carts. There is no map.",
            "By night, net the sleeping young and take the eggs. By day, take the cages the long way round the mountain to Benedito's canoes.",
            "Send a man ahead to ask each village to hide the carts. Lindqvist must live. Do not wake the nest."]},
        "creatures": {"still": "taking", "text": [
            "The cloud mountain, the dry season 2769. You are the nest: the Mother in her hollow, her hunters asleep.",
            "Men with cages are in the ferns. Grow the Mother and the young while you sleep; when they take to the trail, free the cages."]},
    },
    "debrief": {
        "expedition": {"still": "village", "title": "Round the mountain",
                       "text": "Lindqvist brought the cages round the mountain to Benedito's canoes.",
                       "text_if": [
                           {"if": {"flag": {"cages": "all"}}, "text": "Every cage came down: {cages} of {cages0}."},
                           {"if": {"flag": {"cages": "some"}}, "text": "{cages} of {cages0} cages came down."},
                           {"if": {"flag": {"cages": "few"}}, "text": "Only {cages} of {cages0} cages came down."},
                           {"if": {"not": {"flag": {"villages": "none"}}}, "text": "{hidden} of 3 villages hid the carts."},
                           {"if": {"flag": {"villages": "none"}}, "text": "No village hid the carts."},
                           {"if": {"flag": {"eggs": "taken"}}, "text": "He carried the eggs himself."},
                           {"if": {"flag": {"night": "rested"}}, "text": "He rested an hour at dawn for the wounded."},
                           {"if": {"flag": {"night": "pushed"}}, "text": "He pushed on at dawn without resting."}]},
        "creatures": {"still": "sire", "title": "The cages are broken",
                      "text": "The young went back to the mountain. The doctor's carts came down empty."},
    },
    "next": {"expedition": "a07_council", "creatures": ""},
}

# THE ROSTER LADDER: the creatures are bound to B3 as in a05_specimens (this is the same rung of the slot: its card and
# its side are a05's), the Tyrant Sire the story's deny
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import roster_ladder
roster_ladder.apply(M, "a05_specimens", story_deny={"creatures": ["tyrannosaur"]})

out = os.path.join(ROOT, "campaign", "missions", MID + ".json")
with open(out, "w") as f:
    json.dump(M, f, indent="\t", ensure_ascii=False)
print("wrote", os.path.normpath(out), len(M["triggers"]), "triggers", len(M["lines"]), "lines")
