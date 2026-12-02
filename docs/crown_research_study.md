# Spreading the Crown's research: a study

Job crown-research-study, branch crown-research-study. The owner, 2 December 2026: "Spreading the Crown's research over
its other buildings: do a study on this compared to the other factions as well." The backlog line: the owner was thinking
about spreading the Armoury's researches over other buildings (the Cavalry Charge at the Horse Breeder, Prepared Charges
at the Powder Mill); the Cavalry Charge already moved to the Horse Breeder in 0.38.31.

This is a STUDY. The game does not change: the layouts are behind a match switch that is off unless a tool starts a game
with it. The owner decides.

Short answer, for those who read only this line: RESULTS_SHORT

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

RESULTS

## 5. Recommendation

RECOMMENDATION

## 6. Claude's choices (for the owner to confirm)

CHOICES

## How to run it again

- The switch: start a game with `crownres:mill`, `crownres:trade` or `crownres:spread` (a user argument, like
  `farmaw:2.0`). It applies to every Crown player of that game. Without it, nothing changes. Code: Defs.RESEARCH_LAYOUTS,
  Defs.research_at (every reader of a research's place goes through it), scripts/defs.gd.
- `python3 tools/study/crown_research_study.py mine` (the tables of section 1 from the games on disk),
  `queue --jobs 2` (the paired games of section 4; it resumes), `report` (the tables of section 4).
- The data: docs/crown_research_study/data/<matchup>/<layout>/<game>/ (result.json, story.txt).
