# The Crown's and the Clockwork's computers made quicker (ai-perf-all)

The job: measure how long the Crown computer, the Clockwork computer and the parts every computer shares (the scout,
the scout hunters, giving up, the expansion spots, the searches for building spots) take to think in long, big games of
every matchup; find what makes the worst frames; and make the slow parts quicker the way the Brood's were
(docs/brood_ai_perf.md), with every decision checked to stay exactly the same.

In short: in 20 long games of every matchup the frames over 50 ms fell from 10.8 a minute to 6.8 (in the Crown mirror from 10 to 32 a minute down to 3 to 8); the Crown computer's thinks over 8 ms fell by 41% and the Clockwork's by 26%; the worst single searches are 2 to 5 times quicker. Every one of the 20 games played out the same, unit for unit, before and after.

No balance number changed. No unit or computer behaves differently. Only how fast the computers find the same answers.


## How it was measured

- **The probe** (tools/ai_probe): like the Brood's probe, but for all the computers. tools/ai_probe/probe.sh puts a timing
  wrapper round every function of the computers' scripts (scripts/ai.gd, every scripts/ai_*.gd but the Brood's, the
  story and the practice player, scripts/crown_sites.gd, scripts/expansion_spots.gd; with AIPROBE_MORE=1 also the gear
  rings, the Clocktower sites and the placing rules). A game run with `aiprobe` prints every computer tick over 8 ms
  with its parts ("AITHINK"), and at the end every part's numbers: how many ticks it ran in, how many of them over 8 ms,
  the 99th percentile and the worst ("AIPROBE"; "AIPROBE12" at 12:00 in a 20 minute game). A computer thinks in five
  stages, one a tick (s0 workers and economy, s1 building, s2 research, training and raids, s3 the army, s4 horses,
  abilities, micro); "tick" is the whole of one of its ticks. The probe itself adds some time to both versions.
- **The games**: tools/perf_bench.gd, HARD against HARD, both on OPTIMAL, 20 minutes, headless, a fixed 60 frames a
  second (every frame moves the game by the same step, so a frame's time is what it cost). Border March seeds 1, 2 and
  3 for Crown v Clockwork, the Crown mirror, the Clockwork mirror, Crown v Brood and Clockwork v Brood; the Brood mirror
  on seed 1; and two big maps, Amberfall Vale (106 x 146) and Ashford Crossing (116 x 116), seed 1, for Crown v
  Clockwork and the Clockwork mirror. A 20 minute game's first 12 minutes are the 12 minute game of the same seed, so
  both are in the tables. The old code and the new ran side by side, two at a time, on the same 2-core cloud machine.
- **The searches on a saved late game** (tools/bench_ai_spots.gd): a save at 11:00 (perf_bench savestate:FILE) of the
  Clockwork mirror, the Crown mirror and Crown v Clockwork on Amberfall Vale; every big search run a few times and timed,
  every answer written to a file (two versions of the code must write the same file).


## What was slow

The computers' worst ticks were a few big searches, each run now and then; and in the late game, a lot of small things
asked again and again.

1. **The Clockwork's next Clocktower** (ClockSites.pick, from AIClockwork._safe_hall_spot): 100 to 270 ms on a saved late
   game, seen up to 158 ms in play. It looks at every cell near its halls, checks its ground, its walk from home and from
   the enemy, then measures the Clocktower's ring of buildings (ring_fit) and the room beyond it (outer_room) for the best
   hundred. The expansion marks of a Clockwork player (the gold spots on the ground, drawn for the player's own side)
   run the same search for two spots when a hall comes or goes: 200 to 360 ms, frames of 300 ms in play.
2. **The Crown's ramp wall** (AI.plan_cottage_wall, the first think of every Crown game): 90 to 120 ms, 17 floods of the
   main's high ground through a test called up to ten times a cell.
3. **The Crown's walled halls** (AIExpandWall.plan_for): 15 to 100 ms each time a new hall's wall is planned, and again
   every NO_PLAN_RETRY seconds for a hall that has none: the enemy's walk over the whole map, the main's zone and our own
   walks, worked out again each time on the same map.
4. **The Clockwork's Heavy Works and Escapement spots** (AI._heavy_spot, GearNet.ring_spot): 30 to 240 ms: the ring round a
   Mainspring tried at eight angles, the same cells' placing rules asked at every angle.
5. **The late game's small things, asked again and again**: the computer's own buildings of a kind (AI._mine, about 550
   times a second, each a walk over every building), the nearest danger to its buildings (AI._threat: every building's
   neighbours, 90 neighbour searches a call, seven calls a think: two thirds of the 195,000 neighbour searches the two
   Crown computers made in 90 seconds of a late mirror), the enemy (AI._foe: 60,000 times a game, 30 to 120 microseconds
   each), a balloon's anti-air along its routes, the Clockwork army's rest spots.
6. **The frames over 50 ms that were not the computers**: in the games after the change, of the 2,335 frames over 50 ms, 1,818 were still the computers (the parts in "What is left"), 314 the units' own ticks in big fights (melee crowds of 150 and more), 117 the expansion marks (the Crown's marks pick, 75 to 480 ms, and the Clockwork's, now 40 to 70), 37 the game itself (paths, fog, the unit grid), 26 the HUD (mostly its very first drawing, 110 to 200 ms, at the start of a match) and 18 the replay and the autosave. The expansion marks' work was not named before this job: frames of 100 to 330 ms with nothing named were those marks. Sound is not played in these headless games, so it is not in the count.


## What changed

All of it gives the same answers as before; how each was proved is in the next section.

- **ClockSites.pick** (scripts/clock_sites.gd): the ground check for every cell of the search's box at once, by running
  sums (a footprint is fit when no cell of it and its ring is solid, a cliff or a ramp, none is by a ramp, and its levels
  and their squares add up to its corner's: then none differs); a cell's walk, the caller's check and its ring and room
  worked out once for all the rounds of one pick; and the ring and the room KEPT between picks, each with the box of map
  cells it read and those cells as they were: given again only while every one of them is the same, and for the ring
  the same rings of buildings near it.
- **AI.cw_reach** (the ramp wall's flood): whether a cell is open is worked out once for the 53 x 53 box round the main, in
  a byte grid; the same flood, the same cells in the same order.
- **AIExpandWall** (scripts/ai_expand_wall.gd): the enemy's walk, the main's zone and our walks kept while the map and the
  gates are the very same (compared whole each time: a 15,000-byte comparison is a few microseconds).
- **GearNet.ring_spot** (scripts/gear.gd): a caller asking round the same building at several angles with nothing placed in
  between passes a memo: each cell's checks are asked once for all the angles (AI._heavy_spot, the Escapement, the Works,
  the Mainspring).
- **AI._foe**: with one enemy, that enemy (the rules after it can only pick among the enemies).
- **The memos of one tick** (scripts/ai.gd): while a computer's own tick runs nothing else moves (no unit walks, the fog
  does not change, no blow lands). What it changes, it changes by a unit or a building joining or leaving the lists or
  dying (counted in Game.ent_ver), or by its scout hunters' list (AIScoutDeny.ver). So AI._mine, AI._threat and AI._threats
  are worked out once while those stay the same, inside the computer's own tick only (outside it, as in the tests and
  tools, nothing is kept).
- **ExpansionSpots._foot_d**: a hall's footprint read row by row when it is wholly on the map.
- **The balloon's anti-air** (AICrownBalloon.aa_line): where each anti-air unit is, once a line, not again at every point.
- **The Clockwork army's rest spots** (AICwArmy._build_spots): the spots taken so far looked over in a plain loop.
- **For the measuring only**: CrownSites.warm_cells (scripts/crown_sites.gd). The Crown's hall pick works ahead on quiet
  ticks for 3 milliseconds by the wall clock (CrownSites.warm). What it has measured by the time it picks, and so in a
  few cases which spot it picks, follows the machine's speed. tools/perf_bench.gd now gives that work a fixed share (96
  cells a tick) instead, as it already lifts the path queue's time limit, so the same match plays out the same on any
  machine at any speed. In a real match nothing changes (0: the wall clock, as before). See "Claude's choices" 1.
- **For the slow-frame lines**: the expansion marks' work is a part of its own ("expansion marks") in perf_bench's lines,
  so a frame it makes slow is no longer a frame with nothing named.


## How I proved the decisions are the same

1. **Whole games, move by move.** perf_bench's trace (every unit, building and resource every 5 game seconds) of the old
   code and the new, the same seed: all 20 games (Border March seeds 1 to 3 for Crown v Clockwork, the Crown mirror, the Clockwork mirror, Crown v Brood and Clockwork v Brood; the Brood mirror; Amberfall Vale and Ashford Crossing for Crown v Clockwork and the Clockwork mirror; every one to 20:00 or its end) gave the same trace, byte for byte, before and after. Before that, while building, seven 8 and 12 minute games were checked the same way after each step.
2. **Every answer of every big search.** tools/bench_ai_spots.gd on the three saved late games, old code and new: the
   same files, every answer the same (the next Clocktower and the marks of both sides, the Heavy Works' spot, three
   buildings' spots for each side, the Crown's hall pick and marks, every walled hall's plan, the ramp wall).
3. **Old against new, side by side.** While building, the old cw_reach ran beside the new one on every call in three
   whole games, and the old ClockSites.pick and ground check beside the new ones on every call of the bench, and the two
   answers were compared: no difference. That copy is not in the branch.
4. **Running the bench twice on the old code gave two different answers** for the Crown's hall pick, which is how the
   wall clock's part in it showed up (above). With the fixed share both versions answer the same, run after run.


## The numbers

Twenty games, each run with the old code and the new side by side. A computer's tick is counted when it took over 8 ms; the 99th percentile and the worst are in milliseconds. "12 min" is the first 12 minutes of the game, "20 min" the whole of it (a dash: the game ended before 12:00).

Read the counts more than the worst: the worst single tick of a game follows what else the machine was doing at that moment (two games ran at once on two cores), so it swings by a third either way between two runs of the same code. The Brood computer, which this job did not touch, shows how much: its counts moved by 1 to 3% and its worst by up to 25% between the two versions. A few worsts went up for that reason (the Crown in Crown v Clockwork seed 3, 121 to 168 ms; the Clockwork army's _gather_home, 27 to 68 ms, code that did not change).

The bench on the saved 11:00 games (each search alone, old and new, the same answers):

| search | before ms | after ms |
|---|---|---|
| the Clockwork's marks (ClockSites.pick for two spots) | 212 to 376 | 42 to 73 |
| the Clockwork's next Clocktower (_safe_hall_spot) | 165 to 278 | 50 to 130 |
| the Heavy Works' spot (_heavy_spot) | 32 / 77 / 231 | 16 / 33 / 53 |
| a walled hall's plan (AIExpandWall.plan_for) | 27 to 68 | 13 to 40 |
| the Crown's ramp wall (plan_cottage_wall, first think) | 90 to 120 | up to 52 |
| the enemy (AI._foe), 1,000 times | 30 to 120 | about 1 |

### Per run: the computers' ticks (whole tick) over 8 ms, 99th percentile, worst (ms); frames over 50 ms

| run | side | 12 min: >8 ms before / after | p99 before / after | worst before / after | 20 min: >8 ms before / after | worst before / after |
|---|---|---|---|---|---|---|
| ambe_clockwork_clockwork_s1 | clockwork | - / - | - / - | - / - | 150 / 115 | 212.8 / 114.6 |
| ambe_crown_clockwork_s1 | clockwork | 87 / 78 | 5.2 / 4.4 | 164.9 / 103.5 | 277 / 191 | 224.1 / 141.2 |
| ambe_crown_clockwork_s1 | crown | 376 / 142 | 9.4 / 7.1 | 95.9 / 103.3 | 2463 / 1572 | 95.9 / 103.3 |
| ashf_clockwork_clockwork_s1 | clockwork | 150 / 124 | 5.0 / 4.7 | 186.7 / 105.7 | 372 / 295 | 199.2 / 109.7 |
| ashf_crown_clockwork_s1 | clockwork | 107 / 80 | 5.8 / 5.0 | 146.1 / 123.9 | 404 / 178 | 146.1 / 123.9 |
| ashf_crown_clockwork_s1 | crown | 701 / 355 | 12.1 / 9.4 | 104.4 / 62.0 | 3155 / 1957 | 104.4 / 84.3 |
| bm_brood_brood_s1 | brood | 452 / 484 | 8.2 / 8.3 | 88.1 / 77.4 | 1565 / 1623 | 88.1 / 108.9 |
| bm_clockwork_brood_s1 | brood | 96 / 102 | 5.8 / 5.8 | 24.9 / 21.6 | 272 / 260 | 36.1 / 43.2 |
| bm_clockwork_brood_s1 | clockwork | 138 / 114 | 6.9 / 6.5 | 105.3 / 76.3 | 174 / 136 | 105.3 / 76.3 |
| bm_clockwork_brood_s2 | brood | 142 / 132 | 6.3 / 5.8 | 32.0 / 33.3 | 155 / 144 | 32.0 / 33.3 |
| bm_clockwork_brood_s2 | clockwork | 152 / 127 | 6.7 / 5.7 | 138.9 / 84.2 | 173 / 145 | 138.9 / 84.2 |
| bm_clockwork_brood_s3 | brood | 124 / 113 | 5.9 / 5.9 | 33.2 / 27.3 | 880 / 879 | 69.9 / 70.7 |
| bm_clockwork_brood_s3 | clockwork | 121 / 96 | 6.6 / 6.0 | 144.7 / 68.9 | 262 / 202 | 144.7 / 68.9 |
| bm_clockwork_clockwork_s1 | clockwork | 148 / 132 | 5.7 / 5.0 | 154.8 / 118.5 | 166 / 159 | 154.8 / 118.5 |
| bm_clockwork_clockwork_s2 | clockwork | 177 / 142 | 5.8 / 5.2 | 141.0 / 115.1 | 204 / 161 | 141.0 / 115.1 |
| bm_clockwork_clockwork_s3 | clockwork | 221 / 162 | 6.5 / 5.5 | 158.2 / 86.7 | 281 / 205 | 158.2 / 86.7 |
| bm_crown_brood_s1 | brood | 364 / 345 | 9.9 / 10.1 | 42.5 / 47.4 | 1596 / 1604 | 78.0 / 73.4 |
| bm_crown_brood_s1 | crown | 526 / 204 | 9.9 / 7.9 | 91.9 / 88.4 | 2880 / 1563 | 153.8 / 160.9 |
| bm_crown_brood_s2 | brood | 289 / 291 | 9.1 / 9.3 | 32.8 / 42.0 | 1466 / 1446 | 61.7 / 65.4 |
| bm_crown_brood_s2 | crown | 715 / 307 | 11.1 / 8.8 | 91.2 / 91.0 | 3561 / 2240 | 156.0 / 155.1 |
| bm_crown_brood_s3 | brood | 302 / 297 | 9.6 / 9.5 | 64.8 / 41.3 | 1578 / 1578 | 128.2 / 112.5 |
| bm_crown_brood_s3 | crown | 440 / 171 | 10.0 / 7.6 | 79.9 / 60.6 | 1478 / 968 | 158.9 / 132.8 |
| bm_crown_clockwork_s1 | clockwork | 82 / 61 | 5.0 / 4.3 | 114.3 / 84.4 | 103 / 79 | 122.4 / 84.4 |
| bm_crown_clockwork_s1 | crown | 534 / 353 | 12.3 / 9.8 | 155.8 / 63.4 | 1191 / 813 | 155.8 / 63.4 |
| bm_crown_clockwork_s2 | clockwork | 46 / 40 | 4.1 / 3.7 | 144.8 / 93.0 | 66 / 58 | 144.8 / 93.0 |
| bm_crown_clockwork_s2 | crown | 451 / 307 | 9.9 / 8.9 | 118.8 / 73.9 | 787 / 554 | 118.8 / 73.9 |
| bm_crown_clockwork_s3 | clockwork | 54 / 47 | 4.3 / 3.8 | 114.7 / 78.8 | 69 / 64 | 114.7 / 78.8 |
| bm_crown_clockwork_s3 | crown | 521 / 308 | 11.2 / 9.2 | 121.2 / 167.6 | 1133 / 727 | 121.2 / 167.6 |
| bm_crown_crown_s1 | crown | 2159 / 1115 | 14.5 / 11.1 | 92.1 / 72.0 | 6419 / 3621 | 131.3 / 121.4 |
| bm_crown_crown_s2 | crown | 1464 / 698 | 12.3 / 9.3 | 117.8 / 60.0 | 3121 / 1705 | 117.8 / 60.0 |
| bm_crown_crown_s3 | crown | 1622 / 721 | 12.3 / 9.1 | 151.4 / 72.7 | 5387 / 3060 | 151.4 / 72.7 |

### Frames over 50 ms

| run | before (a minute) | after (a minute) | worst frame before / after ms |
|---|---|---|---|
| ambe_clockwork_clockwork_s1 | 17 (1.4) | 13 (1.1) | 276 / 118 |
| ambe_crown_clockwork_s1 | 370 (18.5) | 188 (9.4) | 662 / 300 |
| ashf_clockwork_clockwork_s1 | 57 (3.2) | 51 (2.8) | 327 / 244 |
| ashf_crown_clockwork_s1 | 401 (20.1) | 197 (9.8) | 195 / 195 |
| bm_brood_brood_s1 | 211 (10.6) | 242 (12.1) | 101 / 127 |
| bm_clockwork_brood_s1 | 28 (1.9) | 31 (2.1) | 196 / 148 |
| bm_clockwork_brood_s2 | 19 (1.4) | 14 (1.0) | 191 / 140 |
| bm_clockwork_brood_s3 | 178 (8.9) | 165 (8.2) | 257 / 195 |
| bm_clockwork_clockwork_s1 | 27 (1.9) | 23 (1.6) | 307 / 172 |
| bm_clockwork_clockwork_s2 | 34 (2.3) | 27 (1.8) | 302 / 260 |
| bm_clockwork_clockwork_s3 | 40 (2.9) | 30 (2.1) | 293 / 152 |
| bm_crown_brood_s1 | 246 (12.3) | 208 (10.4) | 207 / 203 |
| bm_crown_brood_s2 | 541 (27.1) | 494 (24.7) | 187 / 195 |
| bm_crown_brood_s3 | 229 (11.4) | 215 (10.8) | 183 / 166 |
| bm_crown_clockwork_s1 | 93 (6.2) | 56 (3.7) | 244 / 401 |
| bm_crown_clockwork_s2 | 30 (2.1) | 23 (1.6) | 289 / 317 |
| bm_crown_clockwork_s3 | 50 (3.3) | 42 (2.8) | 214 / 182 |
| bm_crown_crown_s1 | 631 (31.6) | 155 (7.8) | 185 / 139 |
| bm_crown_crown_s2 | 166 (9.8) | 44 (2.6) | 242 / 141 |
| bm_crown_crown_s3 | 348 (17.4) | 117 (5.8) | 285 / 129 |
| **all** | 3716 (10.83) | 2335 (6.81) | |

### What the frames over 50 ms spent the most time on (the slowest part named in each)

| part | before | after |
|---|---|---|
| computers | 3236 | 1818 |
| units/buildings | 281 | 314 |
| expansion marks | 138 | 117 |
| game (paths, fog, grid) | 32 | 37 |
| replay/autosave | 18 | 18 |
| HUD | 11 | 26 |
| silhouettes | 0 | 3 |
| nothing named | 0 | 1 |
| overlay draw | 0 | 1 |

### By part, all runs together (12 minutes / 20 minutes): ticks the part ran in, of them over 8 ms, worst ms

#### crown

| part | ticks | over 8 ms before / after | worst before / after | total s before / after |
|---|---|---|---|---|
| tick | 458133 | 31575 / 18780 | 158.9 / 167.6 | 811.9 / 631.5 |
| s0 | 20822 | 8851 / 7532 | 155.8 / 160.9 | 176.3 / 153.7 |
| s1 | 20822 | 4172 / 1463 | 158.9 / 132.8 | 118.2 / 91.4 |
| s2 | 20822 | 9474 / 5109 | 136.3 / 167.6 | 177.6 / 125.9 |
| s3 | 20822 | 5562 / 2917 | 124.0 / 155.1 | 126.3 / 89.9 |
| s4 | 20822 | 2989 / 1224 | 147.2 / 134.8 | 88.1 / 66.8 |
| idle | 354023 | 527 / 535 | 156.0 / 139.3 | 125.5 / 103.9 |
| ai_crown:_army | 20822 | 3158 / 1605 | 55.7 / 35.8 | 87.7 / 58.6 |
| ai:_workers | 20822 | 1884 / 915 | 53.1 / 41.8 | 73.7 / 62.1 |
| ai_crown:_produce | 17720 | 2283 / 1268 | 37.6 / 69.4 | 59.8 / 36.5 |
| ai_expand_wall:plan_for | 365 | 365 / 338 | 109.7 / 100.0 | 8.3 / 7.4 |
| ai_crown:_safe_hall_spot | 207 | 142 / 144 | 148.9 / 116.1 | 8.3 / 7.3 |
| ai:plan_cottage_wall | 14 | 14 / 14 | 108.7 / 52.4 | 1.2 / 0.5 |
| ai_crown_balloon:tick | 2567 | 114 / 2 | 61.9 / 8.8 | 8.2 / 4.1 |
| ai:_find_spot_free | 319 | 103 / 105 | 69.9 / 61.3 | 2.6 / 2.6 |
| ai:_threat | 90209 | 383 / 6 | 33.9 / 12.1 | 107.6 / 51.7 |
| ai:_mine | 457322 | 7 / 1 | 26.2 / 19.4 | 43.6 / 7.6 |

#### clockwork

| part | ticks | over 8 ms before / after | worst before / after | total s before / after |
|---|---|---|---|---|
| tick | 487356 | 2701 / 1988 | 224.1 / 141.2 | 259.5 / 228.8 |
| s0 | 22153 | 183 / 194 | 51.7 / 38.2 | 54.9 / 52.9 |
| s1 | 22149 | 596 / 570 | 224.1 / 141.2 | 48.7 / 38.8 |
| s2 | 22148 | 4 / 0 | 22.8 / 7.7 | 29.0 / 20.2 |
| s3 | 22148 | 1910 / 1214 | 40.4 / 74.2 | 86.5 / 76.5 |
| s4 | 22148 | 7 / 9 | 15.7 / 21.6 | 15.1 / 15.0 |
| idle | 376610 | 1 / 1 | 19.0 / 15.0 | 25.3 / 25.4 |
| ai_clockwork:_army | 22148 | 1297 / 859 | 39.5 / 73.6 | 69.7 / 60.2 |
| ai_cw_army:tick | 22148 | 585 / 459 | 31.5 / 70.2 | 32.8 / 30.2 |
| ai_clockwork:_safe_hall_spot | 108 | 87 / 87 | 220.1 / 138.5 | 9.2 / 5.6 |
| ai:_heavy_spot | 34 | 34 / 34 | 118.9 / 62.6 | 1.8 / 0.9 |
| ai:_find_spot_free | 257 | 155 / 151 | 49.2 / 57.4 | 3.0 / 3.0 |
| ai_cw_army:_gather_home | 22148 | 405 / 300 | 26.6 / 68.0 | 10.8 / 9.3 |
| ai_cw_push:tick | 22148 | 64 / 41 | 35.6 / 29.9 | 25.3 / 19.2 |
| ai:_workers | 22153 | 38 / 51 | 50.7 / 20.6 | 44.9 / 43.6 |
| ai:_threat | 23439 | 0 / 1 | 3.2 / 8.5 | 6.3 / 4.8 |
| ai:_mine | 105306 | 1 / 0 | 8.4 / 2.3 | 13.1 / 3.4 |

#### brood

| part | ticks | over 8 ms before / after | worst before / after | total s before / after |
|---|---|---|---|---|
| tick | 265847 | 7512 / 7534 | 128.2 / 112.5 | 218.3 / 218.8 |
| idle | 265847 | 7512 / 7534 | 128.2 / 112.5 | 218.3 / 218.8 |

#### outside

| part | ticks | over 8 ms before / after | worst before / after | total s before / after |
|---|---|---|---|---|
| expansion_spots:refresh | 39090 | 149 / 147 | 325.7 / 258.2 | 28.1 / 21.5 |
| crown_sites:pick | 84 | 84 / 84 | 488.3 / 483.4 | 10.8 / 10.1 |


## What is left

1. **The Crown's workers** (AI._workers): 7 to 8 ms nearly every first stage in the late game, worst 40 to 50 ms. Most of
   it depends on the gold and the jobs of the moment, so nothing can be kept from one think to the next without risking
   a different choice. The next step would be to look at which labourers changed job since the last think.
2. **The Crown's expansion marks** (CrownSites.pick for the marks): 75 to 480 ms, about once a minute for a Crown player
   when a hall comes or goes. Not touched: its field of walks is kept between calls already, and making it quicker the
   way ClockSites was needs the same care about what changed on the map. The biggest single frame left.
3. **Placing a building** (AI._find_spot_free): 30 to 70 ms now and then, nearly all of it the placing rules
   (Game.placement_problem) asked of each cell.
4. **The units in big fights**: 50 to 90 ms frames when 150 or more fight in melee (the units' own ticks, not the
   computers). The swarm job (docs/swarm_perf.md) already looked at this; the clash's peak is what is left.
5. **The first frames of a match**: ExpansionSpots rating both sides at the start (300 to 750 ms, once) and the HUD's
   first drawing (110 to 200 ms, once).
6. **The Clockwork army's march home** (AICwArmy._gather_home): 10 to 30 ms with a big army, the path samples it takes.
7. **The Brood mirror** is untouched by this job (docs/brood_ai_perf.md did the Brood): 10 to 12 frames over 50 ms a
   minute late on, from the Brood computer and the units of two swarms.


## The AI tests

Run on main and on this branch, each with `--fixed-fps 30` (tools/study/run_ai_tests.sh):

All 23 tools/test_ai_*.gd. The branch's final code: 20 pass, 3 fail, the same 3 that fail on main and are known in
CLAUDE.md (rush, rush_followup, wall_vs_rush; each fails the same checks on main).

| test | main | this branch (final code) |
|---|---|---|
| 20 others (abandoned_site, air_defence, army_response, brood, crown_bank, expand, expand_wall, gg_rule, harass, optimal, placement, r5_hold_spots, round6, round6_stall, scout, scout_defence, scout_sentry, scout_threat, cw_horse_raid, worker_safety) | pass | pass |
| rush | FAIL (the rush killed grubs; workers before the Brood Mother) | FAIL (the same two) |
| rush_followup | FAIL (raiding party cut down, Horsemen far from home, lone soldiers) | FAIL (the same) |
| wall_vs_rush | FAIL (Barracks and Mill by 75 s: 58 s, 100 s) | FAIL (the same) |

These tests are not the same from one run to the next even on main: on main cw_horse_raid and worker_safety failed once
and passed when run again, and on an earlier build of this branch cw_horse_raid failed once and then passed; the number in
rush_followup's "farthest" check moves on both (1,257 to 2,025 px).


## How to run

- The probe: `tools/ai_probe/probe.sh` (AIPROBE_MORE=1 for the gear and site searches too), then for example
  `godot --headless --fixed-fps 60 --script res://tools/perf_bench.gd -- border_march crown clockwork hard strat:optimal strat0:optimal minutes:20 seed:1 aiprobe spike:50 trace:/abs/trace.txt`;
  `tools/ai_probe/probe.sh undo` takes it out again (never commit with it in). `python3 tools/ai_probe/stats.py BEFORE AFTER`
  makes the tables above from two folders of runs (NAME.out and NAME.trace in each).
- The saved game bench: `godot --headless --fixed-fps 60 --script res://tools/bench_ai_spots.gd -- resume:/abs/save.json reps:2 dump:/abs/out.txt`
  (only:TEXT runs the searches whose label holds TEXT). Two versions of the code must write the same dump. Without
  `--fixed-fps 60` the game runs a different number of ticks before the bench (it follows the machine's speed), and the
  answers differ for that reason alone.


## Claude's choices (for the owner to check)

1. **CrownSites.warm_cells** (a measuring setting only). The Crown's hall pick works ahead by the wall clock, so which
   spot it picks can follow the machine's speed: two runs of the old code on the bench gave two answers. perf_bench and
   the bench tool now give that work a fixed share, so two versions can be compared; a real match is unchanged (0 = the
   wall clock). The owner may want a fixed share in real matches too (the same game on a phone and a computer), but that
   could change which spot the Crown takes, so it is left off.
2. **The kept answers between ClockSites picks** are checked against every map cell they read, compared whole each time;
   up to 3,000 kept, then the whole store is emptied and starts again.
3. **Game.ent_ver** counts every unit and building joining, leaving or dying. Any new code that adds a unit or a building
   to the lists, or takes one out, without going through the usual calls must add one to it, or a computer may use a
   stale answer for the rest of that one tick. The usual calls (spawns, deaths, saves loaded, online pictures) all do.
4. **The memos of one tick** only work inside a computer's own tick (AI._in_tick); everywhere else (tests, tools) the old
   way runs, so tests see exactly the old functions.
5. **The probe** (tools/ai_probe) stays in the repository as a tool, out of the game: probe.sh puts it in a copy and
   `probe.sh undo` takes it out. It must never be committed into scripts/.
6. **No balance number and no switch**: every change gives the same answers, so nothing needed a switch; nothing was
   changed that could change a decision.
7. **No version bump**: the patch note is under 0.38.999, as asked.
