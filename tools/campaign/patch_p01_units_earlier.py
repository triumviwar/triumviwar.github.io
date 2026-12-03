#!/usr/bin/env python3
"""campaign-units-earlier (the owner, 2026-12-03: "all units should be introduced as fast as possible";
docs/campaign_units_earlier.md) on the Prologue's campaign/missions/p01_leaf.json (patched in place like
patch_p01_1121.py; running it again changes nothing):
  SERGEANT ANGUS ROSS, Lord Fairleigh's piper, plays at dawn after the night at the plantation: one tune on the pipes
  (assets/audio/band/pipes_scotland.ogg, a sound: no unit) and two lines. He is the band's piper later (d11, e03, e20);
  here he is only a man of the Governor's company with his pipes. ALL TEXT PLACEHOLDER.
  python3 tools/campaign/patch_p01_units_earlier.py
Its pt / es go to tools/i18n/campaign/units_earlier.txt (then python3 tools/i18n_build.py).
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PATH = os.path.join(ROOT, "campaign", "missions", "p01_leaf.json")
TXT = os.path.join(ROOT, "tools", "i18n", "campaign", "units_earlier.txt")

LINES = [
    ("n_ross", "tomasz", "At sunrise a sergeant of the Governor's company stood on the manor's steps with his pipes, and played.",
     "Ao nascer do sol um sargento da companhia do Governador subiu aos degraus da casa grande com a sua gaita, e tocou.",
     "Al salir el sol un sargento de la compañía del Gobernador se subió a los escalones de la casa grande con su gaita, y tocó."),
    ("f_ross", "fairleigh", "Play, Ross. Let them hear on the hill that we are still here.",
     "Toca, Ross. Que ouçam no monte que ainda aqui estamos.",
     "Toca, Ross. Que oigan en la colina que seguimos aquí."),
]

m = json.load(open(PATH))
for lid, who, en, _pt, _es in LINES:
    m["lines"][lid] = {"who": who, "text": en, "to": "crown"}
m["triggers"] = [t for t in m["triggers"] if t["id"] != "ross_dawn"]
m["triggers"].append({"id": "ross_dawn", "when": {"fired": "dawn"}, "delay": 6, "do": [
    {"sound": {"name": "band/pipes_scotland", "area": "manor", "vol": -4.0}}, {"say": ["n_ross", "f_ross"]}]})
with open(PATH, "w") as f:
    json.dump(m, f, indent="\t", ensure_ascii=False)

# the translations (a file of this job's own: the other missions' generators write theirs)
rows = ["# campaign-units-earlier (docs/campaign_units_earlier.md): texts patched into missions whose generators are older",
        "# than their JSON (p01_leaf: tools/campaign/patch_p01_units_earlier.py). EVERY LINE IS A PLACEHOLDER for the owner.", ""]
for _lid, _who, en, pt, es in LINES:
    rows += ["> " + en, "pt " + pt, "es " + es, ""]
with open(TXT, "w", encoding="utf-8") as f:
    f.write("\n".join(rows))
print("patched", os.path.normpath(PATH))
