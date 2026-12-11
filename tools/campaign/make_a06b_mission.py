#!/usr/bin/env python3
"""Writes campaign/missions/a06b_pulpits.json: Act 1's "The Paris Pulpits", the a06 slot's other branch (the story tree:
docs/campaign_act1_tree.md "a06"; what was built: docs/campaign_a06b_pulpits_build.md).
  python3 tools/campaign/make_a06b_mission.py
The map is make_paris_pulpits_map.py's Paris (run that first when the town changes). EVERY LINE IS A PLACEHOLDER for the
owner to rewrite. After changing a text: add its Portuguese and Spanish to tools/i18n/campaign/a06b_pulpits.txt and run
python3 tools/i18n_build.py (tools/test_campaign_a06b.gd checks every text has both).

Opened when a01's THE PRESSES was SEIZED: the Church printed catechisms on the Assembly's own type, and they reached the
poor quarters of Paris before the army did. So the Assembly holds the city with ONE barricade, not three, but its
agitators work the crowds in the squares. Field Marshal Fairleigh tells it; Father Tomasz preaches. "branch_of":
"a06_barricades": its flags are read under a06's id (`varenne`, `paris`).
  PART 1, THE GATE: one barricade across the faubourg's street (the Foundry's Mortar and the cannons: THE ROSTER LADDER's C3,
    as a06). The King's patience: 10:00 for it.
  PART 2, THE PULPITS: three squares, the PLACE ROYALE, the PARVIS of Notre-Dame and the PLACE MAUBERT, each with a crowd of
    Paris' poor and the Assembly's agitators. Clear the agitators, then Father Tomasz stands on the square 30 s and preaches:
    the square is won. While agitators stand on a square and Tomasz is not there, they TURN its people to the Assembly. Twelve
    turned and the squares are lost. Bands come from the Grève to the squares not yet won.
  PART 3, THE HALL: a06's: the ring, Varenne taken ALIVE, his run for the boats. If few people were turned, three of the
    hall's men walk out (they had read the catechism too).
  THE CHOICE, VARENNE: a06's own (same id, flag and options; default spared).
THE VERSIONS (a06_versions.py, shared with a06): p01 `families` (the Hollins boys guard the priest) x a01 `lyon` (calm:
  the Lyon Watch comes, the agitators turn one at a time; sullen / risen: Lyon men among the agitators, two at a time, less
  powder).
Flags set: `varenne` spared / executed, `paris` stood, `crowds` all / most / some (how many people stayed with the Crown).
VERSUS ONLY: the friend is the Free Assembly.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, HERE)
import make_paris_map            # noqa: E402
import make_paris_pulpits_map    # noqa: E402
import a06_versions as VER       # noqa: E402

CITY = make_paris_pulpits_map.build()
STILL = "res://campaign/stills/%s.jpg"
MID = "a06b_pulpits"


def past(key, value):
    return {"past": {key: value}}


SAVED = VER.SAVED
RISEN = VER.RISEN
CROWN = {"playing": "crown"}
ASSEMBLY = {"playing": "assembly"}
NO_ASSEMBLY = {"not": {"playing": "assembly"}}
LIVE = {"not": {"fired": "the_end"}}

BAR = "bar_2"                 # the one barricade: a06's second (x 91), its areas bar_2 / bar_2_behind / bar_2_front
PATIENCE = 600                # seconds for the barricade (NORMAL; the clocks scale it)
SQUARES = ["royale", "parvis", "maubert"]
SQ_NAME = {"royale": "the Place Royale", "parvis": "the parvis of Notre-Dame", "maubert": "the Place Maubert"}
CROWD = 8                     # the people on each square
PREACH = 30                   # seconds Tomasz stands on a square to win it
TURN_EVERY = 45               # seconds between turnings on a square with agitators and no priest
TURN_FROM = {"royale": 60, "parvis": 150, "maubert": 240}   # seconds after Part 2 before each square's agitators start turning
LOST_AT = 12                  # people turned: the squares are lost (a defeat)
WALKOUT_MAX = 4               # turned at most this many: three of the hall's men walk out in Part 3
# the agitators on each square (NORMAL): (militia when calm; sullen adds one)
AGITATORS = {"royale": 3, "parvis": 2, "maubert": 3}
WAVE_AT = {"royale": 45, "parvis": 75, "maubert": 105}   # seconds after Part 2 for each square's first band
FLIGHT_DELAY = {"easy": 25, "normal": 12, "hard": 6}
BOAT_SECS = {"easy": 45, "normal": 30, "hard": 20}
NAMES = ["Will Hollins", "Tom Hollins", "Jacob Hollins", "Ned Hollins", "Sam Hollins", "Eli Hollins"]
RING = make_paris_map.ring_cells(CITY)
RING_GATE = min(RING, key=lambda c: (abs(c[1] - 42) if c[0] == make_paris_map.RING[0] else 99))
GUN_TEAM = {"solo": "army", "versus": "army", "coop": "guns"}


def area_list():
    a = dict(CITY.areas)
    a.update(make_paris_pulpits_map.areas_extra(CITY))
    return a


def square_units():
    out = []
    for sq in SQUARES:
        out.append({"team": "town", "kind": "labourer", "as": "parisian", "count": CROWD, "at": sq, "tag": sq + "_crowd",
                    "tags": ["crowds"], "order": "hold", "fixed": True})
        out.append({"team": "assembly", "kind": "musketeer", "as": "square_agitator", "count": AGITATORS[sq], "at": sq, "tag": sq + "_agit",
                    "tags": ["agitators"], "order": "hold"})
        out.append({"team": "assembly", "kind": "musketeer", "as": "square_agitator", "count": 1, "at": sq, "tag": sq + "_agit",
                    "tags": ["agitators"], "order": "hold", "if": VER.V_SULLEN})
    # Lyon men among the agitators: sullen two at the Place Royale, risen two more at the Place Maubert
    out.append({"team": "assembly", "kind": "musketeer", "as": "lyon_man", "count": 2, "at": "royale", "tag": "royale_agit",
                "tags": ["agitators", "lyon_men"], "order": "hold", "if": VER.V_SULLEN})
    out.append({"team": "assembly", "kind": "musketeer", "as": "lyon_man", "count": 2, "at": "maubert", "tag": "maubert_agit",
                "tags": ["agitators", "lyon_men"], "order": "hold", "if": RISEN})
    return out


def square_triggers():
    tr = []
    for sq in SQUARES:
        won = "won_" + sq
        no_priest = {"not": {"count": {"tag": "tomasz", "area": sq, "at_least": 1}}}
        agit_here = {"count": {"side": "assembly", "area": sq, "at_least": 1}}
        # the square won: Tomasz has stood on it PREACH seconds and no Assembly man is on it
        tr.append({"id": won, "when": {"all": [{"fired": "part2"}, LIVE, {"stay": {"tag": "tomasz", "area": sq, "secs": PREACH}},
                                                {"count": {"side": "assembly", "area": sq, "below": 1}}]}, "do": [
            {"counter": {"name": "won", "add": 1}}, {"say": ["t_won_" + sq, "f_won_sq"]},
            {"ping": {"area": sq}}]})
        # while agitators stand on it and the priest is not there, they turn its people (calm Lyon one, sullen two a time)
        # (a trigger's first firing waits only on its "delay", not on its condition holding then: so the clock is its own
        # trigger, and the turning fires the moment its condition holds after it, then every TURN_EVERY while it holds)
        tr.append({"id": "stir_" + sq, "when": {"fired": "part2"}, "delay": TURN_FROM[sq], "do": []})
        tr.append({"id": "bands_" + sq, "when": {"fired": "part2"}, "delay": WAVE_AT[sq], "do": []})
        for n, cond in ((1, VER.V_CALM), (2, VER.V_SULLEN)):
            tr.append({"id": "turn_%s_%d" % (sq, n), "when": {"all": [{"fired": "stir_" + sq}, {"not": {"fired": won}}, LIVE, cond, agit_here, no_priest,
                                                                      {"count": {"tag": sq + "_crowd", "at_least": n}}]},
                       "every": TURN_EVERY, "do": [
                {"convert": {"area": sq, "from": "town", "kind": "labourer", "count": n, "to": "assembly", "warn": 3, "as": "mob"}},
                {"counter": {"name": "turned", "add": n}}, {"ping": {"area": sq}}]})
        # a band from the Grève for each square not yet won
        tr.append({"id": "band_" + sq, "when": {"all": [{"fired": "bands_" + sq}, {"not": {"fired": won}}, LIVE]},
                   "every": 120, "times": 3, "do": [
            {"spawn": {"team": "assembly", "kind": "musketeer", "as": "square_agitator", "count": 2, "at": "greve_west", "tag": "band_" + sq, "tags": ["bands"]}},
            {"spawn": {"team": "assembly", "kind": "pikeman", "as": "pikeman", "count": 1, "at": "greve_west", "tag": "band_" + sq, "tags": ["bands"]}},
            {"order": {"tag": "band_" + sq, "do": "attack", "to": sq, "idle": True}}, {"ping": {"area": sq}}]})
    tr.append({"id": "turn_line", "when": {"any": [{"fired": "turn_%s_%d" % (sq, n)} for sq in SQUARES for n in (1, 2)]},
               "do": [{"say": ["n_turn", "t_turn"]}]})
    tr.append({"id": "band_line", "when": {"any": [{"fired": "band_" + sq} for sq in SQUARES]}, "do": [{"say": ["n_band"]}]})
    # the turned (the mob) are no longer kept out of the fight: they go for the priest
    tr.append({"id": "mob_go", "when": {"all": [{"fired": "turn_line"}, LIVE]}, "delay": 3.5, "every": 3, "do": [
        {"spare": {"tag": "mob", "on": False}},
        {"order": {"tag": "mob", "do": "hunt", "prey": "tomasz", "within": 16, "idle": True}}]})
    tr.append({"id": "turned_half", "when": {"all": [{"counter": {"name": "turned", "at_least": LOST_AT // 2}}, CROWN, LIVE]},
               "do": [{"say": ["f_half"]}]})
    tr.append({"id": "crowds_lost", "when": {"all": [{"counter": {"name": "turned", "at_least": LOST_AT}}, {"not": {"fired": "part3"}}, LIVE]}, "do": [
        {"say": ["n_lost"]}, {"objective": {"id": "pulpits", "set": "failed"}}, {"objective": {"id": "a_hold", "set": "done"}}]})
    return tr


M = {
    "id": MID,
    "branch_of": "a06_barricades",
    "title": "The Paris Pulpits",
    "summary": "Paris, July 2769. The Church's catechisms reached the poor quarters before the army did. One barricade, three squares to win back, and Varenne in the Hôtel de Ville.",
    "map": "campaign:paris_pulpits",
    "voice": "a06b",
    "music": "mission_a06",
    "light": "dawn",
    "expansion_spots": False,
    "manual_end": True,
    "difficulty": {"easy": {"spawns": 0.7, "clocks": 1.25}, "hard": {"spawns": 1.3, "clocks": 0.75}},
    "modes": ["solo", "coop", "versus"],
    "factions": {"free_assembly": {"name": "The Free Assembly", "stand_in": "crown", "campaign_only": True}},
    "sides": [
        {"id": "crown", "name": "The Crown", "about": "Field Marshal Fairleigh's army, Colonel Ruggieri's guns and the King's chaplain, Father Tomasz."},
        {"id": "assembly", "name": "The Free Assembly", "about": "Varenne's Paris: one barricade, the agitators in the squares, the hall. Green and black."},
    ],
    "teams": [
        {"id": "army", "side": "crown", "faction": "crown", "colour": 4, "start": "none", "camera": "camp_yard",
         "gold": 450, "powder": 300,
         "control": {"solo": "p1", "coop": "p1", "versus": "p1"}},
        {"id": "guns", "side": "crown", "faction": "crown", "colour": 0, "start": "none", "camera": "camp_yard",
         "control": {"solo": "script", "coop": "p2", "versus": "script"}},
        {"id": "town", "side": "crown", "faction": "crown", "colour": 3, "start": "none", "camera": "parvis",
         "control": {"solo": "script", "coop": "script", "versus": "script"}},
        {"id": "assembly", "side": "assembly", "faction": "free_assembly", "colour": 2, "start": "none", "camera": "greve", "gold": 0,
         "roster": {"deny": ["town_hall", "cottage", "farm", "foundry", "horse_breeder", "armoury", "church", "powder_mill",
                             "barracks", "wall", "gate", "musketeer", "labourer", "cuirassier", "cannon", "missionary"]},
         "control": {"solo": "script", "coop": "script", "versus": "p2"}},
    ],
    "areas": area_list(),
    "counters": {"won": {"start": 0, "of": 3}, "turned": {"start": 0, "of": LOST_AT}},
    "units": [
        {"team": "army", "kind": "dismounted", "as": "fairleigh", "count": 1, "at": "camp_yard", "tag": "fairleigh"},
        {"team": "army", "kind": "missionary", "as": "tomasz", "count": 1, "at": "camp_yard", "tag": "tomasz"},
        {"team": "army", "kind": "musketeer", "count": 16, "at": "camp_yard", "tag": "army_men"},
        {"team": "army", "kind": "cuirassier", "count": 4, "at": "camp_yard", "tag": "riders"},
        {"team": "army", "kind": "powder_wagon", "count": 1, "at": "camp_yard", "tag": "wagon"},
    ] + [u for m in ("solo", "versus", "coop") for u in (
        {"team": GUN_TEAM[m], "kind": "dismounted", "as": "ruggieri", "count": 1, "at": "camp_yard", "tag": "ruggieri", "modes": [m]},
        {"team": GUN_TEAM[m], "kind": "cannon", "count": 2, "at": "camp_yard", "tag": "cannons", "tags": ["guns_all"], "modes": [m]},
        {"team": GUN_TEAM[m], "kind": "mortar", "count": 1, "at": "camp_yard", "tag": "mortars", "tags": ["guns_all"], "modes": [m]})
    ] + [
        # p01 `families` save: the Hollins boys, Tomasz's own guard in this branch
        {"team": "army", "kind": "musketeer", "as": "volunteer", "count": 1, "at": "camp_yard", "tag": "volunteers", "name": nm, "if": SAVED, "fixed": True}
        for nm in NAMES
    ] + VER.watch_units("camp_yard") + [
        {"team": "army", "kind": "horse", "count": 3, "at": [118, 23], "tag": "spare_horses", "fixed": True},
        # the barricade
        {"team": "assembly", "kind": "musketeer", "as": "militia", "count": 4, "at": BAR + "_behind", "tag": BAR + "_men", "order": "hold"},
        {"team": "assembly", "kind": "pikeman", "as": "pikeman", "count": 2, "at": BAR + "_behind", "tag": BAR + "_men", "order": "hold"},
        {"team": "assembly", "kind": "musketeer", "as": "lyon_man", "count": 2, "at": BAR + "_behind", "tag": BAR + "_men",
         "tags": ["lyon_men"], "order": "hold", "if": RISEN},
        # the bridges' men on the way to the parvis and the Place Maubert
        {"team": "assembly", "kind": "musketeer", "as": "militia", "count": 3, "at": "pont_nd_north", "tag": "bridge_nd_men", "order": "hold"},
        {"team": "assembly", "kind": "pikeman", "as": "pikeman", "count": 1, "at": "pont_nd_north", "tag": "bridge_nd_men", "order": "hold"},
        {"team": "assembly", "kind": "musketeer", "as": "militia", "count": 3, "at": "petit_pont_south", "tag": "petit_men", "order": "hold"},
        # the hall: Varenne, his guard, the hall's men (three of them may walk out: `walkout`)
        {"team": "assembly", "kind": "dismounted", "as": "varenne_hall", "count": 1, "at": "greve", "tag": "varenne", "order": "hold", "fixed": True},
        {"team": "assembly", "kind": "musketeer", "as": "militia", "count": 3, "at": "greve", "tag": "guard", "tags": ["hall_men"], "order": "hold"},
        {"team": "assembly", "kind": "musketeer", "as": "militia", "count": 2, "at": "greve", "tag": "hall_men", "order": "hold"},
        {"team": "assembly", "kind": "musketeer", "as": "militia", "count": 3, "at": "greve", "tag": "hall_men", "tags": ["walkout"], "order": "hold"},
        {"team": "assembly", "kind": "pikeman", "as": "pikeman", "count": 3, "at": "greve", "tag": "hall_men", "order": "hold"},
    ] + square_units(),
    "buildings": [
        {"team": "army", "kind": "barracks", "at": [109, 13], "tag": "barracks"},
        {"team": "army", "kind": "foundry", "at": [115, 13], "tag": "foundry"},
        {"team": "army", "kind": "horse_breeder", "at": [120, 18], "tag": "breeder"},
        {"team": "army", "kind": "powder_mill", "at": [109, 45], "tag": "mill"},
    ] + [{"team": "army", "kind": "cottage", "at": c, "tag": "tents"} for c in
         ([113, 41], [117, 41], [121, 41], [113, 45], [117, 45], [121, 45], [121, 37])]
    + [{"team": "assembly", "kind": "wall", "at": c, "tag": BAR + "_wall", "tags": ["barricades"], "name": "Barricade"} for c in make_paris_map.barricade_cells(BAR)]
    + [{"team": "town", "kind": "church", "at": CITY.lots["notre_dame"]["at"], "tag": "notre_dame", "name": "Notre-Dame"},
       {"team": "assembly", "kind": "town_hall", "at": CITY.lots["hall"]["at"], "tag": "hall", "name": "The Hôtel de Ville"}]
    + [{"team": "assembly", "kind": "gate" if c == RING_GATE else "wall", "at": c, "tag": "ring", "name": "The hall's palisade"} for c in RING],
    "objectives": [
        {"id": "barricade", "side": "crown", "primary": True, "kind": "manual",
         "text": "Take the barricade across the faubourg. Break it with the guns: the Mortar lobs over, the cannon's canister sweeps the street."},
        {"id": "fairleigh", "side": "crown", "primary": True, "kind": "protect", "tag": "fairleigh", "text": "Field Marshal Fairleigh must live."},
        {"id": "tomasz", "side": "crown", "primary": True, "kind": "protect", "tag": "tomasz", "text": "Father Tomasz must live."},
        {"id": "patience", "side": "crown", "primary": False, "kind": "countdown", "clock": "patience", "fail": True,
         "text": "The King's patience: {clock:patience} to break into Paris (the barricade)."},
        {"id": "pulpits", "side": "crown", "primary": True, "kind": "manual", "hidden": True,
         "text": "Win back the squares: {won} of 3. Clear the agitators, then Father Tomasz stands on the square 30 seconds and speaks."},
        {"id": "turned", "side": "crown", "primary": False, "kind": "manual", "hidden": True,
         "text": "People turned by the agitators: {turned} of 12. Keep Father Tomasz on the squares and the agitators off them."},
        {"id": "varenne", "side": "crown", "primary": True, "kind": "capture", "tag": "varenne", "hidden": True,
         "text": "Take Varenne ALIVE: open the hall's palisade, wear him down, then a man of yours beside him. Don't let him reach the boats."},
        {"id": "a_hold", "side": "assembly", "primary": True, "kind": "manual",
         "text": "Hold Paris: turn twelve of the people in the squares, bring down the Field Marshal or the priest, or get Varenne out by the river."},
    ],
    "triggers": [
        # ================================================================ THE START
        {"id": "setup", "when": {"time": 0.5}, "do": [
            {"spare": {"tag": "crowds", "on": True}}, {"spare": {"tag": "notre_dame", "on": True}},
            {"spare": {"tag": "ring", "on": True}}, {"spare": {"tag": "hall", "on": True}},
            {"spare": {"tag": "hall_men", "on": True}}, {"spare": {"tag": "varenne", "on": True}}]},
        {"id": "intro", "when": {"all": [{"time": 1.5}, CROWN]}, "do": [
            {"say": ["f_1", "r_1", "t_1"]}, {"ping": {"area": BAR}}]},
        # the Hollins boys offer to keep with the priest (the player's own men: the player places them)
        {"id": "intro_saved", "when": {"all": [{"fired": "intro"}, SAVED]}, "delay": 20, "do": [
            {"say": ["v_saved", "t_saved"]}]},
        {"id": "tip_foundry", "when": {"all": [{"fired": "intro"}, CROWN]}, "delay": 40, "do": [{"say": ["tip_foundry"]}]},
        {"id": "tip_powder", "when": {"all": [{"fired": "intro"}, CROWN]}, "delay": 90, "do": [{"say": ["tip_powder"]}]},
        {"id": "intro_a", "when": {"all": [{"time": 1.5}, ASSEMBLY]}, "do": [{"say": ["a_1", "a_tip"]}]},
        {"id": "pay", "when": {"all": [{"time": 60}, LIVE]}, "every": 60, "do": [{"give": {"team": "army", "gold": 100, "powder": 40}}]},
        # ================================================================ PART 1: THE GATE
        {"id": "patience_clock", "when": {"time": 1}, "do": [{"clock": {"name": "patience", "secs": PATIENCE}}]},
        {"id": "patience_half", "when": {"all": [{"clock_left": {"name": "patience", "below": 180}}, {"not": {"fired": "part2"}}, CROWN]}, "do": [{"say": ["k_patience"]}]},
        {"id": "patience_out", "when": {"all": [{"clock_out": "patience"}, {"not": {"fired": "part2"}}, LIVE]}, "do": [
            {"say": ["n_patience"]}, {"objective": {"id": "barricade", "set": "failed"}}, {"objective": {"id": "a_hold", "set": "done"}}]},
        {"id": "sortie", "when": {"all": [{"time": 240}, {"not": {"dead": BAR + "_men"}}, {"not": {"fired": "part2"}}, LIVE]}, "every": 180, "do": [
            {"spawn": {"team": "assembly", "kind": "musketeer", "as": "militia", "count": 3, "at": BAR + "_front", "tag": "sortie"}},
            {"spawn": {"team": "assembly", "kind": "pikeman", "as": "pikeman", "count": 2, "at": BAR + "_front", "tag": "sortie"}},
            {"order": {"tag": "sortie", "do": "attack", "to": "camp_yard", "idle": True}}, {"ping": {"area": BAR + "_front"}}]},
        {"id": "sortie_line", "when": {"all": [{"fired": "sortie"}, CROWN]}, "do": [{"say": ["r_sortie"]}]},
        {"id": "breach_" + BAR, "when": {"all": [{"count": {"tag": BAR + "_wall", "below": len(make_paris_map.barricade_cells(BAR)), "buildings": True}}, LIVE]}, "do": [
            {"spawn": {"team": "assembly", "kind": "pikeman", "as": "pikeman", "count": 3, "at": "bar_3_front", "tag": "rush_" + BAR, "tags": ["rush"]}},
            {"spawn": {"team": "assembly", "kind": "musketeer", "as": "militia", "count": 1, "at": "bar_3_front", "tag": "rush_" + BAR, "tags": ["rush"]}},
            {"order": {"tag": "rush_" + BAR, "do": "attack", "to": "faubourg"}}]},
        {"id": "first_rush", "when": {"fired": "breach_" + BAR}, "delay": 1, "do": [
            {"say": ["r_rush", "tip_canister"]}, {"point": {"ui": "card", "icon": "ab_canister"}}]},
        {"id": "rush_point_off", "when": {"fired": "first_rush"}, "delay": 30, "do": [{"point": {}}]},
        {"id": "taken_" + BAR, "when": {"dead": BAR + "_men"}, "do": [{"say": ["f_bar"]}]},
        {"id": "part2", "when": {"all": [{"fired": "taken_" + BAR}, LIVE]}, "delay": 6, "do": [
            {"objective": {"id": "barricade", "set": "done"}}, {"clock": {"name": "patience", "stop": True}},
            {"objective": {"id": "patience", "set": "hidden"}},
            {"say": ["f_2", "t_2", "f_2b"]},
            {"objective": {"id": "pulpits", "set": "active"}}, {"objective": {"id": "turned", "set": "active"}},
            {"reveal": {"area": "royale", "side": "crown", "secs": 60}}, {"reveal": {"area": "parvis", "side": "crown", "secs": 60}},
            {"reveal": {"area": "maubert", "side": "crown", "secs": 60}},
            {"ping": {"area": "royale"}}, {"ping": {"area": "parvis"}}, {"ping": {"area": "maubert"}},
            {"build": {"team": "army", "kind": "powder_mill", "at": [70, 25], "tag": "magazine", "name": "The Bastille's magazine"}},
            {"light": {"to": "day", "secs": 60}}]},
        {"id": "magazine_line", "when": {"all": [{"fired": "part2"}, CROWN]}, "delay": 20, "do": [{"say": ["f_magazine"]}, {"ping": {"tag": "magazine"}}]},
        {"id": "objs_after_bar", "when": {"fired": "part2"}, "delay": 10, "do": [{"objective": {"id": "barricade", "set": "hidden"}}]},
        # ================================================================ PART 2: THE PULPITS
        {"id": "lyon_sullen", "when": {"all": [{"fired": "part2"}, VER.V_SULLEN, CROWN]}, "delay": 12, "do": [{"say": ["n_lyon", "t_lyon"]}]},
        {"id": "pulpits_done", "when": {"all": [{"fired": "part2"}, {"counter": {"name": "won", "at_least": 3}}, LIVE]}, "do": [
            {"objective": {"id": "pulpits", "set": "done"}}, {"objective": {"id": "turned", "set": "done"}}, {"say": ["f_pulpits"]}]},
        {"id": "part3", "when": {"all": [{"fired": "pulpits_done"}, LIVE]}, "delay": 6, "do": [
            {"objective": {"id": "pulpits", "set": "hidden"}}, {"objective": {"id": "turned", "set": "hidden"}},
            {"tally": {"flag": "crowds", "counter": "turned", "bands": [[0, "all"], [3, "most"], [7, "some"]]}},
            {"say": ["f_3", "r_3", "tip_3"]},
            {"spare": {"tag": "ring", "on": False}}, {"spare": {"tag": "hall_men", "on": False}}, {"spare": {"tag": "varenne", "on": False}},
            {"objective": {"id": "varenne", "set": "active"}},
            {"reveal": {"area": "ring", "side": "crown", "secs": 60}}, {"ping": {"area": "greve"}}, {"ping": {"area": "port"}},
            {"light": {"to": "dusk", "secs": 90}}]},
        # few turned: three of the hall's men had read the catechism too, and walk out
        {"id": "walkout", "when": {"all": [{"fired": "part3"}, {"counter": {"name": "turned", "below": WALKOUT_MAX + 1}}]}, "delay": 4, "do": [
            {"remove": {"tag": "walkout"}}, {"say": ["n_walkout", "t_walkout"]}]},
        {"id": "no_walkout", "when": {"all": [{"fired": "part3"}, {"counter": {"name": "turned", "at_least": WALKOUT_MAX + 1}}, CROWN]}, "delay": 4,
         "do": [{"say": ["t_no_walkout"]}]},
        # ================================================================ PART 3: THE HALL (a06's)
        {"id": "breached", "when": {"all": [{"fired": "part3"}, {"any": [
            {"count": {"tag": "ring", "below": len(RING), "buildings": True}},
            {"count": {"side": "crown", "area": "hall_square", "at_least": 1}}]}]}, "do": [{"say": ["f_breach"]}]},
        {"id": "stormed", "when": {"all": [{"fired": "part3"}, {"count": {"side": "crown", "area": "hall_square", "at_least": 1}}]}, "do": []},
    ] + [
        {"id": "flight_" + d, "when": {"all": [{"fired": "stormed"}, {"difficulty": d}, NO_ASSEMBLY, {"not": {"captured": "varenne"}}, LIVE]},
         "delay": s, "do": [
            {"order": {"tag": "varenne", "do": "move", "to": "port"}},
            {"order": {"tag": "guard", "do": "follow", "leader": "varenne", "within": 2}},
            {"say": ["n_flight", "f_flight"]}, {"ping": {"area": "port"}}, {"reveal": {"area": "port", "side": "crown", "secs": 40}}]}
        for d, s in FLIGHT_DELAY.items()
    ] + [
        {"id": "escaped_" + d, "when": {"all": [{"fired": "part3"}, {"difficulty": d}, {"not": {"captured": "varenne"}}, LIVE,
                                                 {"stay": {"tag": "varenne", "area": "port", "secs": s}}]}, "do": [
            {"say": ["n_escaped"]}, {"objective": {"id": "varenne", "set": "failed"}}, {"objective": {"id": "a_hold", "set": "done"}},
            {"flag": {"varenne": "escaped"}}]}
        for d, s in BOAT_SECS.items()
    ] + [
        {"id": "at_quay", "when": {"all": [{"fired": "part3"}, {"count": {"tag": "varenne", "area": "port", "at_least": 1}}, {"not": {"captured": "varenne"}}, CROWN]},
         "do": [{"say": ["n_quay"]}]},
        {"id": "taken", "when": {"captured": "varenne"}, "do": [
            {"say": ["va_taken", "f_taken"]}, {"light": {"to": "night", "secs": 30}}]},
        # THE CHOICE: a06's own (same id, flag, options and default: later missions read it under a06's id)
        {"id": "verdict", "when": {"fired": "taken"}, "delay": 8, "do": [
            {"say": ["t_mercy", "f_order"]},
            {"choice": {"id": "varenne", "side": "crown", "title": "VARENNE", "line": "f_order", "default": "spared", "time": 120,
                        "options": [
                            {"id": "spared", "label": "SPARE HIM: EXILE", "about": "Father Tomasz asks for his life, and the chance that he changes. A ship, and never French ground again.",
                             "do": [{"say": ["f_spared", "va_spared", "t_spared"]}]},
                            {"id": "executed", "label": "EXECUTE HIM", "about": "The King's law for the man who burned Virginia and raised Paris: he will never lead his people into the fire again. At dawn, on the Grève.",
                             "do": [{"say": ["f_exec", "va_exec", "t_exec"]}]}]}}]},
        {"id": "verdict_given", "when": {"all": [{"fired": "verdict"}, {"any": [{"flag": {"varenne": "spared"}}, {"flag": {"varenne": "executed"}}]}]},
         "delay": 1, "do": [{"flag": {"paris": "stood"}}]},
        {"id": "won", "when": {"fired": "verdict_given"}, "delay": 7, "do": [{"say": ["f_won"]}, {"light": {"to": "dawn", "secs": 15}}]},
        {"id": "the_end", "when": {"fired": "won"}, "delay": 5, "do": [{"win": "crown"}]},
        # ================================================================ THE DEFEATS
        {"id": "marshal_down", "when": {"all": [{"dead": "fairleigh"}, LIVE]}, "do": [{"objective": {"id": "a_hold", "set": "done"}}]},
        {"id": "priest_down", "when": {"all": [{"dead": "tomasz"}, LIVE]}, "do": [{"objective": {"id": "a_hold", "set": "done"}}]},
        {"id": "fairleigh_hurt", "when": {"all": [{"hurt": "fairleigh"}, CROWN]}, "every": 60, "times": 2, "do": [{"say": ["r_marshal"]}]},
        {"id": "tomasz_hurt", "when": {"all": [{"hurt": "tomasz"}, CROWN]}, "every": 60, "times": 2, "do": [{"say": ["f_priest"]}]},
    ] + square_triggers(),
    "speakers": {
        "king": {"name": "The King", "side": "crown", "portrait": "res://campaign/hub/rome_king_face.png"},
        "fairleigh": {"name": "Field Marshal Fairleigh", "side": "crown"},
        "tomasz": {"name": "Father Tomasz", "side": "crown"},
        "ruggieri": {"name": "Colonel Ruggieri", "side": "crown"},
        "volunteer": {"name": "Will Hollins", "side": "crown"},
        "varenne": {"name": "Etienne Varenne", "side": "assembly"},
        "narrator": {"name": "Paris", "side": "crown"},
        "assembly": {"name": "The Free Assembly", "side": "assembly"},
    },
    "lines": {
        # the opening: the King in Rome, then Fairleigh
        "k_open1": {"who": "king", "text": "Paris rose in the summer of 2769. But the Church's little books had got there first."},
        "k_open2": {"who": "king", "text": "We printed the catechism on the Assembly's own type, in Lyon. Fairleigh will tell you what that did."},
        "f_open1": {"who": "fairleigh", "text": "They had one barricade across the faubourg. One. The rest of the street had gone home to read."},
        "f_open_books": {"who": "fairleigh", "text": "In the poor quarters the people had the catechism in their pockets. The Assembly's men went from square to square to take them back."},
        "f_open_saved": {"who": "fairleigh", "text": "The Hollins boys came over with the Virginia volunteers. They had asked to."},
        "f_open2": {"who": "fairleigh", "text": "Ruggieri had his guns and a new mortar. This time I needed the priest more than the guns."},
        "k_open_a": {"who": "king", "text": "The Assembly saw its city slipping. Here is how it meant to hold on."},
        # part 1
        "f_1": {"who": "fairleigh", "to": "crown", "text": "One barricade between us and the Bastille. Break it with the guns, then we go to the squares."},
        "r_1": {"who": "ruggieri", "to": "crown", "text": "The mortar throws over the barricade, Marshal. Set it up five to eleven tiles off, out of their muskets' reach."},
        "t_1": {"who": "tomasz", "to": "crown", "text": "Keep the guns off the squares, Marshal. The people there have done nothing."},
        "v_saved": {"who": "volunteer", "to": "crown", "text": "Father, the Hollins boys will keep by you. All six of us. Wherever you go."},
        "t_saved": {"who": "tomasz", "to": "crown", "text": "Then stay close, Will. And don't fire on anyone with a book in his hand."},
        "f_bar": {"who": "fairleigh", "to": "crown", "text": "The barricade is ours. The Bastille is open."},
        # part 2
        "f_2": {"who": "fairleigh", "to": "crown", "text": "Now the squares. The Place Royale, the parvis, the Place Maubert. The Assembly's agitators are working the crowds."},
        "t_2": {"who": "tomasz", "to": "crown", "text": "Clear the agitators off a square and I will speak to the people there. Give me half a minute on each."},
        "f_2b": {"who": "fairleigh", "to": "crown", "text": "While an agitator stands on a square and the Father is not there, they turn people. Twelve turned and we have lost the city."},
        "n_lyon": {"who": "narrator", "to": "crown", "text": "Lyon men are among the agitators: weavers who walked from the Croix-Rousse."},
        "t_lyon": {"who": "tomasz", "to": "crown", "text": "I know some of those faces. They had the catechism too, once."},
        "n_turn": {"who": "narrator", "to": "crown", "text": "On a square with no priest, the agitators shout louder. People drop their books and pick up stones."},
        "t_turn": {"who": "tomasz", "to": "crown", "text": "They are turning them! Get me to that square, Marshal!"},
        "n_band": {"who": "narrator", "to": "crown", "text": "A band of the Assembly's men comes from the Grève to the squares."},
        "f_half": {"who": "fairleigh", "to": "crown", "text": "Six people turned already. We cannot lose many more."},
        "t_won_royale": {"who": "tomasz", "to": "crown", "text": "The Place Royale listened. They are going home."},
        "t_won_parvis": {"who": "tomasz", "to": "crown", "text": "The parvis is quiet. They are opening the cathedral doors."},
        "t_won_maubert": {"who": "tomasz", "to": "crown", "text": "The Place Maubert is with us. Some of them are crying."},
        "f_won_sq": {"who": "fairleigh", "to": "crown", "text": "One more square won without a shot at the people. Good."},
        "f_pulpits": {"who": "fairleigh", "to": "crown", "text": "All three squares. The city is with us. Now Varenne."},
        # part 3
        "f_3": {"who": "fairleigh", "to": "crown", "text": "Now the Hôtel de Ville. Varenne is in there. I want him alive: the King will judge him, not a musket ball."},
        "r_3": {"who": "ruggieri", "to": "crown", "text": "They have palisaded the whole square. The guns will open it."},
        "tip_3": {"who": "fairleigh", "to": "crown", "text": "Take him alive: wear him down, then a man of ours beside him. If he reaches the river, he is gone."},
        "n_walkout": {"who": "narrator", "to": "crown", "text": "Three of the hall's men lay their muskets on the cobbles and walk out through the gate."},
        "t_walkout": {"who": "tomasz", "to": "crown", "text": "One of them had a catechism in his coat. Let them go home, Marshal."},
        "t_no_walkout": {"who": "tomasz", "to": "crown", "text": "Too many were turned in the squares. The hall's men will fight to the end."},
        # the defeats
        "n_lost": {"who": "narrator", "text": "The squares belong to the Assembly now. The crowds build barricades again, and the army cannot shoot them all."},
        # the Assembly (versus)
        "a_1": {"who": "assembly", "to": "assembly", "text": "Hold the barricade. Turn the people in the squares before the priest gets there. Twelve turned wins Paris, or the Field Marshal or the priest down, or Varenne out by the river."},
        "a_tip": {"who": "assembly", "to": "assembly", "text": "Your agitators turn people while they stand on a square with no priest. Kill the priest's guard first."},
        # the ending (the Crown's)
        "f_end1": {"who": "fairleigh", "text": "Paris was quiet by the feast of the Assumption. Fewer windows were broken than I had feared."},
        "f_end_all": {"who": "fairleigh", "text": "The squares stayed with us. Nobody fired on a crowd that summer."},
        "f_end_some": {"who": "fairleigh", "text": "Some of the people in the squares went with the Assembly. We buried a few of them."},
        "t_end_pulpits": {"who": "tomasz", "text": "I said Mass on the parvis the next Sunday. The square was full, and many had the little book."},
        "k_end_books": {"who": "king", "text": "The Assembly printed pamphlets. We printed the catechism. In the end the people chose which to keep."},
        "f_end_spared": {"who": "fairleigh", "text": "Varenne sailed from Le Havre in September. I did not go to see him off."},
        "f_end_exec": {"who": "fairleigh", "text": "Varenne died on the Grève at dawn. The crowd was very quiet."},
        "f_end_saved": {"who": "fairleigh", "text": "The Hollins boys went home to Virginia that winter. All six of them."},
        "k_end_spared": {"who": "king", "text": "I have never regretted that order. Tomasz asked for a life, and he was right to ask."},
        "k_end_exec": {"who": "king", "text": "It was the law. I have read that order more often than I care to say."},
        "k_end2": {"who": "king", "text": "That was the end of the Assembly's cities. The next fires were not theirs."},
        "k_end_a1": {"who": "king", "text": "That is not how it went. The squares did not turn."},
        "k_end_a2": {"who": "king", "text": "But if they had, the little books would have burned with the rest."},
        # shared with a06 (the same words; their translations are a06's)
        "tip_foundry": {"who": "ruggieri", "to": "crown", "text": "The Foundry casts more guns and mortars, each with a horse from the Breeder. The treasury pays us every minute."},
        "tip_powder": {"who": "ruggieri", "to": "crown", "text": "Ten shots a musket, Marshal, then the bayonet. Keep the powder wagon close behind the line: it fills them again."},
        "r_sortie": {"who": "ruggieri", "to": "crown", "text": "They are coming out over the barricade at our camp! While it stands they will keep coming."},
        "k_patience": {"who": "king", "to": "crown", "text": "I gave Fairleigh a month. He knew I would not give him two."},
        "n_patience": {"who": "narrator", "text": "The King's courier rides into the camp. The marshal is recalled; Paris holds behind its barricades."},
        "r_rush": {"who": "ruggieri", "to": "crown", "text": "They are coming out over the barricade! Canister, load canister!"},
        "tip_canister": {"who": "ruggieri", "to": "crown", "text": "CANISTER on the gun's card: a cone of balls down the street. Keep the line in front of the guns."},
        "f_magazine": {"who": "fairleigh", "to": "crown", "text": "The Bastille's powder magazine is ours. The wagon and the muskets fill up there now, not back at the camp."},
        "f_breach": {"who": "fairleigh", "to": "crown", "text": "The palisade is open. Before we go in, men to the west gate: he will run."},
        "n_flight": {"who": "narrator", "to": "crown", "text": "Varenne is out by the west gate, running for the boats at the Port Saint-Nicolas."},
        "f_flight": {"who": "fairleigh", "to": "crown", "text": "Riders! After him!"},
        "n_quay": {"who": "narrator", "to": "crown", "text": "A boat is waiting at the quay. Its oarsmen are already at the oars."},
        "va_taken": {"who": "varenne", "text": "You will want me alive, Marshal. Kill me and I am a martyr, and your Church knows what martyrs are worth."},
        "f_taken": {"who": "fairleigh", "text": "I have taken the man who burned Virginia. That will do for today."},
        "t_mercy": {"who": "tomasz", "text": "Marshal. I ask for his life. Send him away, but let him live. I prayed for his men in Virginia; I pray for him now."},
        "f_order": {"who": "fairleigh", "text": "The King gave me the right to judge him here. The Father asks for mercy. The order is yours."},
        "f_spared": {"who": "fairleigh", "text": "Exile, then. A ship, and never French ground again."},
        "va_spared": {"who": "varenne", "text": "Exile. How very Christian of you, Marshal. Write to me when you regret it."},
        "t_spared": {"who": "tomasz", "text": "Thank God."},
        "f_exec": {"who": "fairleigh", "text": "The law, then. At dawn, on the Grève."},
        "va_exec": {"who": "varenne", "text": "At noon, then, when the square is full. Let Paris watch the Crown at work."},
        "t_exec": {"who": "tomasz", "text": "I will stay with him tonight, Marshal. Someone should."},
        "f_won": {"who": "fairleigh", "to": "crown", "text": "Paris was the King's again by morning. Someone rang the great bell of Notre-Dame, and I did not ask who."},
        "r_marshal": {"who": "ruggieri", "to": "crown", "text": "The Marshal is hit! Keep him behind the line!"},
        "f_priest": {"who": "fairleigh", "to": "crown", "text": "The Father is hurt! Men round the priest!"},
        "n_escaped": {"who": "narrator", "text": "A boat pushes off from the Port Saint-Nicolas. Varenne is gone down the river."},
    },
    "stills": {
        "rome": {"image": STILL % "p01_01", "caption": "Rome, the present. The King."},
        "books": {"image": STILL % "a06b_01", "caption": "Paris, July 2769. The catechisms in the poor quarters."},
        "barricade": {"image": STILL % "a06_01", "caption": "The one barricade of the faubourg."},
        "battery": {"image": STILL % "a06_02", "caption": "Colonel Ruggieri's guns."},
        "pulpit": {"image": STILL % "a06b_02", "caption": "Father Tomasz on the squares."},
        "walkout": {"image": STILL % "a06b_03", "caption": "The Hôtel de Ville."},
        "prisoner": {"image": STILL % "a06_05", "caption": "Varenne before the Field Marshal."},
    },
    "opening": {
        "crown": [
            {"still": "rome", "lines": ["k_open1", "k_open2"]},
            {"still": "books", "lines": ["f_open1", "f_open_books", {"id": "f_open_saved", "if": SAVED}, {"id": "f_open_left", "if": VER.V_ALONE}]},
            {"still": "battery", "lines": ["f_open2", {"id": "f_open_sullen", "if": VER.V_SULLEN}]},
        ],
        "assembly": [
            {"still": "rome", "lines": ["k_open1", "k_open_a"]},
            {"still": "barricade", "lines": ["a_1"]},
        ],
    },
    "ending": {
        "crown": [
            {"still": "pulpit", "lines": ["f_end1",
                                         {"id": "f_end_all", "if": {"flag": {"crowds": "all"}}},
                                         {"id": "f_end_some", "if": {"not": {"flag": {"crowds": "all"}}}},
                                         "t_end_pulpits"]},
            {"still": "prisoner", "lines": [{"id": "f_end_spared", "if": {"flag": {"varenne": "spared"}}},
                                           {"id": "f_end_exec", "if": {"flag": {"varenne": "executed"}}},
                                           {"id": "f_end_saved", "if": SAVED}]},
            {"still": "rome", "lines": ["k_end_books",
                                       {"id": "k_end_spared", "if": {"flag": {"varenne": "spared"}}},
                                       {"id": "k_end_exec", "if": {"flag": {"varenne": "executed"}}}, "k_end2"]},
        ],
        "assembly": [
            {"still": "walkout", "lines": ["k_end_a1"]},
            {"still": "rome", "lines": ["k_end_a2"]},
        ],
    },
    "briefing": {
        "crown": {"still": "pulpit", "text": [
            "Paris, July 2769. The Church's catechisms reached the poor quarters first. The Free Assembly holds one barricade, the squares and the Hôtel de Ville.",
            "Break the barricade with your guns. Then clear the agitators from three squares and bring Father Tomasz to speak on each. Then take Varenne alive.",
            "Field Marshal Fairleigh and Father Tomasz must live. Twelve people turned and the squares are lost."]},
        "assembly": {"still": "barricade", "text": [
            "Paris, July 2769. You are the Free Assembly. The priest's little books are in every pocket of the poor quarters.",
            "Turn twelve people in the squares, bring down the Field Marshal or the priest, or get Varenne out by the river."]},
    },
    "debrief": {
        "crown": {"still": "prisoner", "title": "Paris is the King's",
                  "text": "The barricade is down, the squares are won and Varenne is taken. People turned: {turned}.",
                  "text_if": [
                      {"if": {"flag": {"varenne": "spared"}}, "text": "Varenne is spared: exile, by your order."},
                      {"if": {"flag": {"varenne": "executed"}}, "text": "Varenne is executed, by your order."}]},
        "assembly": {"still": "walkout", "title": "Paris holds",
                     "text": "The Assembly's flags still fly over the Hôtel de Ville."},
    },
    "next": {"crown": "a07_council", "assembly": ""},
}

if __name__ == "__main__":
    out = os.path.join(ROOT, "campaign", "missions", MID + ".json")
    VER.apply(M)
    # THE ROSTER LADDER: the a06 slot's rung, C3 (the Foundry and the Mortar), the same as a06's; no hall or farms.
    import roster_ladder
    roster_ladder.apply(M, MID, story_deny={"army": ["town_hall", "farm"], "guns": ["town_hall", "farm"]})
    with open(out, "w") as f:
        json.dump(M, f, indent="\t", ensure_ascii=False)
    print("wrote", os.path.normpath(out), len(M["triggers"]), "triggers", len(M["lines"]), "lines;", len(RING), "ring pieces")
