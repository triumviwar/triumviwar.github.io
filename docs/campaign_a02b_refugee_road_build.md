# Act 1, "The Refugee Road": what was built (job act1-a02b_refugee_road)

The other branch of slot a02 in Act 1's story tree (docs/campaign_act1_tree.md, "A02b"): opened when c01's `gate` was
PEOPLE (at Nuremberg's gate the last cart carried the people and the drawings burned). There is no line at Fürth yet:
the guild walks Nuremberg's people out of their winter camps in the Reichswald to Fürth while the machine's first
COPIES hunt them, and the Crown's line is dug across the road at the end. The mission ends with the same choice as
a02, THE LINE. The Clockmaker storyline, told by Meister Hollweg, the King framing. March 2768.

The same job gave both branches of the slot their FOUR VERSIONS by c01 `bells` x c01 `cut`.

EVERY LINE OF TEXT IS A PLACEHOLDER for the owner to rewrite (short and plain on purpose). The stills are stand-ins.

## Files

| what | where |
| --- | --- |
| the mission | `campaign/missions/a02b_refugee_road.json`, written with its texts by `tools/campaign/make_a02b_mission.py` (edit the script, run it, then `python3 tools/i18n_build.py`) |
| the map | `campaign/maps/regnitz_road.json` (`campaign:regnitz_road`), written by `tools/campaign/make_regnitz_road_map.py` (its AREAS and ROAD are imported by the mission script: one place for the places); the bundled preview `assets/maps/campaign_regnitz_road.png` |
| the stills (stand-ins) | `campaign/stills/a02b_01.jpg` .. `a02b_05.jpg`, drawn by `tools/campaign/make_a02b_stills.py`; the King's pages reuse `c01_01` |
| texts pt / es | `tools/i18n/campaign/a02b_refugee_road.txt` (written by the mission script); a02's version texts appended to `tools/i18n/campaign/a02_furth.txt` |
| the pilot (WATCH, LET THE COMPUTER PLAY, a computer seat) | `scripts/campaign/pilots/a02b_refugee_road.gd` (both sides: the guild and the machine) |
| test | `tools/test_campaign_a02b.gd` (`godot --headless --fixed-fps 30 --script res://tools/test_campaign_a02b.gd`) |
| balance | `tools/sim_campaign_a02b.gd` (`-- active side=guild|machine bells=rung|quiet cut=yes|no saved=few|some|many jakob=alive|lost diff=easy|normal|hard trace`) |
| a02's versions | `tools/campaign/make_a02_mission.py` (the `versions` block, `version_data`, four triggers `v_*`, four lines; its `next` by THE LINE) |

Built from keys the engine already had (`branch_of`, `next` as a list, `versions`, `version_data` areas, `stay`,
`route` / `route_done`, `follow`, `exits` with `after`, `ground` from a cart, `pace`, `max_hp`, `hunt` with `prey`,
counters with `add_counter` / `sub_counter` / `share_of`, `tally`, `choice`). Two small ENGINE FIXES the story tree
needed (0.38.469's pieces, found by a02's own test once a02's `next` became a list):
- `Campaign.is_done` (scripts/campaign/campaign.gd): a done entry that holds nothing yet (`{"done": {id: {}}}`) counts as
  done again (0.38.469 asked `done_entry(...).is_empty()`, so a02's hub test "the automaton's talk at Fürth" failed on
  main too).
- The end panel (scripts/campaign/campaign_menu.gd `_end_panel`): a mirror's win reads a side's `next` that is a list
  (it called `String()` on the list: a SCRIPT ERROR when a02 was won as the Machine).

## The map: the Reichswald to Fürth (128 x 80, the snow biome, March: the snow melting)

- NUREMBERG (north-east corner): walls, unwalkable, a WEST GATE on the Pegnitz's north bank and a SOUTH GATE on the
  people's bank. Its seed (a Clocktower, spared) stands outside the south gate.
- THE RIVERS: the PEGNITZ comes out of the city and runs west to Fürth (the NORTH FORD half way: the north bank's way
  over); the REDNITZ comes up from the south-west corner and meets it at Fürth; the REGNITZ flows north past the town.
- THE CAMPS (south-east, in the Reichswald, dense pines): four clearings with tents and charcoal mounds (camp 1-4), the
  MUSTER on the road.
- THE ROAD north-west between the rivers, waypoints r1-r6, the BURNT FARM half way (r3), then the GAP in the line
  (`line_gate`) and FÜRTH'S MARKET (`furth_in`: the people are safe there).
- THE COPIES: three clearings with a small tower each (the mission's): copy A by the south gate, copy B half way, copy N
  on the north bank (two banks only).
- FÜRTH (west, in the angle of the rivers): houses, the church, the colonel's tent, the barges on the Regnitz north of
  the town. THE LINE (x = 46) is kept free of trees from the Pegnitz to the Rednitz: the mission lays it.

## How it plays: THE GUILD (the default side; solo, co-op with the Crown, versus against the Machine)

Opening (the King in Rome, then Hollweg): Nuremberg fell at Advent; he chose the people; they wintered in the forest;
"Small towers, grown in the clearings. Copies of the thing I made."

- The guild (BLUE): Hollweg (a hero: wounded, not killed, while the player leads), Jakob (if he got out of c01), 6 Clock
  Soldiers, 2 Springers, 2 Netters, 3 Winders, and the people's own hands (4 more Winders: c01 `gate` people, as a02
  says). No tower: HOLLWEG'S SPRING CART walks in the column, its brass plates (6 tiles) wind every guild machine on
  them. Nothing is built or trained on the road (a deny with its reason). THE ROSTER LADDER: K2 as a02 (the Springer and
  the Netter: the NEW cards).
- PART 1, THE CAMPS. "Wake the camps: n of m." A soldier who stays 3 s in a camp wakes it: its six people get up and
  walk to the muster. A countdown (THE COPIES START HUNTING, 3:00 at NORMAL) sets the road off whoever is ready; camps
  nobody woke stay hidden in the forest (not lost, not counted). At 1:10 the first two hunters come at the camp under
  the walls (camp 2). Every camp woken: the road sets out 18 s later.
- PART 2, THE ROAD. The column (the people and the cart, at the people's pace, 20 px/s) walks on its own along the road.
  "Bring Nuremberg's people to Fürth: safe of n, kept living. If fewer than half live, the road is lost." Hunters: 3 Clock
  Soldiers and a Springer out of the south gate 22 s in; 3 + a Springer + a Netter from THE SECOND GATE when the column
  reaches the burnt farm (the version's area: the south gate on one bank, the west gate on two); on two banks 3 more
  from copy N over the north ford; 3 + a Springer from copy B near Fürth. Each copy standing sends a hunter every
  60 s (optional objective: BURN THE COPIES, half-grown towers of ~900 health). Hunters attack-move at the column and
  fight whatever stands in the way; within 5 tiles of the people they go for the people (and for Hollweg within 3).
  The people have 90 health (two hunters need about 5 s). THE REST: at the burnt farm the column stops 30 s
  ("Half a minute, Meister. Only half a minute, for the little ones.").
- PART 3, THE LINE. At Fürth's outskirts: "Hold the gap in the line until the line is closed. If four machines stand
  inside it, Fürth is lost." The colonel's men lay the line by stages (a countdown: TRUSTED 1:40, the far stretches at
  once; WATCHED 2:40, half at once and half at 1:20 left; the stretches next to the road with 30 s left; the gate at
  the end). Master Ulrich's journeymen (4 Clock Soldiers and a Netter) come out of the town to the gap; the spring cart
  stops behind it. The people walk on into the market (safe). The last hunters at the gap: 4 + a Springer at once
  (+2 over the north ford on two banks), 4 + a Netter at 1:15, and (watched only: the longer dig) 3 + a Springer at 2:10.
- THE END: the line closed, the counts (the people brought in: `road`; the Crown's men left: `furth`; Jakob), then THE
  LINE (the same choice as a02: id `line`, HOLD THE RIVER LINE / FALL BACK TO THE BARGES, default `held`, guild side,
  120 s), then the win. The ending's lines follow the flags (the people's share, Jakob, held or fell back), the King's
  two lines ("He chose the people over the drawings... Memory leaves things out.").
- THE DEFEATS: fewer than half of the people living (the road is lost), four machines inside the gap for 8 s before the
  line is closed (Fürth is lost).

## How it plays: THE MACHINE (the solo side pick, or the friend in versus)

No narrator (the machine has no voice): the King's two lines, objectives and its tick. 8 Clock Soldiers, 2 Springers,
3 Winders and a Light Works by the south gate; 400 cogs and 150 Tension; 180 cogs and 20 Tension every 30 s, 60 more
while copy A or B stands; from 1:00 two free Clock Soldiers at the south gate every 40 s and one at each copy still
standing (never past 50 machines). The machine's
units are kept wound by its copies' ticking (every 5 s). The guild is scripted: its camps wake by themselves, its escort
(8 Clock Soldiers at NORMAL, 10 at HARD) follows the cart and hunts what comes within 7 tiles, and holds the gap in
Part 3. "Catch Nuremberg's people on the road: bring them under half, kill Meister Hollweg, or get four through the gap
at Fürth before the line is closed." Any of the three wins (flag `furth` = fallen, as a02's machine win). The line
closed first: the guild wins.

## THE VERSIONS (both branches of the slot): c01 `bells` x c01 `cut`

Picked once before anything is placed (`versions`: the first pick whose condition holds, kept in the flag `version`);
the briefing shows the label. A flag that is missing reads as c01's default (quiet bells, links not cut).

| version | c01 | a02b_refugee_road | a02_furth (new in this job; its older `if`s by bells and cut stay) |
| --- | --- | --- | --- |
| trusted_one | bells rung, cut yes | Lieutenant Kessler, 6 Musketeers and 2 Horsemen march with the column; at Fürth 10 Musketeers and a Field Cannon, the line's far stretches dug at once, closed in 1:40; two copies, the second gate = the south gate | Part 3: von Rauch lends 2 Horsemen for the mill ("The bells bought you that"); the road is quiet, 2 more Musketeers to the meadow gate |
| trusted_two | bells rung, cut no | the same Crown; a third copy on the north bank, the second gate = the WEST gate (version_data), hunters over the north ford, 2 more at the gap | 2 Horsemen for the mill; 40 s into Part 3 a party (3 Clock Soldiers and a Springer) out of the north gate at the road gate; the help post on the road (version_data `help_at`) |
| watched_one | bells quiet, cut yes | the Commissary and 2 riders ride with the column to watch ("I will write that down too"); at Fürth 6 Musketeers, nothing dug, closed in 2:40, a third push at the gap; two copies | Part 2: the commissary posts 2 of his guards (officers on foot) by the barn "to watch, and to keep you alive"; 2 more Musketeers to the meadow gate in Part 3 |
| watched_two | bells quiet, cut no (the default) | the commissary; the third copy, the west gate, the north ford; the longest dig | the watchers by the barn; the north gate's party in Part 3 |

Also read: c01 `saved` (few: 2 camps = 12 people; some: 3 = 18; many: 4 = 24), c01 `jakob` (lost: no Jakob, no ticking
lines). a02 keeps every older reading of these flags (its cannons, the commissary's deny, the cottages, the signal).

## Flags read and set

| flag | read from | where it is kept | values |
| --- | --- | --- | --- |
| `bells`, `cut`, `saved`, `jakob` | c01_thirteenth | (read) | the versions, the camps, Jakob |
| `version` | (set by the engine) | the mission's flags | trusted_one / trusted_two / watched_one / watched_two |
| `line` | THE LINE (the choice) | read as **a02_furth.line** (branch_of) | held (default) / fell_back |
| `furth` | the Crown's men standing when the line closes (as a02: 10+ strong) | **a02_furth.furth** | strong / thin; the machine's win: fallen |
| `jakob` | Jakob still standing | **a02_furth.jakob** | alive / lost |
| `road` (+ `road_n`) | the people brought into Fürth: 80% or more many, half or more some, less few | **a02_furth.road** | many / some / few (new: no mission reads it yet) |

Because the mission says `"branch_of": "a02_furth"`, every later `{"past": {"a02_furth.<flag>": ...}}` holds whichever
branch the player played (Campaign.done_entry), and a04 / a04b / d02 read `furth` and `jakob` with nothing new. a02's
`stopwork` (the hub's Honest One hotspot) is never set by this branch: there is no Honest One on the road, so the hub's
hotspot does not show (Claude's choice 5).

## THE WIRING THE MERGE MUST DO (not done here: other missions and campaign.json are left alone)

1. **c01_thirteenth's `next`** (tools/campaign/make_c01_mission.py, then its JSON): the guild's next by THE GATE:
   `"next": {"guild": [{"if": {"flag": {"gate": "people"}}, "id": "a02b_refugee_road"}, {"id": "a02_furth"}], "machine": ""}`
   (c01's flag `gate` is `people` / `pattern`, default pattern).
2. **campaign/campaign.json, the "clockmaker" storyline's `missions`**: add `"a02b_refugee_road"` after `"a02_furth"`
   (tools/test_campaign_a02.gd checks only the first two entries: c01, a02).
3. **a04b_barges** (built in parallel): this branch's and a02's `next` already point to it on `line` = fell_back; the
   merge only needs the mission to exist (Campaign.next_of returns the id; a missing mission is just not opened).
4. No `only_if` is needed: c01's next decides the branch. If the merge wants a guard against a stale progress, give
   a02b `"only_if": {"past": {"c01_thirteenth.gate": "people"}}` and a02 `"only_if": {"not": {"past": {"c01_thirteenth.gate": "people"}}}`
   (Claude's choice 1: not added here, so the tests can open either branch directly).
5. The Clockmaker hub after the mission: campaign.json's hub "after" entries are keyed by a02_furth; with branch_of the
   hub's flag checks (`a02_furth.furth`, `a02_furth.jakob`) already hold. If the hub has an "after": {"a02_furth": ...}
   block that should also show after this branch, the merge should copy it under "a02b_refugee_road" (I did not touch
   campaign.json). The war map's pin for a02 (campaign/warmap.json) has no a02b pin yet: a second pin at Fürth's road
   ("The Refugee Road", March 2768) is the war map job's.
6. docs/campaign_act1_tree.md: mark A02b built.

## Balance (tools/sim_campaign_a02b.gd, the pilot playing)

`-- active` = the mission's pilot plays the side (the same code as WATCH); no `active` = a player who does nothing. Times are
match time; "safe" = the people who reached Fürth's market; the Crown = the colonel's and the escort's men left (`furth`).

| run | version | difficulty | result |
| --- | --- | --- | --- |
| the guild, played (WATCH) | watched, two banks (c01's defaults) | NORMAL | WON at 4:55: 18 of 18 safe (`road` many); the guild ended with 4 soldiers, the Crown with 7 (`furth` thin) |
| the guild, played | trusted, one bank | NORMAL | WON at 3:56: 18 of 18 safe; the Crown 21 (`furth` strong); the guild 2 soldiers left |
| the guild, played | watched, two banks | HARD | WON at 4:42: 18 of 18 safe, but at the end nothing of the guild's or the Crown's army stood (tight) |
| a guild that does nothing | watched, two banks | NORMAL | LOST at 3:03 (nobody woken: the camps hide, the road is never walked) |
| a guild that does nothing | watched, two banks | EASY | LOST at 3:47 |
| the machine, played (the mirror) | watched, two banks | NORMAL | WON at 4:31 (the column under half: 4 living of 16, plus camp 2 caught before it was woken) |

Before tuning (written down so the owner sees why the numbers are what they are): with the people at a Labourer's 46
health and hunters that ran straight at them, the WATCH guild lost every run by 1:55 (eight people dead in 25 s with
the escort beside them); with the spring cart on the guild's team it wandered off (a Powder Wagon's own rules) and the
escort ran down; without Ulrich's journeymen the gap fell with the escort dead at 2:40. The first machine pilot (going in
at once) lost to the line with 4 caught; it now gathers ten first and gets the copies' free soldiers.

THE LENGTH: about 5 minutes for the pilot, 6-7 for a person (waking the camps by hand takes a minute). Shorter than a02
(about 12): Claude's choice 11. To lengthen it, slow the people (PEOPLE_PACE), raise the dig (DIG) or add a second rest.

## Stills: the prompts for the owner (ChatGPT, one request each, at most 3 reference images; each prompt stands alone)

House style as a02 (campaign/stills/a02_*.jpg): an oil painting in the manner of an 18th-century history painting,
visible brushwork, 3:2 landscape (cut to 1280 x 853), no text or lettering anywhere. The Crown's men in PURPLE coats;
the guild's machines brass with BLUE enamel; the runaway machines brass with RED enamel. Save each as
`art/campaign/stills/a02b_0N.png` and cut it to 1280 x 853 into `campaign/stills/a02b_0N.jpg` (nothing else changes).

- a02b_01 THE CAMPS. "Oil painting, 18th-century history painting style. A winter camp deep in a German pine forest in
  March, snow melting: canvas tents, charcoal burners' turf mounds smoking, families in worn coats round a fire, a
  woman holding a small child. Between the tall pines, two small brass clockwork soldiers with BLUE enamel plates stand
  guard. Cold grey light, warm firelight. 3:2 landscape, no text." (References: campaign/stills/a02_01.jpg for the
  style, campaign/stills/p01_05.jpg.)
- a02b_02 A COPY. "Oil painting, 18th-century history painting style. A clearing in a snowy pine forest: a small brass
  clock tower about twice a man's height, grown crooked like a tree, its gears ticking, RED enamel plates on it, a red
  glow inside. Two small brass clockwork soldiers with RED enamel plates walk out of it into the trees. Eerie, quiet,
  overcast. 3:2 landscape, no text." (References: campaign/stills/a02_03.jpg, campaign/stills/c01_03.jpg.)
- a02b_03 THE ROAD. "Oil painting, 18th-century history painting style. A long column of refugees on a muddy forest road
  in early spring: old men, mothers with children, a hand cart, a brass cart with a big spring and brass floor plates
  pulled along in the middle. Small brass clockwork soldiers with BLUE enamel plates walk on both sides of the column,
  facing the trees. An old clockmaker with grey curly hair, a moustache, a leather apron and a red-brown coat walks
  beside the cart. Light snow. 3:2 landscape, no text." (References: campaign/hub/nuremberg_hollweg.png,
  campaign/stills/a02_01.jpg.)
- a02b_04 THE LINE. "Oil painting, 18th-century history painting style. Dusk at the edge of a small German town of
  half-timbered houses and a church spire: soldiers in PURPLE coats drive sharpened stakes into a raw earthwork across a
  road, leaving one gap; the last refugees hurry through the gap into the town. In the gap stand small brass clockwork
  soldiers with BLUE enamel plates, facing out toward dark woods where red lights glint. 3:2 landscape, no text."
  (References: campaign/stills/a02_05.jpg, campaign/stills/p01_05.jpg.)
- a02b_05 THE BARGES. "Oil painting, 18th-century history painting style. Night on a broad German river: flat river
  barges with lanterns, loaded with families, bundles and small brass machines with BLUE enamel plates, pushing off from
  a wooden landing below a small town. An old clockmaker with grey curly hair stands at the stern looking back. Calm
  dark water reflecting the lanterns. 3:2 landscape, no text." (References: campaign/hub/nuremberg_hollweg.png,
  campaign/stills/d02_04.jpg.) Shown only when THE LINE fell back.

## The voice lines

Line ids are the mission's (`campaign/voice/a02b/<id>.ogg`); the table is in docs/chatterbox_todo.md ("a02b_refugee_road").
Speakers: Hollweg, the King, Master Ulrich (d02's foreman, a voice to design), Jakob*, Colonel von Rauch*, Lieutenant
Kessler* (new), the Commissary*, FRAU EBNER* (new: a Nuremberg baker's widow, forties, tired, plain, south German). The
narrator ("The Refugee Road") and the machine stay as text. Dramatic lines (mark for feeling): e_1 (her husband buried
by the charcoal pits), e_rest (half a minute for the little ones), e_lost (the Kellers taken), h_end_few, k_end2.

## What is placeholder

Every text; the stills; Frau Ebner, Lieutenant Kessler and the Kellers are invented names; "copies" for the machine's
small towers is a working word.

## Claude's choices for the owner

1. No `only_if` on either branch (c01's next decides; see the wiring, item 4).
2. The people are a scripted team of Labourers drawn as Nuremberg's townsfolk (role `citizen`) with 90 health (a
   Labourer has 46): with 46 two hunters killed a person in two seconds and no escort could keep up.
3. The machine's hunters attack-move at the column (so they meet the soldiers first) and only go for the people inside
   5 tiles: hunters that ran past the soldiers straight at the people felt unfair and were unstoppable.
4. The spring cart is on the people's team (scripted, as d02's), not the guild's: on the guild's team a Powder Wagon
   wanders off by its own rules; its ground still winds the guild.
5. No `stopwork` flag on this branch (there is no Honest One on the road); a02's hub hotspot "THE HONEST ONE" stays
   hidden after it.
6. Camps not woken when the road sets out HIDE (taken off, not counted as lost): the threshold of half is of the people
   on the road. The flag `road` counts the share of those.
7. New flag `road` (many / some / few) for later missions (the families at Fürth or on the barges); nothing reads it yet.
8. The machine side: kept from a02's mirror (income, free soldiers, the roster without presses and towers), its win also
   by getting four through the gap, so a person leading it has three ways to win.
9. Part 3 sends Master Ulrich's journeymen (4 Clock Soldiers, a Netter) out of Fürth: the sims lost the gap with only
   what survived the road.
10. a02's versions add only small things (two riders, two watchers (officers on foot, so a02's count of musketeers stays
    as its tests read it), a north-gate party, two musketeers) on top of its
    older `if`s so its tests and balance stay as they were.
11. The mission is short (see Balance): a moving defence that drags gets dull; the owner may want it longer.
12. The machine's mirror gets two free Clock Soldiers every 40 s and one per standing copy (the guild burning copies
    hurts him), and starts with 8 Clock Soldiers: with a02's mirror numbers the pilot could not break the column.

## Tests run

Run one at a time (they share the campaign save file), headless, `--fixed-fps 30`; on this machine with
`XDG_DATA_HOME` set to a folder of its own so other jobs' runs could not touch the save file:

| test | result |
| --- | --- |
| tools/test_campaign_a02b.gd (all parts; run as `only=data,versions,lost` and `only=guild,machine,a02` on a machine short of memory) | 0 failures |
| tools/test_campaign_a02.gd (a02 with its versions and its next list) | 0 failures (the hub's "automaton's talk at Fürth" failed on main since 0.38.469: fixed, see the engine fixes) |
| tools/test_campaign.gd | 0 failures |
| tools/test_story_tree.gd | ALL PASSED |
| tools/test_campaign_watch.gd `only=a02b_refugee_road,a02_furth`, and `full strict only=a02b_refugee_road` | PASSED; WATCH won the whole mission at 5:04, nothing recorded |
| tools/test_roster_ladder.gd | 0 failures |
| tools/test_map_previews.gd (the bundled picture of campaign:regnitz_road) | PASS |
| tools/sim_campaign_a02b.gd | see Balance |
| tools/sim_campaign_a02.gd `active` (watched, two banks) and `active bells=rung cut=yes` (trusted, one bank) | both WON (10:42, `furth` strong 15; 12:37, strong 24), THE LINE held by default |
