"""THE VERSIONS of the a06 slot (docs/campaign_act1_tree.md "a06"): a06_barricades and its branch a06b_pulpits share
them. By p01 `families` (save: the Virginia volunteers came / leave: nobody from Virginia) x a01 `lyon` (calm: the city
behind the Crown / sullen or risen: Lyon men with the Assembly). Picked before the match (MissionAct2.version_of), kept
in the flag "version"; units, lines and the team's start read {"version": [...]}. The two generators import this.
EVERY LINE IS A PLACEHOLDER for the owner.
"""


def past(key, value):
    return {"past": {key: value}}


SAVED = past("p01_leaf.families", "save")
SULLEN = past("a01_presses.lyon", "sullen")
RISEN = past("a01_presses.lyon", "risen")
LYON_MEN = {"any": [SULLEN, RISEN]}
CALM_KNOWN = past("a01_presses.lyon", "calm")          # (a01 played and the city calm: not just "no Lyon men")

V_SAVED_CALM, V_SAVED_SULLEN, V_LEFT_CALM, V_LEFT_SULLEN = "volunteers_calm", "volunteers_sullen", "alone_calm", "alone_sullen"
V_VOLUNTEERS = {"version": [V_SAVED_CALM, V_SAVED_SULLEN]}
V_ALONE = {"version": [V_LEFT_CALM, V_LEFT_SULLEN]}
V_CALM = {"version": [V_SAVED_CALM, V_LEFT_CALM]}
V_SULLEN = {"version": [V_SAVED_SULLEN, V_LEFT_SULLEN]}

SULLEN_POWDER = 200      # the army's powder at the start when Lyon was sullen (the convoys stopped on the road; 300 else)

VERSIONS = {
    "pick": [{"if": {"all": [SAVED, LYON_MEN]}, "id": V_SAVED_SULLEN},
             {"if": SAVED, "id": V_SAVED_CALM},
             {"if": LYON_MEN, "id": V_LEFT_SULLEN}],
    "default": V_LEFT_CALM,
    "labels": {
        V_SAVED_CALM: "THE VOLUNTEERS, A CALM LYON: the Hollins boys came over from Virginia, and Lyon is behind the Crown.",
        V_SAVED_SULLEN: "THE VOLUNTEERS, A SULLEN LYON: the Hollins boys came over from Virginia, but Lyon men stand with the Assembly.",
        V_LEFT_CALM: "ALONE, A CALM LYON: nobody came from Virginia, but Lyon is behind the Crown.",
        V_LEFT_SULLEN: "ALONE, A SULLEN LYON: nobody came from Virginia, and Lyon men stand with the Assembly.",
    },
}

# the version's own start (Campaign.version_data merges a team's keys): less powder when the Lyon road was not safe
VERSION_DATA = {V_SAVED_SULLEN: {"teams": {"army": {"powder": SULLEN_POWDER}}},
                V_LEFT_SULLEN: {"teams": {"army": {"powder": SULLEN_POWDER}}}}

# the Lyon Watch: four of Captain Delorme's men, sent when a01 left the city calm
WATCH_N = 4


def watch_units(at):
    return [{"team": "army", "kind": "musketeer", "count": 1, "at": at, "tag": "lyon_watch", "name": "Lyon Watch", "if": CALM_KNOWN,
             "fixed": True} for _ in range(WATCH_N)]


LINES = {
    "f_open_left": {"who": "fairleigh", "text": "Nobody came over from Virginia this time. The Hollins farm burned the night we marched on."},
    "f_open_sullen": {"who": "fairleigh", "text": "The powder convoys from Lyon were stopped twice on the road. We came with less than I wanted."},
    "t_watch": {"who": "tomasz", "to": "crown", "text": "Captain Delorme sent four men of the Lyon Watch. They asked to come."},
}


def apply(M):
    """The versions block, the version's start and the shared lines on a mission dict (both missions of the slot)."""
    M["versions"] = VERSIONS
    M["version_data"] = VERSION_DATA
    M["lines"].update(LINES)
    M["triggers"].append({"id": "intro_watch", "when": {"all": [{"fired": "intro"}, CALM_KNOWN]}, "delay": 30, "do": [{"say": ["t_watch"]}]})
    return M
