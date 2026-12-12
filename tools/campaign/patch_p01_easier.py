#!/usr/bin/env python3
"""p01-easier (the owner, 2026-12-12: "the first mission of the campaign for some reason got very hard, I think we should
start with a few more workers and 2 barracks instead of 1"). Patches campaign/missions/p01_leaf.json in place (its
generator, make_m1_mission.py, is older than the JSON; no other patch script owns these entries). Safe to rerun.
  python3 tools/campaign/patch_p01_easier.py
The Governor starts with a SECOND standing Barracks west of the manor ([3, 45]) on every difficulty, and Labourers:
EASY / NORMAL 8 (was 4), HARD (and BRUTAL, which plays as HARD) 6, so HARD stays harder.
And "building_hit": 1.0: the rebels hit buildings as before 0.38.425 (Defs.BUILDING_HIT 1.6 elsewhere)."""
import json, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "campaign", "missions", "p01_leaf.json")

m = json.load(open(P, encoding="utf-8"))

# the second Barracks, right after the first
bl = m["buildings"]
if not any(b.get("tag") == "barracks2" for b in bl):
    i = next(k for k, b in enumerate(bl) if b["team"] == "governor" and b["kind"] == "barracks")
    bl.insert(i + 1, {"team": "governor", "kind": "barracks", "at": [3, 45], "tag": "barracks2"})

# the Labourers: 6 on every difficulty, 2 more on EASY / NORMAL
ul = m["units"]
base = next(u for u in ul if u["team"] == "governor" and u["kind"] == "labourer" and "if" not in u)
base["count"] = 6
if not any(u["team"] == "governor" and u["kind"] == "labourer" and "if" in u for u in ul):
    ul.insert(ul.index(base) + 1, {"team": "governor", "kind": "labourer", "count": 2, "at": [14, 47],
                                   "if": {"difficulty": ["easy", "normal"]}})

# p01-easier-2: enemy blows on buildings as before 0.38.425 (Defs.BUILDING_HIT 1.6 everywhere else; MissionRun.building_hit)
m["building_hit"] = 1.0

with open(P, "w", encoding="utf-8") as f:
    json.dump(m, f, indent="\t", ensure_ascii=False)
print("p01_leaf: 2 Barracks, Labourers 8 (easy/normal) / 6 (hard)")
