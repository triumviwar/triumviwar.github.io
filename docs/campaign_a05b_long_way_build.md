# Act 1, "The Long Way Down": what was built (job act1-a05b_long_way)

The a05 slot's second DISTINCT mission in the Act 1 story tree (docs/campaign_act1_tree.md, "a05, the Naturalist"):
A05b THE LONG WAY DOWN, opened when a03's `map` was KEPT BACK. Nobody knows the commission's short path down the cloud
mountain, so Lindqvist's cage carts go ROUND THE MOUNTAIN: one old ramp in the far west, two fords and three forest
villages (Santa Luzia, Bom Jardim, Três Pontes), to Benedito's canoes on the river. The villages hide the carts if
someone goes ahead and asks, or they shut their doors. The taking by night, THE NIGHT choice, the cage carts, the raids,
the landing and the mirror work as in a05_specimens (docs/campaign_a05_build.md).

Also built here: THE VERSIONS of both missions of the slot (a05_specimens and a05b_long_way), by b01's `clutch` and
`saved`, cut to three.

EVERY LINE OF TEXT IS A PLACEHOLDER for the owner to rewrite (short, plain sentences). The two new stills are stand-ins.

## Files

| what | where |
| --- | --- |
| the mission | `campaign/missions/a05b_long_way.json`, written by `tools/campaign/make_a05b_mission.py` (edit the script, run it) |
| the map | `campaign/maps/long_way_down.json` (`campaign:long_way_down`), written by `tools/campaign/make_long_way_map.py` (`SHOW=1` prints it); opens in the MAP EDITOR |
| the stills (stand-ins) | `campaign/stills/a05b_01.jpg` (the village), `a05b_02.jpg` (the ford), drawn by `tools/campaign/make_a05b_stills.py`; the other pages reuse a05_01, a05_02, a05_04, a05_05 and b01_08 |
| texts pt / es | `tools/i18n/campaign/a05b_long_way.txt` (new texts); the versions' texts shared by both missions in `tools/i18n/campaign/a05_specimens.txt`; then `python3 tools/i18n_build.py` |
| the pilot | `scripts/campaign/pilots/a05b_long_way.gd` (a05's play + THE RUNNER, below) |
| the sim | `tools/sim_campaign_a05b.gd` (`-- [active] [side=expedition|creatures] [clutch=..] [saved=..] [pieter=..] [eggs=..] [diff=..] [none] [noask] [until=]`) |
| the test | `tools/test_campaign_a05b.gd` (`-- only=<parts>` runs some of it) |
| a05's versions | `tools/campaign/make_a05_mission.py` (`VERSIONS`, the Nazaré hunters, the thin canoes), `scripts/campaign/pilots/a05_specimens.gd` (the hunters escort too), `tools/test_campaign_a05.gd` (`_versions`; `-- only=<parts>` added) |

## The map: the long way down (128 x 150, jungle)

- THE TOP is the Specimens' top, cell for cell where it matters: the nest's hollow, the egg bed, the three beds of young,
  the camp (so every area of Part 1 is a05's). Its south edge is a cliff all along, with ONE OLD RAMP at the far west.
- THE SPUR: below the camp the high ground runs on south to row 100, cliffs all round. The carts must go round it.
- THE WEST: SANTA LUZIA at the ramp's foot (a chapel, houses on stilts); the IGARAPÉ PRETO across the way with ONE FORD;
  BOM JARDIM below (gardens, a fence).
- THE SOUTH: the trail runs east under the spur to the RIO DAS PEDRAS and its ONE FORD; TRÊS PONTES on the east bank (a
  chapel by the stream, boats).
- THE SOUTH-EAST: the sand quay, Benedito's canoes and the two Lisbon crates with a gear stamped on them (the act's ONE
  crate hint is in both branches); the Sire's lair in the forest to the east.
- Seven clearings along the way where the pack waits, with paths to the trail. Each village's SQUARE is kept clear.

## How it plays: THE EXPEDITION (the default side)

- THE SIDES: as a05, minus the map's two extra guns (there is no map), plus THE VILLAGES (a scripted team on the
  expedition's side, purple: three villagers in each village, standing and spared).
- PART 1, THE TAKING: exactly as a05 (net the sleeping young, Lindqvist's eggs, walk softly, dawn in 10:00).
- THE VILLAGES (optional objective, said plainly at 0:21 with the three squares pinged): a man of the expedition who
  stands 5 seconds in a village's square BEFORE THE CARTS COME asks it. When the carts reach a village that was asked,
  it hides them: every cart is mended to full and the pack loses the scent (the next raid is half). A village nobody
  asked shuts its doors ("Nobody asked them for us"). Asking after the carts came is too late. It can be done at
  night too: a porter sent ahead during the taking is the natural play (he is then not mending carts).
- THE NIGHT: the same choice as a05 (same id, title, options, default, flag `grace_l_rest`).
- PART 2, THE LONG WAY: the carts roll on a ROUTE at an ox's pace, west along the top to the old ramp, then round the
  mountain through the three villages and the two fords. THE RAIDS come where the road is open (when the first cart
  reaches the place), not on a timer:

| raid | where | the pack | halved by |
| --- | --- | --- | --- |
| 0 | on the top, west of the camp | 4 Raptors (the nest's hunters following) | - |
| 1 | the old ramp's foot | 8 Raptors | - |
| 2 | the first ford | 6 Raptors, 2 Tyrant Challengers | Santa Luzia hid you |
| 3 | below Bom Jardim | 8 Raptors, 2 Tyrant Challengers, 2 Spitters | Bom Jardim hid you |
| 4 | the second ford | 6 Raptors, 3 Tyrant Challengers, 1 Venom Challenger | - |
| 5 | past Três Pontes | 8 Raptors, 3 Tyrant Challengers, 2 Spitters | Três Pontes hid you |

  (A fresh start's raids are 0.6 of these, as a05. EASY 0.75, HARD 1.2. "Half" rounds as Python does: 3 of 6, 1 of 2.)
- PART 3, THE LANDING: as a05 (the canoes in 3:00, the room by b01's `saved`, the Sire, Lindqvist last).
- THE DEFEATS: as a05 (Lindqvist killed, nothing caged by dawn, every cage broken, the canoes gone without him).

## THE CREATURES (the solo side pick, or versus)

As a05: the nest asleep, B3 (GROW, MATURE), the scripted expedition (it asks no village; Santa Luzia still hides the carts
with b01's `saved` many), free half the cages or kill the doctor. The villagers are spared. No creature speaks.

## THE VERSIONS (both a05_specimens and a05b_long_way)

Mission `"versions"` (MissionAct2.version_of, the flag `version`), the same pick in both:

| version | when (b01) | a05_specimens | a05b_long_way |
| --- | --- | --- | --- |
| STOCK (default, canon) | clutch saved, saved some or many | as built: three carts, the young Sire | the same; with `saved` many Santa Luzia (Benedito's cousins) hides the carts unasked |
| FRESH | clutch burned (any `saved`) | two carts, smaller raids (as before) and TWO NAZARÉ HUNTERS (musketeers, tag `nazare`, not counted among the guns) whom Benedito sent; Lindqvist's line | the same |
| THIN | clutch saved, saved few | room for two cages (as before), Benedito's warning, and the canoes leave in 2:30 instead of 3:00 | the same, and TRÊS PONTES, whose men paddled at the station and never came home, refuses to hide the carts whoever asks |

Each version's label shows on the briefing. Everything a05 read before still reads the same (the versions only add).

## The flags

READ (a missing flag is the canon): b01 `clutch`, `saved`, `pieter`, `eggs` (as a05; and the versions). a03 `map` is
not read (this branch IS the withheld map).

SET (kept when won): as a05 (`cages` few / some / all, `cages_n`, `eggs`, `pieter`, `crates` seen, `night` rested /
pushed, `grace_l_rest` yes, `version`), `way` long, and NEW: `villages` none / some / all (a share of 3: 1 or 2 = some)
with `villages_n`. The creatures' win: `specimens` freed, `cages` none (as a05).

`"branch_of": "a05_specimens"`: Campaign.done_entry reads every one of these under a05's id
(`"past": {"a05_specimens.cages": ...}` holds after either branch), and Rome's `needs` counts a05b as a05.

## The wiring the merge must do

1. `tools/campaign/make_a03_mission.py`: a03's `"next"` becomes
   `{"party": [{"if": {"flag": {"map": "withheld"}}, "id": "a05b_long_way"}, {"id": "a05_specimens"}], "nest": ""}`
   (keep the nest's side as it is today: it leads nowhere), then rerun the script.
2. `campaign/campaign.json`: the Naturalist storyline (`"naturalist"`) lists `a05b_long_way` (after `a05_specimens`).
   No `only_if` is needed: only a03's next leads to it.
3. The Naturalist hub's `"after"` entry and Lindqvist's talks are keyed `a05_specimens`; if `CampaignMenu.hub_now` /
   `talk_lines` read `done` directly (not through Campaign.done_entry), a05b needs the same entries (or the hub must read
   through `done_entry`).
4. The war map (`campaign/warmap.json`): a05's pin and its rules read `a05_specimens`; give a05b a pin (or make the pin
   branch-aware) so the seal and the ledger show after a05b.
5. Both branches already have `"next": {"expedition": "a07_council", "creatures": ""}`; a07 / a07b's own wiring (by
   a04's broken ones) is done at Rome's merge.
6. `tools/campaign/roster_ladder.py` needs nothing: a05b applies a05's rung (B3) to its own `creatures` team.

## Balance (tools/sim_campaign_a05b.gd, the pilot as the player)

The pilot plays a05's bot (Lindqvist to the eggs, three guns to each bed, the guns round the carts, the porters mend,
Lindqvist behind the carts and onto the quay) plus THE RUNNER: one porter (else a hired gun) goes ahead from the start
to each village's square in turn and waits there until the village has answered, then rejoins.

| run (NORMAL, the canon unless said) | result | time |
| --- | --- | --- |
| expedition, the pilot (asks every village) | WON, `cages` all (3 of 3), `villages` all | 9:56 |
| expedition, nobody asks (`noask`) | WON, all (3 of 3), `villages` none | 10:03 |
| expedition, FRESH (clutch burned) | WON, all (2 of 2), villages all | 9:34 |
| expedition, THIN (few paddlers): Três Pontes refuses | WON, some (2 of 3, room for two), villages some | 9:57 |
| expedition, THIN, nobody asks | WON, some (2 of 3), villages none | 10:04 |
| expedition, MANY (Santa Luzia unasked) | WON, all (3 of 3), villages all | 10:08 |
| expedition, HARD | WON, all | 9:56 |
| expedition, HARD, nobody asks | WON, some (2 of 3; one cage broken, 5 of 12 men left, Lindqvist at 88 health) | 9:56 |
| expedition, EASY | WON, all | 9:51 |
| expedition, passive | LOST at dawn (nothing caged) | 10:02 |
| creatures, the pilot | WON (2 of 3 freed on the top) | 4:12 |
| creatures, passive | LOST: the cages got away (all 3) | 10:24 |
| a05_specimens, FRESH (its versions still win) | WON, all (2 of 2) | 6:10 |
| a05_specimens, THIN | WON, some (2 of 3) | 6:23 |

Reading: the long way is about 10 minutes, four longer than the short way. On NORMAL the villages are a help, not a must;
on HARD a player who asks nobody arrives with half his men and the doctor hurt, one who asks loses none. The first sims
found three bugs, all fixed: the villagers stood on the trail and, pinned, blocked the carts at Bom Jardim (moved off
it); a pool on the top road jammed the three carts (removed); and when every cage broke AFTER the first cart reached the
river the match never ended (the trail objective was already done: `all_lost` now fails the landing too, in a05 as
well). Speed: on this shared machine the sim runs slower than real time.

## Stills: the prompts for the owner (ChatGPT, one request each, at most 3 reference images; each stands alone)

House style as a05: an oil painting in the manner of an 18th-century history painting, visible brushwork, 3:2 landscape
(cut to 1280 x 853), no text or lettering anywhere. Lindqvist: a Swedish naturalist in his fifties, lean, grey
side-whiskers, round spectacles, a long brown coat; the hired guns in plain buff and yellow coats; the villagers
Brazilian forest folk of the 18th century (cotton shirts, straw hats, bare feet), Catholic (a chapel, a wooden cross).
Save as `art/campaign/stills/a05b_0N.png` and cut to 1280 x 853 into `campaign/stills/a05b_0N.jpg`.

- a05b_01 THE VILLAGE. "Oil painting, 18th-century history painting style. Morning in a small Amazon forest village:
  thatched houses on stilts round a beaten-earth square, a little whitewashed chapel with a wooden cross; villagers in
  cotton shirts and straw hats pull big bundles of palm thatch over an ox cart that carries an iron cage; a lean
  grey-whiskered naturalist in spectacles and a long brown coat watches beside two musketeers in buff coats. Warm light,
  mist in the trees behind. 3:2 landscape, no text." (References: campaign/stills/a05_03.jpg, campaign/stills/b01_08.jpg,
  campaign/stills/p01_05.jpg.)
- a05b_02 THE FORD. "Oil painting, 18th-century history painting style. A cage cart drawn by an ox wades a shallow
  forest stream, water to the axles; a second cart waits on the far bank; musketeers in buff coats stand on the near
  bank with muskets ready; in the dark trees on both sides, yellow eyes and green frills of reptilian hunters. Grey-gold
  morning light through mist. 3:2 landscape, no text." (References: campaign/stills/a05_03.jpg,
  art/redraws/raptor_walk_se_chatgpt.png, campaign/stills/p01_05.jpg.)

## The voice lines (new ones; the shared ones are in docs/campaign_a05_build.md)

Recorded lines go in `campaign/voice/a05b/<line id>.ogg`. The three village speakers are new voices to design (the
headman of Santa Luzia, the headwoman of Bom Jardim, the ferryman of Três Pontes).

| file | voice | line |
| --- | --- | --- |
| l_open2b | Dr. Lindqvist | Valadares never gave us his map. We would have to go round the mountain. |
| l_way | Dr. Lindqvist | No map, and no road. Benedito knows one old ramp in the far west. From there we go round the mountain. |
| tip_villages | Dr. Lindqvist | Three villages lie on the way. Send a man ahead to each square to ask them to hide us, before the carts come. |
| l_v_fresh (also a05) | Dr. Lindqvist | We were so few that Benedito sent two of Nazaré's hunters with us. |
| b_v_thin (also a05) | Benedito | Few of Nazaré came home from the station, Doctor. My paddlers will not wait long. |
| h1_yes | headman of Santa Luzia | Bring your carts under our roofs, sir. We will cover them with thatch. |
| h1_kin | headman of Santa Luzia | Benedito's cousins live in Santa Luzia. We will hide your carts. No need to ask. |
| h2_yes | headwoman of Bom Jardim | Come through the gardens. Our dogs will lead the beasts the other way. |
| h3_yes | ferryman of Três Pontes | Cross at the ford and come to the chapel. We will hide you. |
| h3_no | ferryman of Três Pontes | Our men paddled for you at the station and never came home. Go round us. |
| l_hid | Dr. Lindqvist | They covered the carts and mended the wheels. The pack has lost our smell. |
| l_shut | Dr. Lindqvist | The doors are shut. Nobody asked them for us. |
| l_trail_b | Dr. Lindqvist | The carts are rolling, west to the old ramp. Keep the guns round them. |
| l_end_v_all / some / none | Dr. Lindqvist | Every village on the way took us in. / Some of the villages took us in. / No village took us in. We went round them in the open. |
| k_end1b | The King | His finest hour, he calls it. He brought the danger round the mountain in cages. |
| k_end_v | The King | The villages that hid him did not know what was in the cages. They took in strangers at night, as Christians do. |

## Claude's choices for the owner

1. THE VILLAGES ARE THE MISSION'S OWN IDEA ("who either hide them or don't"): asking is a STAY of 5 s in the square
   by a man of the expedition (not the carts), before the carts arrive. It rewards sending someone ahead, which also
   takes a porter away from mending. Asking at night during the taking is allowed.
2. HIDING = THE CARTS MENDED + THE NEXT RAID HALF ("the pack lost the scent"). Not a full skip, so the trail still
   fights. Raids 1 and 4 (the ramp's foot, the second ford) are never halved: the open places.
3. RAIDS BY PLACE, NOT BY CLOCK: the long way is long, so a raid comes when the carts reach an open stretch. Raid 0 on
   the top keeps the first two minutes of the trail from being a quiet walk (NO WAITING).
4. THE VILLAGERS ARE SPARED and pinned: the pack never kills a village that hid the carts. The King's last line notes
   what they risked without knowing it.
5. THE VERSIONS: STOCK / FRESH / THIN by b01's `clutch` then `saved`; FRESH wins over THIN when both hold (the clutch
   matters more). FRESH brings two Nazaré hunters (allies: a small expedition is helped by the people it once lived
   among); THIN shortens the canoes' wait (people lost: fewer paddlers) and, in a05b, Três Pontes refuses (grief, not
   cruelty: a good on both sides). With `saved` many Santa Luzia needs no asking.
6. NO MAP, NO EXTRA GUNS: a05's two extra guns came with the drawn map; here there are none.
7. A05B IS NOT ON THE LADDER BY ITSELF: it applies a05's rung (B3) to its creatures (the same rung of the slot).
8. THE VILLAGES TEAM is purple (the Crown's subjects), on the expedition's side, scripted, never selectable.
9. The `villages` flag is for later missions (Act 2's d03 / d08 could read whether the forest people sheltered the
   doctor); nothing reads it yet.

## Tests run

- `tools/test_campaign_a05b.gd`: every part, 0 failures (the data and translations, branch_of and the story tree, next,
  the seats, the map and stills, THE NIGHT identical to a05's, B3; the versions in both missions; stock / fresh / thin /
  many; the long way played through: asking, hiding (healed, counted), the shut doors, all six raids and their halving,
  the landing, the win, the flags, the ending's lines, the progress read as a05's; Três Pontes' refusal, the thin
  canoes, Santa Luzia's kin; asking too late; THE NIGHT rested; the defeats; the creatures; EASY and HARD).
- `tools/test_campaign_a05.gd`: every part, 0 failures, including the new `_versions` (no other check changed). It
  gained `-- only=<parts>` like a05b's: this cloud machine was shared with six other jobs and the memory killer stopped
  long runs, so both tests were run part by part.
- `tools/test_campaign.gd` 144 checks, 0 failures; `tools/test_story_tree.gd` ALL PASSED; `tools/test_campaign_watch.gd`
  PASSED (a05b's pilot watched: the side moves, nothing recorded).
- The sims above. Every headless run ends with "Aborted" after its last line (the engine's shutdown here).
- Runs used their own user data folder (`XDG_DATA_HOME`), so they never touched another job's campaign file.
