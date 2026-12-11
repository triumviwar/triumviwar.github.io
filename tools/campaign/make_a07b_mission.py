#!/usr/bin/env python3
"""Writes campaign/missions/a07b_porta_pia.json: Act 1's "The Porta Pia" (Lent 2770), the other branch of Rome's slot
(docs/campaign_act1_tree.md "a07": A07b; what was built: docs/campaign_a07b_porta_pia_build.md).
  python3 tools/campaign/make_a07b_mission.py
It is built FROM a07_council (tools/campaign/make_a07_mission.py, imported: the same map, sides, people, fires,
creatures, Part 3, THE BRIDGES and THE MARTYR) and changes what the branch changes. Opened when a04's `broken` were
MELTED (its "only_if"; a07_council is the branch for KEPT): there is no demonstration in the exhibition hall. Instead a
batch of pieces that Hollweg's journeymen hid from the furnace comes in from OUTSIDE, through the Porta Pia, after the
Assembly's cell opens the gate; the FIRST FIRE is at the walls (three houses by the Porta Pia) and spreads inward with
the machines (Parione next). The Council still happens: Ferrer tells of the furnace at Fürth, Hollweg comes humbled but
still defies the verdict.
EVERY LINE IS A PLACEHOLDER for the owner to rewrite. After changing a text: add its Portuguese and Spanish to
tools/i18n/campaign/a07b_porta_pia.txt (texts shared with a07 are in a07_council.txt) and run python3 tools/i18n_build.py.
FLAGS SET: as a07 (`rome`, `people`, `hollweg`, `lindqvist`, THE BRIDGES' `bridge`, `martyr` ferrer), read under
a07_council's id by later missions ("branch_of"). VERSIONS: the same four as a07 (a06 `varenne` x a03 `map`).
"""
import copy
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, HERE)
import make_a07_mission as A   # noqa: E402

MID = "a07b_porta_pia"
STILL = A.STILL
P2, P3, LIVE, CROWN = A.P2, A.P3, A.LIVE, A.CROWN

# the houses by the walls (the first fire): cells in the Porta Pia's square, clear of its well and its gate
PORTA_HOUSES = [[109, 39], [109, 50], [114, 39]]
QUARTER_NAMES = [q[0] for q in A.QUARTERS] + ["porta"]
QUARTER_SIZE = {q[0]: q[4] for q in A.QUARTERS}
QUARTER_SIZE["porta"] = len(PORTA_HOUSES)
# the batch's ways in from the gate to the piazza (attack-moving: they fight whatever they meet, the beasts too)
AUT_ROUTES = {
    "a": ["porta", "corso_s", "campo_fiori", "ponte_sisto_e", "ponte_sisto_w", "via_lungara", "piazza_in"],
    "b": ["porta", "via_papalis", "navona", "ponte_sant_angelo_e", "ponte_sant_angelo_w", "borgo_street", "piazza_in"],
}
GATE_IN = 40                      # seconds after Part 2 starts: the batch comes through the gate


def batch_units():
    """The batch Hollweg's journeymen hid (spawned at the gate when it comes in: none at the start)."""
    base = {"team": "automata", "at": "porta_gate", "tag": "batch", "tags": ["automata_all"]}
    return [
        dict(base, kind="clock_soldier", count=4),
        dict(base, kind="springer", count=2),
        dict(base, kind="pendulum", count=1, fixed=True),
        dict(base, kind="winder", count=1),
        dict(base, kind="springer", count=2, **{"if": A.MACHINE_OWN, "tags": ["automata_all", "machine_own"]}),
    ]


def build():
    M = copy.deepcopy(A.M)
    M["id"] = MID
    M["branch_of"] = "a07_council"
    M["only_if"] = A.MELTED
    M["title"] = "The Porta Pia"
    M["summary"] = ("Rome, Lent 2770. The Church sits in council on the new machines and the new creatures. That night the "
                    "fire starts at the walls, a hidden batch of machines comes in through the Porta Pia and the specimens "
                    "break loose: the King holds the bridges until dawn.")
    M["voice"] = A.M["voice"]      # (the same folder as a07: its lines are shared; the new ids do not clash)
    M["next"] = copy.deepcopy(A.M["next"])
    for s in M["sides"]:
        if s["id"] == "automata":
            s["about"] = "A batch of clockwork pieces Hollweg's journeymen hid from the furnace, in through the Porta Pia."
    for t in M["teams"]:
        if t["id"] == "automata":
            t["camera"] = "porta"
    M["counters"]["stood"] = {"start": 0, "of": len(QUARTER_NAMES)}
    M["counters"]["quarters"] = {"start": len(QUARTER_NAMES)}

    # ---- units: no demonstration in the exhibition hall
    M["units"] = [u for u in M["units"] if u.get("tag") != "demo"]
    # ---- buildings: the exhibition hall is the guild's lodging now; three houses by the walls
    for b in M["buildings"]:
        if b.get("tag") == "exhibition_bld":
            b["name"] = "The guild's lodging"
    for i, at in enumerate(PORTA_HOUSES):
        M["buildings"].append({"team": "town", "kind": "cottage", "at": at, "tag": "q_porta", "tags": ["houses", "porta_h%d" % (i + 1)],
                               "name": "Houses"})

    # ---- triggers: replace what the branch changes, keep the rest in order
    drop = {"demo_wrong", "demo_fail", "machine_own", "dawn_won"} | {"stood_" + q for q in QUARTER_SIZE} \
        | {t["id"] for t in M["triggers"] if t["id"].startswith("aut_wave")}
    new = {
        "setup": {"id": "setup", "when": {"time": 0.5}, "do": [
            {"spare": {"tag": "houses", "on": True}}, {"spare": {"tag": "basilica", "on": True}}, {"spare": {"tag": "palace", "on": True}},
            {"spare": {"tag": "stables_bld", "on": True}}, {"spare": {"tag": "exhibition_bld", "on": True}},
            {"spare": {"tag": "council", "on": True}}, {"spare": {"tag": "people", "on": True}},
            {"cage": {"tag": "specimens", "on": True}}, {"spare": {"tag": "specimens", "on": True}}]},
        "verdict": {"id": "verdict", "when": {"time": 2}, "do": [
            {"show": {"pages": [
                {"still": "verdict", "lines": ["c_verdict1", "c_verdict2"]},
                {"still": "defiance", "lines": ["h_defy_b", "l_defy", "k_letgo"]}]}}]},
        "walk_out": None,     # (kept as a07: Hollweg to the guild's lodging, Lindqvist to the stables)
        "part2": {"id": "part2", "when": {"time": 50}, "do": [
            {"light": {"to": "fire_night", "secs": 20}},
            {"burn": dict(A.FIRE, tag="q_porta", first=True)},
            {"spare": {"tag": "people", "on": False}},
            {"say": ["n_fire_walls", "k_2b"]},
            {"objective": {"id": "people", "set": "active"}}, {"objective": {"id": "fires", "set": "active"}},
            {"ping": {"area": "porta"}}, {"reveal": {"area": "porta", "side": "crown", "secs": 30}}]},
        "part3": {"id": "part3", "when": {"all": [{"fired": "loose"}, {"fired": "gate_in"}, LIVE]}, "delay": 60, "do": [
            {"clock": {"name": "dawn", "secs": A.DAWN}},
            {"objective": {"id": "bridges", "set": "active"}}, {"objective": {"id": "dawn", "set": "active"}},
            {"say": ["k_3", "t_3"]}, {"ping": {"area": "piazza"}}]},
    }
    trig = []
    for t in M["triggers"]:
        if t["id"] in drop:
            continue
        if t["id"] in new and new[t["id"]] is not None:
            trig.append(new[t["id"]])
        else:
            trig.append(t)
    # THE GATE: the batch comes in through the Porta Pia, burning; the fire runs inward into Parione
    trig.append({"id": "gate_in", "when": {"all": [P2, LIVE]}, "delay": GATE_IN, "do": [
        {"spawn": u} for u in batch_units()] + [
        {"wind": {"tag": "automata_all", "share": 1.0}},
        {"burn": dict(A.FIRE, tag="q_parione", first=True)},
        {"say": ["n_gate", "h_batch"]}, {"ping": {"area": "porta"}}, {"reveal": {"area": "porta", "side": "crown", "secs": 20}},
        {"order": {"tag": "batch", "do": "route", "route": AUT_ROUTES["a"], "attack": True, "kind": ["clock_soldier", "winder"]}},
        {"order": {"tag": "batch", "do": "route", "route": AUT_ROUTES["b"], "attack": True, "kind": ["springer", "pendulum"]}}]})
    trig.append({"id": "machine_own", "when": {"all": [{"fired": "gate_in"}, A.MACHINE_OWN, CROWN]}, "delay": 10, "do": [
        {"say": ["k_machine_own"]}]})
    trig.append({"id": "tip_gate", "when": {"all": [{"fired": "gate_in"}, CROWN]}, "delay": 6, "do": [{"say": ["k_tip_gate"]}]})
    # Part 3: more of the batch through the gate (the carts outside the walls), by turns to Sant'Angelo and to Sisto
    for way, delay in (("b", 50), ("a", 50 + A.MACHINE_EVERY)):
        tg = "aut_wave_" + way
        trig.append({"id": "aut_wave_" + way, "when": {"all": [P3, LIVE]}, "delay": delay, "every": 2 * A.MACHINE_EVERY, "times": 3, "do": [
            {"spawn": {"team": "automata", "kind": "clock_soldier", "count": 3, "at": "porta_gate", "tag": tg, "tags": ["automata_all"]}},
            {"spawn": {"team": "automata", "kind": "springer", "count": 1, "at": "porta_gate", "tag": tg, "tags": ["automata_all"]}},
            {"wind": {"tag": "automata_all", "share": 1.0}},
            {"order": {"tag": tg, "do": "route", "route": AUT_ROUTES[way], "attack": True, "idle": True}},
            {"ping": {"area": "porta"}}]})
    # DAWN: the quarters that stood (six now: the walls' houses too), the people, THE MARTYR (as a07)
    for q in QUARTER_NAMES:
        trig.append({"id": "stood_" + q, "when": {"all": [{"fired": "dawn_out"}, {"count": {"tag": "q_" + q, "buildings": True,
                                                                                               "at_least": (QUARTER_SIZE[q] + 1) // 2}}]},
                     "do": [{"counter": {"name": "stood", "add": 1}}]})
    dawn = [t for t in A.M["triggers"] if t["id"] == "dawn_won"][0]
    trig.append(copy.deepcopy(dawn))
    M["triggers"] = trig

    # ---- lines: what the branch says differently (the rest is a07's)
    for k in ("n_demo", "h_demo", "n_demo_melted", "h_demo_melted"):
        M["lines"].pop(k, None)
    M["lines"].update({
        "f_furnace": {"who": "ferrer", "text": "At Fürth the broken ones went into the furnace, Eminences, on my word. Meister Hollweg stood by and watched."},
        "k_hollweg_humbled": {"who": "king", "text": "He had melted his broken pieces himself. He came to Rome a quieter man than his letters."},
        "h_defy_b": {"who": "hollweg", "text": "I melted what was broken. I will not melt what is whole. You judge what you will not understand."},
        "n_fire_walls": {"who": "narrator", "text": "Fire at the walls, by the Porta Pia. The Assembly's last cell has opened the gate."},
        "k_2b": {"who": "king", "to": "crown", "text": "The first fire was at the walls. I wondered why there, and then I saw what came in behind it."},
        "n_gate": {"who": "narrator", "text": "Through the Porta Pia: clockwork pieces, wound and walking, with fire running ahead of them into Parione."},
        "h_batch": {"who": "hollweg", "text": "I ordered them melted. Every one. Who kept these back from the furnace?"},
        "k_tip_gate": {"who": "king", "to": "crown", "text": "They came in by the Porta Pia, and more would follow. The gate is far east: hold the bridges, not the walls."},
        "au_1": {"who": "automata", "to": "automata", "text": "The crates by the Porta Pia were never melted. When the fire comes the gate opens. Wind each other. Cross the river to the great square before the light."},
        "k_end_batch": {"who": "king", "text": "The batch came from Fürth in the guild's own crates. Two journeymen had kept them back from the furnace."},
        "k_end_defiance_b": {"who": "king", "text": "Hollweg was gone by morning, south, to find the men who had lied to him. Lindqvist went to breed what was left, in secret."},
    })

    # ---- stills, shows
    M["stills"]["furnace"] = {"image": STILL % "a07b_01", "caption": "Fürth, autumn 2769. The broken ones go into the furnace."}
    M["stills"]["porta"] = {"image": STILL % "a07b_02", "caption": "The Porta Pia."}
    M["stills"]["martyr"] = {"image": STILL % "a07b_03", "caption": "Father Ferrer on the bridge at dawn."}
    M["opening"]["crown"] = [
        {"still": "rome", "lines": ["k_open1"]},
        {"still": "council", "lines": ["k_open2", {"id": "k_varenne_spared", "if": A.SPARED}, {"id": "k_varenne_exec", "if": A.EXECUTED}]},
        {"still": "furnace", "lines": ["f_furnace", "f_quarrel"]},
        {"still": "valadares", "lines": [{"id": "v_drawn", "if": A.DRAWN}, {"id": "v_withheld", "if": A.WITHHELD}]},
        {"still": "accused", "lines": [{"id": "k_hollweg_rung", "if": A.RUNG}, {"id": "k_hollweg_quiet", "if": A.QUIET},
                                       "k_hollweg_humbled", "h_brass",
                                       {"id": "k_eggs_told", "if": {"all": [A.SAVED_EGGS, A.TOLD]}},
                                       {"id": "k_eggs_found", "if": {"all": [A.SAVED_EGGS, A.TELES_QUIET]}},
                                       {"id": "k_eggs_ashes", "if": A.BURNED}, "l_oldest"]},
    ]
    M["opening"]["automata"] = [
        {"still": "rome", "lines": ["k_open1"]},
        {"still": "porta", "lines": ["au_1"]},
    ]
    M["ending"]["crown"] = [
        {"still": "martyr", "lines": ["k_end1",
                                      {"id": "k_end_rome_all", "if": {"flag": {"rome": "all"}}},
                                      {"id": "k_end_rome_some", "if": {"flag": {"rome": "some"}}},
                                      {"id": "k_end_rome_few", "if": {"flag": {"rome": "few"}}},
                                      "t_end_people",
                                      {"id": "k_end_angelo", "if": {"flag": {"bridge": "sant_angelo"}}},
                                      {"id": "k_end_sisto", "if": {"flag": {"bridge": "sisto"}}},
                                      "k_end_ferrer"]},
        {"still": "rome", "lines": ["k_end_batch", "k_end_defiance_b", "k_end2"]},
    ]
    M["ending"]["automata"] = [{"still": "porta", "lines": ["k_end_lost1"]}, {"still": "rome", "lines": ["k_end_lost2"]}]
    M["briefing"]["crown"] = {"still": "council", "text": [
        "Rome, Lent 2770. The council gives its verdict on the machines and the creatures, and that night the fire starts at the walls by the Porta Pia.",
        "Hold the three bridges until dawn: nothing of the loose creatures or the machines that come in by the gate may reach Saint Peter's Square. They fight each other too.",
        "Send Father Tomasz (and the Missionaries of Santo Spirito, new) to call the people of the east bank to the basilica, and put out the fires.",
        "The King and Father Tomasz must live."]}
    M["briefing"]["automata"] = {"still": "porta", "text": [
        "Rome, Lent 2770. You are a batch of clockwork pieces hidden from the furnace at Fürth, in carts outside the Porta Pia.",
        "When the fire comes the gate opens. Keep wound, and bring three of your machines into Saint Peter's Square before dawn. The beasts are loose too."]}
    M["debrief"]["automata"] = {"still": "porta", "title": "The machines cross the Tiber", "text": "The automata are in Saint Peter's Square."}
    return M


if __name__ == "__main__":
    M = build()
    import roster_ladder
    # THE ROSTER LADDER: the same rung as a07 (C4, the Church and the Missionary: the slot's step, whichever branch)
    roster_ladder.apply(M, "a07_council", story_deny={"guard": ["town_hall", "farm"], "garrison": ["town_hall", "farm"]})
    out = os.path.join(ROOT, "campaign", "missions", MID + ".json")
    with open(out, "w") as f:
        json.dump(M, f, indent="\t", ensure_ascii=False)
    print("wrote", os.path.normpath(out), len(M["triggers"]), "triggers", len(M["lines"]), "lines")
