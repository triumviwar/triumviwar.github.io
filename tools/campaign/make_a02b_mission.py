#!/usr/bin/env python3
"""Writes campaign/missions/a02b_refugee_road.json: Act 1's "The Refugee Road" (the Clockmaker line after c01, March 2768;
the other branch of slot a02: docs/campaign_act1_tree.md "A02b"; what was built: docs/campaign_a02b_refugee_road_build.md),
and its Portuguese and Spanish (tools/i18n/campaign/a02b_refugee_road.txt: every text here is written as T(english, pt,
es), so the three never drift apart).
  python3 tools/campaign/make_regnitz_road_map.py && python3 tools/campaign/make_a02b_mission.py && python3 tools/i18n_build.py
EVERY LINE IS A PLACEHOLDER for the owner to rewrite.

The branch of a02 opened when c01's `gate` was PEOPLE: at Nuremberg's gate the last cart carried the people and the
drawings burned. There is no line yet. The people wintered in the Reichswald camps south of the city; in March the
machine's first COPIES (small towers it grew in the forest clearings) hunt them, and the guild walks them to Fürth.
"branch_of": "a02_furth": its flags are read under a02's id (line, furth, jakob), so the missions after it need nothing new.
  THE GUILD (BLUE, p1): Hollweg, Jakob (if he got out), Clock Soldiers, Springers and Netters (THE ROSTER LADDER's K2, as
    a02), Winders, the people's own hands (four more Winders), HOLLWEG'S SPRING CART (it winds every machine on the brass
    plates round it: the guild has no tower of its own here).
  THE PEOPLE (YELLOW, scripted): Nuremberg's people in their camps, a group a camp (2 / 3 / 4 groups by c01 `saved`).
  THE CROWN (PURPLE, scripted; co-op p2): by the VERSION (c01 `bells`): TRUSTED (rung): a lieutenant's escort marches
    with the column and Fürth's line is half dug when it arrives; WATCHED (quiet): the commissary and two riders ride
    with it to watch the guild, and nobody has started the line.
  THE MACHINE (RED, scripted; the solo pick; versus p2): its hunters out of Nuremberg's south gate and its COPIES; by the
    VERSION (c01 `cut`): ONE BANK (yes, the links cut: everything comes on the people's bank) or TWO BANKS (no: the west
    gate and a third copy on the Pegnitz's north bank, over the north ford).
  PART 1, THE CAMPS: wake each camp (a man of the guild stays a moment in it: the people get up and go to the muster)
    before the copies start hunting (a countdown); the first two hunters come early at the camp under the walls.
  PART 2, THE ROAD: the column walks north-west to Fürth on its own; the guild guards it; hunters come out of the gates
    and the copies; the old and the children rest at the burnt farm half way (30 s). Burn the copies (optional): no more
    hunters from them.
  PART 3, THE LINE: at Fürth the Crown digs the line across the road (a countdown: trusted shorter); the people go into
    the town (safe); hold the gap until the line is closed. THE LINE: the choice (as a02, the same id, flag and options).
  LOST: fewer than half of the people live (or Meister Hollweg, when a person hunts him: the mirror / versus).
  CARRIES (read under a02_furth's id): `line` held / fell_back, `furth` strong / thin (the Crown's men at the end; the
    machine's win: fallen), `jakob` alive / lost; new: `road` few / some / many (the people's share brought in, `road_n`).
  MIRROR (THE MACHINE, solo pick; versus): bring the column under half, or kill Meister Hollweg, before the line closes.
"""
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
STILL = "res://campaign/stills/%s.jpg"
MID = "a02b_refugee_road"
sys.path.insert(0, HERE)
import make_regnitz_road_map as MAP      # noqa: E402

TR = []          # [(en, pt, es)] in order, for tools/i18n/campaign/a02b_refugee_road.txt


def T(en, pt, es):
    TR.append((en, pt, es))
    return en


def past(key, value):
    return {"past": {"c01_thirteenth." + key: value}}


def notpast(key, value):
    return {"not": past(key, value)}


# ---------------------------------------------------------------- the flags read (missing = c01's default)
RUNG = past("bells", "rung")
QUIET = {"not": RUNG}
CUT = past("cut", "yes")
UNCUT = {"not": CUT}
JAKOB = notpast("jakob", "lost")
NO_JAKOB = {"not": JAKOB}
FEW = past("saved", "few")
MANY = past("saved", "many")
TRUSTED = {"version": ["trusted_one", "trusted_two"]}
WATCHED = {"version": ["watched_one", "watched_two"]}
ONE = {"version": ["trusted_one", "watched_one"]}
TWO = {"version": ["trusted_two", "watched_two"]}
GUILD = {"playing": "guild"}
MACHINE = {"playing": "machine"}
NO_GUILD = {"not": GUILD}
NO_MACHINE = {"not": MACHINE}
ENDED = [{"fired": "the_end"}, {"fired": "m_won"}, {"fired": "lost"}, {"fired": "gap_lost"}, {"fired": "none_out"}]
LIVE = {"not": {"any": ENDED}}
NORMAL_UP = {"difficulty": ["normal", "hard"]}
HARD = {"difficulty": "hard"}

# ---------------------------------------------------------------- numbers (NORMAL; the difficulty scales clocks and spawns)
COPIES_SECS = 180         # Part 1: the copies start hunting (the countdown shown)
FIRST_HUNT = 70           # Part 1: the first two hunters at the camp under the walls
PEOPLE_PACE = 0.27        # the people on the road (a Labourer 74 px/s: 20; the Clock Soldiers 68, run down 51)
CART_PACE = 0.345         # the spring cart (58 x 0.345 = 20: it walks in the column)
GROUP = 6                 # people in a group
PEOPLE_HP = 90            # a winter's walker, wrapped up: harder to bring down than a Labourer's 46 (two hunters: ~5 s)
REST_SECS = 30            # the rest at the burnt farm half way (NO WAITING: under 45)
COPY_EVERY = 60           # each copy standing sends a hunter this often (Part 2 and 3)
COPY_HP = 900             # a copy is a tower half grown: about 900 of a Clocktower's 2,000
DIG = {"trusted": 100, "watched": 160}     # Part 3: the line closed in (a countdown shown)
LOSE_SHARE = 0.5          # fewer than this share of the people living: the road is lost
MANY_SHARE = 0.8          # this share or more brought in: `road` many
MACHINE_CAP = 34          # never more machines than this on the map (the scripted hunters)
ESCORT = {"clock_soldier": 6, "springer": 2, "netter": 2, "winder": 3}
ESCORT_M = {"clock_soldier": 6, "springer": 2, "netter": 1, "winder": 2}     # (the machine's mirror: the guild scripted)
GROUPS = [("camp_1", None), ("camp_2", None), ("camp_3", {"not": FEW}), ("camp_4", MANY)]

A = dict(MAP.AREAS)
ROAD = list(MAP.ROAD)
ROAD_1 = ["r1", "r2", "r3"]                 # to the burnt farm
ROAD_2 = ["r4", "r5", "r6", "line_gate", "furth_in"]

# the line: palisades at LINE_X from the Pegnitz to the Rednitz, the gap on the road last (a gate)
mp = MAP.data
MW = mp["size"][0]
CELLS = mp["cells"]


def free(x, y):
    return CELLS[y * MW + x] == "."


LX = MAP.LINE_X
LINE_CELLS = [y for y in range(18, 50) if free(LX, y)]
G0, G1 = MAP.ROAD_GATE
GATE_Y = [y for y in LINE_CELLS if G0 + 2 <= y <= G1 - 2]           # the gate itself, on the road
NEAR = [y for y in LINE_CELLS if G0 - 2 <= y <= G1 + 2 and y not in GATE_Y]
FAR = [y for y in LINE_CELLS if y not in GATE_Y and y not in NEAR]
HALF = len(FAR) // 2


def lay(ys, kind="wall"):
    return [{"build": {"team": "army", "kind": kind, "at": [LX, y], "tag": "line_works"}} for y in ys]


# ================================================================== units
units = [
    # ---- the guild (the player)
    {"team": "guild", "kind": "missionary", "as": "hollweg", "count": 1, "at": "guild_start", "tag": "hollweg"},
    {"team": "guild", "kind": "labourer", "as": "jakob", "count": 1, "at": "guild_start", "tag": "jakob", "if": JAKOB},
    # (the spring cart walks with the people (their team, scripted, as d02's families): its ground winds the guild's machines)
    {"team": "people", "kind": "powder_wagon", "as": "spring_cart", "count": 1, "at": "muster", "tag": "spring_cart", "tags": ["column"], "fixed": True},
] + [
    {"team": "guild", "kind": k, "count": n, "at": "guild_start", "tag": "escort", "fixed": True, "if": GUILD} for k, n in ESCORT.items()
] + [
    {"team": "guild", "kind": k, "count": n, "at": "guild_start", "tag": "escort", "fixed": True, "if": NO_GUILD} for k, n in ESCORT_M.items()
] + [
    # (the mirror harder by the difficulty: the guild a bigger escort at NORMAL and HARD)
    {"team": "guild", "kind": "clock_soldier", "count": 2, "at": "guild_start", "tag": "escort", "fixed": True, "if": {"all": [NO_GUILD, NORMAL_UP]}},
    {"team": "guild", "kind": "clock_soldier", "count": 2, "at": "guild_start", "tag": "escort", "fixed": True, "if": {"all": [NO_GUILD, HARD]}},
    # the people's own hands (c01 `gate` people: the families lend them): four more Winders
    {"team": "guild", "kind": "winder", "count": 4, "at": "muster", "tag": "people_hands", "fixed": True},
] + [
    # ---- Nuremberg's people in their camps (a group a camp)
    dict({"team": "people", "kind": "labourer", "as": "citizen", "count": GROUP, "at": camp, "tag": "group_%d" % (i + 1),
          "tags": ["people", "column"], "order": "hold", "fixed": True}, **({"if": cond} if cond else {}))
    for i, (camp, cond) in enumerate(GROUPS)
] + [
    # ---- the Crown: TRUSTED (bells rung): a lieutenant's escort with the column
    {"team": "army", "kind": "dismounted", "count": 1, "at": "muster", "tag": "lieutenant", "tags": ["crown_escort"],
     "name": T("Lieutenant Kessler", "Tenente Kessler", "Teniente Kessler"), "if": TRUSTED},
    {"team": "army", "kind": "musketeer", "count": 6, "at": "muster", "tag": "crown_escort", "fixed": True, "if": TRUSTED},
    {"team": "army", "kind": "cuirassier", "count": 2, "at": "muster", "tag": "crown_escort", "fixed": True, "if": TRUSTED},
    # WATCHED (bells quiet): the commissary and two riders, to watch the guild
    {"team": "army", "kind": "dismounted", "count": 1, "at": "muster", "tag": "commissary", "tags": ["crown_escort"],
     "name": T("The Commissary", "O Comissário", "El Comisario"), "if": WATCHED},
    {"team": "army", "kind": "cuirassier", "count": 2, "at": "muster", "tag": "crown_escort", "fixed": True, "if": WATCHED},
    # ---- the colonel's men at Fürth (they dig the line when the column comes)
    {"team": "army", "kind": "dismounted", "count": 1, "at": "dig_post", "tag": "colonel", "name": T("Colonel von Rauch", "Coronel von Rauch", "Coronel von Rauch"), "order": "hold"},
    {"team": "army", "kind": "musketeer", "count": 6, "at": "dig_post", "tag": "line_men", "order": "hold", "fixed": True},
    {"team": "army", "kind": "musketeer", "count": 4, "at": "dig_post", "tag": "line_men", "order": "hold", "fixed": True, "if": TRUSTED},
    {"team": "army", "kind": "cannon", "count": 1, "at": "dig_post", "tag": "guns", "order": "hold", "fixed": True, "if": TRUSTED},
] + [
    # ---- the machine: a garrison at the gates (scripted) or the player's start (the mirror)
    {"team": "machine", "kind": "clock_soldier", "count": 3, "at": "south_gate", "tag": "gate_guard", "order": "hold", "if": NO_MACHINE},
    {"team": "machine", "kind": "clock_soldier", "count": 8, "at": "south_gate", "tag": "m_start", "if": MACHINE},
    {"team": "machine", "kind": "springer", "count": 2, "at": "south_gate", "tag": "m_start", "if": MACHINE},
    {"team": "machine", "kind": "winder", "count": 3, "at": "south_gate", "tag": "m_start", "if": MACHINE},
]

buildings = [
    # the machine's city seed by the south gate (spared: nothing on the road can touch the city)
    {"team": "machine", "kind": "clocktower", "at": [113, 36], "tag": "seed_s",
     "name": T("Nuremberg's seed", "A semente de Nuremberg", "La semilla de Núremberg")},
    # its COPIES in the forest clearings (the third on the north bank only with two banks)
    {"team": "machine", "kind": "clocktower", "at": [97, 38], "tag": "copy_a", "tags": ["copies"],
     "name": T("A copy", "Uma cópia", "Una copia")},
    {"team": "machine", "kind": "clocktower", "at": [78, 28], "tag": "copy_b", "tags": ["copies"],
     "name": T("A copy", "Uma cópia", "Una copia")},
    {"team": "machine", "kind": "clocktower", "at": [64, 7], "tag": "copy_n", "tags": ["copies"],
     "name": T("A copy", "Uma cópia", "Una copia"), "if": TWO},
    {"team": "machine", "kind": "movement_works", "at": [116, 42], "tag": "m_works", "if": MACHINE},
]

objectives = [
    # ---- the guild: part 1
    {"id": "wake", "side": "guild", "primary": True, "kind": "manual",
     "text": T("Wake the camps: {woken} of {groups_n}. Send any of your men into a camp and keep him there a moment: its people get up and go to the muster on the road.",
               "Acorde os acampamentos: {woken} de {groups_n}. Mande qualquer um dos seus homens a um acampamento e mantenha-o lá um momento: o seu povo levanta-se e vai para o ponto de reunião na estrada.",
               "Despierta los campamentos: {woken} de {groups_n}. Manda a cualquiera de tus hombres a un campamento y mantenlo allí un momento: su gente se levanta y va al punto de reunión en el camino."),
     "phone": T("Wake the camps: {woken} of {groups_n}. A man in each camp a moment.", "Acorde os acampamentos: {woken} de {groups_n}. Um homem em cada um, um momento.",
                "Despierta los campamentos: {woken} de {groups_n}. Un hombre en cada uno, un momento.")},
    {"id": "copies_clock", "side": "guild", "primary": False, "kind": "countdown", "clock": "copies",
     "text": T("The copies start hunting in {clock:copies}. The road sets out then, whoever is ready.",
               "As cópias começam a caçar em {clock:copies}. A estrada parte então, com quem estiver pronto.",
               "Las copias empiezan a cazar en {clock:copies}. El camino parte entonces, con quien esté listo.")},
    {"id": "hollweg", "side": "guild", "primary": True, "kind": "protect", "tag": "hollweg",
     "text": T("Meister Hollweg must live.", "O Mestre Hollweg tem de viver.", "El maestro Hollweg debe vivir.")},
    {"id": "jakob", "side": "guild", "primary": False, "kind": "protect", "tag": "jakob", "hidden": True,
     "text": T("Jakob must live.", "Jakob tem de viver.", "Jakob debe vivir.")},
    # ---- part 2
    {"id": "people", "side": "guild", "primary": True, "kind": "manual", "hidden": True,
     "text": T("Bring Nuremberg's people to Fürth: {safe} of {people_n} safe, {kept} living. If fewer than half live, the road is lost. They walk on their own: guard them.",
               "Leve o povo de Nuremberg até Fürth: {safe} de {people_n} a salvo, {kept} vivos. Se menos de metade viver, a estrada está perdida. Eles andam sozinhos: proteja-os.",
               "Lleva a la gente de Núremberg a Fürth: {safe} de {people_n} a salvo, {kept} con vida. Si vive menos de la mitad, el camino está perdido. Caminan solos: protégelos."),
     "phone": T("People to Fürth: {safe} of {people_n} safe, {kept} living. Half must live.", "Povo a Fürth: {safe} de {people_n} a salvo, {kept} vivos. Metade tem de viver.",
                "Gente a Fürth: {safe} de {people_n} a salvo, {kept} con vida. La mitad debe vivir.")},
    {"id": "copies", "side": "guild", "primary": False, "kind": "destroy", "tag": "copies", "hidden": True,
     "text": T("Burn the copies in the clearings (the red towers): while one stands it sends two hunters at the road.",
               "Queime as cópias nas clareiras (as torres vermelhas): enquanto uma estiver de pé, manda dois caçadores à estrada.",
               "Quema las copias en los claros (las torres rojas): mientras una siga en pie, manda dos cazadores al camino.")},
    # ---- part 3
    {"id": "dig_clock", "side": "guild", "primary": False, "kind": "countdown", "clock": "dig", "hidden": True,
     "text": T("The Crown's line across the road is closed in {clock:dig}.", "A linha da Coroa através da estrada fecha em {clock:dig}.",
               "La línea de la Corona a través del camino se cierra en {clock:dig}.")},
    {"id": "gap", "side": "guild", "primary": True, "kind": "manual", "hidden": True,
     "text": T("Hold the gap in the line, where the road goes through, until the line is closed. If four machines stand inside it, Fürth is lost.",
               "Segure a brecha na linha, onde passa a estrada, até a linha estar fechada. Se quatro máquinas ficarem lá dentro, Fürth está perdida.",
               "Resiste en la brecha de la línea, por donde pasa el camino, hasta que la línea esté cerrada. Si cuatro máquinas se quedan dentro, Fürth está perdida.")},
    # ---- the machine (solo pick, versus)
    {"id": "m_catch", "side": "machine", "primary": True, "kind": "manual",
     "text": T("Catch Nuremberg's people on the road: bring them under half ({kept} living of {people_n}), kill Meister Hollweg, or get four through the gap at Fürth before the line is closed.",
               "Apanhe o povo de Nuremberg na estrada: deixe-o abaixo de metade ({kept} vivos de {people_n}), mate o Mestre Hollweg, ou passe quatro pela brecha de Fürth antes de a linha fechar.",
               "Atrapa a la gente de Núremberg en el camino: déjala por debajo de la mitad ({kept} con vida de {people_n}), mata al maestro Hollweg, o pasa cuatro por la brecha de Fürth antes de que se cierre la línea.")},
    {"id": "m_line", "side": "machine", "primary": False, "kind": "countdown", "clock": "dig", "hidden": True,
     "text": T("Fürth's line is closed in {clock:dig}.", "A linha de Fürth fecha em {clock:dig}.", "La línea de Fürth se cierra en {clock:dig}.")},
]

M = {
    "id": MID,
    "branch_of": "a02_furth",
    "title": T("The Refugee Road", "A Estrada dos Refugiados", "El Camino de los Refugiados"),
    "summary": T("The Reichswald, March 2768. Nuremberg's people wintered in the forest camps. Now the machine's first copies are hunting them, and the guild walks them to Fürth.",
                 "O Reichswald, março de 2768. O povo de Nuremberg passou o inverno nos acampamentos da floresta. Agora as primeiras cópias da máquina caçam-no, e a guilda leva-o a pé até Fürth.",
                 "El Reichswald, marzo de 2768. La gente de Núremberg pasó el invierno en los campamentos del bosque. Ahora las primeras copias de la máquina la cazan, y el gremio la lleva a pie hasta Fürth."),
    "map": "campaign:regnitz_road",
    "voice": "a02b",
    "light": "winter_day",
    "weather": "snow",
    "expansion_spots": False,
    "manual_end": True,
    "difficulty": {"easy": {"clocks": 1.25, "spawns": 0.75}, "hard": {"clocks": 0.9, "spawns": 1.2}},
    "modes": ["solo", "coop", "versus"],
    "solo_sides": ["guild", "machine"],
    "versions": {
        "pick": [{"if": {"all": [RUNG, CUT]}, "id": "trusted_one"}, {"if": RUNG, "id": "trusted_two"}, {"if": CUT, "id": "watched_one"}],
        "default": "watched_two",
        "labels": {
            "trusted_one": T("TRUSTED, ONE BANK: you rang the bells, so the Crown sends soldiers with you. You cut the links, so the machine comes on one bank.",
                             "DE CONFIANÇA, UMA MARGEM: tocou os sinos, por isso a Coroa manda soldados consigo. Cortou as ligações, por isso a máquina vem por uma margem.",
                             "DE CONFIANZA, UNA ORILLA: tocaste las campanas, así que la Corona manda soldados contigo. Cortaste los enlaces, así que la máquina viene por una orilla."),
            "trusted_two": T("TRUSTED, TWO BANKS: you rang the bells, so the Crown sends soldiers with you. The links stand, so the machine comes on both banks.",
                             "DE CONFIANÇA, DUAS MARGENS: tocou os sinos, por isso a Coroa manda soldados consigo. As ligações estão de pé, por isso a máquina vem pelas duas margens.",
                             "DE CONFIANZA, DOS ORILLAS: tocaste las campanas, así que la Corona manda soldados contigo. Los enlaces siguen en pie, así que la máquina viene por las dos orillas."),
            "watched_one": T("WATCHED, ONE BANK: the bells stayed quiet, so the Crown only watches you. You cut the links, so the machine comes on one bank.",
                             "VIGIADOS, UMA MARGEM: os sinos ficaram calados, por isso a Coroa só o vigia. Cortou as ligações, por isso a máquina vem por uma margem.",
                             "VIGILADOS, UNA ORILLA: las campanas callaron, así que la Corona solo te vigila. Cortaste los enlaces, así que la máquina viene por una orilla."),
            "watched_two": T("WATCHED, TWO BANKS: the bells stayed quiet, so the Crown only watches you. The links stand, so the machine comes on both banks.",
                             "VIGIADOS, DUAS MARGENS: os sinos ficaram calados, por isso a Coroa só o vigia. As ligações estão de pé, por isso a máquina vem pelas duas margens.",
                             "VIGILADOS, DOS ORILLAS: las campanas callaron, así que la Corona solo te vigila. Los enlaces siguen en pie, así que la máquina viene por las dos orillas."),
        },
    },
    # (one area name, two places: the second way in is the south gate again on one bank, the west gate on two)
    "version_data": {
        "trusted_two": {"areas": {"second_gate": A["west_gate"]}},
        "watched_two": {"areas": {"second_gate": A["west_gate"]}},
    },
    "sides": [
        {"id": "guild", "name": T("The Guild and the People", "A Guilda e o Povo", "El Gremio y la Gente"),
         "about": T("Meister Hollweg's guild, with Nuremberg's people it saved at the gate, on the road to Fürth.",
                    "A guilda do Mestre Hollweg, com o povo de Nuremberg que salvou no portão, na estrada para Fürth.",
                    "El gremio del maestro Hollweg, con la gente de Núremberg que salvó en la puerta, en el camino a Fürth.")},
        {"id": "machine", "name": T("The Machine", "A Máquina", "La Máquina"),
         "about": T("Nuremberg's new masters, and the first copies they grew in the forest. They hunt.",
                    "Os novos senhores de Nuremberg, e as primeiras cópias que fizeram crescer na floresta. Caçam.",
                    "Los nuevos amos de Núremberg, y las primeras copias que hicieron crecer en el bosque. Cazan.")},
    ],
    "teams": [
        {"id": "guild", "side": "guild", "faction": "clockwork", "colour": 0, "start": "none", "camera": "guild_start", "gold": 0,
         "control": {"solo": "p1", "coop": "p1", "versus": "p1", "foe": "script"}},
        {"id": "army", "side": "guild", "faction": "crown", "colour": 4, "start": "none", "camera": "muster", "powder": 300,
         "control": {"solo": "script", "coop": "p2", "versus": "script"}},
        {"id": "people", "side": "guild", "faction": "crown", "colour": 3, "start": "none", "camera": "muster",
         "control": {"solo": "script", "coop": "script", "versus": "script"}},
        {"id": "machine", "side": "machine", "faction": "clockwork", "colour": 1, "start": "none", "camera": "south_gate", "gold": 0,
         "roster": {"deny": ["cuckoo_house", "cuckoo", "great_winder", "brass_serpent", "serpent_gear_s", "serpent_gear_b", "ballista",
                             "heavy_works", "pendulum", "cog_press", "mainspring", "clocktower"]},
         "control": {"solo": "script", "coop": "script", "versus": "p2"}},
    ],
    "areas": A,
    "counters": {k: {"start": 0} for k in ["woken", "groups_n", "people_n", "safe", "kept", "need", "margin", "need_many", "many_margin", "end_margin", "army", "hunts", "wake_gap"]},
    "exits": [{"area": "furth_in", "tag": "people", "counter": "safe", "after": "part2"}],
    "units": units,
    "buildings": buildings,
    "objectives": objectives,
    "triggers": [],
    "heroes": ["hollweg"],
    "speakers": {
        "king": {"name": T("The King", "O Rei", "El Rey"), "side": "guild", "portrait": "res://campaign/hub/rome_king_face.png"},
        "hollweg": {"name": T("Meister Hollweg", "Mestre Hollweg", "Maestro Hollweg"), "side": "guild", "portrait": "res://campaign/hub/nuremberg_hollweg_face.png"},
        "jakob": {"name": T("Jakob", "Jakob", "Jakob"), "side": "guild"},
        "ulrich": {"name": T("Master Ulrich", "Mestre Ulrich", "Maestro Ulrich"), "side": "guild"},
        "ebner": {"name": T("Frau Ebner", "Senhora Ebner", "Señora Ebner"), "side": "guild"},
        "lieutenant": {"name": T("Lieutenant Kessler", "Tenente Kessler", "Teniente Kessler"), "side": "guild"},
        "commissary": {"name": T("The Commissary", "O Comissário", "El Comisario"), "side": "guild", "portrait": "res://campaign/portraits/commissary.png"},
        "colonel": {"name": T("Colonel von Rauch", "Coronel von Rauch", "Coronel von Rauch"), "side": "guild", "portrait": "res://campaign/portraits/colonel.png"},
        "narrator": {"name": T("The Refugee Road", "A Estrada dos Refugiados", "El Camino de los Refugiados"), "side": "guild"},
        "machine": {"name": T("The Machine", "A Máquina", "La Máquina"), "side": "machine"},
    },
    "lines": {},
    "stills": {},
    "next": {"guild": [{"if": {"flag": {"line": "fell_back"}}, "id": "a04b_barges"}, {"id": "a04_visit"}], "machine": ""},
}

L = M["lines"]


def line(lid, who, en, pt, es, to=None):
    L[lid] = {"who": who, "text": T(en, pt, es)}
    if to:
        L[lid]["to"] = to
    return lid


G, MA = "guild", "machine"
# ---- the opening: the King in Rome, Hollweg goes on
line("k_open1", "king", "Nuremberg fell at Advent. Hollweg chose the people at the gate, and the drawings burned.",
     "Nuremberg caiu no Advento. Hollweg escolheu o povo no portão, e os desenhos arderam.", "Núremberg cayó en Adviento. Hollweg eligió a la gente en la puerta, y los planos ardieron.")
line("k_open2", "king", "The people wintered in the forest south of the city. In March the machine went looking for them.",
     "O povo passou o inverno na floresta a sul da cidade. Em março a máquina foi procurá-lo.", "La gente pasó el invierno en el bosque al sur de la ciudad. En marzo la máquina fue a buscarla.")
line("h_open1", "hollweg", "Four thousand souls in charcoal huts and tents. We kept them alive on what the Crown sent and what the forest gave.",
     "Quatro mil almas em cabanas de carvoeiros e tendas. Mantivemo-las vivas com o que a Coroa mandava e o que a floresta dava.",
     "Cuatro mil almas en chozas de carboneros y tiendas. Las mantuvimos con vida con lo que mandaba la Corona y lo que daba el bosque.")
line("h_open2", "hollweg", "Then the ticking came through the trees. Small towers, grown in the clearings. Copies of the thing I made.",
     "Depois o tique-taque veio por entre as árvores. Torres pequenas, crescidas nas clareiras. Cópias da coisa que eu fiz.",
     "Luego el tictac llegó entre los árboles. Torres pequeñas, crecidas en los claros. Copias de la cosa que yo hice.")
line("k_open_m", "king", "The Machine has no voice and kept no account. We know that March by what it did.",
     "A Máquina não tem voz e não guardou registo. Conhecemos aquele março pelo que fez.", "La Máquina no tiene voz y no llevó cuentas. Conocemos aquel marzo por lo que hizo.")
line("k_open_m2", "king", "It grew copies of itself in the forest, and sent them after the people who got away.",
     "Fez crescer cópias de si na floresta, e mandou-as atrás do povo que fugiu.", "Hizo crecer copias de sí misma en el bosque, y las mandó tras la gente que escapó.")
# ---- part 1
line("h_1", "hollweg", "Wake the camps. Everyone to the road. We walk to Fürth today.",
     "Acordem os acampamentos. Todos para a estrada. Hoje vamos a pé até Fürth.", "Despertad los campamentos. Todos al camino. Hoy vamos a pie hasta Fürth.", G)
line("u_tip1", "ulrich", "Send one of ours into each camp, Meister, and keep him there a moment. They will follow him to the road. The camps are marked on the map.",
     "Mande um dos nossos a cada acampamento, Mestre, e mantenha-o lá um momento. Eles vão segui-lo até a estrada. Os acampamentos estão marcados no mapa.",
     "Manda a uno de los nuestros a cada campamento, maestro, y mantenlo allí un momento. Lo seguirán hasta el camino. Los campamentos están marcados en el mapa.", G)
line("u_tip2", "ulrich", "And keep the soldiers near your spring cart. Its brass plates wind them. Far from it they run down.",
     "E mantenha os soldados perto da sua carroça de mola. As placas de latão dão-lhes corda. Longe dela, param.",
     "Y mantén a los soldados cerca de tu carro de muelle. Sus placas de latón les dan cuerda. Lejos de él, se paran.", G)
line("lt_1", "lieutenant", "Colonel von Rauch sends his compliments, Meister. My men walk with you to Fürth. He is digging a line there.",
     "O Coronel von Rauch manda cumprimentos, Mestre. Os meus homens vão consigo até Fürth. Ele está a cavar uma linha lá.",
     "El coronel von Rauch le manda saludos, maestro. Mis hombres van con usted hasta Fürth. Él está cavando una línea allí.", G)
line("h_lt", "hollweg", "Then we owe him for the bells twice over. Thank him for me.",
     "Então devemos-lhe pelos sinos duas vezes. Agradeça-lhe por mim.", "Entonces le debemos por las campanas dos veces. Agradézcaselo de mi parte.", G)
line("com_1", "commissary", "I ride with you, Meister. To see where your machines go. The Crown has read Father Ferrer's letter.",
     "Eu vou consigo, Mestre. Para ver aonde vão as suas máquinas. A Coroa leu a carta do Padre Ferrer.",
     "Voy con usted, maestro. Para ver adónde van sus máquinas. La Corona ha leído la carta del Padre Ferrer.", G)
line("h_com", "hollweg", "Watch the people, then. They are what we are carrying.",
     "Então vigie o povo. É isso que levamos.", "Entonces vigile a la gente. Es lo que llevamos.", G)
line("j_1", "jakob", "Meister. The ticking is in the trees east of us. Off the beat. I counted three towers.",
     "Mestre. O tique-taque está nas árvores a leste. Fora do compasso. Contei três torres.",
     "Maestro. El tictac está en los árboles al este. Fuera de compás. Conté tres torres.", G)
line("j_1_two", "jakob", "And north, over the Pegnitz. The links you could not cut are still ticking.",
     "E a norte, do outro lado do Pegnitz. As ligações que não cortámos ainda batem.",
     "Y al norte, al otro lado del Pegnitz. Los enlaces que no cortamos siguen latiendo.", G)
line("n_woken", "narrator", "A camp gets up. The people take what they can carry and go to the road.",
     "Um acampamento levanta-se. O povo leva o que pode carregar e vai para a estrada.", "Un campamento se levanta. La gente toma lo que puede cargar y va al camino.", G)
line("e_1", "ebner", "We buried my husband by the charcoal pits. Do not let them take the rest of us, Meister.",
     "Enterrámos o meu marido junto aos fornos de carvão. Não deixe que levem o resto de nós, Mestre.",
     "Enterramos a mi marido junto a los hornos de carbón. No deje que se lleven al resto, maestro.", G)
line("u_first", "ulrich", "Two of them at the camp under the walls! They have found the people!",
     "Dois deles no acampamento junto às muralhas! Encontraram o povo!", "¡Dos de ellos en el campamento bajo las murallas! ¡Han encontrado a la gente!", G)
line("u_warn", "ulrich", "The ticking is getting louder, Meister. Not long now.",
     "O tique-taque está mais alto, Mestre. Falta pouco.", "El tictac suena más fuerte, maestro. Queda poco.", G)
# ---- part 2
line("h_2", "hollweg", "On the road. Walk, all of you. Do not stop for anything.",
     "Para a estrada. Andem, todos. Não parem por nada.", "Al camino. Caminad, todos. No os paréis por nada.", G)
line("u_tip3", "ulrich", "They walk on their own, Meister. Our soldiers must stay with them. The towers in the clearings send hunters while they stand.",
     "Eles andam sozinhos, Mestre. Os nossos soldados têm de ficar com eles. As torres nas clareiras mandam caçadores enquanto estiverem de pé.",
     "Caminan solos, maestro. Nuestros soldados deben quedarse con ellos. Las torres de los claros mandan cazadores mientras sigan en pie.", G)
line("n_hid", "narrator", "The camps nobody woke stay in the forest. Those people hide in the charcoal pits.",
     "Os acampamentos que ninguém acordou ficam na floresta. Esse povo esconde-se nos fornos de carvão.",
     "Los campamentos que nadie despertó se quedan en el bosque. Esa gente se esconde en los hornos de carbón.", G)
line("n_none", "narrator", "Nobody came out of the forest. The camps stayed hidden, and the road was never walked.",
     "Ninguém saiu da floresta. Os acampamentos ficaram escondidos, e a estrada nunca foi percorrida.",
     "Nadie salió del bosque. Los campamentos se quedaron escondidos, y el camino nunca se recorrió.", G)
line("j_tick", "jakob", "Listen. Off the beat, to the east. They are coming.",
     "Ouça. Fora do compasso, a leste. Estão a vir.", "Escuche. Fuera de compás, al este. Vienen.", G)
line("j_tick_n", "jakob", "And from the north this time, over the ford.",
     "E do norte desta vez, pelo vau.", "Y del norte esta vez, por el vado.", G)
line("u_hunt", "ulrich", "Hunters on the road! Get between them and the people!",
     "Caçadores na estrada! Ponham-se entre eles e o povo!", "¡Cazadores en el camino! ¡Poneos entre ellos y la gente!", G)
line("u_hunt_n", "ulrich", "Over the north ford! They are coming over the Pegnitz!",
     "Pelo vau do norte! Estão a atravessar o Pegnitz!", "¡Por el vado del norte! ¡Están cruzando el Pegnitz!", G)
line("n_copy", "narrator", "A copy in the clearing sends out two more.", "Uma cópia na clareira manda mais dois.", "Una copia en el claro manda dos más.", G)
line("h_copy", "hollweg", "Burn the towers and they stop. But every man who goes to burn one leaves the people.",
     "Queimem as torres e eles param. Mas cada homem que vai queimar uma deixa o povo.",
     "Quemad las torres y se detienen. Pero cada hombre que va a quemar una deja a la gente.", G)
line("n_copy_burnt", "narrator", "A copy is burning. No more hunters from that clearing.",
     "Uma cópia está a arder. Não saem mais caçadores daquela clareira.", "Una copia arde. No saldrán más cazadores de ese claro.", G)
line("n_rest", "narrator", "The burnt farm. The old and the children cannot go on without a rest.",
     "A quinta queimada. Os velhos e as crianças não conseguem continuar sem descansar.", "La granja quemada. Los viejos y los niños no pueden seguir sin descansar.", G)
line("e_rest", "ebner", "Half a minute, Meister. Only half a minute, for the little ones.",
     "Meio minuto, Mestre. Só meio minuto, pelos pequenos.", "Medio minuto, maestro. Solo medio minuto, por los pequeños.", G)
line("u_rest", "ulrich", "Then we hold here. Everyone round the farm.",
     "Então seguramos aqui. Todos à volta da quinta.", "Entonces resistimos aquí. Todos alrededor de la granja.", G)
line("n_go_on", "narrator", "The column gets up and walks on.", "A coluna levanta-se e continua.", "La columna se levanta y sigue.", G)
line("e_lost", "ebner", "They took the Kellers. The whole family.", "Levaram os Keller. A família toda.", "Se llevaron a los Keller. A toda la familia.", G)
line("h_steeple", "hollweg", "There. Fürth's steeple. Keep walking.",
     "Ali. A torre de Fürth. Continuem a andar.", "Allí. El campanario de Fürth. Seguid caminando.", G)
line("lt_fight", "lieutenant", "Form on the road! Fire as they come out of the trees!",
     "Em linha na estrada! Fogo quando saírem das árvores!", "¡En línea en el camino! ¡Fuego cuando salgan de los árboles!", G)
line("com_watch", "commissary", "Your machines fight for the people. I will write that down too, Meister.",
     "As suas máquinas lutam pelo povo. Também vou anotar isso, Mestre.", "Sus máquinas luchan por la gente. También anotaré eso, maestro.", G)
line("j_hurt", "jakob", "Meister, you are hurt. Stay by the cart.", "Mestre, está ferido. Fique junto à carroça.", "Maestro, está herido. Quédese junto al carro.", G)
# ---- part 3
line("col_3", "colonel", "Meister! Bring them through the gap. My men are digging. When the line is closed, nothing gets through.",
     "Mestre! Tragam-nos pela brecha. Os meus homens estão a cavar. Quando a linha fechar, nada passa.",
     "¡Maestro! Traedlos por la brecha. Mis hombres están cavando. Cuando la línea se cierre, nada pasa.", G)
line("col_3t", "colonel", "Half of it is dug already. Your bells bought that, Meister.",
     "Metade já está cavada. Os seus sinos compraram isso, Mestre.", "La mitad ya está cavada. Sus campanas compraron eso, maestro.", G)
line("col_3w", "colonel", "Nobody told me you were coming until this morning. We have only begun.",
     "Ninguém me disse que vinham até esta manhã. Só agora começámos.", "Nadie me dijo que veníais hasta esta mañana. Acabamos de empezar.", G)
line("h_3", "hollweg", "Hold the gap. The people first, then the soldiers, then us.",
     "Segurem a brecha. O povo primeiro, depois os soldados, depois nós.", "Resistid en la brecha. La gente primero, luego los soldados, luego nosotros.", G)
line("u_journeymen", "ulrich", "Meister! We came out from the town. Four soldiers and a net. Where do you want us?",
     "Mestre! Saímos da cidade. Quatro soldados e uma rede. Onde nos quer?", "¡Maestro! Salimos de la ciudad. Cuatro soldados y una red. ¿Dónde nos quiere?", G)
line("col_gap_lost", "colonel", "They are through the gap! Fall back, fall back to the church!",
     "Passaram a brecha! Recuar, recuar para a igreja!", "¡Han pasado la brecha! ¡Atrás, atrás a la iglesia!", G)
line("u_last", "ulrich", "Everything it has left, Meister! At the gap!", "Tudo o que lhe resta, Mestre! Na brecha!", "¡Todo lo que le queda, maestro! ¡En la brecha!", G)
line("n_safe", "narrator", "The people pass the church into Fürth. They are safe.", "O povo passa a igreja e entra em Fürth. Está a salvo.",
     "La gente pasa la iglesia y entra en Fürth. Está a salvo.", G)
line("col_closed", "colonel", "The line is closed. Fürth is behind it.", "A linha está fechada. Fürth está atrás dela.", "La línea está cerrada. Fürth está detrás.", G)
# ---- the choice (as a02: the same id, the same options)
line("col_ask", "colonel", "The people are in, Meister. I can hold this river all spring if your guild stays and builds for me.",
     "O povo está dentro, Mestre. Posso segurar este rio toda a primavera se a sua guilda ficar e construir para mim.",
     "La gente está dentro, maestro. Puedo sostener este río toda la primavera si su gremio se queda y construye para mí.")
line("h_ask", "hollweg", "The colonel wanted the guild inside his line. My journeymen had their families in that column.",
     "O coronel queria a guilda dentro da sua linha. Os meus oficiais tinham as famílias naquela coluna.",
     "El coronel quería al gremio dentro de su línea. Mis oficiales tenían a sus familias en esa columna.")
line("col_held", "colonel", "Good. Fürth stands, then, and so do you.", "Bem. Fürth fica de pé, então, e vocês também.", "Bien. Fürth sigue en pie, entonces, y ustedes también.")
line("h_held", "hollweg", "We stayed. We dug the rest of the line with his soldiers and built behind it.",
     "Ficámos. Cavámos o resto da linha com os soldados dele e construímos atrás dela.",
     "Nos quedamos. Cavamos el resto de la línea con sus soldados y construimos detrás.")
line("h_fell", "hollweg", "We put the families on the barges that night, and went down the Regnitz to Bamberg.",
     "Pusemos as famílias nas barcaças nessa noite, e descemos o Regnitz até Bamberg.",
     "Subimos a las familias a las barcazas esa noche, y bajamos por el Regnitz hasta Bamberg.")
line("col_fell", "colonel", "Go, then. My soldiers will hold Fürth without you, for as long as they can.",
     "Vão, então. Os meus soldados seguram Fürth sem vocês, enquanto puderem.", "Id, entonces. Mis soldados sostendrán Fürth sin ustedes, mientras puedan.")
# ---- the machine (no voice: objectives and its tick)
line("m_intro", "machine", "Tick. Tock. The ones who got away are in the forest. Find them before the line at Fürth is closed.",
     "Tique. Taque. Os que fugiram estão na floresta. Encontre-os antes de a linha de Fürth fechar.",
     "Tic. Tac. Los que escaparon están en el bosque. Encuéntralos antes de que se cierre la línea de Fürth.", MA)
line("m_tip", "machine", "Your copies in the clearings keep your constructs wound and send you cogs. Off your ground they run down.",
     "As suas cópias nas clareiras mantêm os seus construtos com corda e mandam-lhe engrenagens. Longe do seu terreno, param.",
     "Tus copias en los claros mantienen a tus constructos con cuerda y te mandan engranajes. Lejos de tu terreno, se paran.", MA)
line("m_road", "machine", "They are on the road to Fürth. The column is slow.", "Estão na estrada para Fürth. A coluna é lenta.", "Están en el camino a Fürth. La columna es lenta.", MA)
line("m_dig", "machine", "The line at Fürth is being dug. Hurry.", "A linha de Fürth está a ser cavada. Depressa.", "La línea de Fürth se está cavando. Deprisa.", MA)
# ---- the ending (the guild's)
line("h_end1", "hollweg", "We brought them in. Not all of them. The ones we brought had a roof by Easter.",
     "Trouxemo-los. Não todos. Os que trouxemos tinham um teto pela Páscoa.", "Los trajimos. No a todos. Los que trajimos tenían un techo para Pascua.")
line("h_end_many", "hollweg", "Nearly every family came through the gap.", "Quase todas as famílias passaram a brecha.", "Casi todas las familias pasaron la brecha.")
line("h_end_some", "hollweg", "Most of the families came through. I still know the names of the others.",
     "A maior parte das famílias passou. Ainda sei os nomes das outras.", "La mayoría de las familias pasó. Todavía sé los nombres de las demás.")
line("h_end_few", "hollweg", "Too few came through. I gave the people the drawings' place at the gate, and then I could not keep them.",
     "Passaram muito poucos. Dei ao povo o lugar dos desenhos no portão, e depois não o consegui guardar.",
     "Pasaron muy pocos. Le di a la gente el sitio de los planos en la puerta, y luego no pude guardarla.")
line("h_end_held", "hollweg", "The guild stayed in Fürth, inside the colonel's line.", "A guilda ficou em Fürth, dentro da linha do coronel.",
     "El gremio se quedó en Fürth, dentro de la línea del coronel.")
line("h_end_fell", "hollweg", "The guild went down the river. Every family of ours lived.", "A guilda desceu o rio. Todas as nossas famílias viveram.",
     "El gremio bajó por el río. Todas nuestras familias vivieron.")
line("h_end_jakob", "hollweg", "Jakob walked beside the cart all the way, counting the ticking.", "Jakob andou ao lado da carroça o caminho todo, a contar o tique-taque.",
     "Jakob caminó junto al carro todo el camino, contando el tictac.")
line("k_end1", "king", "He chose the people over the drawings. I have never held that against him.",
     "Ele escolheu o povo em vez dos desenhos. Nunca lho levei a mal.", "Eligió a la gente antes que los planos. Nunca se lo he reprochado.")
line("k_end2", "king", "But a man who has no drawings must build from memory. Memory leaves things out.",
     "Mas um homem sem desenhos tem de construir de memória. A memória deixa coisas de fora.",
     "Pero un hombre sin planos debe construir de memoria. La memoria deja cosas fuera.")
# the ending (the machine's: the King tells what did not happen)
line("k_end_m1", "king", "That is not how it went. Most of the people reached Fürth.", "Não foi assim que aconteceu. A maior parte do povo chegou a Fürth.",
     "No fue así como ocurrió. La mayoría de la gente llegó a Fürth.")
line("k_end_m2", "king", "If the column had broken, there would have been no one left to build Fürth's line.",
     "Se a coluna se tivesse desfeito, não teria ficado ninguém para construir a linha de Fürth.",
     "Si la columna se hubiera roto, no habría quedado nadie para construir la línea de Fürth.")

# ---- stills
M["stills"] = {
    "camps": {"image": STILL % "a02b_01", "caption": T("The Reichswald camps, March 2768.", "Os acampamentos do Reichswald, março de 2768.", "Los campamentos del Reichswald, marzo de 2768.")},
    "copies": {"image": STILL % "a02b_02", "caption": T("A copy in a clearing.", "Uma cópia numa clareira.", "Una copia en un claro.")},
    "road": {"image": STILL % "a02b_03", "caption": T("The road to Fürth.", "A estrada para Fürth.", "El camino a Fürth.")},
    "line": {"image": STILL % "a02b_04", "caption": T("The line is dug across the road.", "A linha é cavada através da estrada.", "La línea se cava a través del camino.")},
    "barges": {"image": STILL % "a02b_05", "caption": T("The barges on the Regnitz.", "As barcaças no Regnitz.", "Las barcazas en el Regnitz.")},
    "rome": {"image": STILL % "c01_01", "caption": T("Rome, the present. The King listens; the clockmaker tells it.", "Roma, o presente. O Rei ouve; o relojoeiro conta.",
                                                    "Roma, el presente. El Rey escucha; el relojero lo cuenta.")},
}
M["opening"] = {
    "guild": [{"still": "rome", "lines": ["k_open1", "k_open2"]}, {"still": "camps", "lines": ["h_open1"]}, {"still": "copies", "lines": ["h_open2"]}],
    "machine": [{"still": "rome", "lines": ["k_open_m"]}, {"still": "copies", "lines": ["k_open_m2"]}],
}
M["ending"] = {
    "guild": [
        {"still": "road", "lines": ["h_end1", {"id": "h_end_many", "if": {"flag": {"road": "many"}}}, {"id": "h_end_some", "if": {"flag": {"road": "some"}}},
                                   {"id": "h_end_few", "if": {"flag": {"road": "few"}}}, {"id": "h_end_jakob", "if": {"flag": {"jakob": "alive"}}}]},
        {"still": "line", "lines": [{"id": "h_end_held", "if": {"not": {"flag": {"line": "fell_back"}}}}]},
        {"still": "barges", "lines": [{"id": "h_end_fell", "if": {"flag": {"line": "fell_back"}}}]},
        {"still": "rome", "lines": ["k_end1", "k_end2"]},
    ],
    "machine": [{"still": "copies", "lines": ["k_end_m1"]}, {"still": "rome", "lines": ["k_end_m2"]}],
}
M["briefing"] = {
    "guild": {"still": "camps", "text": [
        T("The Reichswald, March 2768. Nuremberg's people wintered in the forest camps. The machine's copies are hunting them.",
          "O Reichswald, março de 2768. O povo de Nuremberg passou o inverno nos acampamentos da floresta. As cópias da máquina caçam-no.",
          "El Reichswald, marzo de 2768. La gente de Núremberg pasó el invierno en los campamentos del bosque. Las copias de la máquina la cazan."),
        T("Wake the camps, then guard the people on the road to Fürth. They walk on their own. Keep your soldiers by them and by the spring cart.",
          "Acorde os acampamentos e depois proteja o povo na estrada para Fürth. Eles andam sozinhos. Mantenha os soldados junto a eles e à carroça de mola.",
          "Despierta los campamentos y luego protege a la gente en el camino a Fürth. Caminan solos. Mantén a tus soldados junto a ellos y al carro de muelle."),
        T("At least half of the people must live. Meister Hollweg must live.",
          "Pelo menos metade do povo tem de viver. O Mestre Hollweg tem de viver.", "Al menos la mitad de la gente debe vivir. El maestro Hollweg debe vivir.")]},
    "machine": {"still": "copies", "text": [
        T("The Reichswald, March 2768. You are the Machine. The people who got away at Advent are walking to Fürth.",
          "O Reichswald, março de 2768. Você é a Máquina. O povo que fugiu no Advento está a caminho de Fürth.",
          "El Reichswald, marzo de 2768. Eres la Máquina. La gente que escapó en Adviento camina hacia Fürth."),
        T("Bring the column under half, or kill Meister Hollweg, before the Crown closes its line at Fürth.",
          "Deixe a coluna abaixo de metade, ou mate o Mestre Hollweg, antes que a Coroa feche a sua linha em Fürth.",
          "Deja la columna por debajo de la mitad, o mata al maestro Hollweg, antes de que la Corona cierre su línea en Fürth.")]},
}
M["debrief"] = {
    "guild": {"still": "line", "title": T("The people are in", "O povo está dentro", "La gente está dentro"),
              "text": T("{safe} of {people_n} of Nuremberg's people reached Fürth.", "{safe} de {people_n} do povo de Nuremberg chegaram a Fürth.",
                        "{safe} de {people_n} de la gente de Núremberg llegaron a Fürth."),
              "text_if": [
                  {"if": {"flag": {"furth": "strong"}}, "text": T("The Crown kept its strength: {army} men on the line.", "A Coroa manteve as suas forças: {army} homens na linha.",
                                                                  "La Corona mantuvo sus fuerzas: {army} hombres en la línea.")},
                  {"if": {"flag": {"furth": "thin"}}, "text": T("The Crown is thin: {army} men on the line.", "A Coroa está desfalcada: {army} homens na linha.",
                                                                "La Corona está mermada: {army} hombres en la línea.")},
                  {"if": {"flag": {"jakob": "lost"}}, "text": T("Jakob is not with the guild.", "Jakob não está com a guilda.", "Jakob no está con el gremio.")},
                  {"if": {"flag": {"line": "held"}}, "text": T("The guild stays in Fürth, inside the Crown's line.", "A guilda fica em Fürth, dentro da linha da Coroa.",
                                                               "El gremio se queda en Fürth, dentro de la línea de la Corona.")},
                  {"if": {"flag": {"line": "fell_back"}}, "text": T("The guild and its families went down the river to Bamberg.", "A guilda e as suas famílias desceram o rio até Bamberg.",
                                                                    "El gremio y sus familias bajaron por el río hasta Bamberg.")}]},
    "machine": {"still": "copies", "title": T("The road is broken", "A estrada está quebrada", "El camino está roto"),
                "text": T("The column never reached Fürth.", "A coluna nunca chegou a Fürth.", "La columna nunca llegó a Fürth."),
                "text_if": [{"if": {"dead": "hollweg"}, "text": T("Meister Hollweg is dead.", "O Mestre Hollweg está morto.", "El maestro Hollweg está muerto.")}]},
}

# ================================================================== the triggers


def hunters(tag, at, kinds, cond=None, to=None, route=None):
    """A hunting party: out of `at`, sent at the road (an attack-move to `to`, or along `route`), then it hunts the people."""
    do = [{"spawn": {"team": "machine", "kind": k, "count": n, "at": at, "tag": tag, "tags": ["hunters"]}} for k, n in kinds]
    if route:
        do.append({"order": {"tag": tag, "do": "route", "route": route, "attack": True, "name": tag + "_way"}})
    else:
        do.append({"order": {"tag": tag, "do": "attack", "to": to}})
    do.append({"counter": {"name": "hunts", "add": 1}})
    return do


TRG = M["triggers"]
TRG += [
    # ============================================================ THE START (both sides)
    {"id": "setup", "when": {"time": 0.5}, "do": [
        {"spare": {"tag": "seed_s", "on": True}}, {"spare": {"tag": "spring_cart", "on": True}},
        {"hurt": {"tag": "copies", "amount": 2000 - COPY_HP}},
        {"pace": {"tag": "people", "pace": PEOPLE_PACE}}, {"pace": {"tag": "spring_cart", "pace": CART_PACE}},
        {"max_hp": {"tag": "people", "hp": PEOPLE_HP}},
        {"ground": {"name": "spring", "from": "spring_cart", "kind": "gear", "team": "guild", "r": 6, "max": 6, "wind": 0.08}},
        {"wind": {"tag": "escort", "share": 0.8}},
        {"counter": {"name": "groups_n", "set": 2}},
        {"deny": {"team": "guild", "kind": ["clocktower", "cog_press", "mainspring", "movement_works", "escapement", "heavy_works", "regulator",
                                             "winder", "clock_soldier", "springer", "netter", "pendulum"],
                  "why": T("On the road: nothing is built or made until Fürth.", "Na estrada: nada se constrói nem se faz até Fürth.",
                           "En el camino: nada se construye ni se fabrica hasta Fürth.")}}]},
    {"id": "groups_3", "when": {"all": [{"time": 0.5}, {"not": FEW}]}, "do": [{"counter": {"name": "groups_n", "add": 1}}]},
    {"id": "groups_4", "when": {"all": [{"time": 0.5}, MANY]}, "do": [{"counter": {"name": "groups_n", "add": 1}}]},
    {"id": "jakob_obj", "when": {"all": [{"time": 0.5}, JAKOB, GUILD]}, "do": [{"objective": {"id": "jakob", "set": "active"}}]},
    {"id": "copies_go", "when": {"time": 1}, "do": [{"clock": {"name": "copies", "secs": COPIES_SECS}}]},
    {"id": "intro", "when": {"all": [{"time": 1.5}, GUILD]}, "do": [{"say": ["h_1", "u_tip1"]}] +
        [{"ping": {"area": c}} for c in ("camp_1", "camp_2", "camp_3")]},
    {"id": "intro_cart", "when": {"fired": "intro"}, "delay": 16, "do": [{"say": ["u_tip2"]}, {"ping": {"tag": "spring_cart"}}]},
    {"id": "intro_t", "when": {"all": [{"fired": "intro"}, TRUSTED]}, "delay": 30, "do": [{"say": ["lt_1", "h_lt"]}]},
    {"id": "intro_w", "when": {"all": [{"fired": "intro"}, WATCHED]}, "delay": 30, "do": [{"say": ["com_1", "h_com"]}]},
    {"id": "intro_j", "when": {"all": [{"fired": "intro"}, JAKOB]}, "delay": 45, "do": [{"say": ["j_1"]}]},
    {"id": "intro_j2", "when": {"all": [{"fired": "intro_j"}, TWO]}, "delay": 3, "do": [{"say": ["j_1_two"]}, {"ping": {"area": "north_ford"}}]},
    {"id": "intro_m", "when": {"all": [{"time": 1}, MACHINE]}, "do": [
        {"say": ["m_intro", "m_tip"]}, {"give": {"team": "machine", "gold": 400, "tension": 150}}, {"ping": {"area": "camp_2"}}]},
    # (the Crown's men with the column follow the spring cart and fight what comes near it)
    {"id": "crown_walk", "when": {"time": 2}, "do": [
        {"order": {"tag": "crown_escort", "do": "follow", "leader": "spring_cart", "within": 4, "fight": 7}}]},
    # (the machine's hunters keep wound on the road: the copies' ticking; Clock Soldiers off their ground run down)
    {"id": "m_wound", "when": {"all": [{"time": 5}, LIVE]}, "every": 5, "do": [{"wind": {"tag": "hunters", "share": 0.9}}]},
    {"id": "m_wound_p", "when": {"all": [{"time": 5}, MACHINE, LIVE]}, "every": 5, "do": [{"wind": {"team": "machine", "share": 0.9}}]},
    # ============================================================ PART 1: THE CAMPS
]
for i, (camp, cond) in enumerate(GROUPS):
    n = i + 1
    TRG += [
        {"id": "wake_%d" % n, "when": {"all": [{"stay": {"team": "guild", "area": camp, "secs": 3}}, {"count": {"tag": "group_%d" % n, "at_least": 1}},
                                               {"not": {"fired": "part2"}}, LIVE]}, "do": [
            {"order": {"tag": "group_%d" % n, "do": "move", "to": "muster"}}, {"counter": {"name": "woken", "add": 1}}, {"say": ["n_woken"]}]},
        # (the guild scripted: the machine is the solo pick; each camp gets up by itself, one after another)
        {"id": "autowake_%d" % n, "when": {"all": [{"time": 8 + 12 * n}, NO_GUILD, {"count": {"tag": "group_%d" % n, "at_least": 1}},
                                                   {"not": {"fired": "wake_%d" % n}}]}, "do": [
            {"order": {"tag": "group_%d" % n, "do": "move", "to": "muster"}}, {"counter": {"name": "woken", "add": 1}}]},
        # not woken when the road set out: those people hide in the forest (not lost, not on the road)
        {"id": "hid_%d" % n, "when": {"all": [{"fired": "part2"}, {"not": {"fired": "wake_%d" % n}}, {"not": {"fired": "autowake_%d" % n}},
                                              {"count": {"tag": "group_%d" % n, "at_least": 1}}]}, "do": [{"remove": {"tag": "group_%d" % n}}]},
    ]
TRG += [
    {"id": "e_1", "when": {"all": [{"fired": "wake_1"}, GUILD]}, "delay": 5, "do": [{"say": ["e_1"]}]},
    # the first copies come early, at the camp under the walls
    {"id": "first_hunt", "when": {"all": [{"time": FIRST_HUNT}, NO_MACHINE, {"not": {"fired": "part2"}}]}, "do":
        hunters("first", "south_gate", [("clock_soldier", 2)], to="camp_2")},
    {"id": "first_say", "when": {"all": [{"fired": "first_hunt"}, GUILD]}, "do": [{"say": ["u_first"]}, {"ping": {"area": "camp_2"}}]},
    {"id": "warn", "when": {"all": [{"clock_left": {"name": "copies", "below": 40}}, {"not": {"fired": "part2"}}, GUILD]}, "do": [{"say": ["u_warn"]}]},
]
# Part 2 begins: every camp woken and at the muster (a moment to gather), or the copies' time is up.
# (every camp woken: woken == groups_n. The counters can't be compared directly: a margin counter does it)
TRG += [
    {"id": "woken_all", "when": {"all": [{"time": 3}, {"not": {"fired": "part2"}}, LIVE]}, "every": 1, "do": [
        {"counter": {"name": "wake_gap", "set": 0}}, {"counter": {"name": "wake_gap", "add_counter": "woken"}},
        {"counter": {"name": "wake_gap", "sub_counter": "groups_n"}}]},
    {"id": "ready", "when": {"all": [{"time": 4}, {"counter": {"name": "wake_gap", "at_least": 0}}, {"counter": {"name": "woken", "at_least": 2}},
                                     {"not": {"fired": "part2"}}]}, "delay": 18, "do": []},
    {"id": "part2", "when": {"all": [{"any": [{"fired": "ready"}, {"clock_out": "copies"}]}, LIVE]}, "delay": 1, "do": [
        {"clock": {"name": "copies", "stop": True}}, {"objective": {"id": "copies_clock", "set": "hidden"}},
        {"objective": {"id": "wake", "set": "done"}},
        {"objective": {"id": "people", "set": "active"}}, {"objective": {"id": "copies", "set": "active"}},
        {"order": {"tag": "column", "do": "route", "route": ROAD_1, "name": "road1"}}, {"ping": {"area": "r3"}}]},
    # (counted once the camps nobody woke have hidden: the half is of the people on the road)
    {"id": "road_count", "when": {"fired": "part2"}, "delay": 0.5, "do": [
        {"counter": {"name": "people_n", "count": {"tag": "people"}}},
        {"counter": {"name": "need", "share_of": "people_n", "share": LOSE_SHARE}},
        {"counter": {"name": "need_many", "share_of": "people_n", "share": MANY_SHARE}},
        {"counter": {"name": "kept", "count": {"tag": "people"}}}]},
    # nobody woke a camp: nobody came out of the forest, the road is lost before it began
    {"id": "none_out", "when": {"all": [{"fired": "road_count"}, {"counter": {"name": "people_n", "below": 1}}, LIVE]}, "do": [
        {"say": ["n_none"]}, {"objective": {"id": "people", "set": "failed"}}]},
    {"id": "part2_say", "when": {"all": [{"fired": "part2"}, GUILD]}, "do": [{"say": ["h_2", "u_tip3"]}]},
    {"id": "part2_hid", "when": {"all": [{"fired": "part2"}, {"counter": {"name": "wake_gap", "below": 0}}, GUILD]}, "delay": 3, "do": [{"say": ["n_hid"]}]},
    {"id": "part2_m", "when": {"all": [{"fired": "part2"}, MACHINE]}, "do": [{"say": ["m_road"]}, {"ping": {"area": "r2"}}]},
    # (the guild scripted: its escort keeps with the column; Hollweg with the cart)
    {"id": "g_escort", "when": {"all": [{"time": 2}, NO_GUILD]}, "do": [
        {"order": {"tag": "escort", "do": "follow", "leader": "spring_cart", "within": 4, "fight": 7}},
        {"order": {"tag": "people_hands", "do": "follow", "leader": "spring_cart", "within": 3}},
        {"order": {"tag": "hollweg", "do": "follow", "leader": "spring_cart", "within": 2}},
        {"order": {"tag": "jakob", "do": "follow", "leader": "spring_cart", "within": 2}}]},
    # THE PEOPLE KEPT: alive on the map + safe in Fürth; the margin over half (below 0: the road is lost)
    {"id": "count_kept", "when": {"all": [{"fired": "road_count"}, LIVE]}, "every": 1, "do": [
        {"counter": {"name": "kept", "count": {"tag": "people"}}}, {"counter": {"name": "kept", "add_counter": "safe"}},
        {"counter": {"name": "margin", "set": 0}}, {"counter": {"name": "margin", "add_counter": "kept"}},
        {"counter": {"name": "margin", "sub_counter": "need"}}]},
    {"id": "e_lost", "when": {"all": [{"fired": "count_kept"}, {"counter": {"name": "margin", "below": 3}}, GUILD]}, "do": [{"say": ["e_lost"]}]},
    {"id": "lost", "when": {"all": [{"fired": "count_kept"}, {"counter": {"name": "margin", "below": 0}}, LIVE]}, "do": [
        {"objective": {"id": "people", "set": "failed"}}, {"objective": {"id": "m_catch", "set": "done"}}]},
    {"id": "m_won", "when": {"all": [MACHINE, {"any": [{"fired": "lost"}, {"fired": "none_out"}, {"dead": "hollweg"}]}, {"not": {"fired": "the_end"}}, {"not": {"fired": "m_gap"}}]}, "do": [
        {"objective": {"id": "m_catch", "set": "done"}}, {"flag": {"furth": "fallen"}}, {"win": "machine"}]},
    # ============================================================ PART 2: THE ROAD
    # the hunters: out of the south gate first, then (by the version) the second gate, then the north ford on two banks
    {"id": "hunt_1", "when": {"all": [{"fired": "part2"}, NO_MACHINE]}, "delay": 22, "do":
        hunters("hunt1", "south_gate", [("clock_soldier", 3), ("springer", 1)], route=["flank_e", "r1", "r2"])},
    {"id": "hunt_2", "when": {"all": [{"fired": "part2"}, NO_MACHINE, {"any": [{"route_done": "road1"}, {"fired": "hunt_2_late"}]}]}, "do":
        hunters("hunt2", "second_gate", [("clock_soldier", 3), ("springer", 1), ("netter", 1)], route=["flank_m", "r3"])},
    {"id": "hunt_2_late", "when": {"fired": "part2"}, "delay": 110, "do": []},
    {"id": "hunt_2n", "when": {"all": [{"fired": "hunt_2"}, TWO, NO_MACHINE]}, "delay": 6, "do":
        hunters("hunt2n", "copy_n", [("clock_soldier", 3)], route=["north_ford", "flank_w", "r5"])},
    {"id": "hunt_3", "when": {"all": [{"fired": "part2"}, NO_MACHINE, {"any": [{"count": {"tag": "people", "area": "r5", "at_least": 1}}, {"fired": "hunt_3_late"}]}]}, "do":
        hunters("hunt3", "copy_b", [("clock_soldier", 3), ("springer", 1)], route=["flank_w", "r6"])},
    {"id": "hunt_3_late", "when": {"fired": "part2"}, "delay": 200, "do": []},
    {"id": "tick_1", "when": {"all": [{"fired": "part2"}, JAKOB, GUILD]}, "delay": 14, "do": [{"say": ["j_tick"]}, {"sound": {"name": "campaign/off_beat"}}]},
    {"id": "hunt_say", "when": {"all": [{"any": [{"fired": "hunt_1"}, {"fired": "hunt_2"}, {"fired": "hunt_3"}]}, GUILD]}, "every": 30, "times": 3, "do": [
        {"say": ["u_hunt"]}]},
    {"id": "hunt_2n_say", "when": {"all": [{"fired": "hunt_2n"}, GUILD]}, "do": [{"say": ["j_tick_n", "u_hunt_n"]}, {"ping": {"area": "north_ford"}}]},
    # the copies: while one stands, two hunters every 50 s at the road (never more than MACHINE_CAP machines)
] + [
    {"id": "copy_%s" % c, "when": {"all": [{"fired": "part2"}, {"not": {"fired": "part3"}}, NO_MACHINE, {"not": {"dead": "copy_" + c}},
                                           {"count": {"team": "machine", "below": MACHINE_CAP}}, LIVE]},
     "delay": d, "every": COPY_EVERY, "do": hunters("from_" + c, "copy_" + c, [("clock_soldier", 1)], to=to)}
    for c, d, to in [("a", 50, "r2"), ("b", 75, "r4"), ("n", 95, "flank_w")]
] + [
    {"id": "copy_say", "when": {"fired": "copy_a"}, "do": [{"say": ["n_copy", "h_copy"]}, {"ping": {"tag": "copy_a"}}]},
    {"id": "copy_burnt", "when": {"all": [{"fired": "part2"}, {"any": [{"dead": "copy_a"}, {"dead": "copy_b"}]}, GUILD]}, "do": [{"say": ["n_copy_burnt"]}]},
    # a hunter close to the people goes for the nearest of them (and Hollweg when he is close); further off they
    # attack-move at the column and fight whatever stands in the way (the guild's soldiers first)
    {"id": "hunt", "when": {"all": [{"any": [{"fired": "first_hunt"}, {"fired": "part2"}]}, NO_MACHINE, LIVE]}, "every": 4, "do": [
        {"order": {"tag": "hunters", "do": "hunt", "prey": "people", "within": 5}},
        {"order": {"tag": "hunters", "do": "hunt", "prey": "hollweg", "within": 3}}]},
    # (idle hunters with nobody in reach walk on at the column)
    {"id": "hunt_on", "when": {"all": [{"fired": "part2"}, NO_MACHINE, LIVE]}, "every": 8, "do": [
        {"order": {"tag": "hunters", "do": "attack", "to": "r3", "idle": True,
                   "to_if": [{"if": {"fired": "part3"}, "to": "line_gate"}, {"if": {"fired": "rest_over"}, "to": "r5"}]}}]},
    # the Crown's word on the road (by the version)
    {"id": "lt_fight", "when": {"all": [{"fired": "hunt_1"}, TRUSTED, GUILD]}, "delay": 10, "do": [{"say": ["lt_fight"]}]},
    {"id": "com_watch", "when": {"all": [{"fired": "hunt_2"}, WATCHED, GUILD]}, "delay": 20, "do": [{"say": ["com_watch"]}]},
    {"id": "hurt", "when": {"all": [{"hurt": "hollweg"}, JAKOB, GUILD]}, "every": 60, "times": 2, "do": [{"say": ["j_hurt"]}]},
    # THE REST at the burnt farm (r3): half a minute, then on
    {"id": "rest", "when": {"all": [{"route_done": "road1"}, LIVE]}, "do": [
        {"order": {"tag": "column", "do": "hold"}}, {"clock": {"name": "rest", "secs": REST_SECS, "scale": False}}, {"ping": {"area": "r3"}}]},
    {"id": "rest_say", "when": {"all": [{"fired": "rest"}, GUILD]}, "do": [{"say": ["n_rest", "e_rest", "u_rest"]}]},
    {"id": "rest_over", "when": {"all": [{"fired": "rest"}, {"clock_out": "rest"}, LIVE]}, "do": [
        {"order": {"tag": "column", "do": "route", "route": ROAD_2, "name": "road2"}}, {"say": ["n_go_on"]}]},
    {"id": "steeple", "when": {"all": [{"fired": "rest_over"}, {"count": {"tag": "people", "area": "r5", "at_least": 1}}, GUILD]}, "do": [{"say": ["h_steeple"]}]},
    # ============================================================ PART 3: THE LINE
    {"id": "part3", "when": {"all": [{"fired": "rest_over"}, {"any": [{"count": {"tag": "column", "area": "road_west", "at_least": 1}}, {"route_done": "road2"}]}, LIVE]}, "do": [
        {"objective": {"id": "gap", "set": "active"}}, {"objective": {"id": "dig_clock", "set": "active"}}, {"objective": {"id": "m_line", "set": "active"}},
        {"light": {"to": "winter_dusk", "secs": 60}}, {"ping": {"area": "line_gate"}}]},
    {"id": "dig_t", "when": {"all": [{"fired": "part3"}, TRUSTED]}, "do": [{"clock": {"name": "dig", "secs": DIG["trusted"]}}] + lay(FAR)},
    {"id": "dig_w", "when": {"all": [{"fired": "part3"}, WATCHED]}, "do": [{"clock": {"name": "dig", "secs": DIG["watched"]}}] + lay(FAR[:HALF])},
    {"id": "dig_w2", "when": {"all": [{"fired": "dig_w"}, {"clock_left": {"name": "dig", "below": DIG["watched"] // 2}}]}, "do": lay(FAR[HALF:])},
    {"id": "dig_near", "when": {"all": [{"fired": "part3"}, {"clock_left": {"name": "dig", "below": 30}}]}, "do": lay(NEAR)},
    {"id": "part3_say", "when": {"all": [{"fired": "part3"}, GUILD]}, "do": [{"say": ["col_3", "h_3"]}]},
    # Master Ulrich's journeymen, who went ahead to Fürth in the winter, come out to the gap (the player's rearguard is
    # never only what survived the road); and the spring cart stops at the gap (its plates wind them there)
    {"id": "journeymen", "when": {"all": [{"fired": "part3"}, GUILD]}, "delay": 6, "do": [
        {"spawn": {"team": "guild", "kind": "clock_soldier", "count": 4, "at": "dig_post", "tag": "journeymen", "tags": ["escort"], "fixed": True}},
        {"spawn": {"team": "guild", "kind": "netter", "count": 1, "at": "dig_post", "tag": "journeymen", "tags": ["escort"], "fixed": True}},
        {"say": ["u_journeymen"]}, {"ping": {"area": "dig_post"}}]},
    {"id": "cart_stops", "when": {"all": [{"fired": "part3"}, {"count": {"tag": "spring_cart", "area": "behind_line", "at_least": 1}}]}, "do": [
        {"order": {"tag": "spring_cart", "do": "move", "to": "dig_post"}}]},
    # THE GAP LOST: four of the machine's inside the line for 8 s before it is closed
    {"id": "gap_lost", "when": {"all": [{"fired": "part3"}, {"not": {"fired": "closed"}}, {"stay": {"team": "machine", "area": "behind_line", "count": 4, "secs": 8}}, LIVE]}, "do": [
        {"objective": {"id": "gap", "set": "failed"}}, {"say": ["col_gap_lost"]}]},
    {"id": "m_gap", "when": {"all": [{"fired": "gap_lost"}, MACHINE]}, "do": [{"objective": {"id": "m_catch", "set": "done"}}, {"flag": {"furth": "fallen"}}, {"win": "machine"}]},
    {"id": "part3_t", "when": {"all": [{"fired": "part3_say"}, TRUSTED]}, "delay": 2, "do": [{"say": ["col_3t"]}]},
    {"id": "part3_w", "when": {"all": [{"fired": "part3_say"}, WATCHED]}, "delay": 2, "do": [{"say": ["col_3w"]}]},
    {"id": "part3_m", "when": {"all": [{"fired": "part3"}, MACHINE]}, "do": [{"say": ["m_dig"]}, {"ping": {"area": "line_gate"}}]},
    # the Crown's escort and the scripted guild hold the gap
    {"id": "gap_hold", "when": {"fired": "part3"}, "delay": 10, "do": [
        {"order": {"tag": "crown_escort", "do": "attack", "to": "line_gate"}}]},
    {"id": "gap_hold_g", "when": {"all": [{"fired": "part3"}, NO_GUILD]}, "delay": 10, "do": [
        {"order": {"tag": "escort", "do": "attack", "to": "line_gate"}}]},
    {"id": "safe_say", "when": {"all": [{"counter": {"name": "safe", "at_least": 1}}, GUILD]}, "do": [{"say": ["n_safe"]}]},
    # the last of the hunt at the gap (more of them on two banks; a third push while the watched line is dug)
    {"id": "last_1", "when": {"all": [{"fired": "part3"}, NO_MACHINE]}, "delay": 18, "do":
        hunters("last1", "copy_b", [("clock_soldier", 4), ("springer", 1)], to="line_gate") + [{"say": ["u_last"]}]},
    {"id": "last_1n", "when": {"all": [{"fired": "last_1"}, TWO, NO_MACHINE]}, "do":
        hunters("last1n", "north_ford", [("clock_soldier", 2)], to="line_gate")},
    {"id": "last_2", "when": {"all": [{"fired": "part3"}, NO_MACHINE]}, "delay": 75, "do":
        hunters("last2", "flank_m", [("clock_soldier", 4), ("netter", 1)], to="line_gate")},
    {"id": "last_3", "when": {"all": [{"fired": "part3"}, WATCHED, NO_MACHINE]}, "delay": 130, "do":
        hunters("last3", "flank_m", [("clock_soldier", 3), ("springer", 1)], to="line_gate")},
    # THE LINE CLOSED: the clock out, the gap's gate set
    {"id": "closed", "when": {"all": [{"fired": "part3"}, {"clock_out": "dig"}, LIVE]}, "do":
        lay(GATE_Y, "gate") + [{"objective": {"id": "gap", "set": "done"}}, {"say": ["col_closed"]}, {"light": {"to": "winter_night", "secs": 20}},
                               {"order": {"tag": "people", "do": "move", "to": "furth_in"}}]},
    # (people still on the road when it closes walk in through the gate: allies; their share counted a moment later)
    {"id": "count_end", "when": {"fired": "closed"}, "delay": 12, "do": [
        {"counter": {"name": "army", "count": {"team": "army"}}},
        {"tally": {"flag": "furth", "counter": "army", "bands": [[0, "thin"], [10, "strong"]]}},
        {"counter": {"name": "many_margin", "set": 0}}, {"counter": {"name": "many_margin", "add_counter": "safe"}},
        {"counter": {"name": "many_margin", "sub_counter": "need_many"}},
        {"counter": {"name": "end_margin", "set": 0}}, {"counter": {"name": "end_margin", "add_counter": "safe"}},
        {"counter": {"name": "end_margin", "sub_counter": "need"}},
        {"tally": {"flag": "road", "counter": "safe", "bands": [[0, "few"]]}},
        {"flag": {"jakob": "alive"}}]},
    {"id": "road_many", "when": {"all": [{"fired": "count_end"}, {"counter": {"name": "many_margin", "at_least": 0}}]}, "do": [{"flag": {"road": "many"}}]},
    {"id": "road_some", "when": {"all": [{"fired": "count_end"}, {"counter": {"name": "many_margin", "below": 0}}, {"counter": {"name": "end_margin", "at_least": 0}}]}, "do": [{"flag": {"road": "some"}}]},
    {"id": "road_few", "when": {"all": [{"fired": "count_end"}, {"counter": {"name": "end_margin", "below": 0}}]}, "do": [{"flag": {"road": "few"}}]},
    {"id": "jakob_gone", "when": {"all": [{"fired": "count_end"}, {"any": [{"dead": "jakob"}, past("jakob", "lost")]}]}, "do": [{"flag": {"jakob": "lost"}}]},
    # (the machine's objective is not failed here: a failed primary of the only other side would end the match before
    # THE LINE is asked; the guild's win ends it)
    {"id": "people_done", "when": {"fired": "count_end"}, "delay": 1, "do": [{"objective": {"id": "people", "set": "done"}}]},
    # ---- THE LINE (docs/campaign_act1_tree.md): the same choice as a02 (id, flag, options, default): two goods
    {"id": "line_ask", "when": {"all": [{"fired": "count_end"}, LIVE]}, "delay": 3, "do": [
        {"say": ["col_ask"]},
        {"choice": {"id": "line", "side": "guild", "title": T("THE LINE", "A LINHA", "LA LÍNEA"), "line": "h_ask", "default": "held", "time": 120,
                    "options": [
                        {"id": "held", "label": T("HOLD THE RIVER LINE", "SEGURAR A LINHA DO RIO", "SOSTENER LA LÍNEA DEL RÍO"),
                         "about": T("Colonel von Rauch: dig in on the river. Fürth's houses stand, and the guild works inside his line.",
                                    "Coronel von Rauch: entrincheirar-se no rio. As casas de Fürth ficam de pé, e a guilda trabalha dentro da linha dele.",
                                    "Coronel von Rauch: atrincherarse en el río. Las casas de Fürth siguen en pie, y el gremio trabaja dentro de su línea."),
                         "do": [{"say": ["col_held", "h_held"]}]},
                        {"id": "fell_back", "label": T("FALL BACK TO THE BARGES", "RECUAR PARA AS BARCAÇAS", "REPLEGARSE A LAS BARCAZAS"),
                         "about": T("The guild's craftsmen and their families go down the river to Bamberg tonight. The town is left to the soldiers.",
                                    "Os artesãos da guilda e as suas famílias descem o rio até Bamberg esta noite. A cidade fica com os soldados.",
                                    "Los artesanos del gremio y sus familias bajan por el río hasta Bamberg esta noche. La ciudad queda para los soldados."),
                         "do": [{"say": ["h_fell", "col_fell"]}]}]}}]},
    {"id": "line_done", "when": {"all": [{"fired": "line_ask"}, {"any": [{"flag": {"line": "held"}}, {"flag": {"line": "fell_back"}}]}]}, "delay": 1, "do": []},
    {"id": "the_end", "when": {"all": [{"fired": "line_done"}, {"not": {"fired": "m_won"}}]}, "delay": 7, "do": [{"win": "guild"}]},
    # ============================================================ THE MACHINE (a person leads it)
    {"id": "m_income", "when": {"all": [{"time": 30}, MACHINE]}, "every": 30, "do": [{"give": {"team": "machine", "gold": 180, "tension": 20}}]},
    {"id": "m_copy_income", "when": {"all": [{"time": 30}, MACHINE, {"any": [{"not": {"dead": "copy_a"}}, {"not": {"dead": "copy_b"}}]}]}, "every": 30, "do": [
        {"give": {"team": "machine", "gold": 60}}]},
    {"id": "m_free", "when": {"all": [{"time": 60}, MACHINE, {"count": {"team": "machine", "below": 50}}, LIVE]}, "every": 40, "do": [
        {"spawn": {"team": "machine", "kind": "clock_soldier", "count": 2, "at": "south_gate", "tag": "m_free", "fixed": True}}]},
] + [
    # (each copy standing grows the machine's player a Clock Soldier too: burning them hurts him)
    {"id": "m_free_" + c, "when": {"all": [{"time": 60}, MACHINE, {"not": {"dead": "copy_" + c}}, {"count": {"team": "machine", "below": 50}}, LIVE]}, "every": 40,
     "do": [{"spawn": {"team": "machine", "kind": "clock_soldier", "count": 1, "at": "copy_" + c, "tag": "m_free", "fixed": True}}]}
    for c in ("a", "b", "n")
] + [
    # the scripted guild answers what comes near the people
    {"id": "g_answer", "when": {"all": [{"time": 20}, NO_GUILD, LIVE]}, "every": 4, "do": [
        {"order": {"tag": "escort", "only_team": "guild", "do": "hunt", "prey_team": "machine", "within": 7}}]},
]


# THE ROSTER LADDER (docs/campaign_roster_ladder.md): the branch is the same rung as a02 (K2: the Springer and the Netter)
import roster_ladder      # noqa: E402
roster_ladder.apply(M, "a02_furth")

# a few words used only by the game's code or the stills
for en, pt, es in [
    ("Regnitz road", "Estrada do Regnitz", "Camino del Regnitz"),
]:
    T(en, pt, es)

out = os.path.join(ROOT, "campaign", "missions", MID + ".json")
with open(out, "w") as f:
    json.dump(M, f, indent="\t", ensure_ascii=False)

# ---------------------------------------------------------------- the translations
seen = set()
# (texts another file already has are not repeated: the build refuses a key twice with different words)
for path in glob.glob(os.path.join(ROOT, "tools", "i18n", "*.txt")) + glob.glob(os.path.join(ROOT, "tools", "i18n", "campaign", "*.txt")):
    if os.path.basename(path) == MID + ".txt":
        continue
    for ln in open(path, encoding="utf-8").read().split("\n"):
        if ln.startswith("> "):
            seen.add(ln[2:].replace("\\n", "\n"))
rows = ["# Act 1's mission a02b_refugee_road, \"The Refugee Road\" (campaign/missions/a02b_refugee_road.json, written with its texts by",
        "# tools/campaign/make_a02b_mission.py: change the texts THERE and run it again; the plan: docs/campaign_act1_tree.md; what was",
        "# built: docs/campaign_a02b_refugee_road_build.md). EVERY LINE IS A PLACEHOLDER for the owner. Names as a02: Meister = Mestre /",
        "# maestro; copy = cópia / copia; the spring cart = a carroça de mola / el carro de muelle.", ""]
for en, pt, es in TR:
    if en in seen:
        continue
    seen.add(en)
    rows += ["> " + en.replace("\n", "\\n"), "pt " + pt.replace("\n", "\\n"), "es " + es.replace("\n", "\\n"), ""]
with open(os.path.join(ROOT, "tools", "i18n", "campaign", MID + ".txt"), "w", encoding="utf-8") as f:
    f.write("\n".join(rows))
print("wrote", os.path.normpath(out), len(M["triggers"]), "triggers", len(M["lines"]), "lines,", len(LINE_CELLS), "line cells (gate", GATE_Y, ")")
