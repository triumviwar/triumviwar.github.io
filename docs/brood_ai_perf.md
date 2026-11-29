# The Brood computer's hitches (brood-ai-perf)

The job: the Brood computer on HARD, plan OPTIMAL, made the game stutter. Its thinks for growing creatures
(ai/brood/morphs) took 27 to 74 milliseconds, and its thinks for placing a Sire (ai/brood/father) took 34 to 43.
A frame at 60 a second has about 16 milliseconds, so each of those thinks was a hitch you could see.
The aim was to make them fast without changing a single decision the computer makes, and to prove it.

In short: the searches are now 3 to 10 times quicker, and every decision is the same as before, checked several ways.
The Sire's think and the mature think are now almost never over 8 milliseconds. The growing think (morphs) is about
half as slow at its worst, but it is still over 8 milliseconds in the late game. Frames over 50 milliseconds in a
12 minute game went down by about 60 percent.

No balance number changed. No unit behaves differently. Only how fast the computer finds the same answers.


## What was slow

I put a timing probe round every spot search and the checks under them (tools/brood_probe, see "How to run" below),
and played three 12 minute games: the Crown against the Brood on Border March, both computers HARD and OPTIMAL,
seeds 1, 2 and 3. Every Brood think over 8 milliseconds was written out with its parts.

Four things took nearly all the time.

1. **The layout check.** Before the computer roots a creature, BroodLayout checks that its footprint does not shut
   any open ground off from the rest of the map (closes), and for the spot finally picked it checks the whole map
   (exact). Each check flooded the ground block by block, twice: once before the footprint and once after. A Sire's
   spot search asks this for dozens of cells round the Mother, most of them the same question asked again.
2. **The whole-map rebuild.** Each time a building went up or came down, BroodLayout read the whole map again and
   flooded it again to find the big open piece. About 9 milliseconds each time, and it happened inside the searches.
3. **The Rootmaw spots.** RootmawSpots.candidates checked every cell round a swamp with the full placing rules, and
   RootmawSpots.pick tried every set of spots to find the best one far enough apart. With 200 or more candidates
   that is a lot of sets.
4. **Small repeats.** The supply-turtle search, the Sire's ring of cells and the mature think worked out the same
   things again and again in one think: supply used, spoils to keep, the expansion spot (asked twice in one think).


## What changed

All in scripts/brood_layout.gd, scripts/rootmaw_spots.gd, scripts/ai_brood_new.gd and one line in
scripts/brood_mature.gd.

**BroodLayout (the layout check)**

- The pieces of open ground now come from the RUNS of open blocks along each row, joined to the runs above and below
  (a union find). Same pieces as the flood, much less work. tools/test_brood_ai_perf.gd checks it against a plain
  flood on 1,000 random grids.
- The whole-map rebuild now only reads again the cells that changed (the game keeps a log of them). A copy of the
  grid catches anything the log missed: then it reads the whole map, as before.
- The answer of a check is remembered until the map changes. The key is the cell, the size, and the spots the
  computer has already planned or taken in this think. So the same question asked again in one search costs nothing.
  Inside the small window round a spot, two spots that see the very same cells get the same answer too.
  The memory is cleared when the map changes and never holds more than 3,000 answers.

**RootmawSpots (the Rootmaw spots)**

- candidates() works on the cell grid directly, with a copy of the placing rules written out for this one case
  (_root_ok, _cell_code). The rooms are counted with running sums by level, and only built when they are needed.
- pick() looks only at the spots near enough to matter (they are sorted into small boxes), and stops trying a set
  when even the best spots left could not beat the best total found. tools/test_brood_ai_perf.gd checks it against
  the old way of trying every set, on 4,000 random cases.
- assign() is remembered within one think.

**The Brood computer (ai_brood_new.gd)**

- The supply-turtle search skips a cell when even its best case could not beat the best spot found so far
  (SNAP_SLACK, a safe lower bound).
- Sorting uses plain number lists instead of a sort with a custom test (much faster in GDScript, the same order:
  ties keep their old order through an order number).
- The mature think works out supply used and spoils to keep once, until something is started.
- The expansion spot is found once in a growing think, not twice.


## How I proved the decisions are the same

1. **The whole game, move by move.** perf_bench can write a trace file of the whole game: every unit and its
   position, every so often. The old code and the new code, same seed, gave the very same file, byte for byte, on
   all three seeds (about 790 KB each). If any decision had changed, even one spot by one cell, the files would differ.
2. **Every spot the computer chose.** The probe writes a line for every place a creature is sent to grow or root.
   The lists are the same, on all three seeds.
3. **Old against new, inside the same game.** While building, I kept a copy of the old code and ran both side by side
   on every call (each layout check, each Rootmaw search, each assign): thousands of checks, no difference.
   That copy is not in the branch.
4. **A saved late game.** tools/bench_brood_spots.gd loads a saved game and writes out every answer of every search:
   the Rootmaw marks of every swamp, each Sire's nest, the supply-turtle spot, and the layout check on every second
   cell round the Mother. Old and new code wrote the same file.
5. **Random cases.** tools/test_brood_ai_perf.gd: the new pick against the old pick on 4,000 random sets of spots,
   and the new pieces against a flood on 1,000 random grids. No difference.


## The numbers

Three 12 minute games, Crown against Brood, Border March, HARD OPTIMAL against HARD OPTIMAL, seeds 1 to 3, run with
the probe on (the probe itself adds a little time to both). "Over 8 ms" is how many thinks of that part took longer
than 8 milliseconds. Times are in milliseconds.

| seed | version | part | thinks | over 8 ms | 99th percentile | worst |
|---|---|---|---|---|---|---|
| 1 | before | morphs | 1136 | 134 | 27.7 | 48.9 |
| 1 | after | morphs | 1136 | 83 | 15.9 | 34.0 |
| 1 | before | father | 1136 | 344 | 24.5 | 38.8 |
| 1 | after | father | 1136 | 15 | 8.1 | 11.4 |
| 1 | before | rootmaws | 1136 | 50 | 15.0 | 55.5 |
| 1 | after | rootmaws | 1136 | 27 | 9.7 | 15.3 |
| 1 | before | mature | 1136 | 15 | 9.3 | 16.4 |
| 1 | after | mature | 1136 | 0 | 1.3 | 2.2 |
| 2 | before | morphs | 1137 | 105 | 27.0 | 47.5 |
| 2 | after | morphs | 1137 | 31 | 11.8 | 15.7 |
| 2 | before | father | 1137 | 160 | 27.0 | 44.4 |
| 2 | after | father | 1137 | 3 | 7.1 | 9.3 |
| 2 | before | rootmaws | 1137 | 44 | 12.2 | 104.7 |
| 2 | after | rootmaws | 1137 | 4 | 7.2 | 28.7 |
| 2 | before | mature | 1137 | 0 | 0.3 | 0.5 |
| 2 | after | mature | 1137 | 0 | 0.3 | 1.6 |
| 3 | before | morphs | 1137 | 112 | 36.0 | 79.9 |
| 3 | after | morphs | 1137 | 66 | 15.0 | 31.7 |
| 3 | before | father | 1137 | 353 | 25.4 | 39.6 |
| 3 | after | father | 1137 | 17 | 8.3 | 15.1 |
| 3 | before | rootmaws | 1137 | 69 | 15.4 | 49.9 |
| 3 | after | rootmaws | 1137 | 25 | 9.3 | 15.6 |
| 3 | before | mature | 1137 | 67 | 19.1 | 37.0 |
| 3 | after | mature | 1137 | 0 | 2.1 | 5.4 |

All the Brood's parts in one think added up (every Brood think call):

| seed | before: over 8 ms / 99th pct / worst | after: over 8 ms / 99th pct / worst |
|---|---|---|
| 1 | 582 / 33.3 / 75.8 | 446 / 18.3 / 44.8 |
| 2 | 349 / 28.1 / 106.3 | 166 / 11.7 / 30.2 |
| 3 | 748 / 33.8 / 94.4 | 465 / 17.6 / 38.6 |

Frames over 50 milliseconds in the 12 minutes (the whole game, both sides, drawing included, headless):

| seed | before | after | worst frame before | worst frame after |
|---|---|---|---|---|
| 1 | 77 | 33 | 126 | 136 |
| 2 | 32 | 12 | 118 | 118 |
| 3 | 65 | 23 | 121 | 125 |

That is about 3 frames over 50 ms a minute before, down to about 1.9 on seed 1 and 1 or less on seeds 2 and 3.
The very worst frame (115 to 135 ms) is not the Brood: it is something else in the game, the same before and after.
The machine is shared, so the numbers move a little from run to run: an earlier run of nearly the same code gave
20, 11 and 13 frames over 50 ms.

The saved late game (tools/bench_brood_spots.gd, a save at about 11 minutes):

| search | before | after |
|---|---|---|
| Rootmaw marks on a fresh turtle (fit) | about 30 ms | about 6 ms |
| the whole-map layout check, 20 spots (exact x20) | 125 to 146 ms | 13 to 19 ms |
| a Rootmaw spot, first call (_nb_find_spot) | 32 to 38 ms | 7 to 8 ms |


## What is left over 8 milliseconds

The goal was no Brood think over about 8 ms. That is met for the Sire (father) and mature thinks, nearly met for the
Rootmaw think, and NOT met for the growing think (morphs) in the late game, from about 9 or 10 minutes on.
What the slow morphs thinks still spend their time on:

- **The supply-turtle and turtle spot searches** (_nb_supply_turtle_spot, _nb_turtle_spot): 8 to 14 ms in some late
  thinks, mostly in the placing rules (BroodRoot._place_problem, about 90 to 100 calls of a tenth of a millisecond).
- **The expansion chain**, which runs on every think once an expansion is due: _maw_expand_due, _maw_need_room,
  _nb_expand_spot, _nb_far_spots, _nb_eco_sites, ExpansionSpots.nb_pick, _nb_fresh_turtle_spot. A few ms each, adding
  up to 10 to 20.
- **Rootmaw marks refitted** (RootmawSpots.spots_cached) when the map changed under a swamp.
- Thinks where two or three of these come together.

Ways to go further, not done here because each one would change WHEN the computer decides, so it could change what
it decides:

1. Spread the expansion chain over several thinks (one step a think), or cache its answer for a few seconds.
2. Run the turtle searches only every other think when nothing changed round the Mother.
3. A quicker _place_problem for the many cells that fail early (the land under them), checked first in one pass.


## The Brood AI tests

Run before (the code on main) and after (this branch), each with `--fixed-fps 30` as their headers say:

| test | before (main) | after (this branch) |
|---|---|---|
| tools/test_ai_brood.gd | 0 failures | 0 failures |
| tools/test_brood_new.gd | 0 failures | 0 failures |
| tools/test_brood_new_defence.gd | 1 failure: muskets [rooted], the Mother dies | the same 1 failure |
| tools/test_rootmaw_spots.gd | all OK | all OK |
| tools/test_brood_layout.gd (case rule) | all pass | all pass |
| tools/test_brood_ai_perf.gd (new) | (not there) | all pass |

The one failure (the rooted Mother against Musketeers) fails on main too, as CLAUDE.md notes.

test_ai_brood's times move a little from run to run even with the same code: run twice on this branch, it once
passed and once failed its stage-3 check ("never"), a check CLAUDE.md already calls flaky. So small differences in
its times between before and after are not from this change. The game is not exactly the same run to run in that
test; the perf_bench games above are, which is why those were used to prove the decisions.

A first run of the tests without `--fixed-fps 30` (my mistake) gave test_ai_brood a food-bank failure on this branch
and none on main: without a fixed frame rate the game's time steps follow the machine's speed, so a quicker computer
plays a slightly different game. With the fixed rate it passes.


## How to run

- The probe: `tools/brood_probe/probe.sh` puts timing wrappers into the Brood scripts, then run a game with
  `nbprobe` (thinks over 8 ms) or `nbprobe:all` (every think and every decision):
  `godot --headless --fixed-fps 60 --script res://tools/perf_bench.gd -- border_march crown brood hard strat:optimal strat0:optimal minutes:12 seed:1 nbprobe:all trace:/abs/trace.txt`
  Then `tools/brood_probe/probe.sh undo` takes the wrappers out again. Never commit with the probe in.
  `python3 tools/brood_probe/stats.py DIR` makes the tables above from run_old_N.out and run_new_N.out files.
- The saved game bench: `godot --headless --script res://tools/bench_brood_spots.gd -- resume:/abs/save.json reps:5 dump:/abs/out.txt`
  (a save from `tools/perf_bench.gd ... savestate:FILE`). Two versions of the code should write the same dump.
- The random checks: `godot --headless --script res://tools/test_brood_ai_perf.gd` (optional `-- seed:7 cases:4000`).


## Claude's choices (for the owner to check)

1. **The goal of no think over 8 ms is not fully met.** The growing think is still 15 to 35 ms at its worst in the
   late game. I stopped where going further would mean changing when the computer decides (see the list above).
   Say if you want that next: it would need its own win-rate check.
2. **The layout check remembers answers** for up to 3,000 questions until the map changes. It costs a little memory
   (a few MB at most) and is cleared on every map change, so it can never give an old answer.
3. **The placing rules for Rootmaws are written out twice**: once in BroodRoot (for everyone) and once inside
   RootmawSpots._root_ok (for the Rootmaw search only, much faster). If a placing rule changes in BroodRoot, the copy
   must change too. The comment over _root_ok says so, and the bench and the trace check would catch a difference.
4. **No version bump** on the branch (the job's rule): the patch note sits under 0.38.999 until the merge.
5. **The probe is kept as a tool** (tools/brood_probe) and not built into the game, so it costs nothing in a real game.
