# Act 1, "The Paris Pulpits": what was built (job act1-a06b_pulpits)

The a06 slot's other DISTINCT mission in Act 1's story tree (docs/campaign_act1_tree.md "a06"): opened when a01's THE
PRESSES was SEIZED (the Church printed its catechisms on the Assembly's own type, and they reached the poor quarters of
Paris first). Paris, July 2769, told by Field Marshal Fairleigh with the King framing it; Father Tomasz, the King's
chaplain, preaches. "branch_of": "a06_barricades": its done entry and flags are read under a06's id, so `varenne` and
`paris` mean the same to every later mission whichever branch was played. The slot's VERSIONS (p01 `families` x a01
`lyon`) were added to BOTH missions (a06_barricades too).

EVERY LINE OF TEXT IS A PLACEHOLDER for the owner to rewrite (short, plain sentences on purpose). The stills are stand-ins.

## Files

| what | where |
| --- | --- |
| the mission | `campaign/missions/a06b_pulpits.json`, written by `tools/campaign/make_a06b_mission.py` (edit the script, run it) |
| the map | `campaign/maps/paris_pulpits.json` (`campaign:paris_pulpits`), written by `tools/campaign/make_paris_pulpits_map.py`: a06's Paris (`make_paris_map.build`, which now takes a name and a `before_houses` hook; a06's map comes out byte for byte the same) with THE PLACE ROYALE opened in the north of the Marais and a street from it to the Bastille. Its bundled picture `assets/maps/campaign_paris_pulpits.png` (tools/make_map_previews.gd) |
| the slot's versions | `tools/campaign/a06_versions.py`: the `versions` block, the `version_data`, the Lyon Watch, the shared lines; both generators call `VER.apply(M)` |
| the stills (stand-ins) | `campaign/stills/a06b_01.jpg` .. `a06b_03.jpg`, drawn by `tools/campaign/make_a06b_stills.py`; the rest reuse a06_01, a06_02, a06_05 and p01_01 |
| texts pt / es | `tools/i18n/campaign/a06b_pulpits.txt` (its own lines); the versions' lines and labels at the end of `tools/i18n/campaign/a06_barricades.txt`; lines word for word a06's keep a06's translations |
| roles | `scripts/campaign/rebels.gd`: `parisian` (a labourer of the poor quarters), `square_agitator` (an armed agitator; the old unarmed `agitator` of d01 kept) |
| the roster ladder | `tools/campaign/roster_ladder.py`: `BRANCH = {"a06b_pulpits": "a06_barricades"}`: a branch stands on its slot's rung (C3: the Foundry and the Mortar) |
| the pilot | `scripts/campaign/pilots/a06b_pulpits.gd` (extends a06's pilot: its Part 1 and Part 3 play; Part 2 is its own) |
| the sim | `tools/sim_campaign_a06b.gd` (`-- active families=save|leave lyon=calm|sullen|risen diff=easy|normal|hard verdict=spared|executed until=<s>`), prints the longest quiet stretch (NO WAITING) |
| the test | `tools/test_campaign_a06b.gd`; a06's own test got a `_versions` part |

## The map: Paris for preaching (128 x 96, seed 1769)

a06's whole city (the camp, the toll wall's one gate, the faubourg's street, the Marais, the Grève and the Hôtel de
Ville, the Seine, the Cité and Notre-Dame, the left bank and the Place Maubert), plus the PLACE ROYALE (cells 46-58 x
7-17) with a well, a stall and a banner pole, the rue Royale east to the Bastille's north block and a street down it to
the Place de la Bastille. The map script checks that every pulpit, the Grève's west side and the port are reached from
the camp, that the one barricade (a06's second, at x 91) shuts the street, and that the hall's ring shuts its square.
Extra areas: `royale_approach`, `bastille_yard`, `parvis_west`, `maubert_north`.

## How it plays: THE CROWN (solo; co-op with Ruggieri's guns; versus against the Free Assembly)

Opening: the King ("the Church's little books had got there first", the catechism printed on the Assembly's own type),
Fairleigh (one barricade, the rest of the street went home to read; the catechism in the poor's pockets; the Hollins
boys or nobody from Virginia; the powder convoys stopped when Lyon was sullen).

THE ARMY as a06's: Fairleigh (320), Tomasz (360), Ruggieri with 2 Field Cannons and a Mortar (BLUE in co-op), 16
Musketeers, 4 Horsemen, a powder wagon, 450 gold, 300 powder (200 when Lyon was sullen), the camp (Barracks, Foundry,
Breeder, Mill, seven tents), the treasury's 100 gold and 40 powder a minute, C3's roster.

- PART 1, THE GATE. ONE barricade across the faubourg's street (a06's second: ten palisades two deep, 4 militia and 2
  pikes behind it). A breach sends its rush (3 pikes, a militiaman) down the street: Ruggieri calls for canister.
  THE KING'S PATIENCE 10:00 (EASY 12:30, HARD 7:30); a sortie at the camp at 4:00 and every 3:00 while the barricade's
  men stand. The barricade is taken when its men are down; 6 s later Part 2 and the Bastille's magazine (a Powder Mill).
- PART 2, THE PULPITS. Three squares: the PLACE ROYALE, the PARVIS of Notre-Dame (over the Pont Notre-Dame, held by 3
  militia and a pike) and the PLACE MAUBERT (over the Petit Pont, 3 militia on its south end). Each has a crowd of 8
  Parisians (the town's yellow, spared) and the Assembly's AGITATORS (armed: 3 / 2 / 3; one more on each square when
  Lyon was sullen, and Lyon men at the Place Royale). "Win back the squares: n of 3": clear a square's agitators, then
  Father Tomasz stands on it 30 s (a STAY with nobody of the Assembly on it at the end) and it is won: its people go
  quiet. THE TURNING: from 1:00 (the Place Royale), 2:30 (the parvis) and 4:00 (the Place Maubert) after Part 2, every
  45 s while agitators stand on a square and the priest is not there, they turn its people (1 a time when Lyon was calm,
  2 when sullen); the turned become a MOB that goes for the priest. "People turned: n of 12": at 12 the squares are lost.
  A BAND (2 agitators and a pike) comes from the Grève to each square not yet won (0:45 / 1:15 / 1:45, then every 2:00,
  three times at most). With p01's families saved, the Hollins boys offer to keep by the priest (six more Musketeers, the player's to place).
- PART 3, THE HALL (6 s after the third square). `crowds` is set from the turned (0-2 all, 3-6 most, 7+ some). With at
  most 4 turned, THREE OF THE HALL'S MEN WALK OUT (removed: "one of them had a catechism in his coat"); else Tomasz says
  they will fight to the end. Then a06's Part 3 as it is: the palisade ring, Varenne taken ALIVE (a capture), his run
  for the boats once the Crown is in his square (12 s NORMAL, 25 EASY, 6 HARD; 30 s at the quay and he is gone).
- THE CHOICE, VARENNE: a06's own, word for word (id `varenne`, title VARENNE, options `spared` SPARE HIM: EXILE /
  `executed` EXECUTE HIM, the two-goods wording of 0.38.468, default `spared` after two minutes, side crown; `escaped` on
  the loss). Then `paris` stood, the dawn, THE WIN.
- THE DEFEATS: twelve people turned; Fairleigh or Tomasz killed; the King's patience out; Varenne escaped.

The ending: Paris quiet by the Assumption, the squares stayed with us (`crowds` all) or some went with the Assembly,
Tomasz's Mass on the parvis, Varenne's fate by the flag, the Hollins boys home, the King: "The Assembly printed
pamphlets. We printed the catechism. In the end the people chose which to keep."

## How it plays: THE FREE ASSEMBLY (versus only)

One objective: HOLD PARIS: turn twelve people in the squares, bring down the Field Marshal or the priest, or get
Varenne out by the river. Its units are everything on the map and every band as it comes.

## The versions (both missions of the slot)

Picked before the match (MissionAct2.version_of) from the earlier flags and kept in the flag `version`; the briefing
shows its label.

| version | p01 `families` | a01 `lyon` | a06_barricades | a06b_pulpits |
| --- | --- | --- | --- | --- |
| volunteers_calm | save | calm (or a01 unknown) | the six Hollins volunteers (as before); the LYON WATCH (4 Musketeers named "Lyon Watch", Tomasz's line at 0:32) when a01 was played and calm; 300 powder | the six volunteers, who offer to guard the priest; the Lyon Watch; agitators turn 1 a time; 300 powder |
| volunteers_sullen | save | sullen or risen | the volunteers; the Lyon men at the bridges (as before; risen: more, and at the Bastille); 200 POWDER and Fairleigh's line on the stopped convoys | the volunteers; one more agitator a square, two Lyon men at the Place Royale (risen: two more at the Place Maubert and two at the barricade); agitators turn 2 a time; 200 powder |
| alone_calm | leave | calm (or unknown) | no volunteers, Fairleigh's line: "Nobody came over from Virginia this time. The Hollins farm burned the night we marched on."; the Lyon Watch when a01 calm | the same line; the Lyon Watch; turn 1 a time |
| alone_sullen | leave | sullen or risen | no volunteers, the line; Lyon men; 200 powder | no volunteers; the sullen agitators; turn 2 a time; 200 powder |

The `version_data` gives the sullen versions the army's 200 powder (Campaign.version_data merges the team's keys);
everything else is `if` lines and units (by `version`, or by `past` where a01's exact value matters: the Lyon Watch only
when a01 was played and calm, the risen Lyon men).

## The flags read and set

Missing flags read as in a06: `families` not saved, `lyon` calm (no Lyon men; no Lyon Watch either, a01 not played).

| flag | read / set | a06b |
| --- | --- | --- |
| p01 `families` | read | the version (volunteers / alone) |
| a01 `lyon` | read | the version (calm / sullen); risen adds Lyon men; calm (played) sends the Lyon Watch |
| a01 `presses` | read by the story tree | `seized` opens this branch (the wiring below) |
| `varenne` | SET | spared / executed (THE CHOICE), escaped on the loss (a loss keeps no flags) |
| `paris` | SET | stood (every Crown win) |
| `crowds` | SET (new) | all / most / some (and `crowds_n`): how many people stayed with the Crown. Nothing reads it yet; proposed for a07's versions (the Paris crowd at Rome) and the Cardinal's hub talk |
| `version` | SET | the version played (kept as any flag) |

All of them are read later under a06's id: `Campaign.flag("a06_barricades", "varenne")` (tested).

## The wiring the merge must do

1. `tools/campaign/make_a01_mission.py` (and `campaign/missions/a01_presses.json`): a01's crown "next" becomes the list
   `[{"if": {"flag": {"presses": "seized"}}, "id": "a06b_pulpits"}, {"id": "a06_barricades"}]` (the engine's form, as
   tools/test_story_tree.gd tests it). A01b (a01b_marseille) gets the same list in its "next".
2. `campaign/campaign.json`: the Crown storyline ("prologue") lists `a06b_pulpits` beside `a06_barricades` (after a01 /
   a01b). The hub talks keyed `"after": "a06_barricades"` and `a06_barricades.varenne` already cover this branch through
   branch_of (no change needed).
3. a07_council / a07b_porta_pia: their `needs` name `a06_barricades`, which a06b satisfies through branch_of (nothing to do).
4. The war map (`campaign/warmap.json`): optional, a pin for a06b_pulpits at Paris, or the a06 pin standing for both
   (its rules read `a06_barricades.varenne`, which this branch sets). Not done here.
5. THE ROSTER LADDER: `roster_ladder.BRANCH` already maps a06b to a06's rung (C3); other branches can join the same map.
6. `tools/test_campaign_a01.gd` (if it checks a01's "next"), and the storyline checks in test_campaign_a06 /
   test_campaign_a06b once a06b is listed (a06b's test does not check the storyline).

## Balance (tools/sim_campaign_a06b.gd, the pilot)

The pilot (WATCH, and the sim's bot): a06's play for the barricade (guns 7-8 tiles off, mortar on the men, canister on
the rush) and the hall (round to the west gate, the guns open the ring, everyone after Varenne when he runs); between
them one square at a time: the muskets to the bridge men or the square's agitators, the riders after whatever is near,
the guns behind the line, Tomasz onto the square once nobody of the Assembly is on it and a third of the line is
there. "late=" holds the bot still that long after Part 2 begins (a slower player). Quiet = the longest stretch with
no line said and no trigger fired (NO WAITING).

| run | result | turned (`crowds`) | time | quiet |
| --- | --- | --- | --- | --- |
| NORMAL, volunteers, Lyon calm | WON (spared) | 0 (all) | 4:41 | 31 s |
| NORMAL, alone, Lyon sullen, EXECUTED | WON (executed) | 0 (all) | 4:45 | 43 s |
| EASY, volunteers, calm | WON | 0 | 4:52 | 49 s |
| HARD, volunteers, Lyon risen | WON | 0 | 4:46 | 50 s |
| NORMAL, calm, the bot 60 s late in Part 2 | WON | 2 (all) | 5:37 | 42 s |
| NORMAL, sullen, the bot 60 s late | WON | 2 (all) | 5:40 | 45 s |
| NORMAL, sullen, the bot 120 s late | WON | 6 (most: no walkout) | 6:59 | 50 s |
| passive (nothing done), NORMAL | LOST: the King's patience (10:00) | - | 10:01 | 181 s (the player's own wait) |
| WATCH (tools/test_campaign_watch.gd full) | WON | - | 4:47 | - |

Earlier tunings: with every square turning from the start (15 s, then 30 s), a careful player lost the city before the
second square, and the 120 s late bot lost at Lyon sullen (12 turned by 3:36 of Part 2); the staggered 1:00 / 2:30 /
4:00 every 45 s gives the numbers above. The EASY, HARD and executed runs were made with the 0:45 / 2:00 / 3:15 every
30 s turning (the bot turned nobody, so the result stands). Speed: on this shared machine the sim ran at about real
time; alone it runs several times faster.

Reading: the bot knows the map and wins in about 5 minutes; a person who reads the lines and walks the priest square
to square probably needs 12-20 and loses a few people (on a sullen Lyon, enough to miss the walkout). A player who
stands still loses to the King's patience; one who leaves the squares alone in Part 2 loses the city.

## Stills: the prompts for the owner (ChatGPT, one request each, at most 3 reference images; each prompt stands alone)

House style as a06 (an oil painting in the manner of an 18th-century history painting, visible brushwork, 3:2 landscape
cut to 1280 x 853, no text). The Crown's men in PURPLE coats; the Free Assembly's in GREEN AND BLACK with green cockades.
References: campaign/stills/p01_05.jpg (the style), campaign/hub/rome_tomasz.png (Tomasz is that face fifty years
younger: clean-shaven, dark hair), campaign/stills/a06_01.jpg (Paris's streets). Save as `art/campaign/stills/a06b_0N.png`
and cut into `campaign/stills/a06b_0N.jpg`.

- a06b_01 THE CATECHISMS. "Oil painting, 18th-century history painting style. Morning in a narrow, poor street of tall
  grey Paris houses with washing on lines. A handcart stacked with small bound books stands in the middle; a young
  Catholic priest in a black cassock, clean-shaven with dark hair, stands on it handing the books down to poor men, women
  and children in plain worn clothes who reach up for them. Two soldiers in purple coats with muskets watch from the edge
  of the street. Soft light from above. 3:2 landscape, no text, no legible writing on the books." (References: p01_05,
  rome_tomasz.png.)
- a06b_02 THE PULPIT. "Oil painting, 18th-century history painting style. A square of red-brick and stone houses with
  arcades (the Place Royale in Paris), full of poor townspeople. In the middle a young priest in a black cassock stands
  on an upturned cart, one arm raised, speaking; the people nearest listen, some holding small books, a mother with a
  child. At the edges of the square a thin ring of soldiers in purple coats keeps watch outward; beyond them, in a side
  street, men in green and black with green cockades shout and wave pamphlets. Afternoon light. 3:2 landscape, no text."
  (References: p01_05, rome_tomasz.png, a06_01.)
- a06b_03 THE WALKOUT. "Oil painting, 18th-century history painting style. Before a Renaissance town hall in Paris, behind
  a wooden palisade with its gate open, three men in green and black coats lay their muskets down on the cobbles and walk
  out with bowed heads; one has a small book showing from his coat pocket. Behind them other men in green and black hold
  their muskets and watch. Soldiers in purple coats wait outside the gate, muskets lowered. Dusk light. 3:2 landscape, no
  text." (References: p01_05, a06_04.)

## The voice lines (for the owner's Chatterbox recordings)

Recorded lines go in `campaign/voice/a06b/<line id>.ogg`. Voices as a06 (the King; Fairleigh, Ruggieri, Varenne and
Will Hollins designed; Tomasz a01's young Tomasz). Lines word for word a06's are listed in docs/campaign_a06_build.md;
the new ones (the line ids are in the mission file):

| file (campaign/voice/a06b/) | voice | line |
| --- | --- | --- |
| k_open1.ogg | The King | Paris rose in the summer of 2769. But the Church's little books had got there first. |
| k_open2.ogg | The King | We printed the catechism on the Assembly's own type, in Lyon. Fairleigh will tell you what that did. |
| f_open1.ogg | Field Marshal Fairleigh | They had one barricade across the faubourg. One. The rest of the street had gone home to read. |
| f_open_books.ogg | Field Marshal Fairleigh | In the poor quarters the people had the catechism in their pockets. The Assembly's men went from square to square to take them back. |
| f_open2.ogg | Field Marshal Fairleigh | Ruggieri had his guns and a new mortar. This time I needed the priest more than the guns. |
| k_open_a.ogg | The King | The Assembly saw its city slipping. Here is how it meant to hold on. |
| f_1.ogg | Field Marshal Fairleigh | One barricade between us and the Bastille. Break it with the guns, then we go to the squares. |
| r_1.ogg | Colonel Ruggieri | The mortar throws over the barricade, Marshal. Set it up five to eleven tiles off, out of their muskets' reach. |
| t_1.ogg | Father Tomasz | Keep the guns off the squares, Marshal. The people there have done nothing. |
| v_saved.ogg | Will Hollins | Father, the Hollins boys will keep by you. All six of us. Wherever you go. |
| t_saved.ogg | Father Tomasz | Then stay close, Will. And don't fire on anyone with a book in his hand. |
| f_bar.ogg | Field Marshal Fairleigh | The barricade is ours. The Bastille is open. |
| f_2.ogg | Field Marshal Fairleigh | Now the squares. The Place Royale, the parvis, the Place Maubert. The Assembly's agitators are working the crowds. |
| t_2.ogg | Father Tomasz | Clear the agitators off a square and I will speak to the people there. Give me half a minute on each. |
| f_2b.ogg | Field Marshal Fairleigh | While an agitator stands on a square and the Father is not there, they turn people. Twelve turned and we have lost the city. |
| n_lyon.ogg | Paris | Lyon men are among the agitators: weavers who walked from the Croix-Rousse. |
| t_lyon.ogg | Father Tomasz | I know some of those faces. They had the catechism too, once. |
| n_turn.ogg | Paris | On a square with no priest, the agitators shout louder. People drop their books and pick up stones. |
| t_turn.ogg | Father Tomasz | They are turning them! Get me to that square, Marshal! |
| n_band.ogg | Paris | A band of the Assembly's men comes from the Grève to the squares. |
| f_half.ogg | Field Marshal Fairleigh | Six people turned already. We cannot lose many more. |
| t_won_royale.ogg | Father Tomasz | The Place Royale listened. They are going home. |
| t_won_parvis.ogg | Father Tomasz | The parvis is quiet. They are opening the cathedral doors. |
| t_won_maubert.ogg | Father Tomasz | The Place Maubert is with us. Some of them are crying. |
| f_won_sq.ogg | Field Marshal Fairleigh | One more square won without a shot at the people. Good. |
| f_pulpits.ogg | Field Marshal Fairleigh | All three squares. The city is with us. Now Varenne. |
| n_walkout.ogg | Paris | Three of the hall's men lay their muskets on the cobbles and walk out through the gate. |
| t_walkout.ogg | Father Tomasz | One of them had a catechism in his coat. Let them go home, Marshal. |
| t_no_walkout.ogg | Father Tomasz | Too many were turned in the squares. The hall's men will fight to the end. |
| n_lost.ogg | Paris | The squares belong to the Assembly now. The crowds build barricades again, and the army cannot shoot them all. |
| a_1.ogg | The Free Assembly | Hold the barricade. Turn the people in the squares before the priest gets there. Twelve turned wins Paris, or the Field Marshal or the priest down, or Varenne out by the river. |
| a_tip.ogg | The Free Assembly | Your agitators turn people while they stand on a square with no priest. Kill the priest's guard first. |
| f_end1.ogg | Field Marshal Fairleigh | Paris was quiet by the feast of the Assumption. Fewer windows were broken than I had feared. |
| f_end_all.ogg | Field Marshal Fairleigh | The squares stayed with us. Nobody fired on a crowd that summer. |
| f_end_some.ogg | Field Marshal Fairleigh | Some of the people in the squares went with the Assembly. We buried a few of them. |
| t_end_pulpits.ogg | Father Tomasz | I said Mass on the parvis the next Sunday. The square was full, and many had the little book. |
| k_end_books.ogg | The King | The Assembly printed pamphlets. We printed the catechism. In the end the people chose which to keep. |
| k_end_a1.ogg | The King | That is not how it went. The squares did not turn. |
| k_end_a2.ogg | The King | But if they had, the little books would have burned with the rest. |
| f_open_left.ogg | Field Marshal Fairleigh | Nobody came over from Virginia this time. The Hollins farm burned the night we marched on. |
| f_open_sullen.ogg | Field Marshal Fairleigh | The powder convoys from Lyon were stopped twice on the road. We came with less than I wanted. |
| t_watch.ogg | Father Tomasz | Captain Delorme sent four men of the Lyon Watch. They asked to come. |

## What is placeholder

Every line, objective and briefing; the stills (simple drawings); the Parisians are labourers in the citizen art, the
square agitators Musketeers in the rebel militia art (as a06's militia); the voice folder a06b is empty.

## Claude's choices for the owner

1. ONE BARRICADE (a06's second, in the same street): the tree's "fewer barricades". It keeps THE ROSTER LADDER's C3
   lesson (the Mortar over a palisade, canister on the rush) in a few minutes, so the mission's weight is the squares.
2. THE PULPITS ARE A STAY (30 s) after the square is clear, not a fight with the crowd: the people are never shot at (they
   are spared, and the turned only stop being spared once they are a mob).
3. THE TURNING IS STAGGERED (1:00 / 2:30 / 4:00) and every 45 s: with all three squares turning at once from the start a
   careful player lost the city before reaching the second square. A player who goes square by square turns few people;
   one who waits loses some at each.
4. TWELVE TURNED LOSES (of 24 people). A new defeat for this branch: the Assembly's hold on Paris is the crowd, not walls.
5. THE WALKOUT (3 of the hall's 11 men leave with 4 or fewer turned): the catechism's reward in Part 3, and the
   "bigger crowds to win back" paying off.
6. THE HOLLINS BOYS OFFER TO GUARD THE PRIEST (their line at 0:20), but the mission gives them no order: the engine never
   orders a player's own units (MissionRun._order skips player teams). The six extra Musketeers are the version's difference.
7. THE LYON WATCH (4 Musketeers) when a01 was played and left Lyon calm, in BOTH missions: the calm versions' ally (the
   tree's "a quarter that helps the Watch" mirrored for Paris). Not when a01 is unknown (a missing flag is not a calm city).
8. SULLEN = LESS POWDER (200 of 300) in both missions, through version_data: the one start difference the engine's team
   merge gives for free; the rest is units and lines.
9. NOTRE-DAME IS NEVER OPEN TO HARM here (no torches): the parvis is a pulpit, not a fire. a06's torch waves stay a06's.
10. THE CHOICE is copied word for word from a06 (id, title, options, wording, default, time), so every later mission reads
    `a06_barricades.varenne` the same whichever branch was played.
11. NEW FLAG `crowds` (all / most / some): set, read by nothing yet; offered for a07's versions.
12. THE PILOT EXTENDS a06's (its barricade and hall play unchanged), so a fix to a06's Part 1 or 3 reaches both.

## Tests run

Run one at a time on a busy two-core machine shared with other jobs (whole runs were killed for memory, so the two
mission tests now take `-- only=<parts>` and were run part by part; every part ran to its end):

- tools/test_campaign_a06b.gd: 113 checks, 0 failures (data, pt/es, branch_of, next, seats, map and picture, stills, C3,
  the shared versions; the five flag sets (the version, volunteers, Lyon Watch, Lyon men, powder, the opening's lines,
  the agitators); Part 1; Part 2 calm and sullen (the turning's clock, 1 / 2 a time, the mob, the priest stops it, a
  square won, a band, twelve turned = the loss); Part 3 spared and executed (the walkout, the choice as a06's, the
  flags, the ending's lines, the flags read under a06's id) and seven turned (no walkout, `crowds` some); the defeats;
  versus; EASY / HARD).
- tools/test_campaign_a06.gd: 166 checks, 0 failures (its own 140 unchanged, plus `_versions`: the version picked for
  five flag sets, the Lyon Watch, the powder, the opening's version lines, Tomasz's Lyon Watch line).
- tools/test_story_tree.gd: ALL PASSED. tools/test_campaign.gd: 0 failures.
- tools/test_campaign_watch.gd `-- full only=a06b_pulpits,a06_barricades`: both WATCHED to the end and WON (a06b 4:47,
  a06 5:56), nothing recorded, no script error.
- `python3 tools/campaign/make_paris_map.py`: a06's map byte for byte the same after the hook.
- Not run: test_roster_ladder (only the Python side changed: a branch maps to its slot's rung), the faction and AI
  tests (no unit or rule changed; two campaign roles added). Not played on two devices (co-op, versus).
