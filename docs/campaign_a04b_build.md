# Act 1, "The Barge Workshops": what was built (job act1-a04b_barges)

The story tree's other a04 (docs/campaign_act1_tree.md "a04"): opened when a02's THE LINE was FELL_BACK (the guild went
down the Regnitz to Bamberg on barges). A DISTINCT mission (its own map, story and goals) that stands for a04_visit
(`"branch_of": "a04_visit"`): later missions read its flags as a04's (`"past": {"a04_visit.broken": ...}`), and Rome's
`needs` counts it. Autumn 2769 like a04; FATHER FERRER tells it (truthful, a Crown-side narrator), the King frames it.
The same choice as a04, THE BROKEN ONES (id `broken`, `melted` / `kept`, default `kept`, side `visit`). VERSUS ONLY (no
solo mirror), EASY / NORMAL / HARD. THE ROSTER LADDER's K3 (the Heavy Works and the Pendulum), as a04: it is a04's slot.

Also built here: THE VERSIONS of both a04 missions (a04_visit and a04b_barges), by c01 `jakob` x c01 `gate`.

EVERY LINE OF TEXT IS A PLACEHOLDER for the owner to rewrite (short and plain on purpose). The stills are stand-ins.

## Files

| what | where |
| --- | --- |
| the mission | `campaign/missions/a04b_barges.json`, written by `tools/campaign/make_a04b_mission.py` (edit the script, run it) |
| its texts pt / es | written by the same script as T(english, pt, es) into `tools/i18n/campaign/a04b_barges.txt` (texts a04 or another file already has are skipped), then `python3 tools/i18n_build.py` |
| the map | `campaign/maps/bamberg_barges.json` (`campaign:bamberg_barges`), written by `tools/campaign/make_bamberg_map.py` (`ASCII=1` prints it); opens in the MAP EDITOR |
| the stills (stand-ins) | `campaign/stills/a04b_01.jpg` .. `a04b_05.jpg`, drawn by `tools/campaign/make_a04b_stills.py`; the King's pages reuse `c01_01` |
| the pilot | `scripts/campaign/pilots/a04b_barges.gd` (WATCH, LET THE COMPUTER PLAY, a computer seat) |
| tests | `tools/test_campaign_a04b.gd` (`-- only=play` (or data, versions, play_greta, play_log, night_rules, defeats, versus, difficulty) runs one part) |
| balance | `tools/sim_campaign_a04b.gd` (`-- active jakob=alive|lost gate=pattern|people diff=easy|normal|hard broken=melted|kept careless crowd idle3 until=<s>`) |
| the engine | `scripts/campaign/campaign_menu.gd` `_end_panel`: a side's `next` may be a list (below, Tests run) |
| a04's versions | `tools/campaign/make_a04_mission.py` / `a04_visit.json` (below), its new texts at the end of `tools/i18n/campaign/a04_visit.txt`, `tools/test_campaign_a04.gd` |

## The map: Bamberg on the Regnitz (112 x 72, the autumn biome)

Smaller than Fürth (128 x 80) and cramped; north is up, the river comes in from the south and splits round the town.

- THE WEST ARM (narrow) and THE EAST ARM (wide, the boats' arm) round THE ISLAND, the burghers' town (close houses, the
  parish church, the Dominicans' house at the north end where Ferrer lodges and starts).
- THE DOMBERG on the west bank: the cathedral hill (high ground, its ramp down to the town hall bridge). Scenery only.
- THE BARGE HARBOUR: a basin on the east arm with SIX PIERS (4 rows of land each, a row of water between); a barge
  workshop stands on each pier's end (the mission's buildings), boats moored between them, crates on THE QUAY.
- THE GUILD'S GARDENS (east bank): the Honest One at [92, 22] and its presses (the standard start), gardeners' plots.
- THE BRIDGES: the upper bridge (east arm, north, rows 5-8), the town hall bridge (west arm), the lower bridge (east arm,
  south, rows 45-48). The night chase crosses them.
- THE OLD TIMBER YARD (the island's south tip) and THE SALVAGE QUAY (east bank, north): where the night shift
  meshes, by the version.
- THE TOWN WALL (rock) across the east bank's south end with ONE gate, THE SOUTH GATE (cells 84-89); the main river cuts
  the west bank off from the valley, so the gate is the only way out. Then THE MEADOWS up the Regnitz valley: the
  machine's ground has crept down the river (the mission's seed Clocktower and three links).

## How it plays (solo; co-op with the guild; versus against the Machine)

- PART 1, ABOARD (dusk in 9:00 NORMAL, EASY x1.25, HARD x0.85): Ferrer crosses the upper bridge to the quay and STAYS 10 s
  on each barge. THE CRAMPED DECKS: a barge takes the Father and three more; with five or more of his party on a pier the
  stay does not count and Brother Anselm says why ("the barge lists"). The Escapement barge shows a Winder winding
  another; the press barge's hold has the Assembly's pamphlets (on the Lyon type if a01 was played). At the third,
  Hollweg is called away (a barge slipped its mooring) and THE ONE WHO FINDS THE STOP-WORKS is the version: Jakob (his
  word away from his master), Greta Lanz, or Jakob's old log in Hollweg's cabin.
- PART 2, ALONG THE BANKS (dawn in 7:00): the night Winder steps off the Escapement barge; follow it within 8 tiles and
  never closer than 3 (it stops and turns its head; it goes on once you back off). Its way crosses two bridges and runs
  along the island's quays; where it ends is the version's ground (version_data): THE OLD TIMBER YARD (the drawings) or
  THE SALVAGE QUAY (the people). The reveal there as a04: the pattern (the flaw in the drawings) or the red parts salvaged
  off the river (the flaw in the machine).
- PART 3, THE RIOT: a warning and a 35 s countdown, then the broken ones (a04's numbers: 15 on NORMAL, +2 salvaged in the
  people's versions) turn red and march in three waves for the south gate (the press barge's shift last); the machine's
  sortie comes down the valley to the gate and hunts Ferrer. With 8 of the Father's men inside the gate the scripted guild
  sends its Pendulum and line down the quay. Those that get out of the gate are counted (`lost_to_machine`).
- THE CHOICE, THE BROKEN ONES, then the win. The Father or Hollweg dead, the dusk with the barges unseen, or the dawn
  with nothing seen: lost.
- VERSUS: the friend is the Machine (its army, a Light Works, the seed's income): kill Father Ferrer, or bring 6 broken
  ones out of the south gate.

## THE VERSIONS (both a04_visit and a04b_barges)

Picked before the match from c01's flags (and a02's `jakob`: lost in either = lost), kept in the flag `version`, said on
the briefing (`versions.labels`). The opening's lines name the version too (decided from the menu with the same `past`
conditions, since `version` is known only once the match is set up).

| version | when | who finds the stop-works | the people | the meshing (a04b: version_data) | the riot |
| --- | --- | --- | --- | --- | --- |
| `jakob_pattern` (default, canon) | Jakob alive, gate pattern | Jakob | - | a04: the bank by the chapel; a04b: the old timber yard on the island's tip | as built |
| `jakob_people` | Jakob alive, gate people | Jakob | 4 Nuremberg folk at the works | a04: the bank's east end, by the salvage heap; a04b: the salvage quay (north) | +2 salvaged |
| `lost_pattern` | Jakob lost, gate pattern | Jakob's old log (a04: the barn; a04b: Hollweg's cabin) | - | as jakob_pattern | as built |
| `lost_people` | Jakob lost, gate people | GRETA LANZ, a clockmaker's widow from Nuremberg (new, a citizen) | 4 Nuremberg folk | as jakob_people | +2 salvaged |

In every version, if the one who would tell dies before he (or she) can, the log is read instead (as a04 always did).
In a04b the version also sets the riot's way (`riot_a`, `riot_b`): from the timber yard the broken ones come back over
the lower bridge and down the quay to the gate (the drawings); from the salvage quay they walk the whole quay past the
piers and the guild's gardens (the people). The night's way changes with it: the drawings' Winder crosses the upper
bridge to the island and goes down its lanes to the yard; the people's crosses the lower bridge, walks Little Venice on
the west arm, then the island's length and back over the upper bridge to the salvage quay.

## The flags read and set

| read | from | used for |
| --- | --- | --- |
| `jakob` | c01_thirteenth, a02_furth (lost in either) | the version |
| `gate` | c01_thirteenth | the version |
| `printer`, `lyon` | a01_presses (or its branch) | the pamphlets' type |
| `line` | a02_furth (or its branch) | NOT read inside: it is what opens a04b (the merge's wiring below) |

| set | values |
| --- | --- |
| `broken` | melted / kept (THE CHOICE, a04's) |
| `lost_to_machine` | the count (and `lost_to_machine_n`) |
| `jakob` | alive / lost |
| `stopworks` | found (Jakob or Greta) / logged (the log) |
| `version` | the version played |

## The wiring the merge must do (this branch does not touch other missions or campaign.json)

1. a02_furth (and a02b_refugee_road, the other a02, if it carries THE LINE): its guild `next` becomes a list by `line`:
   `"next": {"guild": [{"if": {"flag": {"line": "fell_back"}}, "id": "a04b_barges"}, {"id": "a04_visit"}], "machine": ""}`
   (in `tools/campaign/make_a02_mission.py`, then run it).
2. campaign.json, the Clockmaker storyline (`clockmaker`): list `a04b_barges` after `a04_visit` (`"missions": [c01, a02,
   a04, a04b, ...]` or however the merge lists branches), so the storyline and the hubs know it.
3. Both a04 branches now carry `"next": {"visit": [{"if": {"flag": {"broken": "melted"}}, "id": "a07b_porta_pia"},
   {"id": "a07_council"}], "machine": ""}` (built here). a07_council and a07b_porta_pia are opened by their `needs`
   (a04, a05, a06: a04b counts as a04 through `branch_of`); a07b needs its `only_if` {"past": {"a04_visit.broken":
   "melted"}} and a07 {"not": that} (the a07b job / the merge).
4. The war map (`campaign/warmap.json`): a pin for a04b at Bamberg if wanted (a04's rules read `a04_visit.broken`, which
   a04b answers through `branch_of`).
5. The hubs' talks after a04 (`campaign.json`, the Fürth hub) read `a04_visit.broken`: they hold for a04b too, but the
   Fürth hub's title and the guild's barn are wrong for a guild that is at Bamberg: a Bamberg hub (or `hub_flag` lines
   on `line`) is for the merge or a later job.

## Balance (tools/sim_campaign_a04b.gd)

The bot is the pilot: Ferrer aboard each barge with his two brothers, the escort waiting on the quay's edge; the log in
the cabin when asked; at night the party shadows the Winder 5.5 tiles off; at the meshing Ferrer to the watch; in the riot
every musket to the south gate (chasing what got past), Ferrer and the brothers back in the gardens; the choice answered
at once. `careless` keeps the party 2 tiles off the Winder; `crowd` brings the whole escort aboard (the cramped decks).

| run (c01's and a02's canon unless said; a02 `line` fell_back) | version | result | time | lost to the machine |
| --- | --- | --- | --- | --- |
| active, NORMAL | jakob_pattern | WON, kept (Jakob told) | 5:04 | 0 of 15 |
| active, NORMAL, Jakob lost, `gate` people, melted | lost_people | WON, melted (Greta told) | 6:39 | 0 of 17 |
| active, EASY | jakob_pattern | WON | 5:26 | 0 of 10 |
| active, HARD | jakob_pattern | WON | 5:14 | 0 of 19 |
| `idle3` (plays parts 1-2, no orders in the riot: the town watch and the guild's Pendulum alone at the gate) | jakob_pattern | WON (not a defeat: counted) | 5:13 | 8 of 15 |
| `idle3`, Jakob lost, `gate` people | lost_people | WON | 6:22 | 5 of 17 |
| active, `crowd` (the whole escort aboard every barge) | jakob_pattern | not one barge counted in 6:40 (the bargemaster's word twice); the dusk at 9:00 would lose it | - | - |
| passive, NORMAL (tools/test_campaign_a04b.gd) | | LOST at dusk (9:00) | 9:02 | - |
| (before the drawings' meshing moved to the island: active NORMAL `gate` people 6:05, Jakob lost 5:58 (the log read), HARD Jakob lost + people 6:15; all 0 lost) | | | | |

Reading: Part 1 takes the bot about 2 minutes (six barges at 10 s each, the walks along the piers), Part 2 about 3 (the
Winder's two bridges, its stops), Part 3 a minute: the bot wins in 5-6 minutes in every version and on every
difficulty; a human will take 10-15. THE SOUTH GATE IS STRONG: a player who brings his muskets to it in time loses none
(the bot loses none, where at Fürth it lost 4-6: there the riot ran across open meadows to a wide gap); a player who
leaves the gate to the watch loses about half (`idle3`: 8 of 15, 5 of 17). (A first tuning had the drawings' meshing on
the east bank inside the wall: the party watching it stood at the gate already and even `idle3` lost none, so the
meshing moved to the island's tip, two bridges' walk from the gate.) Bringing the escort aboard stops the inspection cold (`crowd`). The
careless shadow (2 tiles off the Winder) was not re-run here: the night rules are a04's own (the test checks them). The
sims ran 5-10x slower than real time on this machine (many jobs at once); headless alone they run about 2x real time.

## Stills: the prompts for the owner (ChatGPT, one request each, at most 3 reference images; each prompt stands alone)

House style as a04 (campaign/stills/a04_*.jpg): an oil painting in the manner of an 18th-century history painting,
visible brushwork, 3:2 landscape (cut to 1280 x 853), no text or lettering anywhere. The Crown's men in PURPLE coats;
the guild's machines brass with BLUE enamel; the runaway machines brass with RED enamel. Father Ferrer: a Jesuit in a
black cassock and cloak, about fifty, lean, grey at the temples, spectacles, a notebook. Save each as
`art/campaign/stills/a04b_0N.png` and cut it to 1280 x 853 into `campaign/stills/a04b_0N.jpg`.

- a04b_01 THE ARRIVAL. "Oil painting, 18th-century history painting style. Autumn at a river harbour in a German bishop's
  town: wooden barges moored side by side at short piers, each with a small timber workshop built on its deck, brass
  gears and a crane among them; across the water a hill with a great Romanesque cathedral with four towers. A lean Jesuit
  priest in a black cassock and cloak with spectacles and a notebook steps onto a plank to a barge, two lay brothers in
  brown behind him and musketeers in purple coats waiting on the quay; an old clockmaker with grey curly hair, a moustache,
  a leather apron and a red-brown coat stands on the deck to meet him. Falling leaves on the water. 3:2 landscape, no
  text." (References: campaign/hub/nuremberg_hollweg.png, a04_01, p01_05.)
- a04b_02 ABOARD. "Oil painting, 18th-century history painting style. A cramped workshop on a barge's deck under a canvas
  roof, river water past the rail: a small brass automaton with a blue enamel plate fits a large wind-up key into the back
  of another automaton and turns it, by itself. A lean Jesuit priest in black with spectacles watches and writes in a
  notebook, bracing himself against the barge's roll; an old clockmaker in a leather apron looks away. 3:2 landscape, no
  text." (References: nuremberg_hollweg.png, a04_02.)
- a04b_03 ALONG THE BANKS. "Oil painting, 18th-century history painting style. Night in an old German river town: a stone
  bridge with arches over dark water, half-timbered houses on the bank; a single small brass automaton with a blue enamel
  plate walks across the bridge alone in the moonlight. In the shadow of a house at the bridge's end a Jesuit priest in
  black and two lay brothers watch, one shading a lantern. 3:2 landscape, no text." (Reference: a04_03.)
- a04b_04 THE RIOT AT THE SOUTH GATE. "Oil painting, 18th-century history painting style. Dawn at the south gate of a
  walled German town by a river: a crowd of small brass automata walks down the quay toward the gate, their enamel plates
  turning from blue to red; musketeers in purple coats fire from the gateway, powder smoke; behind the automata a tall
  brass machine on long legs swings great crescent blades through them. Beyond the gate, river meadows and a valley.
  3:2 landscape, no text." (Reference: a04_04.)
- a04b_05 THE BROKEN ONES ON THE QUAY. "Oil painting, 18th-century history painting style. Morning on a river quay beside
  moored barges: stopped brass automata laid out in rows on the stones, some plates blue, some red. On one side a lean
  Jesuit priest in black with spectacles points up the river toward a foundry's smoke; on the other an old clockmaker
  with grey curly hair in a leather apron and red-brown coat stands between him and the automata, one hand raised. Cold
  light. 3:2 landscape, no text." (References: nuremberg_hollweg.png, a04_05.)
- GRETA LANZ (a portrait for the dialogue box, campaign/portraits/greta.png, 256 px, oil style like the others): "Oil
  portrait, 18th-century style: a German clockmaker's widow of about forty, plain dark dress and white cap, sleeves rolled,
  a rag in her hand, tired but steady eyes. Head and shoulders, plain dark background, no text."

## The voice lines (for the owner's Chatterbox recordings)

Recorded lines go in `campaign/voice/a04b/<line id>.ogg`. The same voices as a04 (the King, Ferrer, Hollweg, Jakob,
Brother Anselm); GRETA LANZ needs a voice designed (a woman of about forty from Nuremberg, steady, plain). Her lines in
a04b: g_word, g_bin, g_bin2; in a04 the same ids (her a04 words differ a little: the Escapement's floor, not the bilge).
a04's new lines: f_open_jp, f_open_jn, f_open_lp, f_open_ln, f_gbin, f_end_greta, g_word, g_bin, g_bin2.

## Claude's choices for the owner

1. WHERE THE MACHINE IS: Bamberg is far from Nuremberg, so its ground has "crept down the Regnitz valley" to a seed in
   the meadows south of the town; the riot walks out of the town's one south gate. (a04's riot crossed a bridge and a gap
   in the Crown's line; here the town wall and its gate are that gap.)
2. THE ESCORT is the Prince-Bishop's: 7 musketeers with Ferrer (a04: 8 or 5 by a02's `furth`; with the guild gone from
   Fürth the colonel's men are not here, so `furth` is not read), plus Bamberg's watch at the south gate (4) and the upper
   bridge (3).
3. THE CRAMPED DECKS: five of the party on a barge and the stay does not count. Kept soft (no reset, a word twice):
   it teaches "leave the muskets on the quay" without punishing.
4. GRETA LANZ is new: the people's version without Jakob needed someone of the people saved at the gate to find the
   stop-works (the tree's "who finds the stop-works taken out"). She is a minor character; her role is the c01 citizen's
   art. A portrait prompt is above.
5. THE VERSIONS of a04 kept a04 as built where it could: its existing tests still pass except the one that played "Jakob
   lost, gate people": that is now the version with Greta (the test was updated to it, and a new part `_play_log` checks
   the log in the barn in the version "Jakob lost, the drawings").
6. a04's version_data moves only where the meshing's gear ground is built in the people's versions (the bank's east end,
   by the salvage heap): its riot keeps its way. a04b's moves the whole night's way and the meshing to the salvage quay.
7. The war map, the Bamberg hub and campaign.json are left to the merge (the job's rule).
8. Hollweg's grace mark (`grace_hollweg` for MELTED, the tree's "redemption seeds") is not set: a04 does not set it either
   yet; when it is added to a04's choice it should be added to a04b's the same way.
9. BALANCE: the south gate is a strong choke; a careful player loses no automaton on any difficulty (a04's bot lost
   4-6). The riot's threat is being late to the gate (the party watches the meshing two bridges away) and leaving it to
   the watch. If the owner wants it harder: a bigger machine sortie at the gate (now 6 Clock Soldiers and 2 Springers,
   scaled by the difficulty) or a shorter warning (35 s).
10. The scripted guild's line and Pendulum stand on the quay by the gate (on hold) and come into the gate when 8 of the
   Father's men are inside it, as a04's at the gap.

## What is placeholder

Every line, the briefing, the labels, the stills, Greta's portrait (initials until drawn), the voices.

## Tests run

Run one at a time (they share the user:// campaign file), headless, Godot 4.7:

| test | result |
| --- | --- |
| `tools/test_campaign_a04b.gd` | 114 checks, 0 failures |
| `tools/test_campaign_a04.gd` | 0 failures (its parts run alone too: `-- only=difficulty`, `only=hub`; one check changed: "Jakob lost, gate people" is now the Greta version, the log is the new part `_play_log`; the narrator check reads a version's `{"id", "if"}` line) |
| `tools/test_campaign.gd` | 0 failures |
| `tools/test_story_tree.gd` | ALL PASSED |
| `tools/test_campaign_watch.gd -- full only=a04b_barges,a04_visit` | PASSED: WATCH wins a04b at 5:06-5:29, a04 at 5:44 |
| `tools/test_roster_ladder.gd`, `tools/test_war_map.gd` | 0 failures |

An engine fix found by the watch test: the end panel (`campaign_menu.gd` `_end_panel`, the "win it as the other side"
line of a mirror) read a side's `next` as a string and stopped on the story tree's list form; it now takes a list too.
