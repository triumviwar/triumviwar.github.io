# The Crown computer against harass (ai-harass-crown, 2026-11-29)

Code: `scripts/ai_harass_crown.gd` (AIHarassCrown), with small hooks in `scripts/ai_crown.gd` (`hc()`, `_defend`,
`_threat_minor`, `_army_first`, `_fled_back`, `_raided`, `_posts_threat`, `_on_errand`, `_wave_worth`, `_army`) and
`scripts/ai_optimal.gd` (`lean_now`, `_go`). Test: `tools/test_ai_harass_crown.gd`. Study: `tools/study/ai_harass_crown.py`,
data `docs/ai_harass_crown/data/<arm>/<game>/result.json` (the counters in `crown_ai` -> team -> `ahcr`).

The Crown COMPUTER only (Normal and up, never the benchmark players, not in campaign missions). No unit, price or game
rule changed. Built on the harass practice player of bench-harass (docs/bench_harass.md), merged into this branch.

## Why

The owner beat the Hard OPTIMAL Brood computer easily by raiding its workers again and again; bench-harass then showed the
**Crown** computer bleeding worst of all against a raider (about half its labourers at 8:00 against the Crown and Brood
raids). Watching our own baseline games (below) showed why, and it was not mostly the kills:

- the Crown computer only lost 5-12 labourers by 8:00 to a raid, nearly all **while running** (137 of 178 labourers died
  with the order "move": fleeing, or walking to a build site through the raid);
- any armed enemy near a worker switched off its economy rules (`_raided`, `_posts_threat`: no labourers trained for free
  Farm posts), a "rush" read held the labourers back until 6 Musketeers stood (`AI._army_first`), and the shared threat
  answer held **the whole army** at home;
- the hands that ran waited at a hall for up to a minute (`AI.FLEE_MAX`) before going back;
- against the Brood it **leaned to the Horseman rush before scouting** in every game (crown-1000-brood's `lean` = 1.0),
  then read the Brood's Raptors as a rush at 3:25-4:10 and switched to Balanced, having paid for the Breeder and riders.

## The four fixes (switches `-- ahcr<name>:on/off`, `-- ahcr:off` all off)

1. **`open` THE FLEXIBLE OPENING (ON).** No lean to a plan before the scout's read: the common opening (the ramp
   Cottage, the Gate, the second Farm, the Barracks) until the scout reports, then OPTIMAL picks as before (against a truly
   greedy Brood it still picks the Horseman rush). Only where a lean was possible (the Crown against the Brood).
   **`openx` (OFF)**: one more pick when the read turns sharply (GREEDY/NORMAL to AGGRESSIVE) after the stage's switch was
   used. It fired in 6 of 16 games against the Crown harass player and in no other game, and those games went worse.
2. **`raid` THE RAID ANSWER SIZED TO THE RAID (ON).** A raid = fast raiders (speed 85+: riders, Raptors) or at most 4 armed
   units, worth at most 45% of the army at home (the squads out counted in it) and at most 650:
   - a squad worth twice the raid (at least 2 men, riders first against riders, not the guns) goes to stand at **our work
     site nearest the raid** (no chase round the base: riders outrun Musketeers); a man 520 px from our buildings or after
     45 s comes back; the raid gone, the squad goes back to the post;
   - the rest of the army plays on (its waves, its post; `_threat_minor` true);
   - the economy keeps going: `_raided` and `_posts_threat` step aside while the squad answers the raid, and a "rush" read
     that is only raiders its army can meet twice over (seen in the last 90 s) no longer holds the labourers back;
   - the hands that ran go to a free post after 7 s (not 60), one away from where raiders were seen in the last 25 s
     (650 px), at most one such move in 30 s for a hand;
   - a Town Hall raided twice (40 s apart or more) keeps 2 Musketeers between it and its Farms (replaced up to 4).
   A force of slow soldiers (6 Musketeers, 12 Clock Soldiers) is no raid: the shared defence, its line and the muster meet
   it as before (test_crown_line, test_crown_defence).
3. **`gather` THE WAVE GOES TOGETHER (OFF).** A wave waits at the rally until 80% of its value is within 520 px (40 s at
   most), unless home is attacked. Measured: no clear effect (it rarely fired: the Crown's waves already form at the rally
   and the line marches them as one body; the Brood's pieces-one-by-one problem is the Brood job's).
4. **`hit` HIT BACK (OFF).** Raided in the last 60 s: its riders' raid forms at once (the raid block lifted); a scouted
   weakness (the enemy army it reckons at most 45% of ours, ours 700+, from 5:00) sends the wave now. Measured worse
   (income at 8:00 -332, t -2.0, against the arm before it): the lifted raid pulls riders out of the home answer, and the
   enemy army it "reckons" is often only what it last saw.

## How it was measured

Each fix added one at a time on top of the ones kept, the same seeds each time (paired):

- **hz**: the harass practice player (Crown, Clockwork, Brood; its Balanced plan) against the Crown's Hard OPTIMAL
  computer, to 15:00, the six parity maps, sides alternating; 8 games an enemy faction an arm (24), 16 (48) for the base
  and the final arm. The first 4 seeds of each are bench-harass's.
- **cc**: the Crown's Hard OPTIMAL computer against each faction's Hard OPTIMAL computer, to 20:00; 4 games an enemy
  faction (12), 8 against the Brood for the base and the final arm. In the mirror only one Crown has the fixes
  (`ahcrteam:<n>`).
- Won or led = won, or 10% ahead at the bell (income + 2 x army). The paired score: +2 won, +1 led, 0 even, -1 trailed,
  -2 lost; better/worse with a two-sided sign test, the mean difference with a paired t. Workers lost = the Crown's
  labourers killed by 8:00; income = gold earned by 8:00.

Every game ran on a frozen copy of the code of its arm (tools/study/freeze_copy.sh).

### The steps (hz, 24 games an arm; each line paired against the base)

| arm (fixes on) | won or led | workers lost by 8:00 | income 8:00 | paired score v base | paired income | what it showed |
|---|---|---|---|---|---|---|
| base (all off) | 5 | 7.4 | 6,017 | | | |
| raid, first version | 7 | 7.0 | 6,159 | 10/9, +0.17 (t 0.6) | +142 (t 0.6) | squads chased riders round the base; hands sent back into the raid |
| raid (squad at the site, hands kept away, guards capped) | 10 | 7.1 | 6,112 | 12/6, +0.29 (t 1.0) | +95 (t 0.3) | |
| + open + openx | 8 | 7.4 | 6,270 | 10/8 | +253 | v the Brood harass +1,282 income (t 3.6, 5 better / 1 worse); v the Crown harass -1,140 (t -2.0): openx |
| + open + openx + gather | 7 | 6.3 | 6,365 | 13/7, +0.29 (t 1.0) | +348 | against open: 8/6, +95 (t 0.6): nothing clear |
| + open + openx + hit | 4 | 7.5 | 5,938 | 9/9 | -79 | against open: 6/10, -332 (t -2.0): worse |

The raid's first version also ran the cc set (12 games): 4/4, +0.42 (t 0.7), halls lost 1.0 against 1.9.

### What is kept (open + raid) against the base: the main result

| set | games | won or led (base / kept) | W-led-even-trailed-L (base / kept) | paired score | income 8:00 | workers lost by 8:00 | workers at 8:00 | halls lost |
|---|---|---|---|---|---|---|---|---|
| v the harass player | 48 | 10 / 13 | 3-7-10-21-7 / 2-11-9-22-4 | 17 better / 13 worse (p 0.58), +0.15 (t 0.7) | 6,112 -> 6,595, **+483 (t 3.6)** | 7.1 -> 5.9, -1.2 (t -1.8) | 29.8 -> 33.2 | 0.79 -> 0.67 |
| v the Hard OPTIMAL computers | 16 | 6 / 5 | 4-2-1-2-7 / 3-2-2-2-7 | 3 better / 5 worse (p 0.73), -0.12 (t -0.3) | 7,505 -> 7,458, -48 (t -0.3) | 3.9 -> 5.0 | 40.4 -> 39.2 | 2.50 -> 2.88 |

By the enemy (won or led of games; workers lost by 8:00; income at 8:00):

| | harass Crown | harass Clockwork | harass Brood | computer Crown | computer Clockwork | computer Brood |
|---|---|---|---|---|---|---|
| base | 2/16; 11.9; 5,106 | 6/16; 3.1; 8,455 | 2/16; 6.2; 4,774 | 1/4; 9.8; 7,980 | 3/4; 2.5; 9,025 | 2/8; 1.8; 6,508 |
| kept | 5/16; 9.4; 5,771 | 4/16; 2.8; 8,526 | 4/16; 5.4; 5,486 | 2/4; 12.8; 7,885 | 2/4; 2.8; 8,740 | 1/8; 2.2; 6,602 |

Paired against the base: v the Crown harass income +665 (t 2.4), workers lost -2.5 (t -2.2), 7 better / 2 worse; v the
Brood harass +712 (t 3.2), 7 better / 4 worse; v the Clockwork harass +71 (t 0.4), 3 better / 7 worse (its Clock Soldiers
are slow and seldom raid as "fast raiders": the fixes rarely fire there; the 3/7 is within the noise, p 0.34).

In plain words:

- **The economy under harass is clearly better**: about +480 gold earned by 8:00 (+8%), 3-4 more labourers alive at 8:00,
  a labourer or two fewer killed. That is the thing the fixes were for, and it holds against the Crown's riders and the
  Brood's Raptors, the two raids that hurt it.
- **Results at the bell moved little**: 13 won or led of 48 against 10; the harass player still wins or leads most games
  (it plays a Hard computer's build with an even bigger army bar, and the Crown computer's later game is unchanged).
- **Against the computers nothing measurable changed** (16 games: -0.12, t -0.3; income -48). The computers do not raid
  like this, so the raid answer seldom fires there; the lean is gone against the Brood computer (see choice 2).

## Tests

Before (the base) and after, on frozen copies, a selection of the AI and Crown tests: ai_worker_safety, ai_army_response,
ai_harass, ai_optimal, ai_rush, ai_scout_threat, ai_round6, crown_hold, crown_owner_eco, crown_build_order, crown_farms,
crown_finish, crown_lost_hall pass both times; crown_line, crown_mirror, bench_harass pass both times (they print their
own summaries). ai_wall_vs_rush fails both times (known, CLAUDE.md). Fixed on the way: crown_line's defence line (a slow
force was taken for a raid: the raid is now fast raiders or a few units) and ai_optimal's common-opening case (without the
blind lean the common opening plays the Crown coach's FARM FIRST from the start; the test now expects that when both are
on). crown_defence's [muster] check failed once under load and passed in five runs after (flaky). New:
`tools/test_ai_harass_crown.gd` (two Horsemen at a Farm: a squad of 4 worth twice them goes, not the whole army, out of
the waves' army, the economy's raid rules step aside, the squad let go when they are gone, 6 Musketeers are no raid).

## Claude's choices (for the owner to check)

1. **Kept: `open` and `raid`. Off: `openx`, `gather`, `hit`** (measured, not helping). Each stays a switch.
2. **The blind lean against the Brood is gone** (`open`). crown-1000-brood had kept it (`lean`, with `siege`: survived
   to 20:00 20 of 30 against 9 of 20). Here, against the Brood computer, 8 paired games: 1 better, 3 worse (t -0.8, within
   the noise), income the same; against the Brood harass player the gain was the clearest of the job (+712, t 3.2). I
   kept it on because the rule "no expensive plan before a read" is the owner's lesson 1 and the harm against the computer
   is not measured; `-- ahcropen:off` brings the lean back if a bigger Crown v Brood study says otherwise.
3. **The raid limit: fast units or 4 armed units at most, under 45% of the home army and 650.** Bigger, or slow, forces
   keep the shared answer (the musket line, the muster, the ramp's hold).
4. **The squad stands at the raided work site instead of chasing.** A first version sent it to the raiders: Musketeers
   walked after riders that had already left, and the raid came back behind them.
5. **The hands go back after 7 s, to a post away from where raiders were in the last 25 s.** The first version sent them
   straight back into the same raid (19 labourers lost in one game).
6. **The hall guard: 2 Musketeers after the second raid, at most 4 given to a hall in a game.**
7. The extra pick (`openx`) only fired against the Crown harass player, turning the common opening's pick to Balanced a
   second time; worse there (income -1,140, t -2.0 in 8 games). Off.

## Not done / next

- The "hit back" idea needs a better reckoning of the enemy army than "the last seen" before it is worth trying again.
- The later game against the harass player (after 8:00) is unchanged: it still trails at the bell in most games.
- A Crown v Brood study of the lean on more seeds (choice 2).
