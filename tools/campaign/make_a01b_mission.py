#!/usr/bin/env python3
"""Writes campaign/missions/a01b_marseille.json: Act 1's "The Marseille Docks", the Crown line's OTHER branch of slot
a01 (THE STORY TREE, docs/campaign_act1_tree.md: opened when p01's `families` is LEAVE: the families were left on the road
to chase the raiders, and the raiders got away by sea). What was built: docs/campaign_a01b_marseille_build.md.
  python3 tools/campaign/make_a01b_mission.py
The map is THE CITY GENERATOR's Marseille (tools/campaign/make_marseille_map.py, imported here for its areas and lots: run
that first when the town changes). EVERY LINE IS A PLACEHOLDER for the owner to rewrite. After changing a text: add its
Portuguese and Spanish to tools/i18n/campaign/a01b_marseille.txt and run python3 tools/i18n_build.py
(tools/test_campaign_a01b.gd checks every text has both).

Spring 2768. The raiders who burned the Virginia farms took ship. Father Tomasz followed them home: to Marseille, where
the Free Assembly's guns land. The King frames it; old Tomasz (the Cardinal) says one line in the frame.
  PART 1, THE GUNS LAND: lighters bring the Assembly's crates to the three landing piers on the north quay, one landing
    every 55 s (EASY 70, HARD 42), turn by turn. Each brings two PORTERS (and a smuggler with a musket) who carry the
    crates to the Assembly's DEPOTS: four of twelve warehouses, DISGUISED as the town's (a01's engine: a Crown man must
    stand 5 s at the door). A porter who reaches a depot adds one to THE GUNS LANDED; at 14 the Assembly is armed and
    the mission is lost. FATHER TOMASZ FOLLOWS THE MONEY: 15 s at the harbour office, the Loge (the exchange) and the
    ship-chandler's, each gives away a depot. The Watch's hint from 6:00 (a depot every 2:30). Burn the four depots
    (each takes 3 guns off).
  PART 2, THE PAYMASTER: the Assembly's paymaster, Aubanel, runs from the Loge for the ship at the end of the long
    mole. Take him ALIVE (a CAPTURE) before he has stood 30 s at the berth (EASY 45, HARD 20). If he gets away, the story
    goes on without his ledger (flag `paymaster` fled).
  PART 3, LYON, TOLD: the ledger (or the last porter) names a printing house in Lyon. Delorme's riders find it burning:
    the Assembly's own men set it alight. The type is pulled out of the fire: THE PRESSES (the same choice as a01_presses:
    burned / seized, default burned), then the win.
THE VERSIONS (c01_thirteenth `saved`, missing = c01's default "some"): FEW: no refugees; SOME: Nuremberg's refugees
  camp in the faubourg and the Assembly stirs them (two at a time turn porters while Father Tomasz has not calmed them:
  20 s among them); MANY: a quarter of Nuremberg's people that helps the Watch (four Nuremberg men with muskets join the
  Watch, and a carter gives away a depot at 2:00).
VERSUS (the friend = the Free Assembly: the porters, the smugglers, the depots' men, the paymaster); co-op friend = the
  Harbour Watch.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, HERE)
import make_marseille_map   # noqa: E402

CITY = make_marseille_map.build()
STILL = "res://campaign/stills/%s.jpg"
MID = "a01b_marseille"
SIBLING = "a01_presses"


def past(key, value):
    return {"past": {key: value}}


SAVED_FAM = past("p01_leaf.families", "save")
CROWN = {"playing": "crown"}
ASSEMBLY = {"playing": "assembly"}
NO_ASSEMBLY = {"not": {"playing": "assembly"}}
LIVE = {"not": {"fired": "the_end"}}
FEW = {"version": "few"}
SOME = {"version": "some"}
MANY = {"version": "many"}

PIERS = ["pier_1", "pier_2", "pier_3"]
CANDS = ["cand_%d" % i for i in range(1, 13)]
LAYOUTS = {                       # where the Assembly's four depots stand (candidates by number)
    "north": [1, 3, 5, 10],
    "south": [2, 6, 7, 12],
    "east": [3, 8, 9, 11],
}
DEPOTS = 4
LAYOUT_IDS = list(LAYOUTS)
LAYOUT_LABEL = {"north": "THE NORTH OF THE HARBOUR", "south": "ONE IN EACH QUARTER", "east": "THE EAST OF THE TOWN"}
LAYOUT_ABOUT = {"north": "Two in Belsunce, one in the Panier, north of the harbour; one by the arsenal on the south quay.",
                "south": "One in Belsunce; one by the arsenal; two in Noailles.",
                "east": "Two in Belsunce's east; one in Noailles' east; one at the arsenal's south end."}
PERIOD = {"easy": 70, "normal": 55, "hard": 42}     # seconds between two landings (the piers take turns)
FIRST_LANDING = 35
GUNS_TOP = 14
CALM_UNDER = 5          # the guns landed at the end under this: `port` calm, else sullen
SEARCH = 5              # seconds a Crown man must stand at a warehouse's door (2 tiles) to search it (a01: 3 at a house)
LEAD_SECS = 15          # Father Tomasz at each place where the money passed
LEADS = [("lead_harbour", "capitainerie", "h_lead", "t_lead1"), ("lead_loge", "la_loge", "m_lead", "t_lead2"),
         ("lead_chandler", "chandler", "c_lead", "t_lead3")]
BOAT_SECS = {"easy": 45, "normal": 30, "hard": 20}  # the paymaster's seconds at the berth before the ship sails
HINT_AT = {"easy": 330, "normal": 360, "hard": 420}
CALM_SECS = 20          # (SOME) Father Tomasz among the refugees to calm them
STIR_FROM = 150         # (SOME) the Assembly starts stirring the refugees
STIR_EVERY = 40
VER_AT = 30           # the version's lines (after the intro's)


def centre(name):
    x, y, w, h = CITY.areas[name]
    return (x + w / 2.0, y + h / 2.0)


def dist(a, b):
    return math.hypot(centre(a)[0] - centre(b)[0], centre(a)[1] - centre(b)[1])


def layout_cond(lid):
    return {"flag": {"layout": lid}}


def to_depots(frm):
    """Where porters landing at `frm` carry their crates: the nearest depot still standing, by the layout."""
    out = []
    for lid in LAYOUT_IDS:
        order = sorted(range(1, DEPOTS + 1), key=lambda i: dist(frm, "cand_%d" % LAYOUTS[lid][i - 1]))
        for i in order:
            out.append({"if": {"all": [layout_cond(lid), {"not": {"dead": "depot_%d" % i}}]},
                        "to": "cand_%d" % LAYOUTS[lid][i - 1]})
    return out


def place_depots(lid):
    out = []
    i = 0
    for k in range(1, 13):
        at = CITY.lots["cand_%d" % k]["at"]
        if k in LAYOUTS[lid]:
            i += 1
            out.append({"build": {"team": "assembly", "kind": "cottage", "at": at, "tag": "depots", "tags": ["depot_%d" % i],
                                  "name": "Warehouse", "disguise": {"as": "town", "within": 2, "by": "crown", "secs": SEARCH}}})
        else:
            out.append({"build": {"team": "town", "kind": "cottage", "at": at, "tag": "stores", "name": "Warehouse"}})
    out.append({"say": ["a_layout_" + lid]})
    return out


def landing_triggers():
    tr = []
    for d, per in PERIOD.items():
        for i, pier in enumerate(PIERS):
            tr.append({"id": "land_%d_%s" % (i + 1, d),
                       "when": {"all": [{"fired": "layout"}, {"difficulty": d}, {"time": FIRST_LANDING + i * per},
                                        {"not": {"fired": "part2"}}, LIVE]},
                       "every": per * 3,
                       "do": [{"spawn": {"team": "assembly", "kind": "labourer", "as": "porter", "count": 2, "fixed": True,
                                         "at": pier + "_tip", "tag": "porter_%d" % (i + 1), "tags": ["porter"]}},
                              {"spawn": {"team": "assembly", "kind": "musketeer", "as": "militia", "count": 1,
                                         "at": pier + "_tip", "tag": "smugglers"}},
                              {"order": {"tag": "porter_%d" % (i + 1), "do": "move", "to": "la_loge", "to_if": to_depots(pier + "_tip"), "idle": True}},
                              {"order": {"tag": "smugglers", "do": "follow", "leader": "porter_%d" % (i + 1), "within": 3, "fight": 4}},
                              {"ping": {"area": pier + "_tip"}}]})
    return tr


def reorder_porters():
    """A depot burned: every porter on his way goes on to the nearest one left."""
    out = []
    for i, pier in enumerate(PIERS):
        out.append({"order": {"tag": "porter_%d" % (i + 1), "do": "move", "to": "la_loge", "to_if": to_depots(pier + "_tip")}})
    out.append({"order": {"tag": "stirred", "do": "move", "to": "la_loge", "to_if": to_depots("faubourg")}})
    return out


def depot_triggers():
    tr = []
    for i in range(1, DEPOTS + 1):
        tr.append({"id": "found_%d" % i, "when": {"unmasked": "depot_%d" % i}, "do": [
            {"spawn": {"team": "assembly", "kind": "musketeer", "as": "militia", "count": 3, "near": "depot_%d" % i,
                       "at": "la_loge", "tag": "depot_men", "order": "hold"}},
            {"spawn": {"team": "assembly", "kind": "pikeman", "as": "pikeman", "count": 1, "near": "depot_%d" % i,
                       "at": "la_loge", "tag": "depot_men", "order": "hold"}}]})
        tr.append({"id": "closed_%d" % i, "when": {"all": [{"fired": "layout"}, {"dead": "depot_%d" % i}]}, "do": [
            {"counter": {"name": "closed", "add": 1}}, {"counter": {"name": "guns", "add": -3, "min": 0}},
            {"give": {"team": "garrison", "gold": 60}}] + reorder_porters()})
    for d, t0 in HINT_AT.items():
        for k in range(DEPOTS):
            tr.append({"id": "hint_%d_%s" % (k + 1, d),
                       "when": {"all": [{"fired": "layout"}, {"difficulty": d}, {"time": t0 + k * 150},
                                        {"disguised": "depots"}, {"not": {"fired": "part2"}}, LIVE]},
                       "do": [{"unmask": {"tag": "depots", "first": True}}, {"say": ["w_hint"]}]})
    return tr


def lead_triggers():
    tr = []
    for tid, area, who_line, t_line in LEADS:
        tr.append({"id": tid, "when": {"all": [{"fired": "layout"}, {"stay": {"tag": "tomasz", "area": area, "secs": LEAD_SECS}},
                                               {"not": {"fired": "part2"}}, LIVE]},
                   "do": [{"counter": {"name": "leads", "add": 1}}, {"say": [who_line, t_line]},
                          {"unmask": {"tag": "depots", "first": True}}]})
    return tr


def area_list():
    a = dict(CITY.areas)
    a.update(make_marseille_map.areas_extra(CITY))
    return a


GARRISON_QUARTERS = [[20, 76], [24, 76], [28, 76], [32, 76]]

M = {
    "id": MID,
    "title": "The Marseille Docks",
    "branch_of": SIBLING,
    "only_if": past("p01_leaf.families", "leave"),
    "summary": "Marseille, spring 2768. The raiders who burned the Virginia farms took ship, and Father Tomasz followed them. The Free Assembly's guns land on the quays; the garrison must find where they go before the Assembly is armed.",
    "map": "campaign:marseille_docks",
    "voice": "a01b",
    "light": "day",
    "expansion_spots": False,
    "manual_end": True,
    "difficulty": {"easy": {"spawns": 0.65}, "hard": {"spawns": 1.3}},
    "modes": ["solo", "coop", "versus"],
    "versions": {
        "pick": [{"if": past("c01_thirteenth.saved", "few"), "id": "few"},
                 {"if": past("c01_thirteenth.saved", "many"), "id": "many"}],
        "default": "some",
        "labels": {"few": "FEW: hardly any of Nuremberg's people came this far.",
                   "some": "SOME: Nuremberg's refugees camp outside the town, and the Assembly stirs them.",
                   "many": "MANY: a whole quarter of Nuremberg's people, and they help the Watch."},
    },
    "factions": {"free_assembly": {"name": "The Free Assembly", "stand_in": "crown", "campaign_only": True}},
    "sides": [
        {"id": "crown", "name": "The Crown", "about": "Captain Delorme's company, the Harbour Watch and a young priest, Father Tomasz."},
        {"id": "assembly", "name": "The Free Assembly", "about": "Varenne's people in Marseille: the smugglers, the porters, the depots and the man who pays them. Green and black."},
    ],
    "teams": [
        {"id": "garrison", "side": "crown", "faction": "crown", "colour": 4, "start": "none", "camera": "garrison_yard",
         "gold": 300, "powder": 300,
         "roster": {"deny": ["town_hall", "cottage", "farm", "foundry", "horse_breeder", "armoury", "church", "powder_mill",
                             "barracks", "wall", "gate", "labourer", "messenger", "dragoon", "pikeman"]},
         "control": {"solo": "p1", "coop": "p1", "versus": "p1"}},
        {"id": "watch", "side": "crown", "faction": "crown", "colour": 7, "start": "none", "camera": "pier_2",
         "control": {"solo": "script", "coop": "p2", "versus": "script"}},
        {"id": "town", "side": "crown", "faction": "crown", "colour": 3, "start": "none", "camera": "la_loge",
         "control": {"solo": "script", "coop": "script", "versus": "script"}},
        {"id": "assembly", "side": "assembly", "faction": "free_assembly", "colour": 2, "start": "none", "camera": "piers_all", "gold": 0,
         "roster": {"deny": ["town_hall", "cottage", "farm", "foundry", "horse_breeder", "armoury", "church", "powder_mill",
                             "barracks", "wall", "gate", "musketeer", "labourer", "cuirassier", "cannon", "missionary"]},
         "control": {"solo": "script", "coop": "script", "versus": "p2"}},
    ],
    "areas": area_list(),
    "counters": {"guns": {"start": 0, "of": GUNS_TOP}, "closed": {"start": 0, "of": DEPOTS}, "leads": {"start": 0, "of": 3},
                 "stirred": {"start": 0}},
    "exits": [{"area": "cand_%d" % k, "tag": tg, "counter": "guns", "after": "lay_" + lid}
              for lid in LAYOUT_IDS for k in LAYOUTS[lid] for tg in ("porter", "stirred")],
    "units": [
        # ---- the garrison (the player): the captain, the priest, 12 Musketeers, 4 Horsemen, a powder wagon
        {"team": "garrison", "kind": "dismounted", "as": "delorme", "count": 1, "at": "garrison_yard", "tag": "delorme"},
        {"team": "garrison", "kind": "missionary", "as": "tomasz", "count": 1, "at": "garrison_yard", "tag": "tomasz"},
        {"team": "garrison", "kind": "musketeer", "count": 12, "at": "garrison_yard", "tag": "garrison_men"},
        {"team": "garrison", "kind": "cuirassier", "count": 4, "at": "garrison_yard", "tag": "riders"},
        {"team": "garrison", "kind": "powder_wagon", "count": 1, "at": "garrison_yard", "tag": "wagon"},
        # ---- the Harbour Watch on the piers (the co-op friend's)
        {"team": "watch", "kind": "musketeer", "count": 2, "at": "pier_1", "tag": "watch_men", "order": "hold"},
        {"team": "watch", "kind": "musketeer", "count": 2, "at": "pier_2", "tag": "watch_men", "order": "hold"},
        {"team": "watch", "kind": "musketeer", "count": 2, "at": "pier_3", "tag": "watch_men", "order": "hold"},
        # ---- the harbour's people on the squares
        {"team": "town", "kind": "labourer", "as": "citizen", "count": 2, "at": "capitainerie", "tag": "townsfolk", "order": "hold", "fixed": True},
        {"team": "town", "kind": "labourer", "as": "citizen", "count": 2, "at": "la_loge", "tag": "townsfolk", "order": "hold", "fixed": True},
        {"team": "town", "kind": "labourer", "as": "citizen", "count": 2, "at": "chandler", "tag": "townsfolk", "order": "hold", "fixed": True},
        # ---- THE VERSIONS: Nuremberg's refugees in the faubourg (c01 `saved`)
        {"team": "town", "kind": "labourer", "as": "citizen", "count": 12, "at": "faubourg", "tag": "refugees", "order": "hold", "fixed": True, "if": SOME},
        {"team": "town", "kind": "labourer", "as": "citizen", "count": 8, "at": "faubourg", "tag": "refugees", "order": "hold", "fixed": True, "if": MANY},
        {"team": "watch", "kind": "musketeer", "count": 4, "at": "faubourg", "tag": "nurembergers", "fixed": True, "if": MANY},
    ],
    "buildings": [
        {"team": "garrison", "kind": "barracks", "at": [20, 64], "tag": "barracks"},
        {"team": "garrison", "kind": "powder_mill", "at": [26, 64], "tag": "mill"},
        {"team": "garrison", "kind": "horse_breeder", "at": [20, 70], "tag": "breeder"},
    ] + [{"team": "garrison", "kind": "cottage", "at": c, "tag": "quarters"} for c in GARRISON_QUARTERS]
    + [{"team": "town", "kind": "cottage", "at": CITY.lots["home_%d" % i]["at"], "tag": "houses"} for i in range(1, 13)],
    "objectives": [
        # ---- the Crown: part 1
        {"id": "depots", "side": "crown", "primary": True, "kind": "manual",
         "text": "Find the Assembly's depots and burn them: {closed} of 4. They look like any other warehouse until your men search it: 5 seconds at the door."},
        {"id": "guns", "side": "crown", "primary": True, "kind": "manual",
         "text": "Guns landed: {guns} of 14. Every porter who reaches a depot brings more. At 14 the Assembly is armed."},
        {"id": "leads", "side": "crown", "primary": False, "kind": "manual",
         "text": "Follow the money: Father Tomasz stands 15 seconds at the harbour office, the Loge and the chandler's. {leads} of 3."},
        {"id": "tomasz", "side": "crown", "primary": True, "kind": "protect", "tag": "tomasz", "text": "Father Tomasz must live."},
        {"id": "calm", "side": "crown", "primary": False, "kind": "reach", "area": "faubourg", "tag": "tomasz", "secs": CALM_SECS, "hidden": True,
         "text": "Nuremberg's refugees in the faubourg: the Assembly pays them to carry crates. Father Tomasz can calm them: 20 seconds among them."},
        # ---- the Crown: part 2
        {"id": "paymaster", "side": "crown", "primary": False, "kind": "capture", "tag": "paymaster", "hidden": True,
         "text": "Take Aubanel, the paymaster, ALIVE before his ship sails: wear him down, then a man of yours beside him."},
        # ---- the Assembly (versus)
        {"id": "a_arm", "side": "assembly", "primary": True, "kind": "manual",
         "text": "Land the guns: walk your porters from the piers to your depots. {guns} of 14."},
        {"id": "a_priest", "side": "assembly", "primary": False, "kind": "manual",
         "text": "Or silence the priest: Father Tomasz."},
    ],
    "triggers": [
        # ================================================================ THE START
        {"id": "layout", "when": {"time": 0.5}, "do": [
            {"choice": {"id": "layout", "side": "assembly", "title": "WHERE THE DEPOTS STAND", "default": "random", "time": 30,
                        "options": [{"id": lid, "label": LAYOUT_LABEL[lid], "about": LAYOUT_ABOUT[lid],
                                     "do": place_depots(lid)} for lid in LAYOUT_IDS]}},
            {"spare": {"tag": "townsfolk", "on": True}}, {"spare": {"tag": "refugees", "on": True}}]},
    ] + [{"id": "lay_" + lid, "when": layout_cond(lid), "do": []} for lid in LAYOUT_IDS] + [
        {"id": "intro", "when": {"all": [{"time": 1.5}, CROWN]}, "do": [
            {"say": ["d_1", "t_1", "tip_1"]}, {"ping": {"area": "pier_1"}}, {"ping": {"area": "pier_2"}}, {"ping": {"area": "pier_3"}}]},
        {"id": "tip_money", "when": {"fired": "intro"}, "delay": 18, "do": [{"say": ["tip_2"]}, {"ping": {"area": "capitainerie"}},
                                                                            {"ping": {"area": "la_loge"}}, {"ping": {"area": "chandler"}}]},
        {"id": "tip_powder", "when": {"all": [{"fired": "intro"}, CROWN]}, "delay": 120, "do": [{"say": ["tip_powder"]}]},
        {"id": "intro_a", "when": {"all": [{"time": 1.5}, ASSEMBLY]}, "do": [{"say": ["a_1", "a_tip"]}]},
        {"id": "pay", "when": {"all": [{"time": 60}, LIVE]}, "every": 60, "do": [{"give": {"team": "garrison", "gold": 40}}]},
        # ---- THE VERSIONS (c01 `saved`)
        {"id": "v_some", "when": {"all": [{"time": VER_AT}, SOME, CROWN]}, "do": [
            {"say": ["n_camp", "b_camp"]}, {"objective": {"id": "calm", "set": "active"}}, {"ping": {"area": "faubourg"}}]},
        {"id": "v_many", "when": {"all": [{"time": VER_AT}, MANY]}, "do": [
            {"say": ["b_many", "d_many"]}, {"order": {"tag": "nurembergers", "do": "move", "to": "pier_3"}}, {"ping": {"area": "faubourg"}}]},
        {"id": "v_many_hold", "when": {"fired": "v_many"}, "delay": 30, "do": [{"order": {"tag": "nurembergers", "do": "hold"}}]},
        {"id": "v_many_carter", "when": {"all": [{"time": 120}, MANY, {"fired": "layout"}, {"disguised": "depots"}, {"not": {"fired": "part2"}}]}, "do": [
            {"say": ["b_carter"]}, {"unmask": {"tag": "depots", "first": True}}]},
        {"id": "v_few", "when": {"all": [{"time": VER_AT}, FEW, CROWN]}, "do": [{"say": ["t_few"]}]},
        {"id": "stir", "when": {"all": [{"time": STIR_FROM}, SOME, {"fired": "layout"}, {"not": {"done": "calm"}}, {"not": {"fired": "part2"}}, LIVE,
                                        {"count": {"tag": "refugees", "area": "faubourg", "at_least": 2}}]},
         "every": STIR_EVERY, "do": [
            {"convert": {"area": "faubourg", "from": "town", "kind": "labourer", "count": 2, "to": "assembly", "warn": 3, "as": "stirred"}},
            {"counter": {"name": "stirred", "add": 2}}]},
        {"id": "stir_line", "when": {"fired": "stir"}, "do": [{"say": ["n_stir", "t_stir"]}]},
        {"id": "stir_go", "when": {"all": [{"fired": "stir"}, LIVE]}, "delay": 3.5, "every": 3, "do": [
            {"spare": {"tag": "stirred", "on": False}},
            {"order": {"tag": "stirred", "do": "move", "to": "la_loge", "to_if": to_depots("faubourg"), "idle": True}}]},
        {"id": "calmed", "when": {"done": "calm"}, "do": [{"say": ["t_calm", "b_calm"]}]},
        # ================================================================ PART 1: THE GUNS LAND
        {"id": "first_porter", "when": {"count": {"tag": "porter", "at_least": 1}}, "delay": 3, "do": [{"say": ["w_porter"]}]},
        {"id": "first_found", "when": {"unmasked": "depots"}, "do": [{"say": ["d_found", "t_found"]}]},
        {"id": "first_closed", "when": {"counter": {"name": "closed", "at_least": 1}}, "do": [{"say": ["d_closed"]}]},
        {"id": "guns_7", "when": {"counter": {"name": "guns", "at_least": 7}}, "do": [{"say": ["n_guns7"]}]},
        {"id": "guns_11", "when": {"counter": {"name": "guns", "at_least": 11}}, "do": [{"say": ["n_guns11", "d_guns11"]}]},
        {"id": "leads_done", "when": {"counter": {"name": "leads", "at_least": 3}}, "do": [{"objective": {"id": "leads", "set": "done"}}]},
        {"id": "part2", "when": {"all": [{"counter": {"name": "closed", "at_least": DEPOTS}}, LIVE]}, "delay": 6, "do": [
            {"objective": {"id": "depots", "set": "done"}}, {"objective": {"id": "leads", "set": "hidden"}},
            {"objective": {"id": "calm", "set": "hidden"}},
            {"say": ["d_2", "t_2", "tip_3"]},
            {"spawn": {"team": "assembly", "kind": "labourer", "as": "printer", "count": 1, "fixed": True, "at": "la_loge", "tag": "paymaster"}},
            {"spawn": {"team": "assembly", "kind": "musketeer", "as": "militia", "count": 2, "at": "la_loge", "tag": "guard"}},
            {"spawn": {"team": "assembly", "kind": "musketeer", "as": "militia", "count": 3, "at": "mole_root", "tag": "mole_men", "order": "hold"}},
            {"spawn": {"team": "assembly", "kind": "pikeman", "as": "pikeman", "count": 1, "at": "mole_root", "tag": "mole_men", "order": "hold"}},
            {"objective": {"id": "paymaster", "set": "active"}},
            {"reveal": {"area": "la_loge", "side": "crown", "secs": 40}}, {"reveal": {"area": "berth", "side": "crown", "secs": 90}},
            {"ping": {"area": "la_loge"}}, {"ping": {"area": "berth"}},
            {"light": {"to": "dusk", "secs": 60}}]},
        {"id": "objs_after_depots", "when": {"fired": "part2"}, "delay": 10, "do": [
            {"objective": {"id": "depots", "set": "hidden"}}, {"objective": {"id": "guns", "set": "hidden"}}]},
        # ================================================================ PART 2: THE PAYMASTER
        {"id": "flight", "when": {"all": [{"fired": "part2"}, NO_ASSEMBLY, {"not": {"captured": "paymaster"}}, LIVE]}, "delay": 2, "do": [
            {"order": {"tag": "paymaster", "do": "move", "to": "berth"}},
            {"order": {"tag": "guard", "do": "follow", "leader": "paymaster", "within": 2, "fight": 3}}, {"say": ["n_flight"]}]},
    ] + [
        {"id": "escaped_" + d, "when": {"all": [{"fired": "part2"}, {"difficulty": d}, {"not": {"captured": "paymaster"}}, LIVE,
                                                 {"stay": {"tag": "paymaster", "area": "berth", "secs": s}}]}, "do": [
            {"say": ["n_escaped", "d_escaped"]}, {"flag": {"paymaster": "fled"}}, {"remove": {"tag": "paymaster"}},
            {"objective": {"id": "paymaster", "set": "failed"}}]}
        for d, s in BOAT_SECS.items()
    ] + [
        {"id": "at_berth", "when": {"all": [{"fired": "part2"}, {"count": {"tag": "paymaster", "area": "berth", "at_least": 1}}, {"not": {"captured": "paymaster"}}, CROWN]},
         "do": [{"say": ["n_berth"]}]},
        {"id": "taken", "when": {"captured": "paymaster"}, "do": [{"say": ["pm_taken", "t_taken"]}, {"flag": {"paymaster": "taken"}}]},
        # ================================================================ PART 3: LYON, TOLD
        {"id": "part3", "when": {"all": [{"fired": "part2"}, {"any": [{"flag": {"paymaster": "taken"}}, {"flag": {"paymaster": "fled"}}]}, LIVE]},
         "delay": 4, "do": [{"light": {"to": "night", "secs": 30}}]},
        {"id": "lyon_taken", "when": {"all": [{"fired": "part3"}, {"flag": {"paymaster": "taken"}}]}, "do": [{"say": ["t_ledger", "d_lyon"]}]},
        {"id": "lyon_fled", "when": {"all": [{"fired": "part3"}, {"flag": {"paymaster": "fled"}}]}, "do": [{"say": ["t_porter", "d_lyon"]}]},
        {"id": "won", "when": {"fired": "part3"}, "delay": 8, "do": [
            {"say": ["n_lyon", "t_lyon"]},
            {"tally": {"flag": "port", "counter": "guns", "bands": [[0, "calm"], [CALM_UNDER, "sullen"]]}},
            {"flag": {"lyon": "calm"}}]},
        # ---- THE PRESSES (docs/campaign_act1_tree.md, the same choice as a01_presses: two goods)
        {"id": "presses_ask", "when": {"fired": "won"}, "delay": 6, "do": [
            {"say": ["d_ask"]},
            {"choice": {"id": "presses", "side": "crown", "title": "THE PRESSES", "line": "t_ask", "default": "burned", "time": 120,
                        "options": [
                            {"id": "burned", "label": "BURN THE PRESSES", "about": "Captain Delorme: no word of the Assembly's is ever printed in Lyon again, by anyone.",
                             "do": [{"say": ["d_burned", "t_burned"]}]},
                            {"id": "seized", "label": "SEIZE THEM FOR THE CHURCH", "about": "Father Tomasz: the same type prints catechisms for the weavers. The city hears the Church first.",
                             "do": [{"say": ["t_seized", "d_seized"]}]}]}}]},
        {"id": "presses_done", "when": {"all": [{"fired": "presses_ask"}, {"any": [{"flag": {"presses": "burned"}}, {"flag": {"presses": "seized"}}]}]},
         "delay": 1, "do": [{"light": {"to": "dawn", "secs": 10}}]},
        {"id": "the_end", "when": {"fired": "presses_done"}, "delay": 7, "do": [{"win": "crown"}]},
        # ================================================================ THE DEFEATS / THE ASSEMBLY'S WIN
        {"id": "armed", "when": {"all": [{"counter": {"name": "guns", "at_least": GUNS_TOP}}, LIVE]}, "do": [
            {"say": ["n_armed"]}, {"objective": {"id": "a_arm", "set": "done"}}, {"flag": {"port": "armed"}},
            {"objective": {"id": "guns", "set": "failed"}}]},
        {"id": "priest_down", "when": {"all": [{"dead": "tomasz"}, LIVE]}, "do": [{"objective": {"id": "a_priest", "set": "done"}}]},
        {"id": "tomasz_hurt", "when": {"all": [{"hurt": "tomasz"}, CROWN]}, "every": 60, "times": 2, "do": [{"say": ["d_hurt"]}]},
    ] + landing_triggers() + depot_triggers() + lead_triggers(),
    "speakers": {
        "king": {"name": "The King", "side": "crown", "portrait": "res://campaign/hub/rome_king_face.png"},
        "cardinal": {"name": "Cardinal Tomasz", "side": "crown", "portrait": "res://campaign/hub/rome_tomasz_face.png"},
        "tomasz": {"name": "Father Tomasz", "side": "crown"},
        "delorme": {"name": "Captain Delorme", "side": "crown"},
        "watch": {"name": "Sergeant of the Watch", "side": "crown"},
        "harbour": {"name": "The Harbour Master", "side": "crown"},
        "merchant": {"name": "A Merchant of the Loge", "side": "crown"},
        "chandler": {"name": "The Chandler", "side": "crown"},
        "brandt": {"name": "Herr Brandt", "side": "crown"},
        "paymaster": {"name": "Aubanel", "side": "assembly"},
        "narrator": {"name": "Marseille", "side": "crown"},
        "assembly": {"name": "The Free Assembly", "side": "assembly"},
    },
    "lines": {
        # the opening: the King in Rome, the cardinal, then young Tomasz
        "k_open1": {"who": "king", "text": "The raiders who burned the Virginia farms did not stay to hang. They took ship."},
        "k_open2": {"who": "king", "text": "The Cardinal followed them home. He was a young priest then."},
        "c_open": {"who": "cardinal", "text": "We had left the families on the road to catch those men. I could not let them go now."},
        "t_open1": {"who": "tomasz", "text": "Their ship came in to Marseille. So did a great many crates, marked as wine."},
        "t_open2": {"who": "tomasz", "text": "Captain Delorme's company had come down from Lyon to watch the port. He let me come with him."},
        "k_open_a": {"who": "king", "text": "The Assembly left no account of that spring. Here is what it set out to do."},
        # part 1
        "d_1": {"who": "delorme", "to": "crown", "text": "Lighters come in to the three piers, Father. Porters carry the crates to warehouses in the town."},
        "t_1": {"who": "tomasz", "text": "Then we stop the porters, and find where they are going."},
        "tip_1": {"who": "delorme", "to": "crown", "text": "Stop the porters before they reach a depot. A depot looks like any warehouse until our men search it, a few seconds at its door."},
        "tip_2": {"who": "tomasz", "to": "crown", "text": "Someone pays for all this, Captain. Let me ask at the harbour office, the Loge and the chandler's."},
        "tip_powder": {"who": "delorme", "to": "crown", "text": "Ten shots a musket, Father, then the bayonet. The powder wagon fills them again: keep it near the men."},
        "w_porter": {"who": "watch", "to": "crown", "text": "Porters on the pier, Captain! Crates on their backs, going into the town."},
        "w_hint": {"who": "watch", "to": "crown", "text": "We followed a porter, Captain. He went into that warehouse there."},
        "d_found": {"who": "delorme", "to": "crown", "text": "Muskets in the crates! This is one of theirs. Burn it."},
        "t_found": {"who": "tomasz", "text": "The porters are dock men paid by the day. Take them alive if you can."},
        "d_closed": {"who": "delorme", "to": "crown", "text": "One depot burning. The powder in it went up like a church bell."},
        "n_guns7": {"who": "narrator", "to": "crown", "text": "Half the guns are landed. Men on the quays wear green cockades now."},
        "n_guns11": {"who": "narrator", "to": "crown", "text": "The Assembly's men are handing out muskets in the back streets."},
        "d_guns11": {"who": "delorme", "to": "crown", "text": "Father, they are nearly armed. Stop the porters or we lose the port."},
        # follow the money
        "h_lead": {"who": "harbour", "to": "crown", "text": "The lighters' papers say wine for a merchant at the Loge. Wine does not weigh like that."},
        "t_lead1": {"who": "tomasz", "to": "crown", "text": "The papers name a warehouse. I sent the Captain's men to it."},
        "m_lead": {"who": "merchant", "to": "crown", "text": "Aubanel pays for those cargoes. In gold, Father, and the gold is not his."},
        "t_lead2": {"who": "tomasz", "to": "crown", "text": "Aubanel rents a second warehouse. The merchant gave me the street."},
        "c_lead": {"who": "chandler", "to": "crown", "text": "They bought rope, tar and empty casks. I deliver them to a warehouse every week."},
        "t_lead3": {"who": "tomasz", "to": "crown", "text": "The chandler's boy showed me the last one. He was glad to."},
        # the versions
        "n_camp": {"who": "narrator", "to": "crown", "text": "Nuremberg's refugees camp in the faubourg. They have no work and no bread."},
        "b_camp": {"who": "brandt", "to": "crown", "text": "Father, men come to our camp with money. They want porters. Some of us will go."},
        "n_stir": {"who": "narrator", "to": "crown", "text": "Two of the refugees take the Assembly's coin and go to carry crates."},
        "t_stir": {"who": "tomasz", "to": "crown", "text": "They are hungry, not wicked. Let me go to them."},
        "t_calm": {"who": "tomasz", "text": "I gave them what bread we had, and the Captain's word of work on the quays."},
        "b_calm": {"who": "brandt", "to": "crown", "text": "Nobody here will carry for them now, Father. I promise you."},
        "b_many": {"who": "brandt", "to": "crown", "text": "We are from Nuremberg, Captain. We know what comes of hidden work. We will help."},
        "d_many": {"who": "delorme", "to": "crown", "text": "Four men with muskets and a quarter that keeps its eyes open. I will take them."},
        "b_carter": {"who": "brandt", "to": "crown", "text": "One of our carters saw crates go into a warehouse. I will show you which."},
        "t_few": {"who": "tomasz", "to": "crown", "text": "Hardly any of Nuremberg's people came this far south. The port was strange to all of them."},
        # part 2
        "d_2": {"who": "delorme", "to": "crown", "text": "Four depots burned. Their paymaster is running from the Loge."},
        "t_2": {"who": "tomasz", "text": "Aubanel. His ship waits at the end of the long mole."},
        "tip_3": {"who": "delorme", "to": "crown", "text": "Take him alive. His ledger will tell us who else he pays."},
        "n_flight": {"who": "narrator", "to": "crown", "text": "Aubanel runs along the north quay for the long mole."},
        "n_berth": {"who": "narrator", "to": "crown", "text": "Aubanel is on the mole. The ship's boat is coming for him."},
        "n_escaped": {"who": "narrator", "to": "crown", "text": "The boat takes Aubanel out to the ship. It sails."},
        "d_escaped": {"who": "delorme", "to": "crown", "text": "Gone. Take the porters we caught. One of them will talk."},
        "pm_taken": {"who": "paymaster", "text": "My ledger is in my coat. Read it, then. You will not like the names."},
        "t_taken": {"who": "tomasz", "text": "He kept accounts like an honest man. Every crate, every name."},
        # part 3: Lyon, told
        "t_ledger": {"who": "tomasz", "text": "The ledger paid a printing house in Lyon, on the hill above the Saône."},
        "t_porter": {"who": "tomasz", "text": "A porter told us where the money went. A printing house in Lyon."},
        "d_lyon": {"who": "delorme", "to": "crown", "text": "My riders go to Lyon tonight. Pray we are in time, Father."},
        "n_lyon": {"who": "narrator", "to": "crown", "text": "Lyon, three days later. The printing house was burning when the riders came."},
        "t_lyon": {"who": "tomasz", "text": "Its own men had set it alight. We pulled the presses and the type out of the fire."},
        "d_ask": {"who": "delorme", "to": "crown", "text": "Half burnt already, Father. I say we finish it. Every letter."},
        "t_ask": {"who": "tomasz", "to": "crown", "text": "The same letters could print the catechism, Captain. The weavers read what is put in their hands."},
        "d_burned": {"who": "delorme", "to": "crown", "text": "Into the fire, then. Nobody prints Varenne's words from this type again."},
        "t_burned": {"who": "tomasz", "text": "We let it burn. The lead ran like water between the stones."},
        "t_seized": {"who": "tomasz", "text": "We carried the type to the cathedral's cellar. By Easter it printed the catechism."},
        "d_seized": {"who": "delorme", "to": "crown", "text": "On your head, Father. I will set a guard on that cellar day and night."},
        "d_hurt": {"who": "delorme", "to": "crown", "text": "The Father is hurt! Men round the priest!"},
        # the defeat
        "n_armed": {"who": "narrator", "text": "The Assembly is armed. Its men march out of Marseille with the guns."},
        # the Assembly (versus)
        "a_1": {"who": "assembly", "to": "assembly", "text": "Your guns land on the three piers. Walk the porters to your depots and the Assembly is armed."},
        "a_tip": {"who": "assembly", "to": "assembly", "text": "The Crown cannot touch a depot it has not found. Keep its men away from your doors."},
        "a_layout_north": {"who": "assembly", "to": "assembly", "text": "Your depots: " + LAYOUT_ABOUT["north"][0].lower() + LAYOUT_ABOUT["north"][1:]},
        "a_layout_south": {"who": "assembly", "to": "assembly", "text": "Your depots: " + LAYOUT_ABOUT["south"][0].lower() + LAYOUT_ABOUT["south"][1:]},
        "a_layout_east": {"who": "assembly", "to": "assembly", "text": "Your depots: " + LAYOUT_ABOUT["east"][0].lower() + LAYOUT_ABOUT["east"][1:]},
        # the ending: the Crown's
        "t_end_taken": {"who": "tomasz", "text": "Aubanel went to Rome in chains. His ledger named Paris more than any other city."},
        "t_end_fled": {"who": "tomasz", "text": "Aubanel was never found. The porters said the ship sailed for Paris by the rivers."},
        "t_end_calm": {"who": "tomasz", "text": "Few of the guns were landed. The quays went back to wine and fish."},
        "t_end_sullen": {"who": "tomasz", "text": "Too many guns were landed. Some of them we found again, at Paris."},
        "t_end_burned": {"who": "tomasz", "text": "Nothing the Assembly wrote was printed in Lyon again. Neither was anything else, that year."},
        "t_end_seized": {"who": "tomasz", "text": "The catechisms went up the hill in Lyon before the pamphlets could come back."},
        "c_end": {"who": "cardinal", "text": "I chased those men across the sea because I had left the families behind. God used it anyway."},
        "k_end1": {"who": "king", "text": "He calls it penance. The Crown calls it a port kept."},
        "k_end2": {"who": "king", "text": "Paris was another matter."},
        # the ending: the Assembly's (versus)
        "k_end_a1": {"who": "king", "text": "That is not how it went. The guns did not reach the Assembly."},
        "k_end_a2": {"who": "king", "text": "Had they reached it, Paris would have burned a year sooner."},
    },
    "stills": {
        "rome": {"image": STILL % "p01_01", "caption": "Rome, the present. The King and the Cardinal."},
        "harbour": {"image": STILL % "a01b_01", "caption": "Marseille, spring 2768. The Vieux-Port."},
        "crates": {"image": STILL % "a01b_02", "caption": "Crates marked as wine, on the north quay."},
        "mole": {"image": STILL % "a01b_03", "caption": "The long mole, and the ship that waits."},
        "lyon": {"image": STILL % "a01b_04", "caption": "Lyon: the printing house on fire."},
    },
    "opening": {
        "crown": [
            {"still": "rome", "lines": ["k_open1", "k_open2", "c_open"]},
            {"still": "harbour", "lines": ["t_open1"]},
            {"still": "crates", "lines": ["t_open2"]},
        ],
        "assembly": [
            {"still": "rome", "lines": ["k_open1", "k_open_a"]},
            {"still": "crates", "lines": ["a_1"]},
        ],
    },
    "ending": {
        "crown": [
            {"still": "mole", "lines": [{"id": "t_end_taken", "if": {"flag": {"paymaster": "taken"}}},
                                       {"id": "t_end_fled", "if": {"flag": {"paymaster": "fled"}}},
                                       {"id": "t_end_calm", "if": {"flag": {"port": "calm"}}},
                                       {"id": "t_end_sullen", "if": {"flag": {"port": "sullen"}}}]},
            {"still": "lyon", "lines": [{"id": "t_end_burned", "if": {"flag": {"presses": "burned"}}},
                                       {"id": "t_end_seized", "if": {"flag": {"presses": "seized"}}}]},
            {"still": "rome", "lines": ["c_end", "k_end1", "k_end2"]},
        ],
        "assembly": [
            {"still": "crates", "lines": ["k_end_a1"]},
            {"still": "rome", "lines": ["k_end_a2"]},
        ],
    },
    "briefing": {
        "crown": {"still": "harbour", "text": [
            "Marseille, spring 2768. The Free Assembly's guns come in on lighters, marked as wine, and porters carry them to hidden depots.",
            "Stop the porters, follow the money and burn the four depots before the Assembly is armed.",
            "Father Tomasz must live."]},
        "assembly": {"still": "crates", "text": [
            "Marseille, spring 2768. You are the Free Assembly. Your guns land on the piers.",
            "Walk your porters to your depots until the Assembly is armed, or silence the young priest."]},
    },
    "debrief": {
        "crown": {"still": "lyon", "title": "The guns did not reach the Assembly",
                  "text": "The four depots are burned. The trail led to a printing house in Lyon.",
                  "text_if": [
                      {"if": {"flag": {"paymaster": "taken"}}, "text": "Aubanel is taken, and his ledger with him."},
                      {"if": {"flag": {"paymaster": "fled"}}, "text": "Aubanel got away by sea."},
                      {"if": {"flag": {"port": "calm"}}, "text": "Few guns were landed: {guns} of 14."},
                      {"if": {"flag": {"port": "sullen"}}, "text": "Too many guns were landed: {guns} of 14."},
                      {"if": {"flag": {"presses": "burned"}}, "text": "The presses were burned."},
                      {"if": {"flag": {"presses": "seized"}}, "text": "The presses print catechisms in Lyon's cathedral cellar."}]},
        "assembly": {"still": "crates", "title": "The Assembly is armed",
                     "text": "The guns are landed and gone north. The garrison holds only the fort."},
    },
    "next": {"crown": [{"if": {"flag": {"presses": "seized"}}, "id": "a06b_pulpits"}, {"id": "a06_barricades"}], "assembly": ""},
}

if __name__ == "__main__":
    out = os.path.join(ROOT, "campaign", "missions", MID + ".json")
    # THE ROSTER LADDER (docs/campaign_roster_ladder.md): the slot's rung, C2 (the Horse Breeder and the Horseman), as
    # a01_presses (the branch stands for it: the same teams, the same card)
    import roster_ladder
    roster_ladder.apply(M, SIBLING, story_deny={"garrison": list(M["teams"][0]["roster"]["deny"])})
    with open(out, "w") as f:
        json.dump(M, f, indent="\t", ensure_ascii=False)
    print("wrote", os.path.normpath(out), len(M["triggers"]), "triggers", len(M["lines"]), "lines;",
          {lid: [round(dist("pier_2_tip", "cand_%d" % k)) for k in LAYOUTS[lid]] for lid in LAYOUT_IDS})
