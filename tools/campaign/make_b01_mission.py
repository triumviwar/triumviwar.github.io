#!/usr/bin/env python3
"""Writes campaign/missions/b01_specimen.json: the Naturalist's prologue, "Specimen One", PLAYED AS THE BROOD (the owner,
2026-11-17 22:00-22:04: "we can see the naturalist spying on the brood and we play the brood fighting, maybe brood vs
brood"; docs/campaign_act1_plan.md "OWNER ANSWERS"; what was built: docs/campaign_b01_build.md; the first, station-played
build of 0.38.45 is in git history).
  python3 tools/campaign/make_b01_mission.py
EVERY LINE IS A PLACEHOLDER for the owner to rewrite. After changing a text: add its Portuguese and Spanish to
tools/i18n/campaign/b01_specimen.txt and run python3 tools/i18n_build.py (tools/test_campaign_b01.gd checks every text
has both).

THE FIRST BROOD PLAY of the campaign. The player is THE TYRANT SIRE'S PACK (green): the Old Mother in her den in the
north-west, her Rootmaw and grubs, the Tyrant Sire and a few Raptors. A RIVAL PACK (red, the Brood computer) holds the
forest between them and the station, above her pen. THE STATION (yellow, with the fort's garrison purple) is a scripted
third side, to raid or to go round: its people tell their own story by the script while the player plays.
  THE TEACHING STRIP (the objectives, one after another; no creature speaks): ROOT the Sire in the Old Mother's father
    range; LAY AND HATCH Raptors (her eggs roll into his nest); THE SIRE'S ROAR at the forest's edge above the station
    (she answers); LINNEA: root him by her pen (he may nest there: `nest_free`) while she lays her clutch; break the pen's
    gate; take her home (she walks at his heels: the `heel` order) to the Old Mother's den. The win.
  THE STATION'S STORY, by the script, with the canon results (Lindqvist tells what he saw from the station): Valadares
    comes down the river, the tracks at the ford, the goats, the dusk call and THE TELES DEBATE (canon: KEEP IT QUIET),
    the lure set at the forest's edge (it pulls nobody), the break-in (Valadares fires the thatch: the station burns),
    Teles late along the causeway, THE RESEARCH (canon: SAVE IT: Lindqvist carries the eggs out, if the pack left them),
    the people to the jetty and the beach, counted, the canoes.
  THE PLAYER'S ONE CHOICE (Claude's pick): TAKE THE CLUTCH (the Sire carries it home: slower, he cannot bite) or LEAVE IT
    (canon: Lindqvist saves it from the fire: the a05 breeding stock).
"""
import json
import os

STILL = "res://campaign/stills/%s.jpg"
PIETER = {"not": {"dead": "pieter"}}

# ---------------------------------------------------------------- the lure jars (the station's script: Pieter sets them)


def jar(n, area):
    """Pieter at one of the three marks: a jar of the lure set there; then on to the next mark."""
    nxt = {"w": "jar_c", "c": "jar_e", "e": "yard"}[n]
    return {"id": "jar_" + n, "when": {"all": [{"fired": "eve"}, {"count": {"tag": "pieter", "area": area, "at_least": 1}}]}, "do": [
        {"counter": {"name": "jars", "add": 1}}, {"order": {"tag": "pieter", "do": "move", "to": nxt}}]}


M = {
    "id": "b01_specimen",
    "title": "Specimen One",
    "summary": "The Rio Negro, June 2767. One of your kind calls from a crate at the men's river station. Another pack holds the forest between you and her. Answer her, and take her home.",
    "map": "campaign:rio_negro_station",
    "voice": "b01",
    "light": "jungle_day",
    "floor": [0.7, 0.74, 0.68],
    "expansion_spots": False,
    "manual_end": True,
    # the campaign's DIFFICULTY (act1-engine0): EASY the canoes' / the city's countdown 25% longer and fewer of the
    # foe's units, HARD 10% shorter and more
    "difficulty": {"easy": {"clocks": 1.25, "spawns": 0.75}, "hard": {"clocks": 0.9, "spawns": 1.2}},
    "modes": ["solo", "versus"],
    "sides": [
        {"id": "sire", "name": "The Sire's Pack", "about": "The Tyrant Sire, the Old Mother and their pack, out of the deep forest."},
        {"id": "rival", "name": "The Rival Pack", "about": "Another pack, holding the forest above the station."},
        {"id": "station", "name": "The Station", "about": "The Academy's station on the Rio Negro, the Crown's fort at São Gabriel and the mission village."},
    ],
    "teams": [
        {"id": "sire", "side": "sire", "faction": "brood", "colour": 2, "start": "standard", "hall": [16, 14], "hall_tag": "old_mother",
         "camera": "den", "gold": 300, "control": {"solo": "p1", "versus": "p1"}},
        {"id": "rival", "side": "rival", "faction": "brood", "colour": 1, "start": "standard", "hall": [58, 18], "hall_tag": "rival_mother",
         "camera": "rival_den", "ai_foe": "sire",
         # (campaign-fixes-1121: the campaign's difficulty, chosen in the hub, scales the rival pack: its cap, and on HARD
         # it plays as the Normal computer)
         # (NORMAL as it was: the playtest and the sim found b01 a hard fight already, not an easy one)
         "supply_cap": {"easy": 28, "normal": 36, "hard": 50}, "ai_by_difficulty": {"hard": "normal"},
         "control": {"solo": "ai:easy:balanced", "versus": "p2"}},
        {"id": "station", "side": "station", "faction": "crown", "colour": 3, "start": "none", "camera": "yard", "powder": 400,
         "control": {"solo": "script", "versus": "script"}},
        {"id": "garrison", "side": "station", "faction": "crown", "colour": 4, "start": "none", "camera": "fort", "powder": 300,
         "control": {"solo": "script", "versus": "script"}},
        {"id": "pen", "side": "station", "faction": "brood", "colour": 3, "start": "none", "camera": "pen",
         "control": {"solo": "script", "versus": "script"}},
        {"id": "hunters", "side": "rival", "faction": "brood", "colour": 1, "start": "none", "camera": "rival_watch",
         "control": {"solo": "script", "versus": "script"}},
        {"id": "kin", "side": "sire", "faction": "brood", "colour": 2, "start": "none", "camera": "den",
         "control": {"solo": "script", "versus": "script"}},
    ],
    "areas": {
        # the packs' dens in the deep forest (north)
        "den": [6, 7, 22, 15], "sire_start": [24, 14, 6, 6], "rival_den": [47, 10, 26, 20], "rival_watch": [55, 40, 12, 6],
        "edge": [24, 39, 60, 11], "between": [38, 18, 6, 5],
        # the station
        "yard": [49, 53, 28, 15], "house": [51, 54, 5, 4], "spec": [62, 52, 6, 6], "garden": [50, 61, 6, 6],
        "pen": [66, 59, 4, 4], "pen_in": [67, 60, 2, 2], "nest": [70, 55, 5, 5], "nest_wide": [62, 50, 18, 16], "goats": [71, 62, 5, 5],
        "jetty": [57, 70, 11, 6],
        "village": [3, 54, 27, 21], "bonfires": [12, 63, 11, 8], "beach": [6, 71, 18, 5], "causeway_w": [30, 67, 16, 6],
        "causeway_e": [86, 67, 16, 6], "fort": [105, 56, 18, 15], "fort_steps": [107, 72, 12, 4],
        # the ground south of the den, down the back way (the Brood's first growth: owner 2026-11-22 "the game should say it")
        "south": [8, 36, 16, 14],
        "ford": [78, 43, 8, 7], "trail_c": [74, 20, 5, 6], "jar_w": [27, 42, 6, 5], "jar_c": [72, 41, 6, 5], "jar_e": [97, 42, 6, 5],
    },
    "counters": {"raptors": {"start": 0, "of": 6}, "eggs": {"start": 0, "of": 3}, "jars": {"start": 0, "of": 3},
                 "people": {"start": 0}, "saved": {"start": 0}, "heroes": {"start": 0}},
    "exits": [
        # the station's people into the canoes at the jetty and the village's boats at the beach, once the pen is broken
        {"area": "jetty", "team": "station", "except": ["lindqvist", "valadares"], "counter": "saved", "after": "broken"},
        {"area": "jetty", "tag": "lindqvist", "counter": "heroes", "after": "research_done"},
        {"area": "jetty", "tag": "valadares", "counter": "heroes", "after": "broken"},
        {"area": "beach", "tag": "folk", "counter": "saved", "after": "broken"},
        {"area": "beach", "tag": "joaquim", "counter": "saved", "after": "broken"},
        {"area": "jetty", "tag": "benedito", "after": "canoes"},
    ],
    "units": [
        # the Sire's pack (with the Old Mother's standard start: her, a Rootmaw and five grubs)
        {"team": "sire", "kind": "tyrannosaur", "count": 1, "at": "sire_start", "tag": "sire", "name": "The Tyrant Sire"},
        {"team": "sire", "kind": "raptor", "count": 2, "at": "sire_start", "tag": "pack"},
        # the rival pack's watchers at the forest's edge above the station (the computer takes them into its army)
        {"team": "rival", "kind": "raptor", "count": 4, "at": "rival_watch", "tag": "rival_watch"},
        {"team": "rival", "kind": "spitter", "count": 1, "at": "rival_watch", "tag": "rival_watch"},
        # the station
        {"team": "station", "kind": "musketeer", "as": "lindqvist", "count": 1, "at": [61, 58], "tag": "lindqvist"},
        {"team": "station", "kind": "labourer", "as": "pieter", "count": 1, "at": [63, 58], "tag": "pieter"},
        {"team": "station", "kind": "labourer", "count": 6, "at": [57, 59], "tag": "hands", "order": "hold"},
        {"team": "station", "kind": "musketeer", "count": 4, "at": [62, 63], "tag": "guards", "order": "hold"},
        {"team": "pen", "kind": "brood_mother", "as": "linnea", "count": 1, "at": "pen_in", "tag": "linnea"},
        # the garrison at the fort, the friar and the village, the trader at his canoes
        {"team": "garrison", "kind": "dismounted", "as": "teles", "count": 1, "at": [114, 63], "tag": "teles", "order": "hold"},
        {"team": "garrison", "kind": "musketeer", "count": 3, "at": [110, 62], "tag": "garrison_a", "order": "hold"},
        {"team": "garrison", "kind": "musketeer", "count": 7, "at": [117, 62], "tag": "garrison_b", "order": "hold"},
        {"team": "garrison", "kind": "missionary", "as": "joaquim", "count": 1, "at": [16, 61], "tag": "joaquim", "order": "hold"},
        {"team": "garrison", "kind": "labourer", "as": "villager", "count": 14, "at": "bonfires", "tag": "folk", "order": "hold"},
        {"team": "garrison", "kind": "labourer", "as": "benedito", "count": 1, "at": [62, 73], "tag": "benedito", "order": "hold"},
    ],
    "buildings": [
        {"team": "station", "kind": "town_hall", "at": [51, 54], "tag": "station_house"},
        {"team": "station", "kind": "cottage", "at": [64, 54], "tag": "specimen_house"},
        {"team": "station", "kind": "farm", "at": [50, 61], "tag": "garden"},
        {"team": "garrison", "kind": "barracks", "at": [110, 58], "tag": "fort_house"},
        # her pen: stakes and a gate round her crate (built: the station's work of the week before)
        *[{"team": "station", "kind": "wall", "at": [x, y], "tag": "pen"}
          for (x, y) in [(66, 59), (67, 59), (68, 59), (69, 59), (66, 60), (69, 60), (69, 61), (66, 62), (67, 62), (68, 62), (69, 62)]],
        {"team": "station", "kind": "gate", "at": [66, 61], "tag": "pen_gate"},
    ],
    "objectives": [
        {"id": "mother", "side": "sire", "primary": True, "kind": "protect", "tag": "old_mother", "text": "The Old Mother must live."},
        {"id": "sire", "side": "sire", "primary": True, "kind": "protect", "tag": "sire", "text": "The Tyrant Sire must live."},
        # the teaching strip, one after another
        {"id": "root", "side": "sire", "primary": True, "kind": "manual",
         "text": "ROOT: select the Tyrant Sire, press ROOT and set him down inside the ring round the Old Mother (her father range). Rooted, he is the nest her warrior eggs hatch in."},
        {"id": "lay", "side": "sire", "primary": True, "kind": "manual", "hidden": True,
         "text": "LAY AND HATCH: select the Old Mother and lay two Raptor eggs. They roll into the Sire's nest, he breathes on them and they hatch ({raptors} of 6 Raptors). More creatures need more supply: a grub turns into a MOUND TURTLE (BUILD)."},
        {"id": "roar", "side": "sire", "primary": True, "kind": "reach", "hidden": True, "area": "edge", "tag": "sire",
         "text": "THE SIRE'S ROAR: UPROOT the Sire and walk him to the forest's edge above the station. There he roars, and she answers."},
        {"id": "nest", "side": "sire", "primary": True, "kind": "manual", "hidden": True,
         "text": "LINNEA: root the Sire beside her pen (here he may nest far from the Old Mother). While he lies there she lays her clutch ({eggs} of 3). Rooted he cannot bite: keep the pack round him."},
        {"id": "gate", "side": "sire", "primary": True, "kind": "destroy", "hidden": True, "tag": "pen_gate",
         "text": "Break her pen's gate."},
        {"id": "home", "side": "sire", "primary": True, "kind": "manual", "hidden": True,
         "text": "Take her home: walk the Sire back to the Old Mother's den. Linnea follows at his heels."},
        {"id": "grow", "side": "sire", "primary": False, "kind": "manual", "hidden": True,
         "text": "GROW SOUTH: the den's swamp feeds only a few Rootmaws. Walk a grub down the back way south of the den and turn it into a MOUND TURTLE (BUILD) there: its swamp feeds more Rootmaws, and more food means more eggs."},
        {"id": "rival", "side": "sire", "primary": False, "kind": "destroy", "tag": "rival_mother",
         "text": "Drive the rival pack off: kill its Mother."},
        # versus: the rival pack's player
        {"id": "r_kill", "side": "rival", "primary": True, "kind": "manual", "text": "Kill the Tyrant Sire or the Old Mother before she is home."},
    ],
    "triggers": [
        # ================================================================ THE START
        {"id": "start", "when": {"time": 0}, "do": [
            {"cage": {"tag": "linnea", "on": True}}, {"spare": {"tag": "linnea", "on": True}},
            {"spare": {"tag": "lindqvist", "on": True}}, {"carry": {"tag": "lindqvist", "on": True, "pace": 1.0}},
            {"spare": {"tag": "pen", "on": True}}, {"spare": {"tag": "pen_gate", "on": True}},
            {"spare": {"tag": "specimen_house", "on": True}},
            {"spare": {"tag": "benedito", "on": True}}, {"cage": {"tag": "benedito", "on": True}},
            # (the station's hands and Pieter carry tools, not guns: they never fight)
            {"carry": {"tag": "hands", "on": True, "pace": 1.0}}, {"carry": {"tag": "pieter", "on": True, "pace": 1.0}},
            {"name": {"tag": "old_mother", "name": "The Old Mother"}}, {"name": {"tag": "rival_mother", "name": "The Rival Mother"}},
            {"counter": {"name": "people", "count": {"team": "station"}}}, {"counter": {"name": "people", "add": -1}},
            {"counter": {"name": "people", "count": {"tag": "folk"}, "plus": True}}, {"counter": {"name": "people", "add": 1}}]},
        {"id": "intro", "when": {"time": 1}, "do": [{"say": ["l_1", "l_2"]}, {"ping": {"area": "den"}}, {"sound": {"name": "campaign/sire_roar", "area": "den", "vol": -8}}]},
        {"id": "raptor_count", "when": {"time": 1}, "every": 2, "do": [
            {"counter": {"name": "raptors", "count": {"team": "sire", "kind": "raptor"}}}]},
        # ---- the teaching strip
        {"id": "rooted_1", "when": {"all": [{"rooted": {"tag": "sire"}}, {"not": {"fired": "roar_heard"}}]}, "do": [
            {"objective": {"id": "root", "set": "done"}}, {"objective": {"id": "lay", "set": "active"}}, {"ping": {"area": "den"}}]},
        # GROW SOUTH, shown with LAY AND HATCH: the first turtle on the ground south of the den
        {"id": "grow_show", "when": {"fired": "rooted_1"}, "delay": 20, "do": [
            {"objective": {"id": "grow", "set": "active"}}, {"ping": {"area": "south"}}, {"reveal": {"area": "south", "side": "sire", "secs": 15}}]},
        {"id": "grow_done", "when": {"all": [{"fired": "grow_show"},
                                             {"count": {"team": "sire", "kind": "mound_turtle", "area": "south", "at_least": 1}}]}, "do": [
            {"objective": {"id": "grow", "set": "done"}}]},
        {"id": "laid", "when": {"all": [{"fired": "rooted_1"}, {"any": [{"counter": {"name": "raptors", "at_least": 6}},
                                                                       {"all": [{"time": 600}, {"counter": {"name": "raptors", "at_least": 4}}]}]}]}, "do": [
            {"objective": {"id": "lay", "set": "done"}}, {"objective": {"id": "roar", "set": "active"}},
            {"ping": {"area": "edge"}}, {"reveal": {"area": "edge", "side": "sire", "secs": 20}}]},
        # THE SIRE'S ROAR, and she answers
        {"id": "roar_heard", "when": {"all": [{"fired": "laid"}, {"done": "roar"}]}, "do": [
            {"sound": {"name": "campaign/sire_roar", "area": "edge"}}, {"light": {"to": "jungle_dusk", "secs": 30}},
            {"nest_free": {"tag": "sire", "on": True}},
            {"say": ["n_call", "l_call"]}]},
        {"id": "she_answers", "when": {"fired": "roar_heard"}, "delay": 3, "do": [
            {"sound": {"name": "campaign/linnea_call", "area": "pen"}}, {"ping": {"area": "pen"}},
            {"reveal": {"area": "nest_wide", "side": "sire", "secs": 40}},
            {"objective": {"id": "nest", "set": "active"}}]},
        # THE RIVAL PACK HEARD HER TOO: its hunters come down to the pen, and after her when she is out (scripted, red)
        {"id": "hunters_0", "when": {"all": [{"fired": "laid"}, {"count": {"tag": "sire", "area": "den", "below": 1}}]}, "delay": 40, "do": [
            {"spawn": {"team": "hunters", "kind": "raptor", "count": 5, "at": "between", "tag": "den_raid", "order": {"do": "attack", "to": "den"}}},
            {"spawn": {"team": "hunters", "kind": "spitter", "count": 1, "at": "between", "tag": "den_raid", "order": {"do": "attack", "to": "den"}}},
            {"sound": {"name": "campaign/forest_answer", "area": "den"}}, {"ping": {"area": "den"}}]},
        {"id": "hunters_1", "when": {"fired": "roar_heard"}, "delay": 25, "do": [
            {"spawn": {"team": "hunters", "kind": "raptor", "count": 4, "at": "trail_c", "tag": "hunters", "order": {"do": "attack", "to": "nest_wide"}}},
            {"spawn": {"team": "hunters", "kind": "spitter", "count": 1, "at": "trail_c", "tag": "hunters", "order": {"do": "attack", "to": "nest_wide"}}},
            {"sound": {"name": "campaign/forest_answer", "area": "trail_c"}}, {"ping": {"area": "edge"}}]},
        {"id": "hunters_2", "when": {"fired": "broken"}, "delay": 4, "do": [
            {"spawn": {"team": "hunters", "kind": "raptor", "count": 8, "at": "jar_w", "tag": "hunters"}},
            {"spawn": {"team": "hunters", "kind": "spitter", "count": 2, "at": "jar_w", "tag": "hunters"}},
            {"sound": {"name": "campaign/forest_answer", "area": "jar_w"}}, {"ping": {"area": "jar_w"}}]},
        {"id": "hunt", "when": {"fired": "hunters_2"}, "every": 5, "do": [
            {"order": {"tag": "hunters", "do": "hunt", "prey": "sire", "within": 70}}]},
        # ================================================================ THE STATION'S AFTERNOON (Lindqvist's eyes)
        {"id": "call_1", "when": {"time": 70}, "do": [{"sound": {"name": "campaign/linnea_call", "area": "pen"}}, {"say": ["l_weigh"]}]},
        {"id": "valadares", "when": {"time": 140}, "do": [
            {"spawn": {"team": "station", "kind": "dismounted", "as": "valadares", "count": 1, "at": "jetty", "tag": "valadares"}},
            {"spawn": {"team": "station", "kind": "musketeer", "count": 2, "at": "jetty", "tag": "commission"}},
            {"spare": {"tag": "valadares", "on": True}}, {"carry": {"tag": "valadares", "on": True, "pace": 1.0}},
            {"counter": {"name": "people", "add": 2}},
            {"order": {"tag": "valadares", "do": "move", "to": "house"}}, {"order": {"tag": "commission", "do": "move", "to": "yard"}},
            {"say": ["n_canoe"]}]},
        {"id": "meet", "when": {"fired": "valadares"}, "delay": 18, "do": [{"say": ["v_1", "l_v1", "v_2"]}]},
        # the tracks: the pack seen at the forest's edge (or Pieter finds them anyway)
        {"id": "tracks", "when": {"all": [{"fired": "meet"}, {"any": [{"count": {"side": "sire", "area": "ford", "at_least": 1}},
                                                                    {"count": {"side": "sire", "area": "edge", "at_least": 1}}, {"time": 420}]}]}, "do": [
            {"say": ["v_tracks", "l_tracks"]}]},
        {"id": "tracks_p", "when": {"all": [{"fired": "tracks"}, PIETER]}, "do": [{"say": ["p_tracks2"]}]},
        # the goats: the pack at the station's goat pen
        {"id": "goats", "when": {"count": {"side": "sire", "area": "goats", "at_least": 1}}, "do": [
            {"say": ["v_goats", "l_kin"]}, {"order": {"tag": "guards", "do": "attack", "to": "goats"}}]},
        # ================================================================ DUSK: THE TELES DEBATE (canon: KEEP IT QUIET)
        {"id": "debate", "when": {"fired": "roar_heard"}, "delay": 12, "do": [
            {"say": ["v_tell", "l_quiet", "l_one_night"]}, {"flag": {"teles": "quiet"}}]},
        # the night and the lure: Pieter sets the jars at the forest's edge (it pulls nobody)
        {"id": "eve", "when": {"fired": "debate"}, "delay": 25, "do": [
            {"light": {"to": "jungle_night", "secs": 50}}, {"weather": "rain"},
            {"say": ["n_eve", "l_lure1", "l_lure2", "v_lure", "l_stallion"]},
            {"name": {"tag": "pieter", "name": "Pieter (the jars)"}},
            {"order": {"tag": "pieter", "do": "move", "to": "jar_w"}}]},
        jar("w", "jar_w"), jar("c", "jar_c"), jar("e", "jar_e"),
        {"id": "lure_set", "when": {"counter": {"name": "jars", "at_least": 3}}, "do": [{"name": {"tag": "pieter", "name": "Pieter"}}]},
        {"id": "lure_set_p", "when": {"all": [{"fired": "lure_set"}, PIETER]}, "do": [{"say": ["p_set"]}]},
        {"id": "walked_past", "when": {"all": [{"counter": {"name": "jars", "at_least": 1}}, {"count": {"side": "sire", "area": "nest_wide", "at_least": 2}}]}, "do": [
            {"say": ["v_past"]}]},
        {"id": "walked_past_p", "when": {"all": [{"fired": "walked_past"}, PIETER]}, "do": [{"say": ["p_past"]}]},
        # ================================================================ THE BREAK-IN: the Sire in the station; Valadares fires the thatch
        {"id": "turn", "when": {"all": [{"fired": "roar_heard"}, {"count": {"tag": "sire", "area": "nest_wide", "at_least": 1}}]}, "do": [
            {"light": {"to": "fire_night", "secs": 20}}, {"sound": {"name": "campaign/sire_roar", "area": "pen"}},
            {"say": ["n_ground", "l_lost", "v_lost"]},
            {"order": {"tag": "guards", "do": "attack", "to": "pen"}}, {"order": {"tag": "commission", "do": "attack", "to": "pen"}}]},
        {"id": "turn_p", "when": {"all": [{"fired": "turn"}, PIETER]}, "do": [{"say": ["p_sire"]}]},
        {"id": "fire_1", "when": {"fired": "turn"}, "delay": 20, "do": [{"burn": {"tag": "garden", "secs": 180}}, {"say": ["v_fire"]}]},
        {"id": "fire_2", "when": {"fired": "turn"}, "delay": 70, "do": [{"burn": {"tag": "specimen_house", "secs": 300}}]},
        {"id": "fire_3", "when": {"fired": "turn"}, "delay": 90, "do": [{"burn": {"tag": "station_house", "secs": 300}}]},
        {"id": "teles_late", "when": {"fired": "turn"}, "delay": 60, "do": [
            {"say": ["t_late"]}, {"order": {"tag": "garrison_a", "do": "attack", "to": "causeway_e"}}, {"order": {"tag": "teles", "do": "attack", "to": "causeway_e"}}]},
        {"id": "village_wake", "when": {"fired": "turn"}, "delay": 10, "do": [{"say": ["j_raid"]}]},
        # ================================================================ LINNEA: the Sire roots by her pen and she lays her clutch
        {"id": "sire_rooted", "when": {"all": [{"fired": "roar_heard"}, {"rooted": {"tag": "sire"}}, {"count": {"tag": "sire", "area": "nest_wide", "at_least": 1}}]}, "do": [
            {"say": ["l_groom"]}, {"sound": {"name": "campaign/linnea_call", "area": "pen"}}]},
        {"id": "eggs", "when": {"all": [{"fired": "sire_rooted"}, {"rooted": {"tag": "sire"}}, {"count": {"tag": "sire", "area": "nest_wide", "at_least": 1}},
                                        {"counter": {"name": "eggs", "below": 3}}]}, "every": 12, "delay": 8, "do": [
            {"spawn": {"team": "pen", "kind": "brood_egg", "count": 1, "at": "pen_in", "tag": "eggs"}},
            {"cage": {"tag": "eggs", "on": True}}, {"spare": {"tag": "eggs", "on": True}}, {"counter": {"name": "eggs", "add": 1}},
            {"sound": {"name": "campaign/linnea_call", "area": "pen", "vol": -6}}]},
        {"id": "eggs_seen", "when": {"fired": "eggs"}, "do": [{"say": ["l_young"]}]},
        {"id": "eggs_seen_p", "when": {"all": [{"fired": "eggs"}, PIETER]}, "do": [{"say": ["p_eggs"]}]},
        {"id": "ready", "when": {"counter": {"name": "eggs", "at_least": 3}}, "do": [
            {"objective": {"id": "nest", "set": "done"}}, {"objective": {"id": "gate", "set": "active"}},
            {"spare": {"tag": "pen_gate", "on": False}}, {"ping": {"area": "pen"}}, {"say": ["l_three"]}]},
        # ================================================================ THE PEN BROKEN: she goes with him; the station falls
        {"id": "broken", "when": {"all": [{"fired": "ready"}, {"dead": "pen_gate"}]}, "do": [
            {"spare": {"tag": "pen", "on": False}}, {"hurt": {"tag": "pen", "amount": 99999}},
            {"cage": {"tag": "linnea", "on": False}},
            # (a Brood Mother walks 24: at 2.3x she nearly keeps up with the Sire on the way home; owner 2026-11-22
            # "Linnea herself is too slow")
            {"pace": {"tag": "linnea", "pace": 2.3}},
            {"convert": {"tag": "linnea", "to": "kin", "warn": 1, "sound": "campaign/linnea_call"}},
            {"objective": {"id": "home", "set": "active"}}, {"ping": {"area": "den"}},
            {"say": ["n_taken", "l_taken", "v_taken"]},
            # the station's people to the canoes, the village to its boats, the garrison back to the fort
            {"order": {"tag": "hands", "do": "move", "to": "jetty"}}, {"order": {"tag": "guards", "do": "move", "to": "jetty"}},
            {"order": {"tag": "commission", "do": "move", "to": "jetty"}}, {"order": {"tag": "pieter", "do": "move", "to": "jetty"}},
            {"order": {"tag": "valadares", "do": "move", "to": "jetty"}},
            {"order": {"tag": "folk", "do": "move", "to": "beach"}}, {"order": {"tag": "joaquim", "do": "move", "to": "beach"}},
            {"order": {"tag": "garrison_a", "do": "move", "to": "fort"}}, {"order": {"tag": "teles", "do": "move", "to": "fort"}},
            # THE PLAYER'S ONE CHOICE
            {"choice": {"id": "eggs", "side": "sire", "default": "left", "time": 30,
                        "title": "Her clutch lies in the trampled straw.",
                        "options": [
                            {"id": "taken", "label": "TAKE THE CLUTCH",
                             "about": "The Sire carries the eggs home in his jaws: slower, and he cannot bite until she is home. The men will have nothing of hers.",
                             "do": [{"spare": {"tag": "eggs", "on": False}}, {"hurt": {"tag": "eggs", "amount": 99999}},
                                    {"carry": {"tag": "sire", "on": True, "pace": 0.6}},
                                    {"name": {"tag": "sire", "name": "The Tyrant Sire (the clutch)"}}]},
                            {"id": "left", "label": "LEAVE IT",
                             "about": "Go now, fast, with her alone. The clutch stays in the burning straw, for the fire or for the men.",
                             "do": []}]}}]},
        {"id": "turtle_early", "when": {"all": [{"fired": "broken"}, {"count": {"team": "sire", "kind": "mound_turtle", "at_least": 1}}]}, "do": [
            {"flag": {"turtle": "early"}}]},
        {"id": "turtle_late", "when": {"all": [{"fired": "broken"}, {"not": {"flag": {"turtle": "early"}}}]}, "delay": 0.5, "do": [
            {"flag": {"turtle": "late"}}]},
        {"id": "heel", "when": {"fired": "broken"}, "delay": 1.5, "every": 2, "do": [{"order": {"tag": "linnea", "do": "heel", "leader": "sire"}}]},
        {"id": "home_tip", "when": {"fired": "broken"}, "delay": 1, "do": [{"camera": {"area": "pen", "side": "sire"}}]},
        # THE RESEARCH (the scientists' choice, by the script: canon SAVE IT; nothing to save if the pack took the clutch)
        {"id": "research_go", "when": {"any": [{"flag": {"eggs": "left"}}, {"flag": {"eggs": "taken"}}]}, "delay": 2, "do": [
            {"order": {"tag": "lindqvist", "do": "move", "to": "pen"}}, {"say": ["n_room", "v_burn", "l_save"]}]},
        {"id": "research_saved", "when": {"all": [{"fired": "research_go"}, {"flag": {"eggs": "left"}},
                                                  {"count": {"tag": "lindqvist", "area": "nest_wide", "at_least": 1}}]}, "delay": 4, "do": [
            {"spare": {"tag": "eggs", "on": False}}, {"hurt": {"tag": "eggs", "amount": 99999}},
            {"carry": {"tag": "lindqvist", "on": True, "pace": 0.6}}, {"name": {"tag": "lindqvist", "name": "Dr. Lindqvist (the crate)"}},
            {"flag": {"clutch": "saved"}}, {"say": ["l_crate"]}]},
        {"id": "research_gone", "when": {"all": [{"fired": "research_go"}, {"flag": {"eggs": "taken"}},
                                                 {"count": {"tag": "lindqvist", "area": "nest_wide", "at_least": 1}}]}, "delay": 4, "do": [
            {"flag": {"clutch": "burned", "fire": "yes"}}, {"say": ["l_gone"]}]},
        {"id": "research_done", "when": {"any": [{"fired": "research_saved"}, {"fired": "research_gone"}]}, "do": [
            {"order": {"tag": "lindqvist", "do": "move", "to": "jetty"}}]},
        # the canoes: Lindqvist and Valadares aboard
        {"id": "canoes", "when": {"counter": {"name": "heroes", "at_least": 2}}, "do": [
            {"cage": {"tag": "benedito", "on": False}}, {"say": ["n_leave", "b_leave"]}]},
        {"id": "pieter_lost", "when": {"all": [{"fired": "valadares"}, {"dead": "pieter"}]}, "do": [{"say": ["l_pieter"]}]},
        # ================================================================ HOME: she reaches the Old Mother's den
        {"id": "home", "when": {"all": [{"fired": "broken"}, {"count": {"tag": "linnea", "area": "den", "at_least": 1}}]}, "do": [
            {"objective": {"id": "home", "set": "done"}}, {"light": {"to": "grey_dawn", "secs": 8}}, {"weather": ""},
            {"sound": {"name": "campaign/linnea_call", "area": "den"}}, {"sound": {"name": "campaign/sire_roar", "area": "den", "vol": -4}},
            {"carry": {"tag": "sire", "on": False}},
            {"tally": {"flag": "saved", "counter": "saved", "bands": [[0, "few"], [10, "some"], [20, "many"]]}},
            {"flag": {"pieter": "alive", "rival": "standing"}}]},
        {"id": "home_pieter", "when": {"all": [{"fired": "home"}, {"dead": "pieter"}]}, "do": [{"flag": {"pieter": "lost"}}]},
        {"id": "home_rival", "when": {"all": [{"fired": "home"}, {"dead": "rival_mother"}]}, "do": [{"flag": {"rival": "driven"}}]},
        # (the scientists' canon when the pack was home before Lindqvist reached the straw: he saved it / he thought it burned)
        {"id": "home_clutch_s", "when": {"all": [{"fired": "home"}, {"not": {"flag": {"eggs": "taken"}}}, {"not": {"flag": {"clutch": "saved"}}}]}, "do": [
            {"flag": {"clutch": "saved", "eggs": "left"}}]},
        {"id": "home_clutch_b", "when": {"all": [{"fired": "home"}, {"flag": {"eggs": "taken"}}, {"not": {"flag": {"clutch": "burned"}}}]}, "do": [
            {"flag": {"clutch": "burned", "fire": "yes"}}]},
        {"id": "the_end", "when": {"fired": "home"}, "delay": 6, "do": [{"win": "sire"}]},
        # the defeats: the Sire or the Old Mother dead (the protects fail); versus: the rival's objective
        {"id": "r_won", "when": {"any": [{"dead": "sire"}, {"dead": "old_mother"}]}, "do": [{"objective": {"id": "r_kill", "set": "done"}}]},
    ],
    "speakers": {
        "king": {"name": "The King", "side": "station", "portrait": "res://campaign/hub/rome_king_face.png"},
        "lindqvist": {"name": "Dr. Lindqvist", "side": "station", "portrait": "res://campaign/hub/station_lindqvist_face.png"},
        "valadares": {"name": "Valadares", "side": "station"},
        "pieter": {"name": "Pieter", "side": "station"},
        "teles": {"name": "Lieutenant Teles", "side": "station"},
        "joaquim": {"name": "Frei Joaquim", "side": "station"},
        "benedito": {"name": "Benedito", "side": "station"},
        "narrator": {"name": "The Rio Negro", "side": "station"},
    },
    "lines": {
        # the opening: the King in Rome, the naturalist brought before him in chains; then Lindqvist tells it
        "k_open1": {"who": "king", "text": "Two letters came that year. The first came from the Amazon, from the Crown's mapmaker."},
        "k_open2": {"who": "king", "text": "The naturalist came later, in chains. He knows those animals better than any man living. Let him tell it. Where he is wrong, I will say so."},
        "l_open1": {"who": "lindqvist", "text": "I was the happiest man in the world that summer, Majesty. Write that down, whoever writes."},
        "l_open2": {"who": "lindqvist", "text": "The Academy's station at the rapids of São Gabriel. The river high, the forest standing in the water."},
        "l_open3": {"who": "lindqvist", "text": "She came from an egg a trader found after the flood. In forty days she had trebled."},
        "l_open5": {"who": "lindqvist", "text": "Every evening I sat at my window with a glass and a notebook. That week I began to see eyes at the forest's edge, high off the ground, and a long way apart."},
        # the afternoon (what he saw from the station)
        "l_1": {"who": "lindqvist", "text": "Something moved in the deep forest that week. Pieter said the birds had gone quiet to the north."},
        "l_2": {"who": "lindqvist", "text": "I wrote it down and thought nothing of it. I had a pen to finish."},
        "l_weigh": {"who": "lindqvist", "text": "Eleven pounds heavier than Monday. She called at sunset, as she did every day, a sound like a heron with its throat cut. Nothing answered."},
        "n_canoe": {"who": "narrator", "text": "A canoe came down from the boundary survey: the Crown's mapmaker, Duarte Valadares."},
        "v_1": {"who": "valadares", "text": "Doctor. They say at the fort you keep a lizard the size of a dog."},
        "l_v1": {"who": "lindqvist", "text": "A lizard. My dear Valadares. She is a species no one has ever described, the newest thing nature has made. In ten years her daughters will be the Crown's cavalry, and they will not eat hay."},
        "v_2": {"who": "valadares", "text": "You mean to sell this to the army, Doctor? Then why do you whisper when you speak of her?"},
        "p_tracks2": {"who": "pieter", "text": "Three toes, deep in the mud at the creek. Too many to count."},
        "v_tracks": {"who": "valadares", "text": "There are two kinds of track up there, Doctor. Two packs, and both came down from the north."},
        "l_tracks": {"who": "lindqvist", "text": "Then she has a family. Two families. Splendid."},
        "v_goats": {"who": "valadares", "text": "At the goats! Guns, quickly!", "still": "eyes"},
        "l_kin": {"who": "lindqvist", "text": "Did you see them take the goats? They worked together like sheepdogs. That is a breed, Valadares, and a breed can be bred."},
        "n_call": {"who": "narrator", "text": "At dusk a roar came out of the forest, and she answered it."},
        "l_call": {"who": "lindqvist", "text": "Listen to her. She has never made that sound before."},
        "v_tell": {"who": "valadares", "text": "Send to Teles, Doctor. Tell him what is in the forest, and bring the village in before dark."},
        "l_quiet": {"who": "lindqvist", "text": "If Teles sees those tracks he will shoot everything in this forest, beginning with her. One night."},
        "l_one_night": {"who": "lindqvist", "text": "So I sent nothing to the fort, Majesty. One night, I told Valadares. I wanted the stallion alive."},
        "n_eve": {"who": "narrator", "text": "The Eve of Saint John. Rain on the river, and the bonfires lit at Nazaré."},
        "l_lure1": {"who": "lindqvist", "text": "I had made a lure from the shell of her egg and her own musk. Pieter set it in three jars at the forest's edge."},
        "l_lure2": {"who": "lindqvist", "text": "Any of her kind that smelt it would stand at the jar sniffing like a dog, and we would be waiting with the guns."},
        "v_lure": {"who": "valadares", "text": "You are calling something you have never seen, Doctor, to a house full of people."},
        "l_stallion": {"who": "lindqvist", "text": "I am calling a stallion for my mare. By morning the Academy will have a pair."},
        "p_set": {"who": "pieter", "text": "All three jars are open, Doctor. I can smell it from here."},
        "p_past": {"who": "pieter", "text": "Doctor, they walked past the jars."},
        "v_past": {"who": "valadares", "text": "They don't care for your jars, Doctor. They are making for the pen."},
        # the break-in
        "n_ground": {"who": "narrator", "text": "Then the ground shook."},
        "p_sire": {"who": "pieter", "text": "Over the palisade. Doctor, it is as big as the house."},
        "l_lost": {"who": "lindqvist", "text": "He walked through my station as if it were reeds. My men emptied their muskets into him, and he did not so much as turn his head."},
        "v_lost": {"who": "valadares", "text": "We cannot hold this place. Get the people to the jetty. Benedito has his canoes."},
        "v_fire": {"who": "valadares", "text": "Fire the thatch! They shy from fire. It buys us the jetty."},
        "t_late": {"who": "teles", "text": "Shots at the station! You three, with me, along the causeway. Hold the ford for them."},
        "j_raid": {"who": "joaquim", "text": "The station is burning! Down to the boats, all of you, in the name of God!"},
        "l_groom": {"who": "lindqvist", "text": "He did not touch her. He lay down along the pen like a dog at a door, and would not move."},
        "p_eggs": {"who": "pieter", "text": "Doctor, there are eggs in her straw."},
        "l_young": {"who": "lindqvist", "text": "She is too young. She is far too young."},
        "l_three": {"who": "lindqvist", "text": "Three eggs. Three. And he lay across the gate and would not let a man near."},
        "n_taken": {"who": "narrator", "text": "The pen broke like kindling, and she followed him."},
        "l_taken": {"who": "lindqvist", "text": "No. No! She is mine! Shoot him, not her!"},
        "v_taken": {"who": "valadares", "text": "Let her go, Doctor. Your notes, your people. Now."},
        "n_room": {"who": "narrator", "text": "The specimen house was alight. Her eggs lay in the trampled straw."},
        "v_burn": {"who": "valadares", "text": "Burn them, Doctor. Whatever those things are, do not carry them down this river to people."},
        "l_save": {"who": "lindqvist", "text": "Ten years of work. The Crown's beasts are in that straw. I will not leave them to the fire."},
        "l_crate": {"who": "lindqvist", "text": "The crate, Pieter. The notes on top. I carry it myself."},
        "l_gone": {"who": "lindqvist", "text": "The straw was empty. I thought the fire had taken them. I believed that for thirty years."},
        "l_pieter": {"who": "lindqvist", "text": "Pieter. Pieter did not come back from the forest's edge."},
        "n_leave": {"who": "narrator", "text": "The last canoe pushed off with the station burning behind it."},
        "b_leave": {"who": "benedito", "text": "Paddle! Do not look back."},
        # the ending
        "l_end1": {"who": "lindqvist", "text": "We went down the river at first light with the station burning behind us. She was gone. He took her from me as a thief takes a horse."},
        "l_end_saved": {"who": "lindqvist", "text": "I had her eggs in a crate of straw. I told the Academy I had saved my notes, and let them think the crate was full of paper."},
        "l_end_fire": {"who": "lindqvist", "text": "The fire had the eggs before I reached the straw. I came down to the Barra with a notebook and nothing else, and the Academy did not believe a word of it."},
        "l_end_pieter": {"who": "lindqvist", "text": "Pieter sat in the canoe with the specimen book on his knees and did not speak all day."},
        "l_end_nopieter": {"who": "lindqvist", "text": "Pieter went to the forest's edge with the jars and did not come back. I have his specimen book. His mother wrote to me twice."},
        "l_end_two": {"who": "lindqvist", "text": "There were two packs in that forest, Majesty, and they fought over her like dogs over a bone. I saw it from my window."},
        "l_end_north": {"who": "lindqvist", "text": "Valadares turned his canoe round at the first island. He went north after her, up the creek, to the mountain in the cloud."},
        "l_end2": {"who": "lindqvist", "text": "I meant to give the Crown its beasts, Majesty. I still think I was right."},
        "k_end1": {"who": "king", "text": "His lure did nothing. The beasts came because the young one cried out every evening, the way a calf bawls and brings the herd."},
        "k_end2": {"who": "king", "text": "No one stole her from him. Beasts went to a beast that called them, and took it back into the forest. There is nothing more in it than that, whatever he writes."},
        "k_end_saved": {"who": "king", "text": "And the crate he carried out of the fire held no papers. It held her eggs."},
        "k_end_taken": {"who": "king", "text": "And the fire took nothing. The pack carried her eggs north in its jaws. He never knew."},
    },
    "stills": {
        "letter": {"image": STILL % "b01_01", "caption": "Rome, the present. The King with the mapmaker's letter."},
        "station": {"image": STILL % "b01_02", "caption": "The Academy's station at the rapids of São Gabriel, June 2767."},
        "specimen": {"image": STILL % "b01_03", "caption": "Specimen One."},
        "eyes": {"image": STILL % "b01_04", "caption": "Eyes at the forest's edge."},
        "tyrant": {"image": STILL % "b01_05", "caption": "The Tyrant at the pen."},
        "burns": {"image": STILL % "b01_06", "caption": "The station burns."},
        "north": {"image": STILL % "b01_07", "caption": "Valadares goes north."},
        "teller": {"image": STILL % "b01_08", "caption": "Rome, the present. The naturalist in chains before the King."},
    },
    "opening": [
        {"still": "letter", "lines": ["k_open1", "k_open2"]},
        {"still": "teller", "lines": ["l_open1"]},
        {"still": "station", "lines": ["l_open2"]},
        {"still": "specimen", "lines": ["l_open3", "l_open5"]},
    ],
    "ending": {"sire": [
        {"still": "burns", "lines": ["l_end1",
                                     {"id": "l_end_saved", "if": {"flag": {"clutch": "saved"}}},
                                     {"id": "l_end_fire", "if": {"flag": {"fire": "yes"}}},
                                     {"id": "l_end_pieter", "if": {"flag": {"pieter": "alive"}}},
                                     {"id": "l_end_nopieter", "if": {"flag": {"pieter": "lost"}}}]},
        {"still": "eyes", "lines": ["l_end_two"]},
        {"still": "north", "lines": ["l_end_north"]},
        {"still": "teller", "lines": ["l_end2"]},
        {"still": "letter", "lines": ["k_end1", "k_end2", {"id": "k_end_saved", "if": {"flag": {"clutch": "saved"}}},
                                      {"id": "k_end_taken", "if": {"flag": {"eggs": "taken"}}}]},
    ]},
    "briefing": {
        "sire": {"still": "tyrant", "text": [
            "The Rio Negro, June 2767, the Eve of Saint John. One of your kind calls from a crate at the men's station by the river.",
            "Another pack holds the forest between your den and her. Root, lay, hatch. Let the Sire roar at the forest's edge, and take her home.",
            "The Old Mother and the Tyrant Sire must live."]},
        "rival": {"still": "eyes", "text": [
            "The Rio Negro, June 2767. Another pack has come down out of the north for the young one in the men's pen.",
            "Hold the forest. Kill their Sire or their Mother before she is home."]},
    },
    "debrief": {
        "sire": {"still": "burns", "title": "She is home",
                 "text": "The Tyrant Sire's pack broke Linnea out of her pen and took her home to the Old Mother's den. Behind them the station burned, and its people went down the river in Benedito's canoes.",
                 "text_if": [
                     {"if": {"flag": {"saved": "many"}}, "text": "Most of the men got away in the boats: {saved} of {people}."},
                     {"if": {"flag": {"saved": "some"}}, "text": "Some of the men got away in the boats: {saved} of {people}."},
                     {"if": {"flag": {"saved": "few"}}, "text": "Few of the men got away in the boats: {saved} of {people}."},
                     {"if": {"flag": {"eggs": "taken"}}, "text": "The Sire carried her clutch home. The men think the fire took it."},
                     {"if": {"flag": {"clutch": "saved"}}, "text": "The clutch was left. Lindqvist carried it out of the fire in a crate."},
                     {"if": {"flag": {"pieter": "lost"}}, "text": "Pieter did not come out."},
                     {"if": {"flag": {"rival": "driven"}}, "text": "The rival pack's Mother is dead: the forest is the Sire's."},
                     {"if": {"flag": {"rival": "standing"}}, "text": "The rival pack still holds the forest above the river."}]},
        "rival": {"still": "eyes", "title": "The pack is broken",
                  "text": "The rival pack held the forest, and Linnea stayed in her pen. Try again: the Old Mother and the Tyrant Sire must live."},
    },
    "next": {"sire": [{"if": {"flag": {"teles": "quiet"}}, "id": "a03b_smugglers"}, {"id": "a03_plateau"}], "rival": ""},
}


# THE ROSTER LADDER (docs/campaign_roster_ladder.md): the line's own team may build / train / research only its step's
# pieces; the NEW card says what this mission brings (tools/campaign/roster_ladder.py)
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import roster_ladder
roster_ladder.apply(M, "b01_specimen")

out = os.path.join(os.path.dirname(__file__), "..", "..", "campaign", "missions", "b01_specimen.json")
with open(out, "w") as f:
    json.dump(M, f, indent="\t", ensure_ascii=False)
print("wrote", os.path.normpath(out), len(M["triggers"]), "triggers", len(M["lines"]), "lines")
