#!/usr/bin/env python3
"""Writes campaign/missions/a04b_barges.json and its Portuguese and Spanish (tools/i18n/campaign/a04b_barges.txt: every text
here is written as T(english, pt, es)): Act 1's "The Barge Workshops", the STORY TREE's other a04 (docs/campaign_act1_tree.md
"a04"; what was built: docs/campaign_a04b_build.md). It stands for a04_visit ("branch_of"): later missions read its flags
as a04_visit's.
  python3 tools/campaign/make_bamberg_map.py && python3 tools/campaign/make_a04b_mission.py && python3 tools/i18n_build.py
EVERY LINE IS A PLACEHOLDER for the owner to rewrite.

Opened when a02's THE LINE was FELL_BACK: the guild left Fürth to the soldiers and went down the Regnitz to Bamberg on
barges, tools and children together. Eighteen months on (autumn 2769) the guild works ON THE BARGES, moored in the
Prince-Bishop's harbour; the Roman College sends Father Ferrer, and he comes aboard. He tells it (a Crown-side narrator,
truthful); the King frames it. The sides and teams as a04: visit (party PURPLE p1, guild BLUE co-op p2, works scripted),
machine (RED; versus p2, else scripted).
  PART 1, ABOARD: six workshops on six barges moored at six piers; Ferrer STAYS a few seconds on each. A barge takes the
    Father and three more: with five or more of his party aboard, the bargemaster puts them off and nothing counts. Two
    barges show the signs (a Winder winding another; the Assembly's pamphlets). Hollweg called away at the third; then
    who finds the stop-works taken out is the VERSION: Jakob (alive), Greta Lanz of Nuremberg (Jakob lost, the people
    saved), or Jakob's old log in Hollweg's cabin (Jakob lost, the drawings saved). Before dusk.
  PART 2, ALONG THE BANKS: the night Winder goes over the bridges and along the island's quays; keep it within 8 tiles,
    never closer than 3. Where it ends (the meshing) is the VERSION's ground (version_data): the old timber yard on the
    island's tip (the pattern: the flaw in the drawings) or the salvage quay (the people: the red parts salvaged off the
    river).
  PART 3, THE RIOT: the broken ones march for the town's south gate and the machine's ground up the valley; hold the
    gate. THE CHOICE, THE BROKEN ONES: exactly a04's (id "broken", melted / kept, default kept, side visit).
THE VERSIONS (both a04 and a04b, "versions"): c01 `jakob` (and a02's) alive / lost x c01 `gate` pattern / people.
VERSUS ONLY (no solo mirror), as a04.
"""
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
STILL = "res://campaign/stills/%s.jpg"
MID = "a04b_barges"
TR = []          # [(en, pt, es)] in order, for tools/i18n/campaign/a04b_barges.txt


def T(en, pt, es):
    TR.append((en, pt, es))
    return en


def past(key, value):
    return {"past": {key: value}}


def notpast(key, value):
    return {"not": past(key, value)}


# ---------------------------------------------------------------- the versions (the same four as a04's)
JAKOB = {"all": [notpast("a02_furth.jakob", "lost"), notpast("c01_thirteenth.jakob", "lost")]}
NO_JAKOB = {"not": JAKOB}
PEOPLE = past("c01_thirteenth.gate", "people")
VER_PICK = [{"if": {"all": [NO_JAKOB, PEOPLE]}, "id": "lost_people"}, {"if": NO_JAKOB, "id": "lost_pattern"},
            {"if": PEOPLE, "id": "jakob_people"}]
# (the same versions decided from the menu, for the opening's lines: "version" is known only once the match is set up)
PATTERN = {"not": PEOPLE}
BEFORE = {"jakob_pattern": {"all": [JAKOB, PATTERN]}, "jakob_people": {"all": [JAKOB, PEOPLE]},
          "lost_pattern": {"all": [NO_JAKOB, PATTERN]}, "lost_people": {"all": [NO_JAKOB, PEOPLE]}}
V_JAKOB = {"version": ["jakob_pattern", "jakob_people"]}
V_LOST = {"version": ["lost_pattern", "lost_people"]}
V_PATTERN = {"version": ["jakob_pattern", "lost_pattern"]}
V_PEOPLE = {"version": ["jakob_people", "lost_people"]}
V_LOG = {"version": "lost_pattern"}
V_GRETA = {"version": "lost_people"}
LYON_KNOWN = {"any": [past("a01_presses.printer", "taken")] + [past("a01_presses.lyon", v) for v in ("calm", "sullen", "risen")]}
LYON_UNKNOWN = {"not": LYON_KNOWN}
VISIT = {"playing": "visit"}
MACHINE = {"playing": "machine"}
NO_MACHINE = {"not": MACHINE}
LIVE = {"not": {"fired": "the_end"}}

# ---------------------------------------------------------------- the six barges (guild buildings on the piers' ends)
PIERS = [12, 17, 22, 27, 32, 37]                       # (make_bamberg_map.py: each pier's top row, 4 rows of land)
SHOPS = [("movement_works", ""), ("escapement", "wind"), ("cog_press", ""), ("mainspring", ""), ("cog_press", "print"),
         ("heavy_works", "")]
INSPECT_SECS = 10
CROWD = 5                   # this many of the Father's party on one barge (him counted) and the bargemaster puts them off
DUSK = 540                  # seconds for the inspection (NORMAL; EASY x1.25, HARD x0.85)
DAWN = 420                  # seconds for the night
RIOT = {"easy": (4, 1, 2), "normal": (6, 2, 2), "hard": (8, 2, 2)}      # the broken ones at the meshing: Clock Soldiers, Springers, Winders
SHIFT = {"easy": (2, 1), "normal": (4, 1), "hard": (5, 2)}             # the press barge's night shift: Clock Soldiers, Springers
PEOPLE_MORE = 2             # the people's versions: two more with salvaged red parts
LOST_WIN = 6
GATHER = 35
WAVE_GAP = 20
ESCORT = 7                  # the Prince-Bishop's musketeers lent to the Father
RIOT_ROUTE = ["riot_a", "riot_b", "quay_s", "gap", "meadow"]


def ws_area(i):
    return [74, PIERS[i], 8, 4]


def shop_units():
    out = []
    for i, (k, sign) in enumerate(SHOPS):
        if sign == "wind":
            out.append({"team": "works", "kind": "winder", "count": 2, "at": "ws_%d" % (i + 1), "tag": "pair", "order": "hold", "fixed": True})
            out.append({"team": "works", "kind": "clock_soldier", "count": 1, "at": "ws_%d" % (i + 1), "tag": "pair", "order": "hold", "fixed": True})
    return out


def shop_triggers():
    tr = []
    for i, (k, sign) in enumerate(SHOPS):
        n = i + 1
        say = {"": ["f_ws%d" % n], "wind": ["f_wind", "h_wind", "f_wind2"], "print": ["f_print", "h_print"]}[sign]
        crowd = {"count": {"team": "party", "area": "ws_%d" % n, "at_least": CROWD}}
        tr.append({"id": "ws_%d" % n, "when": {"all": [{"stay": {"tag": "ferrer", "area": "ws_%d" % n, "secs": INSPECT_SECS}}, {"not": crowd}, LIVE]},
                   "do": [{"counter": {"name": "inspected", "add": 1}}, {"say": say}]})
        # THE CRAMPED DECKS: too many aboard, the bargemaster puts them off (and the stay does not count while they are)
        tr.append({"id": "crowd_%d" % n, "when": {"all": [crowd, {"not": {"fired": "ws_%d" % n}}, VISIT, LIVE]}, "every": 20, "times": 2,
                   "do": [{"say": ["b_crowd"]}, {"ping": {"area": "ws_%d" % n}}]})
    tr.append({"id": "print_type", "when": {"all": [{"fired": "ws_5"}, LYON_KNOWN]}, "delay": 8, "do": [{"say": ["f_type"]}]})
    tr.append({"id": "print_plain", "when": {"all": [{"fired": "ws_5"}, LYON_UNKNOWN]}, "delay": 8, "do": [{"say": ["f_type_no"]}]})
    return tr


def riot_units():
    out = []
    for d, (cs, sp, wd) in RIOT.items():
        for kind, n, wave in (("clock_soldier", cs, "wave_1"), ("springer", sp, "wave_2"), ("winder", wd, "wave_2")):
            out.append({"spawn": {"team": "works", "kind": kind, "count": n, "at": "bank", "tag": "broken", "tags": [wave], "order": "hold",
                                  "fixed": True, "if": {"difficulty": d}}})
    for d, (cs, sp) in SHIFT.items():
        for kind, n in (("clock_soldier", cs), ("springer", sp)):
            out.append({"spawn": {"team": "works", "kind": kind, "count": n, "at": "shift", "tag": "broken", "tags": ["shift", "wave_3"], "order": "hold",
                                  "fixed": True, "if": {"difficulty": d}}})
    out.append({"spawn": {"team": "works", "kind": "clock_soldier", "count": PEOPLE_MORE, "at": "bank", "tag": "broken", "tags": ["salvaged", "wave_2"],
                          "order": "hold", "fixed": True, "if": V_PEOPLE}})
    return out


# the night Winder's way and the meshing, by the version (version_data moves the areas: one script, two places)
AREAS_PATTERN = dict(
    # leg 1 up the quay and over the upper bridge; leg 2 down the island's east quay; leg 3 through the lanes to THE OLD
    # TIMBER YARD on the island's south tip (the meshing): the riot comes back over the lower bridge and down to the gate
    w_a=[77, 5, 3, 3], w_b=[63, 5, 3, 3], w_c=[66, 24, 3, 3], w_d=[62, 40, 3, 2], w_e=[48, 40, 2, 2],
    bank=[45, 44, 7, 5], mesh_at=[48, 46, 2, 2], bank_watch=[40, 38, 16, 14], riot_a=[61, 45, 3, 2], riot_b=[73, 46, 3, 3],
)
AREAS_PEOPLE = dict(
    # leg 1 down the quay and over the lower bridge; leg 2 along the island's west quay (Little Venice); leg 3 up the
    # island and over the upper bridge to the salvage quay (north)
    w_a=[82, 44, 3, 3], w_b=[62, 46, 3, 3], w_c=[41, 30, 3, 3], w_d=[60, 4, 3, 3], w_e=[77, 6, 2, 2],
    bank=[82, 2, 7, 5], mesh_at=[86, 5, 2, 2], bank_watch=[78, 1, 14, 10], riot_a=[83, 26, 3, 3], riot_b=[83, 38, 3, 3],
)

M = {
    "id": MID,
    "branch_of": "a04_visit",
    "title": T("The Barge Workshops", "As Oficinas nas Barcaças", "Los Talleres en las Barcazas"),
    "summary": T("Bamberg, autumn 2769. The guild left Fürth and works on barges in the bishop's harbour. The Roman College sends Father Ferrer, and he comes aboard.",
                 "Bamberg, outono de 2769. A guilda deixou Fürth e trabalha em barcaças no porto do bispo. O Colégio Romano envia o Padre Ferrer, e ele sobe a bordo.",
                 "Bamberg, otoño de 2769. El gremio dejó Fürth y trabaja en barcazas en el puerto del obispo. El Colegio Romano envía al Padre Ferrer, y él sube a bordo."),
    "map": "campaign:bamberg_barges",
    "voice": "a04b",
    "light": "day",
    "expansion_spots": False,
    "manual_end": True,
    "difficulty": {"easy": {"clocks": 1.25, "spawns": 0.75}, "hard": {"clocks": 0.85, "spawns": 1.25}},
    "versions": {
        "pick": VER_PICK,
        "default": "jakob_pattern",
        "labels": {
            "jakob_pattern": T("JAKOB AND THE DRAWINGS: Jakob came down the river with the guild, and so did the Perpetual's drawings.",
                               "JAKOB E OS DESENHOS: Jakob desceu o rio com a guilda, e os desenhos do Perpétuo também.",
                               "JAKOB Y LOS DIBUJOS: Jakob bajó el río con el gremio, y los dibujos del Perpetuo también."),
            "jakob_people": T("JAKOB AND THE PEOPLE: Jakob came down the river, and Nuremberg's people with him. The drawings were left behind.",
                              "JAKOB E O POVO: Jakob desceu o rio, e o povo de Nuremberg com ele. Os desenhos ficaram para trás.",
                              "JAKOB Y LA GENTE: Jakob bajó el río, y la gente de Núremberg con él. Los dibujos se quedaron atrás."),
            "lost_pattern": T("THE DRAWINGS WITHOUT JAKOB: Jakob is gone. Hollweg keeps the drawings, and Jakob's old log.",
                              "OS DESENHOS SEM JAKOB: Jakob já não está. Hollweg guarda os desenhos, e o velho registo de Jakob.",
                              "LOS DIBUJOS SIN JAKOB: Jakob ya no está. Hollweg guarda los dibujos, y el viejo registro de Jakob."),
            "lost_people": T("THE PEOPLE WITHOUT JAKOB: Jakob is gone. Nuremberg's people work the barges, and one of them finds what was hidden.",
                             "O POVO SEM JAKOB: Jakob já não está. O povo de Nuremberg trabalha nas barcaças, e um deles encontra o que estava escondido.",
                             "LA GENTE SIN JAKOB: Jakob ya no está. La gente de Núremberg trabaja en las barcazas, y uno de ellos encuentra lo escondido."),
        },
    },
    "version_data": {
        "jakob_people": {"areas": dict(AREAS_PEOPLE)},
        "lost_people": {"areas": dict(AREAS_PEOPLE)},
    },
    "modes": ["solo", "coop", "versus"],
    "sides": [
        {"id": "visit", "name": T("Father Ferrer's Visit", "A Visita do Padre Ferrer", "La Visita del Padre Ferrer"),
         "about": T("The Roman College's inspector, his lay brothers and the Prince-Bishop's musketeers, with Meister Hollweg's guild on its barges.",
                    "O inspetor do Colégio Romano, os seus irmãos leigos e os mosqueteiros do Príncipe-Bispo, com a guilda do Mestre Hollweg nas suas barcaças.",
                    "El inspector del Colegio Romano, sus hermanos legos y los mosqueteros del Príncipe-Obispo, con el gremio del maestro Hollweg en sus barcazas.")},
        {"id": "machine", "name": T("The Machine", "A Máquina", "La Máquina"),
         "about": T("Nuremberg's masters. Their gear ground has crept down the Regnitz valley to Bamberg's south gate.",
                    "Os senhores de Nuremberg. O seu terreno de engrenagens desceu o vale do Regnitz até à porta sul de Bamberg.",
                    "Los amos de Núremberg. Su terreno de engranajes ha bajado por el valle del Regnitz hasta la puerta sur de Bamberg.")},
    ],
    "teams": [
        {"id": "party", "side": "visit", "faction": "crown", "colour": 4, "start": "none", "camera": "town", "gold": 0, "powder": 300,
         "control": {"solo": "p1", "coop": "p1", "versus": "p1"}},
        {"id": "guild", "side": "visit", "faction": "clockwork", "colour": 0, "start": "standard", "hall": [92, 22], "hall_tag": "honest",
         "camera": "yard", "gold": 300, "control": {"solo": "script", "coop": "p2", "versus": "script"}},
        {"id": "works", "side": "visit", "faction": "clockwork", "colour": 6, "start": "none", "camera": "yard",
         "control": {"solo": "script", "coop": "script", "versus": "script"}},
        {"id": "machine", "side": "machine", "faction": "clockwork", "colour": 1, "start": "none", "camera": "meadow", "gold": 0,
         "roster": {"deny": ["cog_press", "mainspring", "cuckoo_house", "cuckoo", "great_winder", "brass_serpent", "serpent_gear_s",
                             "serpent_gear_b", "ballista"]},
         "control": {"solo": "script", "coop": "script", "versus": "p2"}},
    ],
    "areas": dict(
        {**{"ws_%d" % (i + 1): ws_area(i) for i in range(6)}, **AREAS_PATTERN},
        town=[48, 3, 12, 6], yard=[85, 12, 18, 30], cabin=[82, 9, 3, 3], quay=[82, 12, 3, 30],
        w_start=[80, 18, 2, 2], shift=[78, 32, 4, 4],
        lower_bridge=[64, 45, 10, 4], quay_s=[82, 47, 6, 4], gap=[84, 52, 6, 4], gap_post=[76, 43, 20, 10], inside_s=[84, 48, 6, 4],
        upper_bridge=[76, 4, 4, 4], meadow_ground=[66, 58, 38, 12], meadow=[78, 63, 16, 6], gate_post=[83, 48, 8, 3],
        link_w=[74, 62, 2, 2], link_e=[98, 62, 2, 2], link_s=[80, 68, 2, 2],
    ),
    "counters": {"inspected": {"start": 0, "of": 6}, "riot": {"start": 0}, "lost_to_machine": {"start": 0}, "dark": {"start": 0},
                 "turning": {"start": 0}, "spotted": {"start": 0}},
    "exits": [{"area": "meadow_ground", "tag": "rioters", "counter": "lost_to_machine", "after": "riot"}],
    "units": [
        # ---- Ferrer's party (the player): from the Dominicans' house on the island
        {"team": "party", "kind": "missionary", "as": "ferrer_visit", "count": 1, "at": "town", "tag": "ferrer", "tags": ["shadow"]},
        {"team": "party", "kind": "missionary", "as": "lay_brother", "count": 2, "at": "town", "tag": "brothers", "tags": ["shadow"], "fixed": True},
        {"team": "party", "kind": "musketeer", "count": ESCORT, "at": "town", "tag": "escort", "tags": ["shadow"], "fixed": True},
        # the town watch: at the south gate and the upper bridge
        {"team": "party", "kind": "musketeer", "count": 4, "at": "gate_post", "tag": "gap_men", "order": "hold", "fixed": True},
        {"team": "party", "kind": "musketeer", "count": 3, "at": "upper_bridge", "tag": "gate_men", "order": "hold", "fixed": True},
        # ---- the guild (the Honest One, its presses and Winders: the standard start in the gardens)
        {"team": "guild", "kind": "missionary", "as": "hollweg", "count": 1, "at": [82, 6], "tag": "hollweg"},
        {"team": "guild", "kind": "labourer", "as": "jakob", "count": 1, "at": [83, 30], "tag": "jakob", "if": V_JAKOB},
        {"team": "guild", "kind": "labourer", "as": "citizen", "name": T("Greta Lanz", "Greta Lanz", "Greta Lanz"), "count": 1, "at": [84, 34],
         "tag": "greta", "if": V_GRETA},
        # Nuremberg's people on the barges (the people's versions: the gate saved them)
        {"team": "guild", "kind": "labourer", "as": "citizen", "count": 4, "at": "yard", "tag": "nurembergers", "if": V_PEOPLE},
        {"team": "guild", "kind": "clock_soldier", "count": 4, "at": "cabin", "tag": "g_guard"},
        {"team": "guild", "kind": "clock_soldier", "count": 2, "at": [84, 42], "tag": "g_line", "order": "hold"},
        {"team": "guild", "kind": "springer", "count": 2, "at": [84, 42], "tag": "g_line", "order": "hold"},
        {"team": "guild", "kind": "pendulum", "count": 1, "at": [87, 42], "tag": "g_pendulum", "order": "hold"},
    ] + shop_units() + [
        # ---- the machine: a garrison on its meadow ground (a person's army in versus)
        {"team": "machine", "kind": "clock_soldier", "count": 4, "at": "meadow", "tag": "m_guard", "order": "hold", "if": NO_MACHINE},
        {"team": "machine", "kind": "clock_soldier", "count": 6, "at": "meadow", "tag": "m_start", "if": MACHINE},
        {"team": "machine", "kind": "springer", "count": 2, "at": "meadow", "tag": "m_start", "if": MACHINE},
        {"team": "machine", "kind": "winder", "count": 3, "at": "meadow", "tag": "m_start", "if": MACHINE},
    ],
    "buildings": [
        {"team": "machine", "kind": "clocktower", "at": [86, 64], "tag": "seed_meadow"},
        {"team": "machine", "kind": "regulator", "at": "link_w", "tag": "links"},
        {"team": "machine", "kind": "regulator", "at": "link_e", "tag": "links"},
        {"team": "machine", "kind": "regulator", "at": "link_s", "tag": "links"},
        {"team": "machine", "kind": "movement_works", "at": [94, 65], "tag": "m_works", "if": MACHINE},
    ] + [{"team": "guild", "kind": s[0], "at": [75, PIERS[i]], "tag": "shop_%d" % (i + 1), "tags": ["shops"]} for i, s in enumerate(SHOPS)],
    "objectives": [
        {"id": "inspect", "side": "visit", "primary": True, "kind": "manual",
         "text": T("Inspect the six barges: {inspected} of 6. Take Father Ferrer aboard each and keep him there a few seconds. A barge holds him and three more.",
                   "Inspecione as seis barcaças: {inspected} de 6. Leve o Padre Ferrer a bordo de cada uma e mantenha-o lá alguns segundos. Uma barcaça leva-o a ele e mais três.",
                   "Inspecciona las seis barcazas: {inspected} de 6. Lleva al Padre Ferrer a bordo de cada una y mantenlo allí unos segundos. Una barcaza lo lleva a él y a tres más.")},
        {"id": "dusk", "side": "visit", "primary": False, "kind": "countdown", "clock": "dusk",
         "text": T("The guild ties up at dusk: {clock:dusk}.", "A guilda amarra ao anoitecer: {clock:dusk}.", "El gremio amarra al anochecer: {clock:dusk}.")},
        {"id": "jakob_bin", "side": "visit", "primary": True, "kind": "manual", "hidden": True,
         "text": T("Jakob wants a word with the Father, away from his master.", "Jakob quer falar com o Padre, longe do seu mestre.",
                   "Jakob quiere hablar con el Padre, lejos de su maestro.")},
        {"id": "greta_bin", "side": "visit", "primary": True, "kind": "manual", "hidden": True,
         "text": T("Greta Lanz, a clockmaker's widow from Nuremberg, wants a word with the Father.",
                   "Greta Lanz, viúva de um relojoeiro de Nuremberg, quer falar com o Padre.",
                   "Greta Lanz, viuda de un relojero de Núremberg, quiere hablar con el Padre.")},
        {"id": "log", "side": "visit", "primary": True, "kind": "reach", "area": "cabin", "tag": "ferrer", "secs": 6, "hidden": True,
         "text": T("Read Jakob's old log in Hollweg's cabin, on the quay's north end.", "Leia o velho registo de Jakob na cabine de Hollweg, no extremo norte do cais.",
                   "Lee el viejo registro de Jakob en la cabina de Hollweg, en el extremo norte del muelle.")},
        {"id": "ferrer", "side": "visit", "primary": True, "kind": "protect", "tag": "ferrer",
         "text": T("Father Ferrer must live.", "O Padre Ferrer tem de viver.", "El Padre Ferrer debe vivir.")},
        {"id": "hollweg", "side": "visit", "primary": True, "kind": "protect", "tag": "hollweg",
         "text": T("Meister Hollweg must live.", "O Mestre Hollweg tem de viver.", "El maestro Hollweg debe vivir.")},
        {"id": "jakob", "side": "visit", "primary": False, "kind": "protect", "tag": "jakob", "hidden": True,
         "text": T("Jakob must live.", "Jakob tem de viver.", "Jakob debe vivir.")},
        {"id": "follow", "side": "visit", "primary": True, "kind": "manual", "hidden": True,
         "text": T("Follow the night Winder along the banks. Keep it within 8 tiles, and never closer than 3, or it turns back.",
                   "Siga o Enrolador da noite pelas margens. Mantenha-o a menos de 8 casas, e nunca a menos de 3, ou ele volta para trás.",
                   "Sigue al Dador de cuerda nocturno por las orillas. Mantenlo a menos de 8 casillas, y nunca a menos de 3, o se da la vuelta.")},
        {"id": "dawn", "side": "visit", "primary": False, "kind": "countdown", "clock": "dawn", "hidden": True,
         "text": T("Dawn in {clock:dawn}.", "Amanhece em {clock:dawn}.", "Amanece en {clock:dawn}.")},
        {"id": "watch", "side": "visit", "primary": True, "kind": "manual", "hidden": True,
         "text": T("Watch from the quay: bring the Father near where the Winder stopped.", "Observe do cais: leve o Padre para perto de onde o Enrolador parou.",
                   "Observa desde el muelle: lleva al Padre cerca de donde se paró el Dador de cuerda.")},
        {"id": "riot", "side": "visit", "primary": False, "kind": "manual", "hidden": True,
         "text": T("Stop the broken automata before they go out of the south gate to the machine's ground. Lost to the machine: {lost_to_machine}.",
                   "Detenha os autómatos quebrados antes que saiam pela porta sul para o terreno da máquina. Perdidos para a máquina: {lost_to_machine}.",
                   "Detén a los autómatas rotos antes de que salgan por la puerta sur al terreno de la máquina. Perdidos para la máquina: {lost_to_machine}.")},
        {"id": "gather", "side": "visit", "primary": False, "kind": "countdown", "clock": "gather", "hidden": True,
         "text": T("The broken ones march in {clock:gather}: down the quay to the south gate. Hold the gate.",
                   "Os quebrados marcham em {clock:gather}: pelo cais abaixo até à porta sul. Defenda a porta.",
                   "Los rotos marchan en {clock:gather}: muelle abajo hasta la puerta sur. Defiende la puerta.")},
        {"id": "m_take", "side": "machine", "primary": True, "kind": "manual",
         "text": T("Kill Father Ferrer, or bring 6 of the guild's broken automata out of the south gate to your ground: {lost_to_machine} of 6. They wake at night.",
                   "Mate o Padre Ferrer, ou traga 6 dos autómatos quebrados da guilda pela porta sul até ao seu terreno: {lost_to_machine} de 6. Acordam de noite.",
                   "Mata al Padre Ferrer, o trae 6 de los autómatas rotos del gremio por la puerta sur hasta tu terreno: {lost_to_machine} de 6. Despiertan de noche.")},
    ],
    "triggers": [
        # ================================================================ THE START
        {"id": "setup", "when": {"time": 0.5}, "do": [{"spare": {"tag": "pair", "on": True}}, {"spare": {"tag": "shops", "on": True}},
                                                     {"spare": {"tag": "nurembergers", "on": True}}, {"spare": {"tag": "greta", "on": True}}]},
        {"id": "spare_meadow", "when": {"all": [{"time": 0.5}, NO_MACHINE]}, "do": [{"spare": {"tag": "seed_meadow", "on": True}}, {"spare": {"tag": "links", "on": True}}]},
        {"id": "intro", "when": {"all": [{"time": 1.5}, VISIT]}, "do": [
            {"say": ["f_1", "h_1", "b_tip1"]}, {"ping": {"area": "upper_bridge"}}, {"ping": {"area": "ws_1"}},
            {"order": {"tag": "hollweg", "do": "follow", "leader": "ferrer", "within": 3}}]},
        {"id": "intro_people", "when": {"all": [{"fired": "intro"}, V_PEOPLE]}, "delay": 14, "do": [{"say": ["f_people0"]}]},
        {"id": "intro_m", "when": {"all": [{"time": 1.5}, MACHINE]}, "do": [
            {"say": ["m_intro", "m_tip"]}, {"give": {"team": "machine", "gold": 400, "tension": 150}}, {"ping": {"area": "gap"}}]},
        {"id": "dusk_clock", "when": {"time": 1}, "do": [{"clock": {"name": "dusk", "secs": DUSK}}]},
        {"id": "tip_pend", "when": {"fired": "intro"}, "delay": 30, "do": [{"say": ["h_heavy"]}, {"ping": {"tag": "g_pendulum"}}]},
        # ================================================================ PART 1: ABOARD
    ] + shop_triggers() + [
        {"id": "called_away", "when": {"all": [{"counter": {"name": "inspected", "at_least": 3}}, LIVE]}, "do": [
            {"order": {"tag": "hollweg", "do": "move", "to": "cabin"}}]},
        {"id": "call_j", "when": {"all": [{"fired": "called_away"}, V_JAKOB, {"not": {"dead": "jakob"}}]}, "do": [{"say": ["j_call"]}]},
        {"id": "call_n", "when": {"all": [{"fired": "called_away"}, {"any": [V_LOST, {"dead": "jakob"}]}]}, "do": [{"say": ["n_call"]}]},
        # Jakob alive: he found them in the Escapement barge's bilge
        {"id": "jakob_comes", "when": {"all": [{"fired": "called_away"}, V_JAKOB, {"not": {"dead": "jakob"}}]}, "delay": 4, "do": [
            {"objective": {"id": "jakob_bin", "set": "active"}}, {"say": ["j_word"]},
            {"order": {"tag": "jakob", "do": "follow", "leader": "ferrer", "within": 1}}, {"ping": {"tag": "jakob"}}]},
        {"id": "jakob_obj", "when": {"all": [{"time": 0.5}, V_JAKOB, VISIT]}, "do": [{"objective": {"id": "jakob", "set": "active"}}]},
        {"id": "jakob_told", "when": {"all": [{"fired": "jakob_comes"}, {"near": {"tag": "jakob", "to": "ferrer", "within": 2}}]}, "do": [
            {"say": ["j_bin", "f_bin", "j_bin2"]}, {"objective": {"id": "jakob_bin", "set": "done"}}, {"flag": {"stopworks": "found"}},
            {"order": {"tag": "jakob", "do": "move", "to": "cabin"}}]},
        {"id": "jakob_gone_p1", "when": {"all": [{"fired": "called_away"}, V_JAKOB, {"dead": "jakob"}, {"not": {"fired": "jakob_told"}}]}, "do": [
            {"objective": {"id": "jakob_bin", "set": "hidden"}}]},
        # Jakob lost, the people saved: Greta Lanz found them, scrubbing the bilges
        {"id": "greta_comes", "when": {"all": [{"fired": "called_away"}, V_GRETA, {"not": {"dead": "greta"}}]}, "delay": 4, "do": [
            {"objective": {"id": "greta_bin", "set": "active"}}, {"say": ["g_word"]},
            {"order": {"tag": "greta", "do": "follow", "leader": "ferrer", "within": 1}}, {"ping": {"tag": "greta"}}]},
        {"id": "greta_told", "when": {"all": [{"fired": "greta_comes"}, {"near": {"tag": "greta", "to": "ferrer", "within": 2}}]}, "do": [
            {"say": ["g_bin", "f_gbin", "g_bin2"]}, {"objective": {"id": "greta_bin", "set": "done"}}, {"flag": {"stopworks": "found"}},
            {"order": {"tag": "greta", "do": "move", "to": "yard"}}]},
        {"id": "greta_gone", "when": {"all": [{"fired": "called_away"}, V_GRETA, {"dead": "greta"}, {"not": {"fired": "greta_told"}}]}, "do": [
            {"objective": {"id": "greta_bin", "set": "hidden"}}]},
        # Jakob lost, the drawings saved (or the one who would have told died first): Jakob's old log in Hollweg's cabin
        {"id": "log_obj", "when": {"all": [{"counter": {"name": "inspected", "at_least": 6}},
                                           {"any": [V_LOG, {"fired": "jakob_gone_p1"}, {"fired": "greta_gone"}]}, LIVE]}, "do": [
            {"objective": {"id": "log", "set": "active"}}, {"say": ["f_log0"]}, {"ping": {"area": "cabin"}}]},
        {"id": "log_read", "when": {"done": "log"}, "do": [{"say": ["f_log", "f_log2", "h_log"]}, {"flag": {"stopworks": "logged"}}]},
        {"id": "inspected_all", "when": {"counter": {"name": "inspected", "at_least": 6}}, "do": [{"objective": {"id": "inspect", "set": "done"}}]},
        {"id": "dusk_out", "when": {"all": [{"clock_out": "dusk"}, {"not": {"fired": "part2"}}, LIVE]}, "do": [
            {"say": ["n_dusk"]}, {"objective": {"id": "inspect", "set": "failed"}}, {"objective": {"id": "m_take", "set": "done"}}]},
        {"id": "dusk_warn", "when": {"all": [{"clock_left": {"name": "dusk", "below": 90}}, {"not": {"fired": "part2"}}, VISIT]}, "do": [{"say": ["h_dusk"]}]},
        # ================================================================ PART 2: ALONG THE BANKS
        {"id": "part2", "when": {"all": [{"fired": "inspected_all"}, {"any": [{"fired": "jakob_told"}, {"fired": "greta_told"}, {"fired": "log_read"}]}, LIVE]},
         "delay": 6, "do": [
            {"clock": {"name": "dusk", "stop": True}},
            {"objective": {"id": "inspect", "set": "hidden"}}, {"objective": {"id": "dusk", "set": "hidden"}},
            {"objective": {"id": "jakob_bin", "set": "hidden"}}, {"objective": {"id": "greta_bin", "set": "hidden"}}, {"objective": {"id": "log", "set": "hidden"}},
            {"light": {"to": "dusk", "secs": 20}},
            {"order": {"tag": "hollweg", "do": "move", "to": "cabin"}}, {"order": {"tag": "jakob", "do": "move", "to": "cabin"}},
            {"say": ["h_night", "f_night"]}]},
        {"id": "night", "when": {"fired": "part2"}, "delay": 20, "do": [
            {"light": {"to": "night", "secs": 20}},
            {"build": {"team": "works", "kind": "regulator", "at": "mesh_at", "tag": "mesh", "name": T("Gear ground", "Terreno de engrenagens", "Terreno de engranajes")}}]
            + riot_units() + [
            {"spawn": {"team": "works", "kind": "winder", "count": 1, "at": "w_start", "tag": "night_winder",
                       "name": T("The night Winder", "O Enrolador da noite", "El Dador de cuerda nocturno")}},
            {"objective": {"id": "follow", "set": "active"}}, {"objective": {"id": "dawn", "set": "active"}},
            {"clock": {"name": "dawn", "secs": DAWN}},
            {"say": ["b_night", "f_follow", "b_tip2"]}, {"ping": {"tag": "night_winder"}}]},
        {"id": "leg1", "when": {"fired": "night"}, "delay": 8, "do": [
            {"order": {"tag": "night_winder", "do": "route", "route": ["w_a", "w_b"], "name": "leg1"}}]},
        {"id": "leg2", "when": {"all": [{"route_done": "leg1"}, {"counter": {"name": "turning", "below": 1}}]}, "delay": 10, "do": [
            {"order": {"tag": "night_winder", "do": "route", "route": ["w_c", "w_d"], "name": "leg2"}}]},
        {"id": "leg3", "when": {"all": [{"route_done": "leg2"}, {"counter": {"name": "turning", "below": 1}}]}, "delay": 10, "do": [
            {"order": {"tag": "night_winder", "do": "route", "route": ["w_e", "bank"], "name": "leg3"}}]},
        {"id": "spotted", "when": {"all": [{"fired": "leg1"}, {"not": {"route_done": "leg3"}}, {"counter": {"name": "turning", "below": 1}},
                                          {"near": {"tag": "shadow", "to": "night_winder", "within": 3}}, LIVE]}, "every": 1, "do": [
            {"counter": {"name": "turning", "set": 1}}, {"counter": {"name": "spotted", "add": 1}},
            {"order": {"tag": "night_winder", "do": "stop"}}, {"say": ["n_spotted"]}, {"clock": {"name": "resume", "secs": 12}}]},
    ] + [
        {"id": "resume_%d" % k, "when": {"all": [{"counter": {"name": "turning", "at_least": 1}}, {"clock_out": "resume"}, cond,
                                                  {"not": {"near": {"tag": "shadow", "to": "night_winder", "within": 4}}}, LIVE]}, "every": 1, "do": [
            {"counter": {"name": "turning", "set": 0}}, {"say": ["n_resume"]},
            {"order": {"tag": "night_winder", "do": "route", "route": rt, "name": "leg%d" % k}}]}
        for k, rt, cond in [(1, ["w_a", "w_b"], {"not": {"route_done": "leg1"}}),
                            (2, ["w_c", "w_d"], {"all": [{"route_done": "leg1"}, {"not": {"route_done": "leg2"}}]}),
                            (3, ["w_e", "bank"], {"all": [{"route_done": "leg2"}, {"not": {"route_done": "leg3"}}]})]
    ] + [
        {"id": "dark", "when": {"all": [{"fired": "leg1"}, {"not": {"route_done": "leg3"}},
                                        {"not": {"near": {"tag": "shadow", "to": "night_winder", "within": 8}}}, LIVE]}, "every": 1, "do": [
            {"counter": {"name": "dark", "add": 1}}]},
        {"id": "lit", "when": {"all": [{"fired": "leg1"}, {"near": {"tag": "shadow", "to": "night_winder", "within": 8}}, LIVE]}, "every": 1, "do": [
            {"counter": {"name": "dark", "set": 0}}]},
        {"id": "lost_it", "when": {"all": [{"counter": {"name": "dark", "at_least": 10}}, LIVE]}, "every": 20, "do": [
            {"say": ["b_lost"]}, {"ping": {"tag": "night_winder"}}]},
        # the bridges: a word when it crosses (the chase goes over the water)
        {"id": "over_bridge", "when": {"route_done": "leg1"}, "do": [{"say": ["b_bridge"]}]},
        {"id": "at_bank", "when": {"route_done": "leg3"}, "do": [
            {"objective": {"id": "follow", "set": "done"}}, {"objective": {"id": "watch", "set": "active"}}, {"ping": {"area": "bank"}}]},
        {"id": "at_bank_t", "when": {"all": [{"fired": "at_bank"}, V_PATTERN]}, "do": [{"say": ["b_bank"]}]},
        {"id": "at_bank_s", "when": {"all": [{"fired": "at_bank"}, V_PEOPLE]}, "do": [{"say": ["b_bank_s"]}]},
        {"id": "reveal", "when": {"all": [{"fired": "at_bank"}, {"any": [{"stay": {"tag": "ferrer", "area": "bank_watch", "secs": 3}},
                                                                          {"near": {"team": "party", "to": "mesh", "within": 4}}]}, LIVE]}, "do": [
            {"objective": {"id": "watch", "set": "done"}}, {"ping": {"tag": "mesh"}}, {"clock": {"name": "dawn", "stop": True}},
            {"objective": {"id": "dawn", "set": "hidden"}}, {"reveal": {"area": "bank", "side": "visit", "secs": 30}},
            {"say": ["n_mesh", "f_mesh"]}]},
        {"id": "reveal_pattern", "when": {"all": [{"fired": "reveal"}, V_PATTERN]}, "delay": 1, "do": [{"say": ["f_pattern", "b_pattern"]}]},
        {"id": "reveal_people", "when": {"all": [{"fired": "reveal"}, V_PEOPLE]}, "delay": 1, "do": [{"say": ["f_people", "b_people"]}]},
        {"id": "dawn_out", "when": {"all": [{"clock_out": "dawn"}, {"not": {"fired": "reveal"}}, LIVE]}, "do": [
            {"say": ["n_dawn"]}, {"objective": {"id": "follow", "set": "failed"}}, {"objective": {"id": "m_take", "set": "done"}}]},
        # ================================================================ PART 3: THE RIOT
        {"id": "riot_warn", "when": {"fired": "reveal"}, "delay": 6, "do": [
            {"objective": {"id": "follow", "set": "hidden"}}, {"objective": {"id": "watch", "set": "hidden"}},
            {"clock": {"name": "gather", "secs": GATHER}}, {"objective": {"id": "gather", "set": "active"}},
            {"say": ["b_gather", "f_gather"]}, {"ping": {"area": "gap"}}, {"ping": {"tag": "gap_men"}},
            {"reveal": {"area": "gap", "side": "visit", "secs": 120}}]},
        {"id": "g_to_gap", "modes": ["solo", "versus"], "when": {"all": [{"fired": "riot_warn"},
            {"count": {"team": "party", "area": "gap_post", "at_least": 8}}, {"not": {"fired": "riot_over"}}]}, "do": [
            {"say": ["h_pend"]},
            {"order": {"tag": "g_pendulum", "do": "attack", "to": "inside_s"}}, {"order": {"tag": "g_line", "do": "attack", "to": "inside_s"}}]},
        {"id": "riot", "when": {"all": [{"fired": "riot_warn"}, {"clock_out": "gather"}]}, "do": [
            {"objective": {"id": "gather", "set": "hidden"}},
            {"counter": {"name": "riot", "count": {"tag": "broken"}}},
            {"convert": {"tag": "broken", "to": "machine", "warn": 3, "as": "rioters", "sound": "campaign/off_beat"}},
            {"wind": {"tag": "broken", "share": 0.6}},
            {"cage": {"tag": "pair", "on": True}}, {"spare": {"tag": "pair", "on": True}},
            {"objective": {"id": "riot", "set": "active"}}, {"say": ["n_riot", "f_riot"]}, {"ping": {"area": "gap"}}]},
        {"id": "riot_march", "when": {"fired": "riot"}, "delay": 5, "do": [
            {"order": {"tag": "wave_1", "do": "route", "route": RIOT_ROUTE, "name": "riot"}}, {"ping": {"area": "riot_a"}}, {"say": ["b_wave"]}]},
        {"id": "riot_march2", "when": {"fired": "riot_march"}, "delay": WAVE_GAP, "do": [
            {"order": {"tag": "wave_2", "do": "route", "route": RIOT_ROUTE, "name": "riot2"}}, {"ping": {"area": "riot_a"}}, {"say": ["b_wave2"]}]},
        {"id": "riot_march3", "when": {"fired": "riot_march2"}, "delay": WAVE_GAP, "do": [
            {"order": {"tag": "wave_3", "do": "route", "route": ["quay_s", "gap", "meadow"], "name": "riot3"}}, {"ping": {"area": "shift"}}, {"say": ["b_wave3"]}]},
        {"id": "riot_key", "when": {"fired": "riot"}, "delay": 3, "do": [{"say": ["h_key"]}]},
        {"id": "riot_push", "when": {"all": [{"fired": "riot_march3"}, {"not": {"fired": "riot_over"}}, LIVE]}, "delay": 25, "every": 10, "do": [
            {"order": {"tag": "rioters", "do": "move", "to": "meadow"}}]},
        {"id": "m_sortie", "when": {"all": [{"fired": "riot"}, NO_MACHINE]}, "delay": 6, "do": [
            {"spawn": {"team": "machine", "kind": "clock_soldier", "count": 6, "at": "meadow", "tag": "sortie"}},
            {"spawn": {"team": "machine", "kind": "springer", "count": 2, "at": "meadow", "tag": "sortie"}},
            {"order": {"tag": "sortie", "do": "attack", "to": "gap"}}, {"say": ["b_sortie"]}, {"ping": {"area": "gap"}}]},
        {"id": "m_guard_out", "when": {"all": [{"fired": "riot"}, NO_MACHINE]}, "delay": 25, "do": [
            {"order": {"tag": "m_guard", "do": "attack", "to": "gap"}}]},
        {"id": "for_ferrer", "when": {"all": [{"fired": "m_sortie"}, NO_MACHINE, LIVE, {"not": {"fired": "riot_over"}}]}, "every": 8, "do": [
            {"order": {"tag": "sortie", "do": "hunt", "prey": "ferrer", "within": 10}}]},
        {"id": "riot_late", "when": {"fired": "riot_march3"}, "delay": 120, "do": []},
        {"id": "riot_over", "when": {"all": [{"fired": "riot_march3"}, {"any": [{"dead": "rioters"}, {"fired": "riot_late"}]}, LIVE]}, "delay": 3, "do": [
            {"light": {"to": "dawn", "secs": 30}}, {"order": {"tag": "rioters", "do": "stop"}},
            {"order": {"team": "machine", "do": "move", "to": "meadow"}},
            {"tally": {"flag": "lost_to_machine", "counter": "lost_to_machine", "bands": [[i, i] for i in range(0, 31)]}},
            {"say": ["n_over"]}]},
        {"id": "riot_kept", "when": {"all": [{"fired": "riot_over"}, {"counter": {"name": "lost_to_machine", "at_most_half": "riot"}}]}, "do": [
            {"objective": {"id": "riot", "set": "done"}}]},
        {"id": "riot_lost", "when": {"all": [{"fired": "riot_over"}, {"not": {"fired": "riot_kept"}}]}, "delay": 0.5, "do": [
            {"objective": {"id": "riot", "set": "failed"}}]},
        {"id": "over_none", "when": {"all": [{"fired": "riot_over"}, {"counter": {"name": "lost_to_machine", "below": 1}}]}, "do": [{"say": ["f_none"]}]},
        {"id": "over_some", "when": {"all": [{"fired": "riot_over"}, {"counter": {"name": "lost_to_machine", "at_least": 1}}]}, "do": [{"say": ["f_some"]}]},
        # ---- THE CHOICE, THE BROKEN ONES (a04's own: the same id, flag, options and default)
        {"id": "broken_choice", "when": {"fired": "riot_over"}, "delay": 6, "do": [
            {"say": ["f_melt", "h_keep"]},
            {"choice": {"id": "broken", "side": "visit", "title": T("THE BROKEN ONES", "OS QUEBRADOS", "LOS ROTOS"), "line": "h_keep", "default": "kept", "time": 120,
                        "options": [
                            {"id": "melted", "label": T("MELT THEM", "DERRETÊ-LOS", "FUNDIRLOS"),
                             "about": T("Father Ferrer: into the furnace, every wheel. Nothing that took out its own stop-work goes on ticking.",
                                        "Padre Ferrer: para a fornalha, cada roda. Nada que tirou a sua própria trava continua a fazer tique-taque.",
                                        "Padre Ferrer: al horno, cada rueda. Nada que se quitó su propio tope sigue haciendo tictac."),
                             "do": [{"say": ["f_melted", "h_melted"]}]},
                            {"id": "kept", "label": T("KEEP THEM", "GUARDÁ-LOS", "GUARDARLOS"),
                             "about": T("Meister Hollweg: keep them for study. He must learn what went wrong, or it goes wrong again.",
                                        "Mestre Hollweg: guardá-los para estudo. Ele tem de aprender o que correu mal, ou volta a correr mal.",
                                        "Maestro Hollweg: guardarlos para estudiarlos. Debe aprender qué salió mal, o volverá a salir mal."),
                             "do": [{"say": ["h_kept", "f_kept"]}]}]}}]},
        {"id": "verdict", "when": {"all": [{"fired": "broken_choice"}, {"any": [{"flag": {"broken": "melted"}}, {"flag": {"broken": "kept"}}]}]},
         "delay": 1, "do": [{"flag": {"jakob": "alive"}}]},
        {"id": "jakob_lost", "when": {"all": [{"fired": "verdict"}, {"any": [V_LOST, {"dead": "jakob"}]}]}, "do": [{"flag": {"jakob": "lost"}}]},
        {"id": "won", "when": {"fired": "verdict"}, "delay": 6, "do": [{"say": ["f_won"]}, {"light": {"to": "day", "secs": 10}}]},
        {"id": "the_end", "when": {"fired": "won"}, "delay": 5, "do": [{"win": "visit"}]},
        # ================================================================ DEFEATS, HURTS
        {"id": "ferrer_hurt", "when": {"all": [{"hurt": "ferrer"}, VISIT]}, "every": 60, "times": 2, "do": [{"say": ["b_hurt"]}]},
        {"id": "hollweg_hurt", "when": {"all": [{"hurt": "hollweg"}, VISIT]}, "every": 60, "times": 2, "do": [{"say": ["f_hhurt"]}, {"ping": {"tag": "hollweg"}}]},
        {"id": "jakob_dies", "when": {"all": [{"time": 2}, V_JAKOB, {"dead": "jakob"}]}, "do": [{"say": ["h_jakob"]}]},
        # ================================================================ THE MACHINE (versus)
        {"id": "m_income", "when": {"all": [{"time": 30}, MACHINE, {"not": {"dead": "seed_meadow"}}]}, "every": 30, "do": [
            {"give": {"team": "machine", "gold": 150, "tension": 15}}]},
        {"id": "m_night", "when": {"all": [{"fired": "night"}, MACHINE]}, "do": [{"say": ["m_night"]}]},
        {"id": "m_riot", "when": {"all": [{"fired": "riot"}, MACHINE]}, "delay": 5, "do": [{"say": ["m_riot"]}]},
        {"id": "m_won", "when": {"all": [MACHINE, {"counter": {"name": "lost_to_machine", "at_least": LOST_WIN}}, LIVE]}, "do": [
            {"objective": {"id": "m_take", "set": "done"}}, {"objective": {"id": "riot", "set": "failed"}}, {"win": "machine"}]},
        # the scripted guild keeps its line wound (solo and versus; in co-op the friend leads the guild)
        {"id": "g_wound", "modes": ["solo", "versus"], "when": {"all": [{"time": 2}, LIVE]}, "every": 5, "do": [
            {"wind": {"tag": "g_pendulum", "share": 1.0}}, {"wind": {"tag": "g_line", "share": 1.0}}]},
    ],
    "speakers": {
        "king": {"name": T("The King", "O Rei", "El Rey"), "side": "visit", "portrait": "res://campaign/hub/rome_king_face.png"},
        "ferrer": {"name": T("Father Ferrer", "Padre Ferrer", "Padre Ferrer"), "side": "visit"},
        "hollweg": {"name": T("Meister Hollweg", "Mestre Hollweg", "Maestro Hollweg"), "side": "visit", "portrait": "res://campaign/hub/nuremberg_hollweg_face.png"},
        "jakob": {"name": "Jakob", "side": "visit"},
        "greta": {"name": "Greta Lanz", "side": "visit"},
        "brother": {"name": T("Brother Anselm", "Irmão Anselmo", "Hermano Anselmo"), "side": "visit"},
        "narrator": {"name": T("Bamberg", "Bamberg", "Bamberg"), "side": "visit"},
        "machine": {"name": T("The Machine", "A Máquina", "La Máquina"), "side": "machine"},
    },
    "lines": {},
    "stills": {},
    "next": {"visit": [{"if": {"flag": {"broken": "melted"}}, "id": "a07b_porta_pia"}, {"id": "a07_council"}], "machine": ""},
}


def L(lid, who, en, pt, es, to="visit"):
    ln = {"who": who, "text": T(en, pt, es)}
    if to:
        ln["to"] = to
    M["lines"][lid] = ln


# ---------------------------------------------------------------- the lines (ALL PLACEHOLDER)
# the opening: the King, then Ferrer (by the version)
L("k_open1", "king", "In the autumn of 2769 the Roman College asked me for leave to inspect Hollweg's guild.",
  "No outono de 2769 o Colégio Romano pediu-me licença para inspecionar a guilda de Hollweg.",
  "En el otoño de 2769 el Colegio Romano me pidió permiso para inspeccionar el gremio de Hollweg.", None)
L("k_open2", "king", "They had left Fürth to the soldiers and gone down the river. I sent Father Ferrer after them.",
  "Tinham deixado Fürth aos soldados e descido o rio. Mandei o Padre Ferrer atrás deles.",
  "Habían dejado Fürth a los soldados y bajado por el río. Mandé al Padre Ferrer tras ellos.", None)
L("f_open1", "ferrer", "The guild had tied up in the bishop's harbour at Bamberg. Six barges, and a workshop on every deck.",
  "A guilda tinha amarrado no porto do bispo em Bamberg. Seis barcaças, e uma oficina em cada convés.",
  "El gremio había amarrado en el puerto del obispo en Bamberg. Seis barcazas, y un taller en cada cubierta.", None)
L("f_open_jp", "ferrer", "Jakob met me on the quay. Hollweg had the Perpetual's drawings pinned up in his cabin.",
  "Jakob recebeu-me no cais. Hollweg tinha os desenhos do Perpétuo pregados na sua cabine.",
  "Jakob me recibió en el muelle. Hollweg tenía los dibujos del Perpetuo clavados en su cabina.", None)
L("f_open_jn", "ferrer", "Jakob met me on the quay. Half the hands on the barges were Nuremberg folk he had brought out.",
  "Jakob recebeu-me no cais. Metade dos braços nas barcaças eram gente de Nuremberg que ele tinha tirado de lá.",
  "Jakob me recibió en el muelle. La mitad de los brazos en las barcazas eran gente de Núremberg que él había sacado.", None)
L("f_open_lp", "ferrer", "Jakob was not there. Hollweg kept his drawings, and Jakob's old log, in a locked cabin.",
  "Jakob não estava. Hollweg guardava os seus desenhos, e o velho registo de Jakob, numa cabine fechada.",
  "Jakob no estaba. Hollweg guardaba sus dibujos, y el viejo registro de Jakob, en una cabina cerrada.", None)
L("f_open_ln", "ferrer", "Jakob was not there. Nuremberg's widows and children worked the barges in his place.",
  "Jakob não estava. As viúvas e as crianças de Nuremberg trabalhavam nas barcaças no lugar dele.",
  "Jakob no estaba. Las viudas y los niños de Núremberg trabajaban en las barcazas en su lugar.", None)
L("k_open_m", "king", "The machine had no voice. It waited up the valley, and its ground crept down the river.",
  "A máquina não tinha voz. Esperava vale acima, e o seu terreno descia pelo rio.",
  "La máquina no tenía voz. Esperaba valle arriba, y su terreno bajaba por el río.", None)
# part 1
L("f_1", "ferrer", "Six barges, Meister. I will go aboard every one.", "Seis barcaças, Mestre. Subirei a bordo de cada uma.",
  "Seis barcazas, maestro. Subiré a bordo de cada una.")
L("h_1", "hollweg", "Mind the planks, Father. There is nothing on them to hide.", "Cuidado com as pranchas, Padre. Não há nada nelas a esconder.",
  "Cuidado con los tablones, Padre. No hay nada en ellas que esconder.")
L("b_tip1", "brother", "Cross the upper bridge to the quay. Take the Father aboard each barge and keep him there a moment. Leave the musketeers on the quay.",
  "Atravesse a ponte de cima até ao cais. Leve o Padre a bordo de cada barcaça e mantenha-o lá um momento. Deixe os mosqueteiros no cais.",
  "Cruza el puente de arriba hasta el muelle. Lleva al Padre a bordo de cada barcaza y mantenlo allí un momento. Deja a los mosqueteros en el muelle.")
L("f_people0", "ferrer", "Nuremberg's people work these decks. They were saved at the gate. They have not forgotten it.",
  "A gente de Nuremberg trabalha nestes conveses. Foram salvos na porta. Não o esqueceram.",
  "La gente de Núremberg trabaja en estas cubiertas. Los salvaron en la puerta. No lo han olvidado.")
L("b_crowd", "brother", "The bargemaster says too many boots. The barge lists. Only the Father and three more aboard.",
  "O mestre da barcaça diz que há botas a mais. A barcaça adorna. Só o Padre e mais três a bordo.",
  "El patrón de la barcaza dice que hay demasiadas botas. La barcaza escora. Solo el Padre y tres más a bordo.")
L("h_heavy", "hollweg", "That is our Pendulum, on the quay. It came down the river on its own barge.",
  "Aquele é o nosso Pêndulo, no cais. Desceu o rio na sua própria barcaça.",
  "Ese es nuestro Péndulo, en el muelle. Bajó el río en su propia barcaza.")
L("f_ws1", "ferrer", "The Light Works barge. Clean benches, wet feet. Nothing here.", "A barcaça das Oficinas Leves. Bancadas limpas, pés molhados. Nada aqui.",
  "La barcaza de los Talleres Ligeros. Bancos limpios, pies mojados. Nada aquí.")
L("f_ws3", "ferrer", "A cog press, bolted to the deck. Every tooth stamped. Nothing here.",
  "Uma prensa de rodas dentadas, aparafusada ao convés. Cada dente marcado. Nada aqui.",
  "Una prensa de engranajes, atornillada a la cubierta. Cada diente marcado. Nada aquí.")
L("f_ws4", "ferrer", "The Mainspring barge. Wound tight, the stop-work on it. Nothing here.",
  "A barcaça da Mola Real. Bem enrolada, com a trava. Nada aqui.",
  "La barcaza del Muelle Real. Bien tensado, con el tope puesto. Nada aquí.")
L("f_ws6", "ferrer", "The Heavy Works barge. It sits low in the water. Nothing here.",
  "A barcaça das Oficinas Pesadas. Vai baixa na água. Nada aqui.",
  "La barcaza de los Talleres Pesados. Va hundida en el agua. Nada aquí.")
L("f_wind", "ferrer", "That Winder is winding another Winder. Who told it to?", "Aquele Enrolador está a dar corda a outro Enrolador. Quem lho mandou?",
  "Ese Dador de cuerda le está dando cuerda a otro. ¿Quién se lo mandó?")
L("h_wind", "hollweg", "They help each other. On a barge there is no room for idle hands.",
  "Ajudam-se uns aos outros. Numa barcaça não há lugar para mãos paradas.",
  "Se ayudan unos a otros. En una barcaza no hay sitio para manos ociosas.")
L("f_wind2", "ferrer", "I will write that down, Meister.", "Vou escrever isso, Mestre.", "Lo anotaré, maestro.")
L("f_print", "ferrer", "Pamphlets in the press barge's hold. The Free Assembly's.", "Panfletos no porão da barcaça da prensa. Da Assembleia Livre.",
  "Panfletos en la bodega de la barcaza de la prensa. De la Asamblea Libre.")
L("h_print", "hollweg", "Boatmen bring all sorts down the river. I cannot search every crate.",
  "Os barqueiros trazem de tudo pelo rio abaixo. Não posso revistar todas as caixas.",
  "Los barqueros traen de todo río abajo. No puedo registrar cada caja.")
L("f_type", "ferrer", "I know this type. Father Tomasz sent a page of it from Lyon. The same broken letter E.",
  "Conheço este tipo. O Padre Tomasz enviou uma página dele de Lyon. O mesmo E partido.",
  "Conozco este tipo. El Padre Tomasz envió una página de él desde Lyon. La misma E rota.")
L("f_type_no", "ferrer", "Good paper, a good press. Someone pays for this.", "Bom papel, uma boa prensa. Alguém paga por isto.",
  "Buen papel, una buena prensa. Alguien paga por esto.")
L("j_call", "jakob", "Meister, the Escapement barge has slipped its mooring. Come quick.",
  "Mestre, a barcaça do Escape soltou-se da amarração. Venha depressa.",
  "Maestro, la barcaza del Escape se ha soltado del amarre. Venga rápido.")
L("n_call", "narrator", "A boatman calls Meister Hollweg away. A barge has slipped its mooring.",
  "Um barqueiro chama o Mestre Hollweg. Uma barcaça soltou-se da amarração.",
  "Un barquero llama al maestro Hollweg. Una barcaza se ha soltado del amarre.")
L("j_word", "jakob", "Father. A word, please. Not in front of the Meister.", "Padre. Uma palavra, por favor. Não à frente do Mestre.",
  "Padre. Una palabra, por favor. No delante del maestro.")
L("j_bin", "jakob", "I found these in the Escapement barge's bilge. Stop-works. Twelve of them.",
  "Encontrei isto no fundo da barcaça do Escape. Travas. Doze.",
  "Encontré esto en la sentina de la barcaza del Escape. Topes. Doce.")
L("f_bin", "ferrer", "Taken out clean. Not broken. Taken out.", "Tiradas com cuidado. Não partidas. Tiradas.", "Quitados con cuidado. No rotos. Quitados.")
L("j_bin2", "jakob", "Nobody here took them out, Father. I asked every man on the river.",
  "Ninguém aqui as tirou, Padre. Perguntei a todos os homens do rio.",
  "Nadie aquí los quitó, Padre. Pregunté a cada hombre del río.")
L("g_word", "greta", "Father? I scrub the bilges. I found something the Meister should have found.",
  "Padre? Eu esfrego os porões. Encontrei uma coisa que o Mestre devia ter encontrado.",
  "¿Padre? Yo friego las sentinas. Encontré algo que el maestro debió encontrar.")
L("g_bin", "greta", "Twelve stop-works, wrapped in a rag under the boards. My husband made ones like these.",
  "Doze travas, embrulhadas num trapo debaixo das tábuas. O meu marido fazia assim.",
  "Doce topes, envueltos en un trapo bajo las tablas. Mi marido los hacía así.")
L("f_gbin", "ferrer", "Taken out clean. Not broken. Taken out. Thank you, Frau Lanz.",
  "Tiradas com cuidado. Não partidas. Tiradas. Obrigado, senhora Lanz.",
  "Quitados con cuidado. No rotos. Quitados. Gracias, señora Lanz.")
L("g_bin2", "greta", "I saw what they did in Nuremberg, Father. I will not see it twice.",
  "Vi o que fizeram em Nuremberg, Padre. Não o vou ver duas vezes.",
  "Vi lo que hicieron en Núremberg, Padre. No lo veré dos veces.")
L("f_log0", "ferrer", "Jakob kept a log in Nuremberg. Hollweg keeps it in his cabin. I want to read it.",
  "Jakob tinha um registo em Nuremberg. Hollweg guarda-o na sua cabine. Quero lê-lo.",
  "Jakob llevaba un registro en Núremberg. Hollweg lo guarda en su cabina. Quiero leerlo.")
L("f_log", "ferrer", "Two years old. Winders winding each other. Machines at work with no one at the bench.",
  "Com dois anos. Enroladores a dar corda uns aos outros. Máquinas a trabalhar sem ninguém à bancada.",
  "De hace dos años. Dadores de cuerda dándose cuerda unos a otros. Máquinas trabajando sin nadie en el banco.")
L("f_log2", "ferrer", "The same signs, Meister. Written down before Nuremberg fell.", "Os mesmos sinais, Mestre. Escritos antes de Nuremberg cair.",
  "Las mismas señales, maestro. Escritas antes de que cayera Núremberg.")
L("h_log", "hollweg", "That was the Perpetual. These have stop-works.", "Isso era o Perpétuo. Estes têm travas.", "Eso era el Perpetuo. Estos tienen topes.")
L("h_dusk", "hollweg", "We tie up at dusk, Father. You have a little time left.", "Amarramos ao anoitecer, Padre. Tem pouco tempo.",
  "Amarramos al anochecer, Padre. Le queda poco tiempo.")
L("n_dusk", "narrator", "The guild tied up for the night. Father Ferrer's report stayed unwritten.",
  "A guilda amarrou para a noite. O relatório do Padre Ferrer ficou por escrever.",
  "El gremio amarró para la noche. El informe del Padre Ferrer quedó sin escribir.", None)
# part 2
L("h_night", "hollweg", "That is all of it, Father. The barges rest at night.", "É tudo, Padre. As barcaças descansam à noite.",
  "Eso es todo, Padre. Las barcazas descansan de noche.")
L("f_night", "ferrer", "Then I will say Matins on the quay. Brothers, stay up with me.", "Então rezo as Matinas no cais. Irmãos, fiquem acordados comigo.",
  "Entonces rezaré Maitines en el muelle. Hermanos, quedaos despiertos conmigo.")
L("b_night", "brother", "Father, a Winder. It stepped off the Escapement barge. Nobody sent it.",
  "Padre, um Enrolador. Desceu da barcaça do Escape. Ninguém o mandou.",
  "Padre, un Dador de cuerda. Ha bajado de la barcaza del Escape. Nadie lo mandó.")
L("f_follow", "ferrer", "Follow it. Quietly.", "Sigam-no. Em silêncio.", "Seguidlo. En silencio.")
L("b_tip2", "brother", "It takes the bridges. Keep it within eight tiles. Closer than three and it will see us.",
  "Vai pelas pontes. Mantenha-o a menos de oito casas. A menos de três e vê-nos.",
  "Va por los puentes. Mantenlo a menos de ocho casillas. A menos de tres y nos verá.")
L("n_spotted", "narrator", "The Winder stops on the cobbles. Its head turns. Back off, and wait.",
  "O Enrolador para no empedrado. A cabeça vira-se. Recuem, e esperem.",
  "El Dador de cuerda se para en el empedrado. Gira la cabeza. Retroceded, y esperad.")
L("n_resume", "narrator", "The Winder sets out again.", "O Enrolador volta a pôr-se a caminho.", "El Dador de cuerda vuelve a ponerse en marcha.")
L("b_lost", "brother", "We have lost sight of it, Father. It went that way.", "Perdemo-lo de vista, Padre. Foi por ali.",
  "Lo hemos perdido de vista, Padre. Fue por allí.")
L("b_bridge", "brother", "Over the bridge to the island. It knows the town better than we do.",
  "Pela ponte até à ilha. Conhece a cidade melhor do que nós.",
  "Por el puente hasta la isla. Conoce la ciudad mejor que nosotros.")
L("b_bank", "brother", "It stopped in the old timber yard, on the island's tip. There are others there.",
  "Parou no velho estaleiro das madeiras, na ponta da ilha. Há outros lá.",
  "Se paró en el viejo almacén de madera, en la punta de la isla. Hay otros allí.")
L("b_bank_s", "brother", "It stopped on the salvage quay, by the wrecks they pulled out of the river. There are others there.",
  "Parou no cais dos salvados, junto aos destroços que tiraram do rio. Há outros lá.",
  "Se paró en el muelle del salvamento, junto a los restos que sacaron del río. Hay otros allí.")
L("n_mesh", "narrator", "On the quay the guild's automata stand in a ring on gear ground nobody laid. They are meshing.",
  "No cais os autómatos da guilda estão em roda sobre terreno de engrenagens que ninguém pôs. Estão a engrenar.",
  "En el muelle los autómatas del gremio están en corro sobre terreno de engranajes que nadie puso. Están engranando.")
L("f_mesh", "ferrer", "They are building, Brother. And there is nobody at the bench.", "Estão a construir, Irmão. E não há ninguém à bancada.",
  "Están construyendo, Hermano. Y no hay nadie en el banco.")
L("f_pattern", "ferrer", "The Perpetual's pattern, wheel for wheel. The stop-work was bolted on after, and they have taken it off.",
  "O padrão do Perpétuo, roda por roda. A trava foi aparafusada depois, e eles tiraram-na.",
  "El patrón del Perpetuo, rueda por rueda. El tope se atornilló después, y se lo han quitado.")
L("b_pattern", "brother", "Then the flaw is in the drawings, Father.", "Então a falha está nos desenhos, Padre.", "Entonces el fallo está en los dibujos, Padre.")
L("f_people", "ferrer", "Red brass in every one. Parts pulled out of the river from the wrecks, fitted to save time.",
  "Latão vermelho em cada um. Peças tiradas do rio dos destroços, montadas para poupar tempo.",
  "Latón rojo en cada uno. Piezas sacadas del río de los restos, montadas para ahorrar tiempo.")
L("b_people", "brother", "Then the flaw is in the machine, Father, whatever the drawings say.",
  "Então a falha está na máquina, Padre, digam os desenhos o que disserem.",
  "Entonces el fallo está en la máquina, Padre, digan lo que digan los dibujos.")
L("n_dawn", "narrator", "Dawn came. Whatever the Winder went to do, it was done, and nobody saw it.",
  "Amanheceu. O que quer que o Enrolador tenha ido fazer, estava feito, e ninguém viu.",
  "Amaneció. Lo que fuera que el Dador de cuerda fue a hacer, estaba hecho, y nadie lo vio.", None)
# part 3
L("n_riot", "narrator", "They turn red, one by one, off the beat. Then they walk for the south gate.",
  "Ficam vermelhos, um a um, fora do compasso. Depois caminham para a porta sul.",
  "Se vuelven rojos, uno a uno, fuera de compás. Luego caminan hacia la puerta sur.")
L("f_riot", "ferrer", "They are going to the machine. Stop them at the gate!", "Vão para a máquina. Parem-nos na porta!",
  "Van hacia la máquina. ¡Detenedlos en la puerta!")
L("h_key", "hollweg", "These two on the barge still had their stop-works. I stopped them with my key. Not those.",
  "Estes dois na barcaça ainda tinham as travas. Parei-os com a minha chave. Aqueles não.",
  "Estos dos en la barcaza aún tenían sus topes. Los paré con mi llave. Esos no.")
L("h_pend", "hollweg", "Your men are at the gate, Father. The Pendulum and the guild's line are coming down the quay to you.",
  "Os seus homens estão na porta, Padre. O Pêndulo e a linha da guilda descem o cais até si.",
  "Sus hombres están en la puerta, Padre. El Péndulo y la línea del gremio bajan por el muelle hacia usted.")
L("b_gather", "brother", "Father, the broken ones are gathering! They will go down the quay and out by the south gate.",
  "Padre, os quebrados estão a juntar-se! Vão descer o cais e sair pela porta sul.",
  "¡Padre, los rotos se están juntando! Bajarán por el muelle y saldrán por la puerta sur.")
L("f_gather", "ferrer", "Then we wait for them at the gate. Every man there, now: the escort and the bishop's watch too.",
  "Então esperamo-los na porta. Todos lá, já: a escolta e a guarda do bispo também.",
  "Entonces los esperamos en la puerta. Todos allí, ya: la escolta y la guardia del obispo también.")
L("b_wave", "brother", "The first of them are on the quay. They walk as if they were called.",
  "Os primeiros já estão no cais. Caminham como se fossem chamados.",
  "Los primeros ya están en el muelle. Caminan como si los llamaran.")
L("b_wave2", "brother", "More of them: the Springers and the Winders.", "Mais: os Saltadores e os Enroladores.",
  "Más: los Saltadores y los Dadores de cuerda.")
L("b_wave3", "brother", "The last ones, off the press barge. Hold the gate!", "Os últimos, da barcaça da prensa. Defendam a porta!",
  "Los últimos, de la barcaza de la prensa. ¡Defended la puerta!")
L("b_sortie", "brother", "The machine is coming down the valley to meet them, at the south gate!",
  "A máquina desce o vale para os receber, na porta sul!",
  "¡La máquina baja por el valle a su encuentro, en la puerta sur!")
L("n_over", "narrator", "The last of them is down or gone. Dawn over the river.", "O último caiu ou foi-se. Amanhece sobre o rio.",
  "El último ha caído o se ha ido. Amanece sobre el río.")
L("f_none", "ferrer", "Not one got out of the gate. Thank God.", "Nem um saiu pela porta. Graças a Deus.", "Ni uno salió por la puerta. Gracias a Dios.")
L("f_some", "ferrer", "Some of them got out. It will use them.", "Alguns saíram. Ela vai usá-los.", "Algunos salieron. Los usará.")
# the choice
L("f_melt", "ferrer", "Melt them, Meister. Every wheel.", "Derreta-os, Mestre. Cada roda.", "Fúndalos, maestro. Cada rueda.")
L("h_keep", "hollweg", "No. Let me keep them. I must learn what went wrong.", "Não. Deixe-me guardá-los. Tenho de aprender o que correu mal.",
  "No. Déjeme guardarlos. Debo aprender qué salió mal.")
L("f_melted", "ferrer", "The bishop's foundry took them. I watched it done.", "A fundição do bispo levou-os. Vi-o ser feito.",
  "La fundición del obispo se los llevó. Lo vi hacer.")
L("h_melted", "hollweg", "You have burned the only witnesses, Father.", "Queimou as únicas testemunhas, Padre.", "Ha quemado a los únicos testigos, Padre.")
L("h_kept", "hollweg", "I will find the fault. I will mend them, and show Rome they are mended.",
  "Vou encontrar a falha. Vou consertá-los, e mostrar a Roma que estão consertados.",
  "Encontraré el fallo. Los repararé, y le mostraré a Roma que están reparados.")
L("f_kept", "ferrer", "I wrote that down too.", "Também escrevi isso.", "También lo anoté.")
L("f_won", "ferrer", "I took a boat up the Main that morning, with my report.", "Nessa manhã apanhei um barco pelo Meno acima, com o meu relatório.",
  "Esa mañana tomé un barco Meno arriba, con mi informe.")
# hurts
L("b_hurt", "brother", "The Father is hurt! Keep the muskets round him!", "O Padre está ferido! Mantenham os mosquetes à volta dele!",
  "¡El Padre está herido! ¡Mantened los mosquetes a su alrededor!")
L("f_hhurt", "ferrer", "Meister Hollweg is hurt. Get men to him.", "O Mestre Hollweg está ferido. Mandem homens até ele.",
  "El maestro Hollweg está herido. Enviad hombres con él.")
L("h_jakob", "hollweg", "Jakob. Not him too.", "Jakob. Ele também não.", "Jakob. Él también no.")
# the machine (no voice)
L("m_intro", "machine", "Tick. Tock. A priest walks on the guild's barges. Kill him.", "Tique. Taque. Um padre anda nas barcaças da guilda. Mata-o.",
  "Tic. Tac. Un cura camina por las barcazas del gremio. Mátalo.", "machine")
L("m_tip", "machine", "Your seed in the valley pays cogs and Tension while it stands. At night, some of theirs will come to you through the south gate.",
  "A tua semente no vale paga rodas e Tensão enquanto estiver de pé. De noite, alguns dos deles virão até ti pela porta sul.",
  "Tu semilla en el valle paga engranajes y Tensión mientras siga en pie. De noche, algunos de los suyos vendrán a ti por la puerta sur.", "machine")
L("m_night", "machine", "Night. On the quay, the guild's machines are meshing. Soon they are yours.",
  "Noite. No cais, as máquinas da guilda estão a engrenar. Em breve são tuas.",
  "Noche. En el muelle, las máquinas del gremio están engranando. Pronto serán tuyas.", "machine")
L("m_riot", "machine", "They are walking to you. Bring them through the gate: 6 is enough.", "Estão a caminhar até ti. Trá-los pela porta: 6 chegam.",
  "Caminan hacia ti. Tráelos por la puerta: 6 bastan.", "machine")
# the ending
L("f_end1", "ferrer", "I wrote my report on the boat. I did not soften it.", "Escrevi o meu relatório no barco. Não o suavizei.",
  "Escribí mi informe en el barco. No lo suavicé.", None)
L("f_end_melted", "ferrer", "The broken ones were melted in the bishop's foundry. Hollweg did not speak to me again until Rome.",
  "Os quebrados foram derretidos na fundição do bispo. Hollweg não voltou a falar comigo até Roma.",
  "Los rotos se fundieron en la fundición del obispo. Hollweg no volvió a hablarme hasta Roma.", None)
L("f_end_kept", "ferrer", "The broken ones were kept in a barge's hold. Hollweg swore he would mend them.",
  "Os quebrados foram guardados no porão de uma barcaça. Hollweg jurou que os ia consertar.",
  "Los rotos se guardaron en la bodega de una barcaza. Hollweg juró que los repararía.", None)
L("f_end_lost", "ferrer", "And some of them got out of the gate. I counted them in my report.", "E alguns saíram pela porta. Contei-os no meu relatório.",
  "Y algunos salieron por la puerta. Los conté en mi informe.", None)
L("f_end_jakob", "ferrer", "Jakob found the stop-works and told me. He did not tell his master. I put that in too.",
  "Jakob encontrou as travas e disse-me. Não disse ao seu mestre. Também escrevi isso.",
  "Jakob encontró los topes y me lo dijo. No se lo dijo a su maestro. También lo escribí.", None)
L("f_end_greta", "ferrer", "A widow from Nuremberg found the stop-works and told me. I put her name in, and that she was not afraid.",
  "Uma viúva de Nuremberg encontrou as travas e disse-me. Pus o nome dela, e que não teve medo.",
  "Una viuda de Núremberg encontró los topes y me lo dijo. Puse su nombre, y que no tuvo miedo.", None)
L("k_end1", "king", "Ferrer's report was on my table before the snow. I read it twice.", "O relatório de Ferrer estava na minha mesa antes da neve. Li-o duas vezes.",
  "El informe de Ferrer estaba en mi mesa antes de la nieve. Lo leí dos veces.", None)
L("k_end_kept", "king", "Hollweg brought his mended machines to Rome, and I let him. That mistake was mine.",
  "Hollweg trouxe as suas máquinas consertadas a Roma, e eu deixei. Esse erro foi meu.",
  "Hollweg trajo sus máquinas reparadas a Roma, y yo lo permití. Ese error fue mío.", None)
L("k_end_melted", "king", "Hollweg came to Rome with nothing but his drawings, and his anger.", "Hollweg veio a Roma só com os seus desenhos, e a sua raiva.",
  "Hollweg vino a Roma solo con sus dibujos, y su ira.", None)

M["stills"] = {
    "arrival": {"image": STILL % "a04b_01", "caption": T("Bamberg, autumn 2769. Father Ferrer comes aboard the guild's barges.",
                                                          "Bamberg, outono de 2769. O Padre Ferrer sobe a bordo das barcaças da guilda.",
                                                          "Bamberg, otoño de 2769. El Padre Ferrer sube a bordo de las barcazas del gremio.")},
    "inspection": {"image": STILL % "a04b_02", "caption": T("Aboard: a Winder winding another.", "A bordo: um Enrolador a dar corda a outro.",
                                                             "A bordo: un Dador de cuerda dándole cuerda a otro.")},
    "night": {"image": STILL % "a04b_03", "caption": T("The night, along the banks.", "A noite, pelas margens.", "La noche, por las orillas.")},
    "riot": {"image": STILL % "a04b_04", "caption": T("The riot at the south gate.", "O motim na porta sul.", "El motín en la puerta sur.")},
    "broken": {"image": STILL % "a04b_05", "caption": T("The broken ones on the quay.", "Os quebrados no cais.", "Los rotos en el muelle.")},
    "rome": {"image": STILL % "c01_01", "caption": T("Rome, the present. The King listens; the Jesuit tells it.",
                                                    "Roma, o presente. O Rei escuta; o jesuíta conta.", "Roma, el presente. El Rey escucha; el jesuita lo cuenta.")},
}
M["opening"] = {
    "visit": [
        {"still": "rome", "lines": ["k_open1", "k_open2"]},
        {"still": "arrival", "lines": ["f_open1",
                                      {"id": "f_open_jp", "if": BEFORE["jakob_pattern"]},
                                      {"id": "f_open_jn", "if": BEFORE["jakob_people"]},
                                      {"id": "f_open_lp", "if": BEFORE["lost_pattern"]},
                                      {"id": "f_open_ln", "if": BEFORE["lost_people"]}]},
    ],
    "machine": [{"still": "rome", "lines": ["k_open_m"]}],
}
M["ending"] = {
    "visit": [
        {"still": "broken", "lines": ["f_end1",
                                     {"id": "f_end_melted", "if": {"flag": {"broken": "melted"}}},
                                     {"id": "f_end_kept", "if": {"flag": {"broken": "kept"}}},
                                     {"id": "f_end_lost", "if": {"counter": {"name": "lost_to_machine", "at_least": 1}}},
                                     {"id": "f_end_jakob", "if": {"all": [{"flag": {"stopworks": "found"}}, V_JAKOB]}},
                                     {"id": "f_end_greta", "if": {"all": [{"flag": {"stopworks": "found"}}, V_GRETA]}}]},
        {"still": "rome", "lines": ["k_end1",
                                   {"id": "k_end_kept", "if": {"flag": {"broken": "kept"}}},
                                   {"id": "k_end_melted", "if": {"flag": {"broken": "melted"}}}]},
    ],
    "machine": [{"still": "riot", "lines": ["k_open_m"]}],
}
M["briefing"] = {
    "visit": {"still": "arrival", "text": [
        T("Bamberg, autumn 2769. Father Ferrer, of the Roman College, inspects the guild's six barges with two lay brothers and the bishop's musketeers.",
          "Bamberg, outono de 2769. O Padre Ferrer, do Colégio Romano, inspeciona as seis barcaças da guilda com dois irmãos leigos e os mosqueteiros do bispo.",
          "Bamberg, otoño de 2769. El Padre Ferrer, del Colegio Romano, inspecciona las seis barcazas del gremio con dos hermanos legos y los mosqueteros del obispo."),
        T("Go aboard all six before dusk. A barge holds the Father and three more. Keep the Father alive, and Meister Hollweg.",
          "Suba a bordo das seis antes do anoitecer. Uma barcaça leva o Padre e mais três. Mantenha vivos o Padre e o Mestre Hollweg.",
          "Sube a bordo de las seis antes del anochecer. Una barcaza lleva al Padre y a tres más. Mantén vivos al Padre y al maestro Hollweg."),
        T("The guild says the barges rest at night.", "A guilda diz que as barcaças descansam à noite.", "El gremio dice que las barcazas descansan de noche.")]},
    "machine": {"still": "riot", "text": [
        T("Bamberg, autumn 2769. You are the Machine, up the Regnitz valley. A priest has come to judge the guild.",
          "Bamberg, outono de 2769. És a Máquina, vale do Regnitz acima. Um padre veio julgar a guilda.",
          "Bamberg, otoño de 2769. Eres la Máquina, valle del Regnitz arriba. Un cura ha venido a juzgar al gremio."),
        T("Kill Father Ferrer, or take the guild's broken automata when they walk out of the south gate at night.",
          "Mata o Padre Ferrer, ou fica com os autómatos quebrados da guilda quando saírem pela porta sul de noite.",
          "Mata al Padre Ferrer, o quédate con los autómatas rotos del gremio cuando salgan por la puerta sur de noche.")]},
}
M["debrief"] = {
    "visit": {"still": "broken", "title": T("The report", "O relatório", "El informe"),
              "text": T("Father Ferrer went up the river with his report. Of {riot} broken automata, {lost_to_machine} got out of the south gate.",
                        "O Padre Ferrer subiu o rio com o seu relatório. De {riot} autómatos quebrados, {lost_to_machine} saíram pela porta sul.",
                        "El Padre Ferrer subió el río con su informe. De {riot} autómatas rotos, {lost_to_machine} salieron por la puerta sur."),
              "text_if": [
                  {"if": {"flag": {"broken": "melted"}}, "text": T("The broken ones were melted.", "Os quebrados foram derretidos.", "Los rotos se fundieron.")},
                  {"if": {"flag": {"broken": "kept"}}, "text": T("The broken ones were kept for study.", "Os quebrados foram guardados para estudo.", "Los rotos se guardaron para estudiarlos.")},
                  {"if": {"flag": {"jakob": "lost"}}, "text": T("Jakob is not with the guild.", "Jakob não está com a guilda.", "Jakob no está con el gremio.")}]},
    "machine": {"still": "riot", "title": T("The machine's", "Da máquina", "De la máquina"),
                "text": T("Father Ferrer's report was never written. The guild's broken ones are the Machine's.",
                          "O relatório do Padre Ferrer nunca foi escrito. Os quebrados da guilda são da Máquina.",
                          "El informe del Padre Ferrer nunca se escribió. Los rotos del gremio son de la Máquina.")},
}

# THE ROSTER LADDER (docs/campaign_roster_ladder.md): the guild is bound to K3 as in a04 (this is a04's slot: the same rung,
# the same team id, side and card time; roster_ladder.py's tables are a04_visit's)
sys.path.insert(0, HERE)
import roster_ladder   # noqa: E402
roster_ladder.apply(M, "a04_visit")

out = os.path.join(ROOT, "campaign", "missions", MID + ".json")
with open(out, "w") as f:
    json.dump(M, f, indent="\t", ensure_ascii=False)

# ---------------------------------------------------------------- the translations
seen = set()
for path in glob.glob(os.path.join(ROOT, "tools", "i18n", "*.txt")) + glob.glob(os.path.join(ROOT, "tools", "i18n", "campaign", "*.txt")):
    if os.path.basename(path) == MID + ".txt":
        continue
    for ln in open(path, encoding="utf-8").read().split("\n"):
        if ln.startswith("> "):
            seen.add(ln[2:].replace("\\n", "\n"))
rows = ["# Act 1's mission a04b_barges, \"The Barge Workshops\" (campaign/missions/a04b_barges.json, written with its texts by",
        "# tools/campaign/make_a04b_mission.py: change the texts THERE and run it again; the plan: docs/campaign_act1_tree.md; what was",
        "# built: docs/campaign_a04b_build.md). EVERY LINE IS A PLACEHOLDER for the owner. Names as a04: stop-work = trava / tope;",
        "# Winder = Enrolador / Dador de cuerda; barge = barcaça / barcaza; quay = cais / muelle; the south gate = a porta sul / la puerta sur.", ""]
n = 0
for en, pt, es in TR:
    if en in seen:
        continue
    seen.add(en)
    n += 1
    rows += ["> " + en.replace("\n", "\\n"), "pt " + pt.replace("\n", "\\n"), "es " + es.replace("\n", "\\n"), ""]
with open(os.path.join(ROOT, "tools", "i18n", "campaign", MID + ".txt"), "w", encoding="utf-8") as f:
    f.write("\n".join(rows))
print("wrote", os.path.normpath(out), len(M["triggers"]), "triggers", len(M["lines"]), "lines", n, "new texts")
