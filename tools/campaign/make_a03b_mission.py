#!/usr/bin/env python3
"""Writes campaign/missions/a03b_smugglers.json: Act 1's "The Smugglers' River", the OTHER BRANCH of the a03 slot of the
story tree (docs/campaign_act1_tree.md "a03"; what was built: docs/campaign_a03b_smugglers_build.md).
  python3 tools/campaign/make_a03b_mission.py
EVERY LINE IS A PLACEHOLDER for the owner to rewrite. After changing a text: add its Portuguese and Spanish to
tools/i18n/campaign/a03b_smugglers.txt and run python3 tools/i18n_build.py (tools/test_campaign_a03b.gd checks every text
has both).

Opened when b01's `teles` is QUIET (the Crown was not told what came out of the station). The same month as a03_plateau
(September 2767), the same cloud mountain, but the Crown does not know: Valadares hires river smugglers and climbs the
mountain's BACK face by night. "branch_of": "a03_plateau": its flags (map, party, survey, linnea) are read under a03's id.
Played by default as VALADARES' PARTY (YELLOW): his two own men, Mendonca's smugglers, the guides from Nazare; no base, no
income, NIGHT and mist.
  PART 1, THE BACK FACE: from Mendonca's cove through the forest and up the cliff (THE CHIMNEY or THE LEDGE) in the dark.
    The nest keeps SENTRIES on the top: two pairs asleep on rocks near the ways up. Come within 4 tiles and they wake: they
    attack, and if any of a pair still stands 20 s later its cry wakes the whole nest (Part 3 at once).
  PART 2, THE SURVEY: Valadares stays 40 s at each of three SURVEY MARKS (the cold spring, the nest's rim, the watch rock;
    any order). The nest in its hollow sleeps as in a03 (6 tiles wakes it).
  THE CHOICE, THE MAP: the same choice as a03 (id `map`, drawn / withheld, default drawn), so a05 reads it the same way.
  PART 3, THE NEST WAKES: the Sire comes home up the way NEAREST Valadares; the party crosses the top to the other way and
    down to the cove before Mendonca casts off (the raced countdown), everyone counted (flag `party` few / some / all).
  Dawn: Mendonca will not be seen on the river by day (the Crown's river patrol). A party still surveying at dawn loses.
THE MIRROR (solo side pick, or versus): THE NEST (GREEN), as in a03: its hunters and sentries asleep until the strangers
  come near or Part 3; then kill Valadares, or bring the party under half, before they reach the river.
VERSIONS (as a03_plateau's, by b01 `saved`): no_guide (few: no path lit; Mendonca lends two more of his men),
  one_guide (some, b01's canon: the chimney lit), two_guides (many: both ways lit, and the second guide knows where the
  sentries sleep).
Other b01 flags read as in a03: eggs (taken: four young more), turtle (early: a second Mound Turtle), rival (standing: the
  red pack in the forest at the foot), pieter (a line).
"""
import json
import os
import sys

STILL = "res://campaign/stills/%s.jpg"
HERE = os.path.dirname(__file__)
ROOT = os.path.join(HERE, "..", "..")

PARTY = {"playing": "party"}
NEST = {"playing": "nest"}
NO_PARTY = {"not": {"playing": "party"}}
NO_NEST = {"not": {"playing": "nest"}}


def past(flag, value):
    return {"past": {"b01_specimen." + flag: value}}


def notpast(flag, value):
    return {"not": past(flag, value)}


# THE VERSIONS (the same three as a03_plateau's: b01 `saved`, each guide showing a path)
VERSIONS = {"pick": [{"if": past("saved", "few"), "id": "no_guide"}, {"if": past("saved", "many"), "id": "two_guides"}],
            "default": "one_guide",
            "labels": {"no_guide": "No guide from Nazaré", "one_guide": "One guide from Nazaré", "two_guides": "Two guides from Nazaré"}}
NOGUIDE = {"version": "no_guide"}
GUIDE1 = {"version": ["one_guide", "two_guides"]}
GUIDE2 = {"version": "two_guides"}
TAKEN = past("eggs", "taken")
EARLY = past("turtle", "early")
RIVAL = notpast("rival", "driven")
PIETER = past("pieter", "alive")

PEOPLE = ["musketeer", "labourer", "dismounted"]
AWAKE_KINDS = ["brood_mother", "rootmaw", "mound_turtle", "dilophosaurus", "pterodactyl", "tyrannosaur", "grub",
               "brood_egg", "food_pile"]
MARKS = ["spring", "rim", "watch"]
STAY = 40          # seconds Valadares stays at a mark
DAWN = 780         # dawn: Mendonca waits 13:00 for the survey
BOAT = 270         # Part 3: the boat leaves 4:30 after the nest wakes
ALARM = 20         # a woken sentry pair still standing after 20 s wakes the nest
SENTRY_WITHIN = 4  # tiles


def mark(m, line, extra=()):
    return {"id": "mark_" + m, "when": {"all": [{"stay": {"tag": "valadares", "area": m, "secs": STAY}}]}, "do": [
        {"counter": {"name": "marks", "add": 1}}, {"say": [line]}, {"sound": {"name": "campaign/forest_answer", "area": m, "vol": -16}},
        {"ping": {"area": m}}] + list(extra)}


def sentries(side):
    """A sentry pair (w or e): asleep near a way up; woken, it hunts; still standing ALARM s later, the nest wakes."""
    tag = "sentry_" + side
    return [
        {"id": "woke_" + side, "when": {"all": [{"awake": tag}, {"not": {"fired": "part3"}}]}, "do": [
            {"say": ["v_sentry"]}, {"clock": {"name": "alarm_" + side, "secs": ALARM}},
            {"objective": {"id": "silence", "set": "active"}}, {"objective": {"id": "softly", "set": "failed"}}, {"ping": {"tag": tag}}]},
        {"id": "quiet_" + side, "when": {"all": [{"fired": "woke_" + side}, {"count": {"tag": tag, "below": 1}}, {"not": {"fired": "part3"}}]}, "do": [
            {"say": ["v_silenced"]}]},
        {"id": "alarm_" + side, "when": {"all": [{"clock_out": "alarm_" + side}, {"count": {"tag": tag, "at_least": 1}}, {"not": {"fired": "part3"}}]}, "do": [
            {"say": ["n_cry"]}, {"wake": {"name": "nest"}}, {"objective": {"id": "silence", "set": "failed"}}]},
    ]


M = {
    "id": "a03b_smugglers",
    "branch_of": "a03_plateau",
    "title": "The Smugglers' River",
    "summary": "The back of the cloud mountain, September 2767. The Crown was not told. The Crown's mapmaker pays river smugglers and climbs the mountain's back face by night, past the creatures' sleeping sentries.",
    "map": "campaign:smugglers_face",
    "voice": "a03b",
    "light": "jungle_night",
    "floor": [0.66, 0.7, 0.68],
    "mist": {"sight": 0.42},
    "expansion_spots": False,
    "manual_end": True,
    "difficulty": {"easy": {"clocks": 1.25, "spawns": 0.75}, "hard": {"clocks": 0.9, "spawns": 1.2}},
    "modes": ["solo", "versus"],
    "solo_sides": ["party", "nest"],
    "versions": VERSIONS,
    "sides": [
        {"id": "party", "name": "Valadares' Party", "about": "Valadares, the Crown's mapmaker, with two of his own men, Mendonça's river smugglers and whoever came from Nazaré."},
        {"id": "nest", "name": "The Nest", "about": "The creatures' home on the cloud mountain: the Mother in her hollow, her hunters and sentries asleep, the Sire away."},
        {"id": "rival", "name": "The Red Pack", "about": "The other pack of the Rio Negro, driven up the mountain after the station fell."},
    ],
    "teams": [
        {"id": "party", "side": "party", "faction": "crown", "colour": 3, "start": "none", "camera": "camp", "powder": 160,
         "control": {"solo": "p1", "versus": "p1", "foe": "script"}},
        {"id": "nest", "side": "nest", "faction": "brood", "colour": 2, "start": "standard", "hall": [61, 84], "hall_tag": "nest_mother",
         "camera": "hollow", "gold": 300,
         "control": {"solo": "script", "versus": "p2"}},
        {"id": "kin", "side": "nest", "faction": "brood", "colour": 2, "start": "none", "camera": "hollow",
         "control": {"solo": "script", "versus": "script"}},
        {"id": "patrol", "side": "nest", "faction": "brood", "colour": 2, "start": "none", "camera": "hollow",
         "control": {"solo": "script", "versus": "script"}},
        {"id": "rival", "side": "rival", "faction": "brood", "colour": 1, "start": "none", "camera": "camp",
         "control": {"solo": "script", "versus": "script"}},
        {"id": "sentries", "side": "nest", "faction": "brood", "colour": 2, "start": "none", "camera": "hollow",
         "control": {"solo": "script", "versus": "script"}},
    ],
    "areas": {
        # the foot (north)
        "cove": [57, 3, 13, 5], "camp": [56, 8, 16, 9], "cache": [69, 12, 3, 3],
        "trail_w": [34, 31, 6, 5], "trail_e": [86, 23, 7, 6],
        "chimney_foot": [28, 37, 8, 5], "chimney_in": [30, 46, 4, 5], "chimney_top": [27, 54, 9, 4],
        "ledge_foot": [91, 37, 9, 5], "ledge_top": [90, 47, 8, 5],
        # the top
        "top": [12, 46, 104, 28], "spring": [102, 58, 9, 9], "rim": [56, 68, 15, 5], "watch": [12, 80, 9, 9],
        "sen_w": [17, 62, 3, 3], "sen_e": [83, 57, 3, 3],
        "pw_a": [26, 66, 6, 5], "pw_b": [38, 72, 6, 4], "pe_a": [98, 72, 6, 5], "pe_b": [108, 84, 6, 6],
        # the nest's hollow (south)
        "hollow": [41, 77, 46, 23], "nest_core": [54, 84, 22, 13], "kin": [70, 87, 5, 4],
        # the forest (the red pack)
        "rf_a": [40, 24, 6, 5], "rf_b": [82, 18, 6, 5],
        # where the Sire comes home from (the way nearest Valadares; the party crosses the top to the other)
        "west_half": [0, 0, 64, 112], "mid_top": [60, 58, 8, 5], "ps": [100, 100, 6, 4],
    },
    "counters": {"marks": {"start": 0, "of": 3}, "party0": {"start": 0}, "down": {"start": 0}, "left": {"start": 0}},
    "exits": [
        # Part 3: Mendonca's boat takes everyone who reaches the cove (Valadares stays to the end: he goes last)
        {"area": "cove", "team": "party", "except": ["valadares", "cache"], "counter": "down", "after": "part3"},
    ],
    "units": [
        # ---- the party at the cove
        {"team": "party", "kind": "dismounted", "as": "valadares", "count": 1, "at": [63, 12], "tag": "valadares"},
        {"team": "party", "kind": "labourer", "as": "mendonca", "count": 1, "at": [61, 9], "tag": "mendonca"},
        {"team": "party", "kind": "musketeer", "count": 2, "at": "camp", "tag": "men"},
        {"team": "party", "kind": "musketeer", "count": 3, "at": "camp", "tag": "smugglers", "name": "Smuggler"},
        {"team": "party", "kind": "musketeer", "count": 2, "at": "camp", "tag": "smugglers", "name": "Smuggler", "if": NOGUIDE, "fixed": True},
        {"team": "party", "kind": "labourer", "as": "guide", "count": 1, "at": "camp", "tag": "guides", "if": GUIDE1, "fixed": True},
        {"team": "party", "kind": "labourer", "as": "guide", "count": 1, "at": "camp", "tag": "guides", "if": GUIDE2, "fixed": True},
        {"team": "party", "kind": "powder_wagon", "count": 1, "at": "cache", "tag": "cache"},
        # (the mirror harder, as in a03: led by a person, the Nest meets a stronger escort by the difficulty)
        {"team": "party", "kind": "musketeer", "count": 2, "at": "camp", "tag": "escort", "fixed": True, "if": {"all": [NEST, {"difficulty": "easy"}]}},
        {"team": "party", "kind": "musketeer", "count": 6, "at": "camp", "tag": "escort", "fixed": True, "if": {"all": [NEST, {"difficulty": "normal"}]}},
        {"team": "party", "kind": "musketeer", "count": 10, "at": "camp", "tag": "escort", "fixed": True, "if": {"all": [NEST, {"difficulty": "hard"}]}},
        {"team": "party", "kind": "dismounted", "count": 2, "at": "camp", "tag": "escort", "fixed": True, "if": {"all": [NEST, {"difficulty": "hard"}]}},
        # ---- the nest (its Mother, a Rootmaw and grubs are the standard start in the hollow): its hunters, asleep
        {"team": "nest", "kind": "raptor", "count": 6, "at": "nest_core", "tag": "nest_guard"},
        {"team": "nest", "kind": "raptor", "count": 4, "at": "nest_core", "tag": "nest_guard", "name": "Young", "if": TAKEN},
        {"team": "nest", "kind": "spitter", "count": 2, "at": "nest_core", "tag": "nest_guard"},
        {"team": "nest", "kind": "mound_turtle", "count": 1, "at": [52, 80], "tag": "turtles"},
        {"team": "nest", "kind": "mound_turtle", "count": 1, "at": [78, 81], "tag": "turtles", "if": EARLY},
        {"team": "kin", "kind": "brood_mother", "as": "linnea_grown", "count": 1, "at": "kin", "tag": "linnea"},
        # ---- the sentries on the top, asleep (both games: a person's nest has them too)
        {"team": "sentries", "kind": "raptor", "count": 2, "at": "sen_w", "tag": "sentry_w"},
        {"team": "sentries", "kind": "raptor", "count": 2, "at": "sen_e", "tag": "sentry_e"},
        # ---- the nest's patrols on the top (scripted, the party's game only)
        {"team": "patrol", "kind": "raptor", "count": 2, "at": "pw_a", "tag": "patrol_w", "if": NO_NEST},
        {"team": "patrol", "kind": "raptor", "count": 2, "at": "pe_a", "tag": "patrol_e", "if": NO_NEST},
        # ---- the red pack in the forest at the foot (b01's rival still standing)
        {"team": "rival", "kind": "raptor", "count": 3, "at": "rf_a", "tag": "red_pack", "if": RIVAL},
    ],
    "buildings": [],
    "objectives": [
        # ---- the party
        {"id": "valadares", "side": "party", "primary": True, "kind": "protect", "tag": "valadares", "text": "Valadares must live."},
        {"id": "dawn", "side": "party", "primary": True, "kind": "countdown", "clock": "dawn",
         "text": "Dawn comes in {clock:dawn}: Mendonça will not be seen on the river by day."},
        {"id": "climb", "side": "party", "primary": True, "kind": "manual",
         "text": "THE BACK FACE: take Valadares up the cliff in the dark (by the chimney or the ledge)."},
        {"id": "survey", "side": "party", "primary": True, "kind": "manual", "hidden": True,
         "text": "THE SURVEY: Valadares stays %d seconds at each survey mark ({marks} of 3): the cold spring, the nest's rim, the watch rock." % STAY},
        {"id": "softly", "side": "party", "primary": False, "kind": "manual", "hidden": True,
         "text": "Walk softly: keep away from the sleeping sentries and the nest."},
        {"id": "silence", "side": "party", "primary": False, "kind": "manual", "hidden": True,
         "text": "A sentry woke: kill it before it cries out (%d seconds)." % ALARM},
        {"id": "flee", "side": "party", "primary": True, "kind": "manual", "hidden": True,
         "text": "Down to Mendonça's cove with Valadares and everyone you can bring ({down} down)."},
        {"id": "boat", "side": "party", "primary": True, "kind": "countdown", "clock": "boat", "hidden": True,
         "text": "Mendonça's boat leaves in {clock:boat}."},
        # ---- the nest (solo side pick or versus)
        {"id": "n_mother", "side": "nest", "primary": True, "kind": "protect", "tag": "nest_mother", "hidden": True, "text": "The Mother must live."},
        {"id": "n_sleep", "side": "nest", "primary": True, "kind": "manual", "hidden": True,
         "text": "THE NEST SLEEPS: strangers are climbing the back of the mountain in the dark. Your hunters and sentries sleep until they come close; the Mother, the grubs and the Rootmaws work on. Grow the nest."},
        {"id": "n_hunt", "side": "nest", "primary": True, "kind": "manual", "hidden": True,
         "text": "THE HUNT: the Sire is home. Kill the mapmaker, or bring the strangers under half, before they reach the river."},
    ],
    "triggers": [
        # ================================================================ THE START (both sides)
        {"id": "start", "when": {"time": 0}, "do": [
            {"spare": {"tag": "linnea", "on": True}}, {"cage": {"tag": "linnea", "on": True}},
            {"pin": {"tag": "cache", "on": True}}, {"name": {"tag": "cache", "name": "The smugglers' powder"}},
            {"name": {"tag": "nest_mother", "name": "The Mother"}},
            {"counter": {"name": "party0", "count": {"team": "party", "kind": PEOPLE}}},
            {"clock": {"name": "dawn", "secs": DAWN}}]},
        # the sentries sleep in every game (a woken pair hunts the party)
        {"id": "sentries_sleep", "when": {"time": 0.25}, "do": [
            {"sleep": {"tag": "sentry_w", "within": SENTRY_WITHIN, "by": "party", "then": {"do": "hunt", "prey_team": "party", "within": 20}}},
            {"sleep": {"tag": "sentry_e", "within": SENTRY_WITHIN, "by": "party", "then": {"do": "hunt", "prey_team": "party", "within": 20}}}]},
        {"id": "asleep", "when": {"all": [{"time": 0.25}, NO_NEST]}, "do": [
            {"sleep": {"tag": "nest_guard", "name": "nest", "within": 6, "by": "party"}},
            {"spare": {"tag": "nest_mother", "on": True}}]},
        {"id": "asleep_p", "when": {"all": [{"time": 0.25}, NEST]}, "do": [
            {"sleep": {"team": "nest", "name": "nest", "within": 6, "by": "party", "keep": True, "except_kinds": AWAKE_KINDS}},
            {"objective": {"id": "n_mother", "set": "active"}}, {"objective": {"id": "n_sleep", "set": "active"}}]},
        {"id": "patrols", "when": {"all": [{"time": 1}, NO_NEST]}, "do": [
            {"order": {"tag": "patrol_w", "do": "route", "route": ["pw_a", "pw_b"], "loop": True, "attack": True, "name": "pw"}},
            {"order": {"tag": "patrol_e", "do": "route", "route": ["pe_a", "pe_b"], "loop": True, "attack": True, "name": "pe"}},
            {"order": {"tag": "red_pack", "do": "route", "route": ["rf_a", "rf_b"], "loop": True, "attack": True, "name": "red"}}]},
        {"id": "red_prowl", "when": {"all": [{"time": 1}, NEST]}, "do": [
            {"order": {"tag": "red_pack", "do": "route", "route": ["rf_a", "rf_b"], "loop": True, "attack": True, "name": "red"}}]},
        # ---- the party's start (a person leads it)
        {"id": "intro", "when": {"all": [{"time": 1}, PARTY]}, "do": [
            {"say": ["v_1", "m_1", "tip_1"]}, {"ping": {"area": "chimney_foot"}}, {"ping": {"area": "ledge_foot"}}]},
        {"id": "guide_1", "when": {"all": [{"time": 2}, GUIDE1, PARTY]}, "do": [
            {"say": ["g_chimney"]}, {"reveal": {"area": "chimney_in", "side": "party", "secs": 900}},
            {"reveal": {"area": "chimney_top", "side": "party", "secs": 900}}, {"ping": {"area": "chimney_top"}}]},
        {"id": "guide_2", "when": {"all": [{"time": 2}, GUIDE2, PARTY]}, "delay": 8, "do": [
            {"say": ["g_ledge"]}, {"reveal": {"area": "ledge_top", "side": "party", "secs": 900}}, {"ping": {"area": "ledge_top"}}]},
        {"id": "guide_sentries", "when": {"all": [{"time": 2}, GUIDE2, PARTY]}, "delay": 16, "do": [
            {"say": ["g_sentries"]}, {"reveal": {"area": "sen_w", "side": "party", "secs": 120}}, {"reveal": {"area": "sen_e", "side": "party", "secs": 120}},
            {"ping": {"area": "sen_w"}}, {"ping": {"area": "sen_e"}}]},
        {"id": "no_guides", "when": {"all": [{"time": 2}, NOGUIDE, PARTY]}, "do": [{"say": ["v_noguide", "m_more"]}]},
        {"id": "pieter", "when": {"all": [{"time": 3}, PARTY]}, "delay": 22, "do": [{"say": ["v_drawings"]}]},
        {"id": "pieter_alive", "when": {"all": [{"fired": "pieter"}, PIETER]}, "do": [{"say": ["v_pieter"]}]},
        {"id": "pieter_lost", "when": {"all": [{"fired": "pieter"}, {"not": PIETER}]}, "do": [{"say": ["v_pieter_lost"]}]},
        {"id": "red_seen", "when": {"all": [RIVAL, {"seen": {"tag": "red_pack", "by": "party"}}]}, "do": [{"say": ["m_red"]}]},
        {"id": "cache_tip", "when": {"all": [{"time": 40}, PARTY]}, "do": [{"say": ["tip_cache"]}]},
    ] + [{"id": "prey_hp_" + d, "when": {"all": [{"time": 0.5}, NEST, {"difficulty": d}]}, "do": [{"max_hp": {"tag": "valadares", "hp": hp}}]}
         for d, hp in (("easy", 450), ("normal", 800), ("hard", 1100))] + [
        {"id": "intro_n", "when": {"all": [{"time": 1}, NEST]}, "do": [
            {"ping": {"area": "chimney_foot"}}, {"sound": {"name": "campaign/linnea_call", "area": "kin", "vol": -6}}]},
        # ================================================================ PART 1: THE BACK FACE
        {"id": "on_top", "when": {"any": [{"count": {"tag": "valadares", "area": a, "at_least": 1}} for a in ["top", "chimney_in", "chimney_top", "ledge_top"]]}, "do": [
            {"objective": {"id": "climb", "set": "done"}}, {"objective": {"id": "survey", "set": "active"}},
            {"objective": {"id": "softly", "set": "active"}}, {"say": ["v_top", "tip_marks"]},
            {"ping": {"area": "spring"}}, {"ping": {"area": "rim"}}, {"ping": {"area": "watch"}}]},
        {"id": "sentry_tip", "when": {"all": [{"fired": "on_top"}, PARTY]}, "delay": 6, "do": [{"say": ["m_sentries"]}]},
    ] + sentries("w") + sentries("e") + [
        # ================================================================ PART 2: THE SURVEY (any order)
        mark("spring", "v_spring"),
        mark("rim", "v_rim", [{"reveal": {"area": "hollow", "side": "party", "secs": 60}}, {"ping": {"area": "kin"}},
                              {"sound": {"name": "campaign/linnea_call", "area": "kin", "vol": -10}}]),
        mark("watch", "v_watch", [{"reveal": {"area": "chimney_top", "side": "party", "secs": 900}}, {"reveal": {"area": "ledge_top", "side": "party", "secs": 900}}]),
        {"id": "rim_linnea", "when": {"fired": "mark_rim"}, "delay": 5, "do": [{"say": ["v_linnea", "m_linnea"]}]},
        {"id": "rim_young", "when": {"all": [{"fired": "mark_rim"}, TAKEN]}, "delay": 12, "do": [{"say": ["v_young"]}]},
        {"id": "rim_turtle", "when": {"all": [{"fired": "mark_rim"}, EARLY]}, "delay": 16, "do": [{"say": ["v_turtle"]}]},
        # ---- the survey done: THE MAP (the same choice as a03_plateau's)
        {"id": "surveyed", "when": {"all": [{"counter": {"name": "marks", "at_least": 3}}, {"not": {"fired": "part3"}}]}, "delay": 3, "do": [
            {"objective": {"id": "survey", "set": "done"}}, {"say": ["v_done"]},
            {"choice": {"id": "map", "side": "party", "default": "drawn", "time": 30, "line": "v_choice",
                        "title": "THE MAP: the way up the cloud mountain.",
                        "options": [
                            {"id": "drawn", "label": "DRAW IT FOR THE CROWN",
                             "about": "A mapmaker's duty: the Crown must know what is here, and the way to it.",
                             "do": [{"say": ["v_drawn"]}]},
                            {"id": "withheld", "label": "WITHHOLD IT",
                             "about": "Only a sealed letter to the Church. The people near the mountain stay hidden from those who would come for profit.",
                             "do": [{"say": ["v_withheld"]}]}]}}]},
        {"id": "chosen", "when": {"any": [{"flag": {"map": "drawn"}}, {"flag": {"map": "withheld"}}]}, "do": []},
        # ================================================================ PART 3: THE NEST WAKES
        {"id": "part3", "when": {"any": [{"fired": "chosen"}, {"awake": "nest"}, {"clock_out": "dawn"}]}, "delay": 2, "do": [
            {"wake": {"name": "nest"}}, {"wake": {"name": "sentry_w"}}, {"wake": {"name": "sentry_e"}},
            {"light": {"to": "grey_dawn", "secs": 60}}, {"mist": {"sight": 0.6}},
            {"objective": {"id": "softly", "set": "hidden"}}, {"objective": {"id": "silence", "set": "hidden"}}]},
        {"id": "sire_w", "when": {"all": [{"fired": "part3"}, {"not": {"fired": "sire_e"}}, {"any": [{"count": {"tag": "valadares", "area": "west_half", "at_least": 1}},
                                                                       {"dead": "valadares"}]}]}, "do": [
            {"spawn": {"team": "nest", "kind": "tyrannosaur", "count": 1, "at": "trail_w", "tag": "sire", "name": "The Tyrant Sire"}},
            {"flag": {"sire_way": "chimney"}}, {"sound": {"name": "campaign/sire_roar", "area": "chimney_foot"}}]},
        {"id": "sire_e", "when": {"all": [{"fired": "part3"}, {"not": {"fired": "sire_w"}}]}, "do": [
            {"spawn": {"team": "nest", "kind": "tyrannosaur", "count": 1, "at": "trail_e", "tag": "sire", "name": "The Tyrant Sire"}},
            {"flag": {"sire_way": "ledge"}}, {"sound": {"name": "campaign/sire_roar", "area": "ledge_foot"}}]},
        {"id": "part3_party", "when": {"all": [{"fired": "part3"}, {"not": {"clock_out": "dawn"}}]}, "do": [
            {"objective": {"id": "dawn", "set": "hidden"}},
            {"objective": {"id": "flee", "set": "active"}}, {"objective": {"id": "boat", "set": "active"}},
            {"clock": {"name": "boat", "secs": BOAT}}, {"ping": {"area": "cove"}}]},
        {"id": "run_e", "when": {"all": [{"fired": "part3_party"}, {"flag": {"sire_way": "chimney"}}]}, "do": [
            {"say": ["n_roar", "v_run_e"]}, {"ping": {"area": "ledge_top"}}, {"ping": {"area": "chimney_top"}}]},
        {"id": "run_w", "when": {"all": [{"fired": "part3_party"}, {"flag": {"sire_way": "ledge"}}]}, "do": [
            {"say": ["n_roar_e", "v_run_w"]}, {"ping": {"area": "chimney_top"}}, {"ping": {"area": "ledge_top"}}]},
        {"id": "woke_early", "when": {"all": [{"fired": "part3"}, {"not": {"fired": "surveyed"}}, {"not": {"clock_out": "dawn"}}]}, "do": [
            {"say": ["v_woke"]}, {"objective": {"id": "survey", "set": "hidden"}}, {"objective": {"id": "softly", "set": "failed"}},
            {"flag": {"survey": "cut"}},
            {"choice": {"id": "map", "side": "party", "default": "drawn", "time": 30, "line": "v_choice_run",
                        "title": "THE MAP: what Valadares saw before the nest woke.",
                        "options": [
                            {"id": "drawn", "label": "DRAW IT FOR THE CROWN", "about": "A mapmaker's duty: the Crown must know what is here, and the way to it.", "do": []},
                            {"id": "withheld", "label": "WITHHOLD IT", "about": "Only a sealed letter to the Church. The people near the mountain stay hidden from those who would come for profit.", "do": []}]}}]},
        {"id": "full_survey", "when": {"fired": "surveyed"}, "do": [{"flag": {"survey": "full"}}]},
        {"id": "part3_nest", "when": {"all": [{"fired": "part3"}, NEST]}, "do": [
            {"objective": {"id": "n_sleep", "set": "done"}}, {"objective": {"id": "n_hunt", "set": "active"}},
            {"ping": {"area": "chimney_foot"}}, {"ping": {"area": "ledge_top"}}]},
        # dawn came first: the survey failed (Mendonca would not wait)
        {"id": "dawned_out", "when": {"all": [{"clock_out": "dawn"}, {"not": {"fired": "surveyed"}}, {"not": {"fired": "part3_party"}}]}, "do": [
            {"say": ["m_dawn"]}, {"objective": {"id": "survey", "set": "failed"}}, {"objective": {"id": "climb", "set": "failed"}}]},
        # ---- the scripted nest hunts (the party's game)
        {"id": "hunt", "when": {"all": [{"fired": "part3"}, NO_NEST, {"not": {"fired": "the_end"}}]}, "every": 3, "do": [
            {"order": {"tag": "patrol_w", "do": "hunt", "prey_team": "party", "within": 30}},
            {"order": {"tag": "patrol_e", "do": "hunt", "prey_team": "party", "within": 30}},
            {"order": {"tag": "prowlers", "do": "hunt", "prey_team": "party", "within": 30}},
            {"order": {"tag": "sire", "do": "hunt", "prey_team": "party", "within": 90}}]},
        {"id": "stir", "when": {"all": [{"fired": "part3"}, NO_NEST, {"not": {"fired": "the_end"}}]}, "delay": 8, "every": 3, "do": [
            {"order": {"tag": "nest_guard", "kind": "raptor", "do": "hunt", "prey_team": "party", "within": 22}},
            {"order": {"tag": "nest_guard", "kind": "spitter", "do": "hunt", "prey_team": "party", "within": 9}}]},
        {"id": "sire_climbs", "when": {"all": [{"fired": "part3"}, NO_NEST, {"flag": {"sire_way": "chimney"}}]}, "do": [
            {"order": {"tag": "sire", "do": "route", "route": ["chimney_foot", "chimney_in", "chimney_top", "mid_top"], "attack": True, "name": "sire_up"}}]},
        {"id": "sire_climbs_e", "when": {"all": [{"fired": "part3"}, NO_NEST, {"flag": {"sire_way": "ledge"}}]}, "do": [
            {"order": {"tag": "sire", "do": "route", "route": ["ledge_foot", "ledge_top", "mid_top"], "attack": True, "name": "sire_up"}}]},
        # the nest's prowlers: while it sleeps, two Raptors come up from the south rim every 2:00 from 2:00
        {"id": "prowl", "when": {"all": [{"time": 120}, NO_NEST, {"not": {"fired": "part3"}}, {"count": {"team": "patrol", "below": 8}}]}, "every": 120, "do": [
            {"spawn": {"team": "patrol", "kind": "raptor", "count": 2, "at": "ps", "tag": "prowlers"}},
            {"order": {"tag": "prowlers", "do": "attack", "to": "mid_top"}}, {"sound": {"name": "campaign/forest_answer", "area": "ps", "vol": -8}}]},
        {"id": "prowl_hunt", "when": {"all": [{"fired": "prowl"}, NO_NEST, {"not": {"fired": "the_end"}}]}, "every": 4, "do": [
            {"order": {"tag": "prowlers", "do": "hunt", "prey_team": "party", "within": 25}}]},
        # the boat: Valadares at the cove goes last, once the rest are aboard (or the boat must leave)
        {"id": "the_end", "when": {"all": [{"fired": "part3_party"}, {"stay": {"tag": "valadares", "area": "cove", "secs": 2}},
                                            {"any": [{"count": {"team": "party", "kind": ["musketeer", "labourer"], "below": 1}}, {"clock_out": "boat"}]}]}, "do": [
            {"counter": {"name": "down", "add": 1}},
            {"tally": {"flag": "party", "counter": "down", "of": "party0", "bands": [[0, "few"], [0.5, "some"], [1, "all"]]}},
            {"say": ["m_push", "v_end"]}, {"objective": {"id": "flee", "set": "done"}},
            {"spare": {"tag": "valadares", "on": True}}, {"pin": {"tag": "valadares", "on": True}}, {"light": {"to": "dawn", "secs": 8}},
            {"flag": {"linnea": "seen"}}, {"flag": {"crown": "not_told"}}]},
        {"id": "won", "when": {"fired": "the_end"}, "delay": 5, "do": [{"win": "party"}]},
        {"id": "boat_gone", "when": {"all": [{"clock_out": "boat"}, {"not": {"fired": "the_end"}},
                                              {"not": {"count": {"tag": "valadares", "area": "cove", "at_least": 1}}}]}, "do": [
            {"say": ["m_gone"]}, {"objective": {"id": "flee", "set": "failed"}}]},
        {"id": "hurt_v", "when": {"all": [{"hp": {"tag": "valadares", "below": 0.5}}, PARTY]}, "do": [{"say": ["m_hurt"]}]},
        # ---- the nest's hunt
        {"id": "left_count", "when": {"all": [{"fired": "part3"}, NEST, {"not": {"fired": "the_end"}}]}, "every": 1, "do": [
            {"counter": {"name": "left", "count": {"team": "party", "kind": PEOPLE}}}, {"counter": {"name": "left", "add_counter": "down"}},
            {"tally": {"flag": "left", "counter": "left", "of": "party0", "bands": [[0, "under"], [0.5, "over"]]}}]},
        {"id": "n_broken", "when": {"all": [NEST, {"flag": {"left": "under"}}, {"not": {"fired": "the_end"}}]}, "do": [
            {"objective": {"id": "n_hunt", "set": "done"}}, {"flag": {"plateau": "kept"}}, {"win": "nest"}]},
        {"id": "n_killed", "when": {"all": [NEST, {"dead": "valadares"}]}, "do": [
            {"objective": {"id": "n_hunt", "set": "done"}}, {"flag": {"plateau": "kept"}}, {"win": "nest"}]},
        {"id": "n_escaped", "when": {"all": [NEST, {"fired": "the_end"}]}, "do": [{"objective": {"id": "n_hunt", "set": "failed"}}]},
        # ================================================================ THE SCRIPTED PARTY (a person leads the nest)
        {"id": "p_up", "when": {"all": [{"time": 3}, NO_PARTY]}, "do": [
            {"order": {"tag": "valadares", "do": "route", "route": ["trail_w", "chimney_foot", "chimney_in", "chimney_top", "watch"], "name": "leg1"}},
            {"order": {"tag": "guides", "do": "follow", "leader": "valadares", "within": 3}},
            {"order": {"tag": "men", "do": "follow", "leader": "valadares", "within": 2, "fight": 5}},
            {"order": {"tag": "smugglers", "do": "follow", "leader": "valadares", "within": 3, "fight": 5}},
            {"order": {"tag": "escort", "do": "follow", "leader": "valadares", "within": 3, "fight": 6}}]},
        {"id": "p_leg2", "when": {"all": [{"fired": "mark_watch"}, NO_PARTY, {"not": {"fired": "part3"}}]}, "delay": 1, "do": [
            {"order": {"tag": "valadares", "do": "route", "route": ["rim"], "name": "leg2"}}]},
        {"id": "p_leg3", "when": {"all": [{"fired": "mark_rim"}, NO_PARTY, {"not": {"fired": "part3"}}]}, "delay": 1, "do": [
            {"order": {"tag": "valadares", "do": "route", "route": ["spring"], "name": "leg3"}}]},
    ] + [{"id": "p_down" + sfx, "when": {"all": [{"fired": "part3"}, NO_PARTY, {"flag": {"sire_way": way}}]}, "delay": 1, "do": [
            {"order": {"tag": "valadares", "do": "route", "route": route, "name": "down"}},
            {"order": {"tag": "guides", "do": "follow", "leader": "valadares", "within": 2}},
            {"order": {"tag": "men", "do": "follow", "leader": "valadares", "within": 2, "fight": 5}},
            {"order": {"tag": "smugglers", "do": "follow", "leader": "valadares", "within": 3, "fight": 5}},
            {"order": {"tag": "escort", "do": "follow", "leader": "valadares", "within": 3, "fight": 6}}]}
         for sfx, way, route in (("", "chimney", ["mid_top", "ledge_top", "ledge_foot", "trail_e", "cove"]),
                                 ("_w", "ledge", ["mid_top", "chimney_top", "chimney_in", "chimney_foot", "trail_w", "cove"]))] + [
        {"id": "p_nudge_" + mk, "when": {"all": [{"route_done": leg}, NO_PARTY, {"not": {"fired": "mark_" + mk}}, {"not": {"fired": "part3"}}]},
         "delay": 4, "every": 4, "do": [{"order": {"tag": "valadares", "do": "move", "to": mk}}]}
        for leg, mk in (("leg1", "watch"), ("leg2", "rim"), ("leg3", "spring"))] + [
        {"id": "p_board", "when": {"all": [{"fired": "part3"}, NO_PARTY, {"count": {"tag": "valadares", "area": "cove", "at_least": 1}}]}, "every": 2, "do": [
            {"order": {"tag": "men", "do": "move", "to": "cove"}}, {"order": {"tag": "smugglers", "do": "move", "to": "cove"}},
            {"order": {"tag": "escort", "do": "move", "to": "cove"}}, {"order": {"tag": "guides", "do": "move", "to": "cove"}}]},
    ],
    "speakers": {
        "king": {"name": "The King", "side": "party"},
        "valadares": {"name": "Valadares", "side": "party"},
        "mendonca": {"name": "Mendonça", "side": "party"},
        "guide": {"name": "The guide from Nazaré", "side": "party"},
        "narrator": {"name": "The Mountain", "side": "party"},
    },
    "lines": {
        # the opening
        "k_open1": {"who": "king", "text": "His report did not come to the Crown. It came to me, years later, from his own hand."},
        "k_open2": {"who": "king", "text": "No one had told the Crown what came out of that station. So he told no one either, and went himself."},
        "v_open1": {"who": "valadares", "text": "Majesty. No soldier would go with me without an order, and there was no order."},
        "v_open2": {"who": "valadares", "text": "So I paid Mendonça. He runs tobacco and salt up the rivers where the Crown's boats do not look."},
        "v_open3": {"who": "valadares", "text": "He knew the back of the mountain. We went up it at night, so no one on the river would see us."},
        "k_open_n": {"who": "king", "text": "Beasts keep no records. What follows is the nest as Valadares found it, and what it did."},
        "k_open_n2": {"who": "king", "text": "That September strangers came up the back of the mountain in the dark, while the nest slept."},
        # part 1
        "v_1": {"who": "valadares", "to": "party", "text": "Up the back face before dawn. No shots unless we must. Keep together."},
        "m_1": {"who": "mendonca", "to": "party", "text": "Two ways up, Senhor. The chimney to the west, the ledge to the east. I wait here with the boat, until dawn."},
        "tip_1": {"who": "valadares", "to": "party", "text": "We see little in the dark, and nothing sees us far. Smugglers in front: they know night work."},
        "g_chimney": {"who": "guide", "to": "party", "text": "The chimney. Narrow, but you climb it with your back to one wall. I will show you."},
        "g_ledge": {"who": "guide", "to": "party", "text": "And the ledge to the east. It runs along the cliff. Do not look down."},
        "g_sentries": {"who": "guide", "to": "party", "text": "The beasts sleep on two rocks near the top. I have seen them. Go round, not close."},
        "v_noguide": {"who": "valadares", "to": "party", "text": "No one from Nazaré would come. We find the way ourselves."},
        "m_more": {"who": "mendonca", "to": "party", "text": "Then take two more of my men. For the same price. I want my boat back whole."},
        "v_drawings": {"who": "valadares", "to": "party", "text": "I carried the drawings of the creature from the pen, so I would know her."},
        "v_pieter": {"who": "valadares", "to": "party", "text": "The doctor's boy, Pieter, drew her for me. A good hand."},
        "v_pieter_lost": {"who": "valadares", "to": "party", "text": "The doctor's boy drew her before he was lost. I carried his drawings, God rest him."},
        "m_red": {"who": "mendonca", "to": "party", "text": "Red crests in the trees. The other pack. Quiet now, and let them pass."},
        "tip_cache": {"who": "valadares", "to": "party", "text": "Mendonça's powder is by the boat. A man who has fired his shots refills there."},
        "v_top": {"who": "valadares", "to": "party", "text": "The top. Black rock, black water, and the cloud on everything."},
        "tip_marks": {"who": "valadares", "to": "party", "text": "Three marks to take: the cold spring, the rim of the hollow, the watch rock on the west edge. I stand at each a while to take my bearings. Keep the men round me."},
        "m_sentries": {"who": "mendonca", "to": "party", "text": "There are beasts asleep up here, on the rocks. Do not walk close to one. If one wakes, kill it fast, before it cries."},
        "v_sentry": {"who": "valadares", "to": "party", "text": "One is awake! Kill it before it calls the others!"},
        "v_silenced": {"who": "valadares", "to": "party", "text": "Quiet again. God be thanked. Go on."},
        "n_cry": {"who": "narrator", "to": "party", "text": "A cry went across the top, and the hollow answered it."},
        # part 2
        "v_spring": {"who": "valadares", "to": "party", "text": "The cold spring. The water runs to the smugglers' river, not to the Rio Negro. Two rivers from one mountain."},
        "v_rim": {"who": "valadares", "to": "party", "text": "The rim. Below it a hollow, and in the hollow a swamp, and something huge rooted in it."},
        "v_linnea": {"who": "valadares", "to": "party", "text": "And there, among them. The creature from the pen, twice the size now, rooted in the swamp with the rest."},
        "m_linnea": {"who": "mendonca", "to": "party", "text": "I have carried many things up rivers, Senhor. I will not carry those."},
        "v_young": {"who": "valadares", "to": "party", "text": "Young ones, many, still soft. So the pack carried her eggs up here."},
        "v_turtle": {"who": "valadares", "to": "party", "text": "Two mounds that breathe. A swamp that walked, the doctor's people said. It walked here."},
        "v_watch": {"who": "valadares", "to": "party", "text": "The watch rock. From here I see both ways down, the chimney and the ledge."},
        "v_done": {"who": "valadares", "to": "party", "text": "Three marks. I have the mountain on paper now."},
        "v_choice": {"who": "valadares", "to": "party", "text": "Now the question I asked myself on that rock: who should have this map?"},
        "v_choice_run": {"who": "valadares", "to": "party", "text": "Even running, I knew I would have to decide what to do with what I had seen."},
        "v_drawn": {"who": "valadares", "to": "party", "text": "I drew it for the Crown. That is what the Crown pays me for."},
        "v_withheld": {"who": "valadares", "to": "party", "text": "I drew it, and sealed it, for the Church alone. No man should come here for profit."},
        # part 3
        "n_roar": {"who": "narrator", "to": "party", "text": "Below the chimney something roared, and the whole hollow answered it."},
        "v_run_e": {"who": "valadares", "to": "party", "text": "He is coming up the chimney behind us! Across the top, down the ledge! To the boat!"},
        "n_roar_e": {"who": "narrator", "to": "party", "text": "On the ledge something roared, and the whole hollow answered it."},
        "v_run_w": {"who": "valadares", "to": "party", "text": "He is on the ledge! Back across the top, down the chimney! To the boat!"},
        "v_woke": {"who": "valadares", "to": "party", "text": "They are awake. Leave the survey: down, to the boat!"},
        "m_hurt": {"who": "mendonca", "to": "party", "text": "Senhor, you are bleeding! Let my men stand between you and them!"},
        "m_dawn": {"who": "mendonca", "to": "party", "text": "It is light, Senhor. The Crown's boats will be on the river. I cannot wait."},
        "m_push": {"who": "mendonca", "to": "party", "text": "In! Push off! Row!"},
        "v_end": {"who": "valadares", "to": "party", "text": "We pushed off as the sky went grey behind the mountain."},
        "m_gone": {"who": "mendonca", "to": "party", "text": "I am going, Senhor! I cannot hold the boat!"},
        # the ending: the party's
        "v_end1": {"who": "valadares", "text": "We came down to the river with what we had. The rest is still up there."},
        "v_end_all": {"who": "valadares", "text": "Every man who went up came down. I thank God for it in this report."},
        "v_end_some": {"who": "valadares", "text": "Not every man came down. Their names are at the end of this report."},
        "v_end_few": {"who": "valadares", "text": "Few of us came down. I write their names first, before the map."},
        "v_end_drawn": {"who": "valadares", "text": "The map is enclosed, Majesty. The way up, the marks, the nest. The Crown should know, even if I went without its leave."},
        "v_end_withheld": {"who": "valadares", "text": "The map is not enclosed. I have sealed it for the Holy See. Forgive me."},
        "v_end_cut": {"who": "valadares", "text": "My survey is unfinished. The nest woke before I could take every mark."},
        "v_end_linnea": {"who": "valadares", "text": "I saw her, Majesty: the doctor's creature, grown, rooted among the others in the hollow. He never tamed her. He only caged her."},
        "k_end1": {"who": "king", "text": "He went without leave, and paid smugglers. He did it because no one else would go. I do not blame him."},
        "k_end_drawn": {"who": "king", "text": "His map came to the Crown late, but it came. Others bought copies of it from a clerk. That was not his doing."},
        "k_end_withheld": {"who": "king", "text": "The Church kept his map. The doctor found the way up without it, by a longer road."},
        # the ending: the nest's
        "k_end_n1": {"who": "king", "text": "That is not how it went. Valadares came down the mountain, and his report came to me."},
        "k_end_n2": {"who": "king", "text": "Had the nest caught him, we would have known nothing of that mountain until it came down to us."},
    },
    "stills": {
        "rome": {"image": STILL % "b01_01", "caption": "Rome, the present. The King with the mapmaker's report."},
        "river": {"image": STILL % "a03b_01", "caption": "The smugglers' river under the back of the cloud mountain, September 2767."},
        "chimney": {"image": STILL % "a03b_02", "caption": "The climb, by the chimney, at night."},
        "sentry": {"image": STILL % "a03b_03", "caption": "A sentry asleep on its rock."},
        "map": {"image": STILL % "a03b_04", "caption": "The map, by a hooded lantern."},
        "flight": {"image": STILL % "a03b_05", "caption": "Down to the boat at dawn."},
    },
    "opening": {
        "party": [
            {"still": "rome", "lines": ["k_open1", "k_open2"]},
            {"still": "river", "lines": ["v_open1", "v_open2"]},
            {"still": "chimney", "lines": ["v_open3"]},
        ],
        "nest": [
            {"still": "rome", "lines": ["k_open_n"]},
            {"still": "sentry", "lines": ["k_open_n2"]},
        ],
    },
    "ending": {
        "party": [
            {"still": "flight", "lines": ["v_end1",
                                         {"id": "v_end_all", "if": {"flag": {"party": "all"}}},
                                         {"id": "v_end_some", "if": {"flag": {"party": "some"}}},
                                         {"id": "v_end_few", "if": {"flag": {"party": "few"}}},
                                         {"id": "v_end_cut", "if": {"flag": {"survey": "cut"}}}]},
            {"still": "map", "lines": [{"id": "v_end_drawn", "if": {"flag": {"map": "drawn"}}},
                                      {"id": "v_end_withheld", "if": {"flag": {"map": "withheld"}}}]},
            {"still": "sentry", "lines": ["v_end_linnea"]},
            {"still": "rome", "lines": ["k_end1",
                                       {"id": "k_end_drawn", "if": {"flag": {"map": "drawn"}}},
                                       {"id": "k_end_withheld", "if": {"flag": {"map": "withheld"}}}]},
        ],
        "nest": [
            {"still": "sentry", "lines": ["k_end_n1"]},
            {"still": "rome", "lines": ["k_end_n2"]},
        ],
    },
    "briefing": {
        "party": {"still": "river", "text": [
            "The back of the cloud mountain, September 2767. The Crown was not told. You are Valadares, the Crown's mapmaker, with two of your own men, Mendonça's smugglers and whoever came from Nazaré.",
            "Climb the back face at night, slip past the sleeping sentries, take the three survey marks, decide what becomes of the map, and come down to the boat before dawn.",
            "Valadares must live. If a sentry wakes, kill it fast."]},
        "nest": {"still": "sentry", "text": [
            "The cloud mountain, September 2767. You are the nest: the Mother in her hollow, her grubs and Rootmaws, her hunters and sentries asleep. The Sire is away.",
            "Strangers are climbing the back of your mountain in the dark. Let them come. When the Sire is home, hunt them: kill the mapmaker, or bring them under half, before they reach the river."]},
    },
    "debrief": {
        "party": {"still": "flight", "title": "Down the back of the mountain",
                  "text": "Valadares came down the back of the plateau with his survey. The Crown had not sent him. He saw the creature from the pen up there, grown, among the others.",
                  "text_if": [
                      {"if": {"flag": {"map": "drawn"}}, "text": "He drew the map for the Crown."},
                      {"if": {"flag": {"map": "withheld"}}, "text": "He sealed the map for the Church alone."},
                      {"if": {"flag": {"party": "all"}}, "text": "Every man came down: {down} of {party0}."},
                      {"if": {"flag": {"party": "some"}}, "text": "{down} of {party0} came down."},
                      {"if": {"flag": {"party": "few"}}, "text": "Only {down} of {party0} came down."}]},
        "nest": {"still": "sentry", "title": "The mountain keeps its own",
                 "text": "The strangers did not come down. The nest sleeps again in the cloud."},
    },
    "next": {"party": [{"if": {"flag": {"map": "withheld"}}, "id": "a05b_long_way"}, {"id": "a05_specimens"}], "nest": ""},
}


# THE ROSTER LADDER: the a03 slot's step (B2: the nest's Venom Sire + Spitters; the story keeps the Sire away)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import roster_ladder
roster_ladder.apply(M, "a03_plateau", story_deny={"nest": ["tyrannosaur"]})

out = os.path.join(ROOT, "campaign", "missions", "a03b_smugglers.json")
with open(out, "w") as f:
    json.dump(M, f, indent="\t", ensure_ascii=False)
print("wrote", os.path.normpath(out), len(M["triggers"]), "triggers", len(M["lines"]), "lines")
