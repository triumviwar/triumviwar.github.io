# Act 1, "The Porta Pia": what was built (job act1-a07b_porta_pia)

The other branch of Rome's slot in THE STORY TREE (docs/campaign_act1_tree.md "a07": A07b), and THE VERSIONS both Rome
branches share. EVERY LINE OF TEXT IS A PLACEHOLDER for the owner (kept short and plain). The stills are stand-ins.

## Files

| what | where |
| --- | --- |
| the mission | `campaign/missions/a07b_porta_pia.json`, written by `tools/campaign/make_a07b_mission.py` (it imports `make_a07_mission.py` and changes what the branch changes: run a07's generator first when Rome changes, then this one) |
| the map | Rome, reused: `campaign:rome_council` (`tools/campaign/make_rome_map.py`); three houses added by the Porta Pia (buildings of the mission, not of the map) |
| the stills (stand-ins) | `campaign/stills/a07b_01.jpg` .. `a07b_03.jpg` (`tools/campaign/make_a07b_stills.py`); the other pages reuse a07's stills and p01_01 |
| texts pt / es | `tools/i18n/campaign/a07b_porta_pia.txt`; the versions' texts (shared by both branches) at the end of `a07_council.txt` |
| the pilot | `scripts/campaign/pilots/a07b_porta_pia.gd` (extends a07_council's pilot: the guard's job is the same) |
| tests | `tools/test_campaign_a07b.gd` (this branch, the tree's wiring, and the versions of BOTH branches) |
| balance | `tools/sim_campaign_a07b.gd` (`-- active diff=easy|normal|hard cages=... map=drawn|withheld varenne=spared|executed lost=<n>`); `tools/sim_campaign_a07.gd` gained `map=` |
| engine | `scripts/campaign/campaign.gd` `unlocked`: a branch not yet listed in a storyline takes its `branch_of`'s storyline, so a crossing's `needs` still hold for it (one line) |

## What changes against a07_council

- OPENED when a04's `broken` were MELTED (`"only_if": {"past": {"a04_visit.broken": "melted"}}`); a07_council now has
  `"only_if": {"not": {"past": {"a04_visit.broken": "melted"}}}` (kept or a04 missing = the canon, the Council).
  `"branch_of": "a07_council"`, the same `needs` (a04, a05, a06: the branches count through branch_of) and `next`.
- THE OPENING: Ferrer tells of the FURNACE at Fürth (still `furnace`: "the broken ones went into the furnace on my
  word... Hollweg stood by and watched"), the quarrel line; the King: Hollweg came to Rome "a quieter man than his
  letters" (a grace seed, docs/campaign_act1_tree.md "Redemption seeds": the broken ones melted). The Valadares, bells,
  eggs and Varenne lines as a07.
- PART 1: the verdict show as a07, but Hollweg's refusal is humbled: "I melted what was broken. I will not melt what is
  whole." He walks out to THE GUILD'S LODGING (the exhibition hall's building, renamed; no demonstration in it).
- PART 2: THE FIRE STARTS AT THE WALLS: three houses by the Porta Pia (`q_porta`) catch first ("the Assembly's last
  cell has opened the gate"). +0:40 THE BATCH comes in through the Porta Pia: 4 Clock Soldiers, 2 Springers, a
  Pendulum, a Winder (+2 Springers of the Machine's own with a04 `lost_to_machine` 2+), and the fire runs inward with
  them into Parione. Hollweg: "I ordered them melted. Every one. Who kept these back from the furnace?" (two journeymen
  did: the ending says so). Soldiers and the Winder for the Ponte Sisto by the Corso and the Campo de' Fiori, Springers
  and the Pendulum for Sant'Angelo by the Via Papalis and the Piazza Navona. The King's tip: hold the bridges, not the
  walls. The torch-bearers, people, mob, specimens loose (+1:10) as a07.
- PART 3 a minute after both are out (about 3:00, earlier than a07's 3:40). The batch's carts send 3 Clock Soldiers and
  a Springer through the gate every 100 s, by turns to Sant'Angelo and to Sisto (in a07 only with `broken` kept: here
  always). THE BRIDGES and THE MARTYR exactly as a07 (same choice id `bridge`, options `sant_angelo` / `sisto`, default
  `sant_angelo`, flag `martyr` = ferrer at dawn).
- DAWN counts SIX quarters (the walls' three houses are a quarter of their own: 2 of 3 standing counts): `rome` all
  (6) / some (half or more) / few. The ending: the martyr's still first, the batch's crates, Hollweg gone south "to find
  the men who had lied to him".
- The automata's side (versus pick): "a batch hidden from the furnace, in carts outside the Porta Pia"; nothing on the
  map until the gate opens at about 1:30 (a07's demonstration waited until 2:40).

## THE VERSIONS (both branches: a07_council and a07b_porta_pia)

Engine: mission `"versions"` (picked before the match, flag `version`, label on the briefing) and `{"version": [...]}`
conditions on units and triggers. Built in `make_a07_mission.py` (`versions_block`, `version_units`,
`version_triggers`, `VERSION_LINES`), used by both generators.

| version | a06 `varenne` | a03 `map` | what changes |
| --- | --- | --- | --- |
| `spared_drawn` (default, canon) | spared | drawn | A DIVIDED CELL: +0:45 of Part 2 two of the cell throw down their torches and help the garrison put out Parione's fires (2 militia on the garrison's team, douse fires; Tomasz: "A man may turn back, even on the night he came to burn": their own choice). A WARNED CROWN: three of Valadares' hunters (Musketeers of the guard) wait at the Ripetta bridge from the start (the King's line). |
| `spared_withheld` | spared | withheld | the divided cell; TAKEN BY SURPRISE: no hunters, and two more Raptors come out of the stables when the specimens break loose (the King: "Nobody had told the Crown what lived on that mountain"). |
| `executed_drawn` | executed | drawn | A CELL FOR VARENNE (as a07 already had: four torch groups and militia at Sant'Angelo's east foot); the hunters at Ripetta. |
| `executed_withheld` | executed | withheld | the cell for Varenne; taken by surprise. |

Also in both branches: Father Ferrer and the reserve at the chosen bridge are SPARED from blows until dawn (THE MARTYR is
scripted: in a test run he had died in the fighting before dawn, so the dawn line would have told of a man already gone).

## The flags read and set

Read (missing = canon): as a07 (c01 `gate` / `bells`, a03 `map`, b01 `clutch` / `teles`, a05 `cages` / `eggs`, a04
`lost_to_machine`, a06 `varenne`); a04 `broken` decides the branch (melted = here). Set, read later under
**a07_council's id** (branch_of): `rome`, `rome_n` (of 6 here, of 5 in a07), `people`, `people_n`, `hollweg` defied,
`lindqvist` defied, `bridge` sant_angelo / sisto, `martyr` ferrer, `version` (the version played).

## The wiring the merge must do

1. `campaign/campaign.json`: list `a07b_porta_pia` in each storyline that lists `a07_council` (the Crown, the
   Clockmaker, the Naturalist lines), right after `a07_council` (Campaign.mission_ids lists a crossing once). Until then
   the engine line above keeps its needs.
2. The `"next"` of `a04_visit` (winning side `visit`), `a05_specimens` (`expedition`) and `a06_barricades` (`crown`)
   need NO change: they point at `a07_council`, and Campaign.unlocked / only_if send a player with `broken` melted to
   the Porta Pia (a07_council is shut for them, a07b open). If the merge prefers the next-by-flags list, a04's is
   `[{"if": {"flag": {"broken": "melted"}}, "id": "a07b_porta_pia"}, {"id": "a07_council"}]` (a05 and a06 cannot see
   a04's flag: keep theirs as they are). Also mark `a07b_porta_pia` reached wherever `a07_council` is (the menu opens
   whichever only_if allows).
3. Act 2's missions that `need` a07_council need no change (branch_of counts it done).
4. The war map: a07's pin reads a07_council's flags (branch_of makes the Porta Pia's count); a pin of its own is not
   needed. The hubs' talks `after: a07_council` hold for either branch only if `after` reads through branch_of: check
   CampaignMenu.talk_lines at the merge (not changed here).
5. docs/chatterbox_todo.md and docs/chatgpt_later.md: add this doc's voice lines and still prompts (not edited here, to
   keep the merge clean).

## Balance (tools/sim_campaign_a07b.gd and tools/sim_campaign_a07.gd)

The bot is a07's (the pilot extends it): the guard's Musketeers over the three bridges' west feet, a gun at Ripetta and
at Sisto, the King in the castle's yard; Father Tomasz with the four Horsemen calls Navona, Popolo and Campo de' Fiori,
then the riders put out fires; two Missionaries to the far squares; gold buys Musketeers. Flags canon unless said
(a04 `broken` melted). Godot 4.7 headless, this branch.

| run | version | result | time | `rome` (of 6; a07 of 5) | `people` (of 18) | fires put out |
| --- | --- | --- | --- | --- | --- | --- |
| a07b NORMAL (WATCH) | spared_drawn | WON at dawn | 12:08 | some (3) | many (18) | 1 |
| a07b EASY | spared_drawn | WON at dawn | 10:20 | all (6) | many (18) | 9 |
| a07b HARD | spared_drawn | WON at dawn | 13:56 | some (3) | many (18) | 0 |
| a07b NORMAL, `varenne` executed, `map` withheld, `cages` all, `lost_to_machine` 3 | executed_withheld | WON at dawn | 12:08 | few (2) | many (18) | 0 |
| a07b passive (nothing done), NORMAL | spared_drawn | LOST: the machines walk into Saint Peter's Square | 9:46 | - | (17 ran by themselves) | 0 |
| a07 NORMAL, `map` withheld (the Council with its new version) | spared_withheld | WON at dawn | 12:48 | all (5) | many (18) | 11 |

Reading: the Porta Pia wins on every level for a player who guards the bridges and sends a priest round, and is lost
by one who does nothing (later than a07: the batch walks the long way from the gate). The walls' houses burn first and
far from the bridges, so the careful bot saves fewer quarters than in a07 (the riders are busy with the people while the
gate's fires spread); the cell for Varenne costs one more quarter. The versions do not change who wins.
NOTE: the box these ran on was shared with seven other jobs (several runs were killed for memory and re-run); the
numbers are one run each.

## Stills: prompts for the owner (ChatGPT, one request each, at most 3 references; each stands alone)

House style as a07: an oil painting in the manner of an 18th-century history painting, visible brushwork, 3:2 landscape
(cut to 1280 x 853), no text anywhere; the Crown in PURPLE. Save as `art/campaign/stills/a07b_0N.png`, cut into
`campaign/stills/a07b_0N.jpg`.

- a07b_01 THE FURNACE AT FÜRTH. "Oil painting, 18th-century history painting style. Inside a dark German foundry at
  night, a great brick furnace glows orange; workmen in leather aprons feed broken brass clockwork figures (gears, limbs,
  a mechanical head) into its mouth with long tongs. To the left a lean Jesuit priest in his fifties in a black cassock
  watches gravely; beside him an old clockmaker with a white beard and a leather apron stands with bowed head. Sparks and
  smoke. 3:2 landscape, no text." (References: p01_05, nuremberg_hollweg.png.)
- a07b_02 THE PORTA PIA. "Oil painting, 18th-century history painting style. Night at an old Roman city gate in a high
  brick wall, its ornate stone front lit from below by fires burning in the houses along the wall. Through the open
  gateway walk tall brass clockwork soldiers with round shields and a huge swinging pendulum machine, smoke rolling
  around them; a few men with torches run ahead into the city. 3:2 landscape, no text." (Reference: p01_05.)
- a07b_03 FATHER FERRER ON THE BRIDGE. "Oil painting, 18th-century history painting style. Grey dawn and light rain
  over a stone bridge across the Tiber, the round Castel Sant'Angelo behind. A lean Jesuit priest in a black cassock
  stands alone in the middle of the bridge with his arms spread, facing the far bank where smoke rises; behind him the
  last townspeople hurry toward the dome of Saint Peter's. Broken brass gears and a dead reptilian beast lie at his
  feet. Solemn, holy light breaking through the clouds. 3:2 landscape, no text." (References: p01_05, a07_07.)

## Voice lines (new; the rest are a07's files)

Recorded in `campaign/voice/a07/<line id>.ogg` (the same folder as a07: the shared lines play in both, the new ids do not clash). The King's in the King's voice;
Hollweg's and Ferrer's in theirs; Tomasz (young) as a07.

| file | voice | line |
| --- | --- | --- |
| f_furnace | Father Ferrer | At Fürth the broken ones went into the furnace, Eminences, on my word. Meister Hollweg stood by and watched. |
| k_hollweg_humbled | The King | He had melted his broken pieces himself. He came to Rome a quieter man than his letters. |
| h_defy_b | Meister Hollweg | I melted what was broken. I will not melt what is whole. You judge what you will not understand. |
| k_2b | The King | The first fire was at the walls. I wondered why there, and then I saw what came in behind it. |
| h_batch | Meister Hollweg | I ordered them melted. Every one. Who kept these back from the furnace? |
| k_tip_gate | The King | They came in by the Porta Pia, and more would follow. The gate is far east: hold the bridges, not the walls. |
| k_end_batch | The King | The batch came from Fürth in the guild's own crates. Two journeymen had kept them back from the furnace. |
| k_end_defiance_b | The King | Hollweg was gone by morning, south, to find the men who had lied to him. Lindqvist went to breed what was left, in secret. |
| k_hunters (both) | The King | Valadares had drawn that plateau for me. I knew what lived on it, so three of his hunters waited at the Ripetta bridge. |
| k_surprise (both) | The King | Nobody had told the Crown what lived on that mountain. More of them came out of the stables than anyone had counted. |
| t_turned (both) | Father Tomasz | Let them help, Majesty. A man may turn back, even on the night he came to burn. |

(The narrator's lines n_fire_walls, n_gate, n_turned and the automata's au_1 stay text.)

## Claude's choices for the owner

1. The batch was hidden by TWO JOURNEYMEN against Hollweg's order (he melted his broken ones; his men did not): his
   defiance of the verdict stays, but the night's machines are not his doing. A grace seed, not a rescue.
2. The ASSEMBLY'S CELL opens the gate (the cell and the batch arrive together; they are still hostile to each other).
3. The walls' three houses are a SIXTH QUARTER for `rome` (so `rome_n` runs to 6 here, 5 in a07).
4. The batch comes at Part 2 +0:40 (a07's demonstration at +1:50), so Part 3 and dawn come ~40 s sooner and the
   versus friend on the automata waits ~1:30, not 2:40 (NO WAITING).
5. THE VERSIONS: the divided cell's two men turn by THEIR OWN choice and help (on the garrison's team); the warned Crown
   gets three hunters; the surprised Crown faces two more Raptors. Small on purpose: the slot's balance stays.
6. Ferrer is spared from blows until dawn in both branches (the martyr is scripted).
7. No `grace_hollweg` / `grace_lindqvist` marks were added (the tree names them, but no mission sets them yet; the
   Rome slot would set "Ferrer's martyrdom seen" for both once the marks exist).
8. The Porta Pia reuses Rome's map and adds the walls' houses as mission buildings rather than a new map.
9. Engine: `Campaign.unlocked` lets an unlisted branch keep its slot's `needs` (one line); everything else in the
   engine was already there (versions, only_if, branch_of).

## Tests run

Godot 4.7 headless, one at a time, a private user:// dir: `test_campaign_a07b` 0 failures (both branches' versions,
only_if both ways, the needs, branch_of flags, the night, THE BRIDGES, dawn and THE MARTYR, more than two sides),
`test_story_tree` ALL PASSED, `test_campaign` 0 failures, `test_campaign_a07` 1 failure that is ON MAIN TOO ("the
prologue line reaches Rome (Act 2 after it)": e01_brazil sits after a07 in the prologue line without needing it; not
touched here). `test_campaign_watch` was not run (it plays every mission; the box was shared and short of memory): the
pilot's WATCH win is the sim's NORMAL run above. `python3 tools/i18n_build.py` builds with every new text in pt and es.
