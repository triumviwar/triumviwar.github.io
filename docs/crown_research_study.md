# Spreading the Crown's research: a study

Job crown-research-study, branch crown-research-study. The owner, 2 December 2026: "Spreading the Crown's research over
its other buildings: do a study on this compared to the other factions as well." The backlog line: the owner was thinking
about spreading the Armoury's researches over other buildings (the Cavalry Charge at the Horse Breeder, Prepared Charges
at the Powder Mill); the Cavalry Charge already moved to the Horse Breeder in 0.38.31.

This is a STUDY. The game does not change: the layouts are behind a match switch that is off unless a tool starts a game
with it. The owner decides.

Short answer, for those who read only this line: spreading by trade (bayonet and pouch at the Barracks, Prepared Charges at the Powder Mill, the Gunner's Quadrant at the Foundry, Armour and the locks stay at the Armoury) is the layout that fits the game, and in 42 paired computer games it changed nothing measurable in the results while it brought four upgrades 3 to 5 minutes sooner. Taking ALL research off the Armoury made the Crown clearly worse against the Brood (it ran out of powder). Recommended: BY TRADE if the owner wants the spread; nothing is changed until he says so.

## 1. How research works today, for every faction

Research works like training: it is paid up front, joins the production queue of the place that makes it, and takes
its turn there. So research and production share one queue. A place makes one thing at a time; two places of the same
kind can research two different things at once. If the place is destroyed, research in its queue is paid back and its
progress is lost; research already done stays.

The times below are from the computers' own games already on disk: Hard OPTIMAL against Hard OPTIMAL, to 20:00, on
version 0.38.221 and 0.38.222 (the win-rate study of 26 November and the Rootmaw 1.1 study): 150 Crown player-games,
150 Clockwork, 240 Brood. "Done by 20:00" counts the games where it was finished before the bell or the defeat. The
time is the median of the games where it was done. (Tool: `python3 tools/study/crown_research_study.py mine`.)

### The Crown: 9 researches, 2 places

| Research | Where | Gold + powder | Seconds | Also needs | Done by 20:00 | Median time |
|---|---|---|---|---|---|---|
| Cavalry Charge | Horse Breeder | 60 | 25 | | 100% | 7:52 |
| Matchlock | Armoury | 50 + 10 | 30 | | 79% | 9:30 |
| Socket Bayonet | Armoury | 40 | 20 | | 79% | 9:55 |
| Armour | Armoury | 125 + 50 | 45 | a Foundry | 75% | 10:15 |
| Flintlock | Armoury | 75 + 25 | 40 | Matchlock, a Foundry | 73% | 11:20 |
| Shot Pouch | Armoury | 60 + 20 | 25 | | 65% | 11:22 |
| Prepared Charges | Armoury | 100 + 40 | 40 | a Foundry | 47% | 12:22 |
| Caplock | Armoury | 100 + 40 | 50 | Flintlock | 52% | 13:12 |
| Gunner's Quadrant | Armoury | 125 + 30 | 45 | Prepared Charges | 32% | 13:45 |

All nine together: 735 gold and 215 powder, 320 seconds of research. Eight of the nine, 275 seconds, wait in one
Armoury's queue unless a second Armoury is built (the computer never builds a second one). The Armoury also trains the band's three
musicians, from the same queue.

The Crown computer by matchup (median time, and in how many of its games):

| Research | v the Brood (60) | v the Clockwork (30) | Mirror (60) |
|---|---|---|---|
| Cavalry Charge | 7:17 (100%) | 8:25 (100%) | 8:17 (100%) |
| Armour | 15:37 (50%) | 9:20 (100%) | 9:20 (88%) |
| Matchlock | 15:50 (52%) | 9:30 (100%) | 8:35 (97%) |
| Socket Bayonet | 17:02 (50%) | 10:05 (100%) | 8:30 (98%) |
| Flintlock | 17:20 (47%) | 11:05 (100%) | 10:35 (87%) |
| Shot Pouch | 17:55 (27%) | 12:02 (100%) | 10:15 (87%) |
| Caplock | 18:47 (27%) | 13:05 (97%) | 12:10 (55%) |
| Prepared Charges | 19:00 (15%) | 12:00 (90%) | 12:15 (57%) |
| Gunner's Quadrant | 19:05 (5%) | 13:45 (90%) | 13:10 (30%) |
| Research done by 12:00, on average | 1.0 | 5.9 | 5.6 |
| Research done by 20:00, on average | 3.7 | 8.8 | 7.0 |

The big gap is against the Brood. There the Crown computer puts its musket line before more buildings (the army floor
against the Brood, crown-brood-army), so its Armoury goes up late: in the 30 games of 26 November it put up its first
Armoury in 19, at a median of 13:32 (against the Clockwork 7:18 in all 30, in the mirror 6:29). In half its games
against the Brood it fights the whole game with no Armoury research at all.

### The Clockwork: 4 researches, 2 places

| Research | Where | Cogs + Tension | Seconds | Also needs | Done by 20:00 | Median time |
|---|---|---|---|---|---|---|
| Shield Wall | Escapement | 100 + 50 | 45 | the Escapement working (a Mainspring in its gear network) | 89% | 8:15 |
| Long Chain | Escapement | 100 + 50 | 40 | the same | 55% | 9:35 |
| High Leap | Escapement | 150 + 100 | 60 | the same | 38% | 10:00 |
| Ticking Owl | Clock Aviary | 150 + 150 | 60 | the same for the Aviary | 32% | 12:37 |

All four: 500 cogs and 350 Tension, 205 seconds. The Escapement is the Clockwork's tech building: it trains nothing,
so its research blocks nothing, but it is needed anyway (it unlocks the Springer, the Heavy Works and the Clock Aviary)
and it works only while its gear network has a Mainspring. The Aviary's research shares the queue of its Swifts.
The Clockwork computer finishes 1.5 to 2 researches by 12:00 and 1.6 to 2.5 by 20:00.

### The Brood: 12 researches, 4 creatures

| Research | Who makes it | Food + spoils | Seconds | Needs the Mother at | Done by 20:00 | Median time |
|---|---|---|---|---|---|---|
| Bigger Clutch (Raptors) | Tyrant Sire | 100 + 15 | 40 | stage 1 | 97% | 7:05 |
| Pack Hunt | Tyrant Sire | 75 + 15 | 35 | stage 1 | 94% | 7:00 |
| Battering Horns | Tyrant Sire | 125 + 40 | 50 | stage 3 | 28% | 12:00 |
| Bigger Clutch (Spitters) | Venom Sire | 100 + 15 | 40 | stage 1 | 45% | 12:05 |
| Slither | Venom Sire | 75 + 15 | 35 | stage 1 | 28% | 12:35 |
| Long Spit | Venom Sire | 100 + 25 | 45 | stage 1 | 12% | 15:25 |
| Fog Bank | Venom Sire | 50 + 10 | 20 | stage 3 | 27% | 13:30 |
| Miasma Cloud | Venom Sire | 60 + 15 | 25 | stage 3 | 16% | 14:50 |
| Bigger Clutch (Hatchlings) | Storm Sire | 100 + 15 | 40 | stage 2 | 5% | 17:20 |
| Updraft | Storm Sire | 75 + 15 | 35 | stage 2 | 10% | 13:40 |
| Quick Roots | Brood Mother | 100 + 30 | 45 | stage 2 | 48% | 11:30 |
| Swamp Mending | Brood Mother | 100 + 30 | 45 | stage 2 | 22% | 14:30 |

The Brood has no buildings: a ROOTED Sire researches his own line's upgrades, the Brood Mother the ones for every
creature. One at a time each. A Sire researching fathers no eggs of his line, so research costs the Brood production
time, as research at a Barracks would cost the Crown. The Mother keeps laying while she researches. The Brood computer
finishes 2.2 to 3 researches by 12:00 and 3.5 to 4.8 by 20:00.

## 2. The three factions side by side

| | Crown today | Clockwork | Brood |
|---|---|---|---|
| Researches | 9 | 4 | 12 |
| Places that research | 2 kinds (Armoury 8, Horse Breeder 1) | 2 kinds (Escapement 3, Aviary 1) | 4 creatures (3, 5, 2 and 2) |
| What you must build first to reach all of it | Cottage, Barracks, Armoury, Foundry, Horse Breeder | Light Works, Escapement, a Mainspring, Clock Aviary | the Mother to stage 3, and the three Sires (the Storm Sire at stage 2) |
| Extra price only for research | the Armoury, 150 gold (it also trains the band) | none: the Escapement is needed for the army anyway (the Aviary too, for flyers) | none: the Sires are the army's fathers |
| How many at once | one per place: the Armoury and the Breeder, so 2 (more with a second Armoury) | 2 (Escapement and Aviary) | 4 (one per creature) |
| Does research stop production? | the Armoury's band only; the Breeder's horses | the Aviary's Swifts only | yes: a Sire's eggs of his line |
| What a raid on the research place costs | Armoury (1,000 health): the research in hand, until a new one is built (150 gold, 40 s). The army goes on | Escapement (1,000 health): the research, AND the Springers, Heavy Works and Aviary stop | a Sire (650 to 1,000 health): his research AND every egg of his line; a new Sire costs 150-200 food |
| How early the first key upgrade lands (computer) | Cavalry Charge 7:52; the first Armoury one 9:30 (v the Brood 15:37) | Shield Wall 8:15 | Bigger Clutch / Pack Hunt about 7:00 |
| Does the research place tell a scout something? | an Armoury says "upgrades"; little more | an Escapement says "tech"; an Aviary says "flyers" | which Sires are rooted says which line |

What this says, in plain words:

- The Crown is the only faction that pays for a building whose main job is research. The Clockwork's and the Brood's
  research sits on things they build anyway for their army.
- The Crown's research is the most bunched: eight of nine in one queue. The Brood's is the most spread.
- A raid on the Crown's research place is the cheapest of the three to suffer: only research is lost. That is fair and
  also a little dull: nothing a scout sees in the Armoury tells him much.
- The cost the others pay for spreading is production time (the Brood's Sires). If the Crown spreads research onto its
  Barracks or Foundry, it pays the same cost: a soldier or a gun waits while the research runs.

## 3. Three layouts for the Crown

The prices and times stay as they are; only the place changes. The Horse Breeder keeps the Cavalry Charge in all three.
Town Hall and Church: left out on purpose. The Town Hall trains the workers (research there would stall the economy and
it is the building every raid goes for), and the Church has nothing in the list that fits its role (a Missionary);
neither has research that belongs to it.

### Layout 1: LIGHT TOUCH (`crownres:mill`)

| Building | Research |
|---|---|
| Powder Mill | Prepared Charges |
| Armoury | Armour, the three locks, Socket Bayonet, Shot Pouch, Gunner's Quadrant |
| Horse Breeder | Cavalry Charge |

Good: the smallest change; the owner's own example; the Mill gets a second purpose (it trains nothing, so the research
blocks nothing). Bad: it changes almost nothing; the Quadrant still sits at the Armoury behind Charges made elsewhere.

### Layout 2: BY TRADE (`crownres:trade`)

| Building | Research |
|---|---|
| Barracks | Socket Bayonet, Shot Pouch (the infantry's kit) |
| Powder Mill | Prepared Charges (powder in bags) |
| Foundry | Gunner's Quadrant (the guns' drill) |
| Armoury | Armour, Matchlock, Flintlock, Caplock (the armourer's and gunsmith's work) |
| Horse Breeder | Cavalry Charge |

Good: each research sits where the fiction puts it (the Brood's way: research on what it improves); four queues at
once; the two cheap infantry upgrades come with the first Barracks; the gunners' drills come with the guns; the
Armoury keeps a clear identity (armour and muskets), so a scout who sees one knows what it means. Bad: a research at the
Barracks or Foundry holds up a soldier or a gun for 20 to 45 seconds (the Brood's cost); a raid on the Mill now also
costs a drill; more buttons on the Barracks card.

### Layout 3: NO ARMOURY RESEARCH (`crownres:spread`)

| Building | Research |
|---|---|
| Barracks | Socket Bayonet, Shot Pouch, Matchlock, Flintlock, Caplock |
| Foundry | Armour, Gunner's Quadrant |
| Powder Mill | Prepared Charges |
| Horse Breeder | Cavalry Charge |
| Armoury | none (the band and the refits only) |

Good: no building only for research, like the other two factions; every upgrade is reachable with what the army
already needs. Bad: the Barracks carries five researches (165 seconds of its queue), the Foundry holds up its guns for
Armour; the Armoury is left with only the band, which makes it a weak building; the Crown loses its "tech building"
choice (whether and when to build the Armoury), which today is a real decision.

## 4. The games

Hard OPTIMAL against Hard OPTIMAL to 20:00, on version 0.38.311, on the six parity maps. Each game was played once
with today's layout and once with the new one, with the same seed, map and start spot (game i: seed 1127001 + i, the
spot split fixed half and half, as in the Rootmaw 1.1 study), so each pair differs only by the layout. 18 pairs against
the Brood (three layouts), 18 against the Clockwork, 6 in the mirror: 100 games. The computer's research rules were not
touched: it buys each research where the layout puts it, by the same rules as today (so the numbers show the layout
with today's computer, not a computer coached for it).

How to read the tables: "won or led" = won, or 10% ahead at the bell (income earned + 2 x army). "mean g" is the
Crown's score against the other's on a log scale: 0 is even, plus is the Crown ahead. "Paired" is the difference
between the two layouts on the same games, with its t (under about 2 is within the noise).

### Crown v Brood (18 paired games)

| layout | Crown won | Crown led | even | other led | other won | Crown won or led | other won or led | mean g |
|---|---|---|---|---|---|---|---|---|
| today (Armoury) | 0 | 2 | 0 | 5 | 11 | 2 | 16 | -1.53 |
| BY TRADE | 0 | 1 | 1 | 5 | 11 | 1 | 16 | -1.54 |
| NO ARMOURY RESEARCH | 0 | 0 | 0 | 2 | 16 | 0 | 18 | -2.14 |

Paired: BY TRADE minus today, mean g -0.01 (t -0.0), better for the Crown in 8, worse in 8.

Paired: NO ARMOURY RESEARCH minus today, mean g -0.60 (t -2.7), better for the Crown in 4, worse in 9.

Income earned and army, Crown / other:

| layout | income 8:00 | 12:00 | 16:00 | army 8:00 | 12:00 | 16:00 |
|---|---|---|---|---|---|---|
| today (Armoury) | 6,713 / 6,561 | 12,964 / 15,990 | 18,405 / 24,653 | 1,255 / 931 | 1,593 / 2,707 | 989 / 3,169 |
| BY TRADE | 6,608 / 6,457 | 12,781 / 15,196 | 17,503 / 22,780 | 1,187 / 1,021 | 1,648 / 1,989 | 1,184 / 3,299 |
| NO ARMOURY RESEARCH | 6,650 / 6,504 | 12,869 / 15,954 | 16,226 / 25,186 | 1,141 / 1,043 | 1,674 / 2,123 | 129 / 3,712 |

When the Crown's research landed (median of the games it landed in by 20:00, and in how many):

| research | today (Armoury) | BY TRADE | NO ARMOURY RESEARCH |
|---|---|---|---|
| bayonet | 16:52 (4 of 18) | 7:30 (17 of 18) | 7:15 (17 of 18) |
| matchlock | 15:42 (4 of 18) | 17:45 (5 of 18) | 7:05 (17 of 18) |
| pouch | 18:40 (3 of 18) | 8:25 (17 of 18) | 9:45 (16 of 18) |
| armour | 15:47 (2 of 18) | 17:55 (1 of 18) | 9:00 (11 of 18) |
| flintlock | 16:25 (3 of 18) | 18:52 (4 of 18) | 9:35 (17 of 18) |
| charges | 17:30 (1 of 18) | 9:32 (16 of 18) | 9:50 (5 of 18) |
| caplock | 19:30 (1 of 18) | - (0 of 18) | 11:35 (9 of 18) |
| quadrant | - (0 of 18) | 11:12 (14 of 18) | 12:10 (3 of 18) |
| charge | 7:17 (16 of 18) | 7:22 (16 of 18) | 6:57 (16 of 18) |

### Crown v Clockwork (18 paired games)

| layout | Crown won | Crown led | even | other led | other won | Crown won or led | other won or led | mean g |
|---|---|---|---|---|---|---|---|---|
| today (Armoury) | 5 | 8 | 2 | 3 | 0 | 13 | 3 | +0.62 |
| BY TRADE | 6 | 9 | 2 | 1 | 0 | 15 | 1 | +0.82 |

Paired: BY TRADE minus today, mean g +0.21 (t 0.6), better for the Crown in 8, worse in 9.

Income earned and army, Crown / other:

| layout | income 8:00 | 12:00 | 16:00 | army 8:00 | 12:00 | 16:00 |
|---|---|---|---|---|---|---|
| today (Armoury) | 8,656 / 9,893 | 17,622 / 19,898 | 29,845 / 28,728 | 1,350 / 1,276 | 2,061 / 2,806 | 3,058 / 3,002 |
| BY TRADE | 8,846 / 9,900 | 18,002 / 20,111 | 32,403 / 28,308 | 1,182 / 1,338 | 2,470 / 2,778 | 3,373 / 2,873 |

When the Crown's research landed (median of the games it landed in by 20:00, and in how many):

| research | today (Armoury) | BY TRADE |
|---|---|---|
| bayonet | 10:40 (18 of 18) | 7:17 (18 of 18) |
| matchlock | 9:47 (18 of 18) | 10:20 (17 of 18) |
| pouch | 12:40 (17 of 18) | 8:05 (18 of 18) |
| armour | 9:57 (18 of 18) | 10:00 (17 of 18) |
| flintlock | 11:17 (18 of 18) | 11:25 (17 of 18) |
| charges | 12:10 (17 of 18) | 7:22 (18 of 18) |
| caplock | 13:15 (18 of 18) | 12:45 (17 of 18) |
| quadrant | 13:27 (16 of 18) | 8:12 (18 of 18) |
| charge | 7:35 (17 of 18) | 8:05 (18 of 18) |

### Crown mirror (both Crowns under the same rule) (6 paired games)

| layout | decided by 20:00 | mean game end |
|---|---|---|
| today (Armoury) | 1 | 19:47 |
| BY TRADE | 4 | 18:44 |

When the Crown's research landed (median of the games it landed in by 20:00, and in how many):

| research | today (Armoury) | BY TRADE |
|---|---|---|
| bayonet | 7:32 (12 of 12) | 6:32 (12 of 12) |
| matchlock | 8:02 (12 of 12) | 8:10 (11 of 12) |
| pouch | 9:37 (12 of 12) | 8:15 (12 of 12) |
| armour | 8:52 (12 of 12) | 8:45 (11 of 12) |
| flintlock | 10:20 (12 of 12) | 10:07 (10 of 12) |
| charges | 13:02 (8 of 12) | 7:50 (6 of 12) |
| caplock | 12:20 (9 of 12) | 12:25 (8 of 12) |
| quadrant | 15:20 (3 of 12) | 9:52 (6 of 12) |
| charge | 7:50 (12 of 12) | 8:07 (12 of 12) |

### What the numbers say

- BY TRADE brings the moved upgrades much sooner. Against the Clockwork: Prepared Charges 12:10 -> 7:22, the Quadrant
  13:27 -> 8:12, the Bayonet 10:40 -> 7:17, the Pouch 12:40 -> 8:05. Against the Brood the bayonet, pouch, charges and
  quadrant now land in 14 to 17 of 18 games (today 0 to 4 of 18). Armour and the locks stay where they were (they still
  wait for the Armoury).
- BY TRADE changes no result beyond the noise. Against the Clockwork the Crown won or led 15 of 18 (today 13), mean g
  +0.21 (t 0.6), 8 games better and 9 worse. Against the Brood exactly even (g -0.01, 8 better, 8 worse). In the mirror
  4 of 6 games were decided by 20:00 against 1 of 6 (too few games to mean much, but it leans the right way for the
  mirror's long draws).
- NO ARMOURY RESEARCH makes the Crown worse against the Brood: lost outright 16 of 18 (today 11), mean g -0.60 (t -2.7),
  9 games worse and 4 better. That is beyond the noise.
- Why: POWDER. Against the Brood the Crown computer is short of powder. Every research but the bayonet and the Charge
  costs powder, the Armour refit costs 4 powder a Musketeer, and the better locks make the muskets burn powder faster
  (the computer refits its idle soldiers whenever it has the gold). Its powder bank between
  9:00 and 14:00 averaged 142 today, 75 by trade and 32 with no Armoury research. Against the Clockwork, where the Crown
  is richer, the bank stayed at 157 by trade (187 today). Today's late Armoury works, by accident, as a brake that keeps
  the powder for shots.
- Not a fault of the layouts: in 7 of the 100 games the log shows SCRIPT ERRORs from code this job did not touch, in
  both arms: AIHarassCrown._release_all (scripts/ai_harass_crown.gd:312, a freed unit passed to _release; 6 games) and
  Ballista.line_shot (scripts/ballista.gd:338, a null target; 1 game). Worth a small fix in the jobs that own them.

## 5. Recommendation

1. If the owner wants the Crown's research spread: take BY TRADE (layout 2). It matches the other factions' pattern
   (research on the thing it improves, and paid in production time where it blocks a queue), it keeps the Armoury as a
   real building (armour and the gunsmith), it lets a scout read the Crown's plan from its buildings, and it measured
   as harmless for the computer in every matchup while its upgrades came 3 to 5 minutes sooner.
2. Do not take NO ARMOURY RESEARCH (layout 3): it costs the Armoury its reason to exist and measured clearly worse
   against the Brood.
3. LIGHT TOUCH (layout 1) is a part of layout 2 (only Prepared Charges moves); not measured on its own: if layout 2 is
   harmless, so is it, but it does little.
4. Whatever the layout, the measurements point at the real Crown question against the Brood: powder. With any layout
   that brings research earlier, the Crown computer should hold back research and refits that cost powder while its
   musket men are short of shots (a small rule in AI._research and AI._refit_army). That is computer coaching, not part
   of this study; proposed as a follow-up.
5. To adopt layout 2 for real: change the five "at" entries in Defs.RESEARCH (or keep the switch and turn it on by
   default), the Barracks, Foundry, Powder Mill and Armoury "about" texts and their help lines (en/pt/es), the HOW TO
   PLAY page, and the tutorial's Crown lesson if it names the Armoury for these. Old saves are safe: a research queued
   at a building that no longer makes it is paid back on load (save_game.gd already does this).

## 6. Claude's choices (for the owner to confirm)

1. Prices and times unchanged in every layout: only the place moves, so the study measures the place.
2. The Town Hall and the Church get no research (reasons in section 3).
3. The switch is a rule of the match: it applies to every Crown player in the game, so in the mirror both Crowns use it.
4. In BY TRADE the Gunner's Quadrant is at the Foundry while Prepared Charges (which it needs) is at the Powder Mill: a
   chain across two buildings. It works (the game already lets a chain wait on research queued anywhere).
5. The computer was not coached for the new layouts: it finds the research where the layout puts it, by today's rules.
6. 18 pairs a matchup (6 in the mirror), not 30: the machine had 2 cores and about 6 hours. Small effects (under about
   0.3 in g) cannot be seen with this many games.
7. Layout 1 was not measured on its own (it is a part of layout 2).

## How to run it again

- The switch: start a game with `crownres:mill`, `crownres:trade` or `crownres:spread` (a user argument, like
  `farmaw:2.0`). It applies to every Crown player of that game. Without it, nothing changes. Code: Defs.RESEARCH_LAYOUTS,
  Defs.research_at (every reader of a research's place goes through it), scripts/defs.gd.
- `python3 tools/study/crown_research_study.py mine` (the tables of section 1 from the games on disk),
  `queue --jobs 2` (the paired games of section 4; it resumes), `report` (the tables of section 4).
- The data: docs/crown_research_study/data/<matchup>/<layout>/<game>/ (result.json, story.txt).
