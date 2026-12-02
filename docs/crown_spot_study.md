# The Crown spot study (job crown-spot-study, 2026-12-02)

The owner said "Do it" (2026-12-02, on the state-of-development study) to crown-mirror-20's proposal: find why the Crown
on spot B beats the Crown on spot A in the Crown mirror, fix it so both spots get mirror decisions, and measure.

Words, as in the earlier spot studies: **spot A** is the map's first start (top left), **spot B** its mirror (the map
turned round its middle). **P1** is the first player of the match setup. **Won or led** means the other side was beaten,
or this side was 10% ahead at 20:00 on income earned plus twice its army (crown-mirror-20's rule). **Our start's frame**
means a sum or a search worked as if the side stood on spot A, then carried back through the map's mirror, so the side
on spot B decides the mirror image of the side on spot A.

## The answer in short

1. **Not the hall picks.** The Crown's hall pick (CrownSites, crown-mirror-20's suspect) gives the exact mirror on both
   spots of all six parity maps, for every hall from the 2nd to the 6th. So does the Clockwork's.
2. **Two real faults were found and fixed** (on by default, switches `fairscout:off`, `fairwall:off`): the Crown
   computer's palisade plan round each new hall broke its ties in the map's own reading order, so spot B walled a
   different ring on 29 of 30 halls (a cell off, another gate, other building slots, twice another size); and every
   computer's scout walked its loop round the enemy hall the same way on the screen from both starts, so from spot B it
   could read the enemy 12 s later and change its opening. Both now work in the start's own frame: spot B does the mirror
   of spot A. No unit, price or rule changed.
3. **Most of crown-mirror-20's spot edge was the plan dice, not the spot.** Each computer draws its plan (Balanced,
   Balloon harass...) from the match seed and its player number, whatever its spot. crown-mirror-20 replayed the same
   few seeds in every arm, each with a fixed spot, and on the seeds every arm replayed spot B drew Balloon harass (4th
   hall at 7:48, the stronger plan in the mirror) against a Balanced spot A on 8, the other way round on 2. Where both sides drew
   the same plan, spot A won or led 23 and spot B 27.
4. **Measured on today's code, 90 Crown mirrors and 32 games against the other factions, all to 20:00**: the mirror has no spot edge, with the fix off (14 to 15 on
   crown-mirror-20's own seeds) or on, and with every seed played both ways round: **spot A 26, spot B 33, p 0.43**, the
   mean score edge +0.04. Against the Brood and the Clockwork the Crown's results did not move.
5. **Left to watch**: spot A's 4th and 5th halls still come about a minute later (p 0.20 and 0.09, not in the results),
   and the Farm's crew walks round the field on spot B (the farmhouse picture is not mirrored).

## 1. What was known

crown-mirror-20 (docs/crown_mirror_20.md) played 110 Hard OPTIMAL Crown mirror games to 20:00 with the spots split evenly
between the players. The side on spot B won or led 20 games to spot A's 7 (p 0.02); with the earlier win-rate games 77 to
52 (p 0.03). Player order was not it (P1 54, P2 47). It saw the side on spot B lay its 4th hall at a median 10:00 against
13:00 on spot A, on 5 of the 6 maps, and guessed the Crown's hall pick (CrownSites) was the cause.

Read again for this study, the same 110 games say more:

| at 9:00 and 10:00, the 110 games of crown-mirror-20 | spot A | spot B |
|---|---|---|
| halls standing at 9:00 (mean) | 2.75 | 3.22 |
| games with more halls at 9:00 | 19 | 52 |
| income earned by 10:00 (mean) | 11,569 | 11,479 |
| army at 10:00 (mean value) | 1,420 | 1,469 |
| halls lost by 14:00 (mean) | 0.31 | 0.34 |

The two sides earn the same and lose the same; **spot B simply decides to expand sooner.** So the question was which of
the Crown computer's decisions differ between the two starts.

## 2. How it was traced

Two measuring tools (they change nothing in a game):

- `tools/study/crown_spot_trace.gd`: on each of the six parity maps, at 0:00 on the bare map, asks the Crown's hall pick
  (CrownSites.pick) for each side's 2nd to 6th hall, each pick counted as a hall for the next as the computer does, and
  compares spot B's picks with the mirror of spot A's. For the Crown it also asks the Crown computer's expansion WALL plan
  (AIExpandWall.plan_for) round each of those halls on both spots and compares every part of it: the inside, the radius,
  every palisade and gate piece, the slots kept for buildings in the ring. `faction:clockwork` does the hall picks of the
  Clockwork (ClockSites.pick).
- `tools/study/crown_build_trace.gd`: plays one computer alone (the other slot an idle dummy, as tools/econ_ai_alone.gd)
  or a real mirror (`mirror:1`), and prints every building it lays down, its income, its match-log lines and (with
  `units:1`) every unit's order and goal, all in spot A's frame. Run once plain and once with `spotswap` (the same side on
  spot B): on fair ground the two print the same lines, and the first line that differs is where the two starts are told
  apart.

## 3. What differed, decision by decision

Four kinds of choice were looked at on both spots of the six parity maps (Greenhold, Dune Sea, Frostfang, Ashford
Crossing, Hollowfen, Cinder Steps).

| what | where in the code | on the bare map before the fix | found |
|---|---|---|---|
| the Crown's hall picks, 2nd to 6th hall | CrownSites.pick (AICrown._safe_hall_spot) | **the same on both spots**, all 30 picks, same scores | not the cause: crown-mirror-20's guess is ruled out |
| the Clockwork's hall picks, 2nd to 6th | ClockSites.pick | the same on both spots, all 30 | fine |
| the Crown computer's wall round each new hall | AIExpandWall.plan_for | **different on 29 of 30 halls**: walls a cell off, the gate elsewhere, other building slots in the ring; twice another size of ring (Dune Sea's 3rd hall 12 v 13 tiles, Ashford Crossing's natural 16 v 13) | fixed |
| the scout's trip (every computer, every faction) | AIScout._route and its helpers | the loop round the enemy hall went north-west, north-east, south-east, south-west on the screen whatever the spot, and its points were rounded and searched in screen order: from spot B it read the enemy **12 s later** on Greenhold (1:43 v 1:31), and the opening changed (it laid its Barracks before the read) | fixed |
| the first Farm's work rows | Building.FARM_ROWS (the windmill picture) | the crew works the rows at the front of the picture first: toward the hall on spot A, on the far side of the field on spot B (the field is the mirror, the picture is not) | left (section 7) |

**Why the wall plans differed.** The plan floods the ground round a new hall, measures where an enemy walks in, and then
makes many choices that each had a tie-break in the map's own reading order (left to right, top to bottom): the gate
cell ("the leftmost of the nearest"), the gate's second cell (right, left, down, up), the spot packed for each Farm and
the Mill (the first of equally near spots in the flood's order), the slots for buildings in the ring, the order the
pieces are laid (two sorts one after the other, the second unstable). Two boxes were lopsided too: the cells round an
enemy start where its walk begins (4 cells on one side, 5 on the other) and "the enemy's home" (measured from a start's
top-left corner, which is its back corner on spot A and its front corner on spot B). On a turned map the reading order
turns the other way, so every tie fell differently on spot B. Usually a cell or two; where the Farms just fit or just
did not, a whole other ring.

**But the plans were not what decided the games.** crown-mirror-20's games, read by what each side picked to play (the
Crown's OPTIMAL plan, `python3 tools/study/crown_spot_study.py cm20`):

| spot A's plan | spot B's plan | games (seeds) | spot A won or led | spot B | even |
|---|---|---|---|---|---|
| Balanced | Balanced | 34 (10) | 12 | 18 | 4 |
| Balanced | Balloon harass | 41 (9) | 12 | 26 | 3 |
| Balloon harass | Balanced | 13 (5) | 6 | 7 | 0 |
| Balloon harass | Balloon harass | 22 (6) | 11 | 9 | 2 |

- Balanced: 4th hall laid at a median 12.3 min (122 sides; 25 = not by 20:00)
- Balloon harass: 4th hall laid at a median 7.8 min (98 sides; 25 = not by 20:00)

The plan a computer plays is drawn by its own dice (AIOptimal: seeded by the match seed and the player, the same plan
for the same player and seed whichever spot it stands on). **The Balloon harass plan lays its 4th hall at a median 7:48,
the Balanced plan at 12:18**, and in these mirrors the Balloon harass side won or led 32 games to Balanced's 19.
crown-mirror-20 used only 30 seeds and played seeds 0-19 in all five of its arms, each seed always with the same spot
split. Of its 30 seeds, spot B drew Balloon harass against a Balanced spot A on 9, the other way round on 5; of seeds 0-19,
the ones every arm played again, 8 against 2. So most of "spot B lays its 4th hall at 10:00, spot A at 13:00" and of the 20 v 7 is which plan each side drew,
counted again in every arm: in the games where both sides played the same plan, spot A won or led 23 and spot B 27.

## 4. The fix

Every choice found in section 3 now runs in the start's own frame and is carried back (Game.sym_rect / sym_pt /
sym_dir / sym_off, as start-spots-fix did for the starting base and the pathfinder): the side on spot B decides the
mirror image of the side on spot A. Spot A's own choices are as before except where a tie was decided by the order a
flood happened to meet the cells (the Farms' and Mill's spots, the building slots, the laying order): those ties now go
to the first in reading order on both spots, so a few of spot A's walls moved a cell too (Ashford Crossing's natural is
now a 13-tile ring on both spots; it was 16 on spot A). Nothing a player uses changed and no number changed. Two
measuring switches put the old way back:

| switch | what it covers |
|---|---|
| `fairscout:off` | AIScout (every faction's computer): the loop round the enemy hall (its four compass points turn with the start), the rounding of every point it walks to, the nearest open cell round a point (searched in the start's reading order), the ramp it watches, the stand-off and sentry rings |
| `fairwall:off` | AIExpandWall (the Crown computer): the box where the enemy's walk starts, "the enemy's home", the gate cell and its second cell, the economy spots packed inside the ring, the building slots, the laying order, the main's ramp zone box, a Farm's spot inside a walled hall (inside_spot); AICrownHold: the home cells' fallback start and the open cell round its loop points |

After the fix the bare-map trace gives **the same wall plan on both spots for all 30 halls** (every inside cell, piece,
gate and slot), and the hall picks stay the same. The scout's first read in the mirror traces comes at the same moment
from both spots (Greenhold 1:31 v 1:29, alone).

## 5. The measurement

Hard OPTIMAL Crown against Hard OPTIMAL Crown, every game to 20:00, on the six parity maps, crown-mirror-20's 30 seeds
(1126001 + i). Data: docs/crown_spot_study/data/; tool `tools/study/crown_spot_study.py` (`run`, `report`, `cm20`); about
eight minutes a pair of games on this two-core machine. Three sets:

- **off**: today's game with both switches off (`fairscout:off fairwall:off`): today's main, crown-mirror-20's spot split
  (P1 on spot B in 15 of the 30, the switch `spotswap`).
- **fix**: the same 30 games with the fix on.
- **fix, the other way round**: the same 30 seeds with the fix on and every game's spots swapped. With "fix" it plays
  every seed both ways, so each player's plan dice stand once on each spot and only the spot differs.

| set | games | decided by 20:00 | spot A won or led / spot B (sign p) | spot A's mean score edge (t) | P1 won or led / P2 | the 3rd hall stands, median minute, spot A / B | the 4th | the 5th |
|---|---|---|---|---|---|---|---|---|
| off (today's main) | 30 | 10 | 14 / 15 (1.00) | -0.13 (-0.5) | 18 / 11 | 9 / 9 | 10 / 9 | 13 / 14 |
| fix | 30 | 11 | 12 / 18 (0.36) | -0.05 (-0.2) | 15 / 15 | 9 / 9 | 11 / 10 | 13 / 14 |
| fix, the other way round | 30 | 16 | 14 / 15 (1.00) | +0.13 (0.4) | 20 / 9 | 9 / 9 | 11 / 9.5 | 14 / 14 |
| **fix, both ways together** | **60** | 27 | **26 / 33, 1 even (0.43)** | **+0.04 (0.2)** | 35 / 24 | | | |

("Score edge": the log of spot A's side's income earned plus twice its army over the other side's, a beaten side's
counted a quarter, crown-mirror-20's g; per seed the two games' mean, then the t over the 30 seeds.)

Game by game, fix against off on the same 30 games: P1's score edge +0.06 on average (t 0.2), better in 14, worse in 14:
the fix changes no result beyond the noise, as expected of a change that only moves tie-breaks.

What it says, in plain words:

1. **On today's code the Crown mirror has no spot edge**, with or without the fix: 14 to 15 on crown-mirror-20's own
   seeds and split, and 26 to 33 (p 0.43) with every seed played both ways. crown-mirror-20's 20 to 7 was taken on
   0.38.229 (90 versions ago) and, as section 3 shows, largely by the plans each side drew on a few reused seeds.
2. **When each spot builds its halls.** Here a small lean is left: with every seed both ways, spot A's 4th hall stands
   about a minute later than spot B's (later in 30 games, sooner in 20: p 0.20) and its 5th too (31 to 18, p 0.09); the
   3rd is even (22 to 19). It did not show in the results, and with the fix off it was about the same (4th: 16 to 12).
   Section 7 lists what may be left.
3. Player order: P1 won or led 35 games to P2's 24 with the fix (p 0.19). That is the plan dice of these 30 seeds (the
   same player draws the same plan whichever spot it stands on), not the spot.

## 6. The other factions

**The same kind of fault in the other factions' choices.** The Clockwork computer's hall picks (ClockSites.pick) are the
same on both spots of all six maps (30 of 30). The scout fix is every computer's (the Clockwork and Brood computers use the
same AIScout). The expansion wall is the Crown's alone. The Brood's own spot sums were fixed by brood-spot-study.

**The Crown's results against the other factions, the fix on and off, the same seeds** (8 games each, Hard OPTIMAL to
20:00, one map each plus two, the Crown on spot B in half; seeds 1202101 + i and 1202201 + i):

| matchup | the Crown won / led / even / led against / lost, fix off | fix on | game by game, the Crown's score edge fix - off |
|---|---|---|---|
| Crown v Brood | 1 / 0 / 1 / 2 / 4 | 1 / 1 / 0 / 2 / 4 | +0.00 (t 0.0), better 3, worse 5 |
| Crown v Clockwork | 3 / 3 / 2 / 0 / 0 | 4 / 3 / 0 / 1 / 0 | +0.18 (t 0.5), better 5, worse 2 |

No change beyond the noise in either matchup: the Crown still trails the Brood and leads the Clockwork as in the
win-rate studies.

## 7. What is left

- **The Farm's work rows** (Building.FARM_ROWS): a Farm's crew works the rows at the front of its picture first. The
  picture is not mirrored, so on spot B the starting Farm's front faces away from the hall and the first labourers walk
  round the field (in the alone traces spot B's second Farm went down 0.7 s later and its share of labourers at work at
  2:00 was 46-57% against 57-69%). It is a few seconds of walking at the start of each shift, nothing the Farm pays
  depends on. Fixing it means either a mirrored farmhouse picture or the crew filling the rows nearest its hall first (a
  change for every player): left for the owner (choice 3).
- **The halls' timing lean** (section 5, point 2): about a minute on the 4th and 5th hall, not significant. Candidates
  not looked into: the Crown computer's other searches with no start frame (AI.nearest_free calls without a team, the
  Crown siege's open cell, AICrownHold's rider loop, which starts at the other end of the same circle on spot B) and
  anything left in the game's own rules that reads "the bottom of a picture" (as the Farm rows do).
- Everything else the earlier spot studies fixed stays as it was (the starts, the pathfinder, the Brood's sums, the
  computers' anchor).

## Tests

On this branch: test_start_layout (every map, faction and player count: PASS), test_expansion_spots, test_ai_expand_wall,
test_ai_expand, test_ai_scout, test_ai_scout_defence, test_ai_scout_sentry, test_ai_scout_threat, test_scout_deny,
test_crown_hold, test_crown_gate, test_crown_farms, test_crown_build_order, test_crown_lost_hall, test_ai_optimal: all
pass. test_ai_wall_vs_rush fails its "Barracks and Powder Mill are laid by 75 s (58 s, 100 s)" check, the same with
`fairscout:off fairwall:off` (a known failure, listed in CLAUDE.md). The game boots to the menu and plays a match with no
script error. The measuring tools: `tools/study/crown_spot_trace.gd` (prints "TRACE DONE: 0 stage(s) differ" on the six
parity maps with the fix, 29 with `fairwall:off`), `tools/study/crown_build_trace.gd`, `tools/study/crown_spot_study.py`.

## Claude's choices (for the owner to confirm)

1. **Both fixes on by default** (`fairscout`, `fairwall`): they only move tie-breaks and searches into the start's own
   frame, so a player sees no difference; the second start now plays the mirror of the first. They stay as measuring
   switches (`:off`) like `fairspot` and `thinkphase`; tell me to remove the switches instead.
2. **Spot A's own ties moved too.** Where the expansion wall broke a tie by the order a flood met the cells, it now breaks
   it by reading order in the start's frame on both spots (the "first start decides exactly as before" of the earlier spot
   fixes was not possible there: the flood's order on spot A has no mirror twin). A few of spot A's palisades moved a cell;
   Ashford Crossing's natural is a 13-tile ring on both spots (it was 16 on spot A, 13 on spot B).
3. **The Farm's work rows left as they are** (section 7): a rule every player meets and a picture question; I would not
   change it for a few seconds of walking unless the owner wants the farmhouse drawn mirrored on the second start.
4. **The measure**: crown-mirror-20's seeds and split, so the two studies can be set side by side, plus every seed the
   other way round, which is what tells the spot from the plan dice. Only the fix was played both ways (the off set would
   have cost another four hours); the off set at crown-mirror-20's split already shows no edge.
5. **The other factions** were checked with 8 paired games each (the fix on and off, the same seeds), not a full win
   rate: the scout fix touches every computer, the wall fix only the Crown's.
6. **No change to the plan dice.** Each player's plan is drawn by AIOptimal from the match seed and the player; that is
   fair (it does not depend on the spot). Future spot studies should play each seed both ways, or the plans each side
   draws can look like a spot edge (as here).
