# Late-game lag on the phone (perf-late)

The owner, 2026-12-08: his Galaxy A15 match log (Hard OPTIMAL Brood v Hard ECONOMY Clockwork, Dune Sea, seed 158737964,
watched as a spectator, 0.38.408, SPEED): 80 fps at the start, 44 at 8:00, 21 at 10:00, 14-16 from 13:00 with 260 units
and about 100 buildings. Per second of play at 16:00 the phone spent: units 399 ms, the game's own tick 133 (the gear
network 66, the fog 27), the computers 102, the buildings 91, the drawing and HUD the rest. The long frames (worst 1.4 s)
were the computers' searches (ai/build 450 ms, ai/brood/grow 390, ai/brood/army 180), the gear network (60 ms), and a
"gear draw" of 719 ms at 1:36.

## The short answer

- Five changes, each behind its own switch. Three give exactly the same match (checked: the seeded match's trace, every
  unit, building, resource and fog every 5 s, is the same to the byte); two change it a little, on purpose, and only in
  SPEED (a phone's default) or only in the Brood computer's timing.
- Measured on this computer with the owner's match from 13:00 to 14:00 (256 units, ~100 buildings), SPEED, everything
  off against everything on, two pairs of runs: the game's tick 10-18% shorter on average, the units' share 13-22% less,
  the gear network 29-38% less, frames over 50 ms down a third, the longest frames (a new gear ring painted: 500-600 ms)
  gone; 26.7 -> 32.1 and 50.7 -> 55.6 frames a second.
- On the phone (estimated from his own minute lines, not measured: no phone here): about 15 -> 17 frames a second from
  13:00, the 700 ms "gear draw" freeze and the gear network's 60 ms frames gone, the Brood computer's long thinks split
  in two. 30 frames a second is NOT reached: the units' own work is still most of a frame (see "What is left").

## How it was measured

- The owner's match rebuilt (`tools/perf_bench.gd -- dune_sea brood clockwork hard seed:158737964 strat0:optimal
  strat:economy spectate minutes:13 savestate:late13.json`: 274 units at 13:00, a different game from his in its details,
  the same kind of late game), then the minute 13:00-14:00 played from the save again and again
  (`resume:late13.json minutes:14 kinds spike:80`), switches on and off, one after another.
- This machine was shared by four jobs at once (two cores): every number is about three times what a quiet machine
  gives and the noise is about ±10%; the comparisons are of runs made one after the other with the same save.
- Godot's script profiler (`tools/gd_script_profiler.py`) over the same minute named the functions.

## What was slow, and what was changed

### 1. The gear network (game/gears): `perflategears:off`
`GearNet.solve` worked out which Clockwork buildings are linked twice a second (and whenever one is built or lost),
asking "do these two rings mesh?" of every pair of buildings several times over through a Callable: with ~80 Clockwork
buildings some 25,000 calls a solve. And every tick `_spin` worked out every ring's turn rate and angle from scratch.
- Now the solve asks only the pairs close enough to mesh (sorted by x, the exact same test), once each way, into a table,
  and every step (the links, the networks, the Mainsprings, the drive, the idlers' room) walks the table in the order
  the old loops walked the buildings. The idlers are kept while nothing they depend on changed. `GearEcon.drive_steps_adj`
  builds the same neighbour lists as `drive_steps`.
- `_spin` turns the rings from a plan made once per solve (the same expressions, so the same rates and angles).
- The turning bands (TURNING GEARS) are also listed on a finer grid (64 px instead of 256) for the question every unit
  near a ring asks every tick (`band_at` without a margin, `band_maybe`): fewer bands to measure, the same answer.
- The same match: trace identical. game/gears 0.64 -> 0.46 ms a frame here (the owner's 66 ms a second -> about 45).

### 2. New rings baked off the main thread: `perflatebake:off`
`GearArt` painted a ring of a new size (every new idler's tooth count, a big Clocktower ring) pixel by pixel in the frame
that first drew it: 90-180 ms each here, 6 in the minute; on the phone the 719 ms "gear draw" at 1:36. Now the pixels are
worked out on a worker thread and the ring is drawn the old code-drawn way for the frame or two until they are ready; the
floor plates' resize too. Pictures only: nothing in the game waits for them. (The web build without threads keeps the old
way.) Rings still baking are waited for when the game ends (`Game._exit_tree`; Godot aborts at exit otherwise).

### 3. Calm units tick every other tick, in SPEED only: `perflatelod:off`
The units are most of the work (here 107-175 microseconds a unit a tick under load; the owner's phone about 3.5 times
that), spread over hundreds of small checks in `Unit._tick_unit`; earlier jobs (swarm-perf, perf-units, perf-late-game,
perf-late-brood, perf-phone) took the cheap savings already. What was left was to do less of it.
- In SPEED (the phone's default; never in LOOKS, never online), a CALM unit runs its tick on every second game tick with
  the time of both ticks: half of the calm units on even ticks, half on odd (`Unit._lod_calm`, `Game.lod`).
- Calm: off the screen (with a margin), not selected, on an idle, gather, move, attack-move, build or repair order with
  no target, not swinging, leaping, stunned, netted, burning in acid, slowed, flashing, maturing, turning into an Owl,
  not hit in the last 4 s, not a Brass Serpent, a musician, a rider, a Ballista, a Great Winder, a balloon, nothing in
  tow or led or crewed, and no enemy unit in its blocks of the map within 640 px (looked at every 0.5 s with the unit
  grid's block counts: `Game.foe_block_near`).
- So workers gathering at home, rooted Rootmaws and Mound Turtles, armies walking far from the fight tick at 15 a second;
  anything fighting, anything on screen and anything near an enemy at 30. Here: the grubs' gathering ticks halved
  (100,760 -> 51,466 in the minute), the units' share -22%.
- It CHANGES THE MATCH A LITTLE (a step of 1/15 s for those units instead of 1/30, arriving or scanning up to 1/30 s
  later), and it depends on where the camera is. Both sides are treated alike. LOOKS (computers, the study tools, the
  tests) is untouched. Claude's choice 1 below.

### 4. The Brood computer's think in seven parts: `perflatestages:off`
The Brood computer thinks in parts on following ticks (docs/perf_armies.md); its third part (the fathers, the morphs,
the laying, the spoils) took 100-200 ms in one tick here late in the game and stood next to the growth search in the first
part. Now seven parts: the look round, her growth, the Rootmaws and turtles, the fathers and morphs, the laying and spoils,
maturing and research, the army and spells: the same steps in the same order, each a tick or two later. The longest single
part (the morphs' spot search) is still one piece. It changes the Brood computer's timing by a tick or two (33-66 ms);
the benchmark player keeps the four parts.

### 5. Named, so the next log says where it went
`ai/build/air`, `ai/build/cwlinks`, `ai/build/order`, `ai/build/shared`, `ai/build/late` (the Clockwork computer's build
step), `ai/hall spot` and `ai/clock sites` (its next Clocktower's spot), `ai/spot search` (placing any building),
`ai/halls`, `ai/tier2`, `ai/turrets`. A match log from the phone with these will show which part of a long ai/build frame
is what. And the gear rings' dust loop skips uncarried units first (the same picture, ~1.3 ms less a frame drawn).

## The numbers

The minute 13:00-14:00 of the owner's match, this computer, SPEED (`perfmode:speed`), `--fixed-fps 60` (a game tick
every other frame; times per frame):

| | all off | 1-3 on (no attack-move, four parts) | all on |
|---|---|---|---|
| game tick, ms avg / p95 / p99 / longest | 61.2 / 102.6 / 148.7 / 607 | 54.4 / 93.4 / 142.7 / 416 | 50.3 / 91.8 / 134.9 / 389 |
| units, ms a frame | 17.49 | 14.82 | 13.58 |
| the game's own tick, ms a frame | 3.28 | 3.13 | 2.78 |
| computers, ms a frame | 5.80 | 5.52 | 5.29 |
| frames a second / 1% low | 26.7 / 5.1 | 29.8 / 5.8 | 32.1 / 6.1 |
| frames over 50 ms | 1,335 | 1,096 | 981 |
| processor time for the minute | 65.2 s | 60.2 s | 60.8 s |

(LOOKS with everything off gave 17.32 / 5.75 / 3.12 and a 61.0 ms tick: SPEED's earlier savings are in the drawing.)

The same pair again later, when the machine was less busy (every number about half the first pair's):

| | all off | all on |
|---|---|---|
| game tick, ms avg / p95 / p99 / longest | 32.5 / 56.8 / 83.1 / 623 | 29.2 / 50.7 / 78.6 / 187 |
| units, ms a frame | 9.16 | 7.95 |
| the gear network (game/gears), ms a frame | 0.28 | 0.20 |
| drawing the gear rings (gear draw), ms a frame | 0.54 | 0.26 |
| frames a second / 1% low | 50.7 / 7.8 | 55.6 / 10.6 |
| frames over 50 ms | 243 | 159 |
| the longest frame | 625 ms (gear draw 575: a new ring baked) | 189 ms (the Clockwork computer's next Clocktower spot) |

Both pairs together: the units' share -13% to -22%, the game's tick -10% to -18% on average, the gear network -29% to
-38%, the gear rings' drawing about halved, and the half-second "gear draw" freezes gone.

### The phone, estimated
His minute 16 (15 fps): units 399 ms a second, game 133 (gears 66), computers 102, buildings 91, the rest (drawing,
HUD, engine) about 275. With the measured shares (units 0.78, gears 0.72, the rest of the game 0.95, computers 0.91):
about 100-120 ms a second less, so about 16-17 frames a second where he had 15, and the 1% low no longer set by the gear draw
(700 ms) and the gear network (60 ms). The Clockwork computer's Clocktower search (ai/build 450 ms on the phone) and the
Brood computer's morphs search (about 120 ms here, ~350 there) are still long single frames.

Data: docs/perf/pl_speed_off.csv and pl_speed_on2.csv (the first pair), pl_speed_off2 / pl_speed_on3 (the second),
pl_full_off / pl_full_on (the whole games), each with its .md table.

## The same match
- Switches 1, 2 and 5: the trace of 13:00-13:30 from the save (every unit's place, health, order, every building, money,
  fog, every 5 s) is byte for byte the same with `perflategears:off perflatebake:off` and with them on.
- Switches 3 and 4 change the match on purpose: 3 only in SPEED, 4 the Brood computer's timing.

### A whole game with switches 3 and 4 on
The owner's match from 0:00 to 10:00 in SPEED, all on against all off (one game each, the same seed): it plays out a
little differently, as expected, and stays the same kind of game. At 10:00 the Brood had earned 7,633 (on) / 8,109 (off),
the Clockwork 11,319 / 10,746; armies 2,145 / 3,365 and 2,115 / 2,790 (one game each: the usual spread between two
games of a seed that drift apart). The game's tick over the 10 minutes: 9.1 against 11.9 ms on average, p99 44.6 against
50.8, longest 232 against 336; processor time in minute 10 37.1 s against 42.5 s.

## Tests

Each test was run with this branch as it is, and again with all four switches off when it did not pass cleanly:
- Passed: test_gear_graph, test_gear_mesh, test_gear_econ, test_gear_links, test_gear_levels, test_gear_rules,
  test_gear_save, test_gear_unlinked, test_gear_winddown, test_gear_press, test_gear_placement, test_gear_ai,
  test_gear_turn_match, test_ai_brood (the Brood computer with its seven parts: every timing check passes), test_save_job,
  test_clockwork_eco.
- The same failures with the switches on and off (not from this job): test_gear_turn (2: its "same scene twice, same
  hash" check, as docs/perf_phone.md found on 0.38.352), test_brood_new (1: "swamp round the rooted Mother", known),
  test_replay (2: old_replay_notes, speed_4x), test_cw_ai (2, known).
- The long tests end with "Aborted" when the program quits (exit code 134) with the switches off too and on main (0.38.410,
  test_ai_brood): not from this job. The short gear tests aborted at exit with the first version of the ring baking (a
  task never waited for); `Game._exit_tree` now waits for them and they end cleanly.
- The LOD (switch 3) only runs in SPEED; the tests run in LOOKS. It was checked in the SPEED runs above and in the whole
  games below.

## What is left
1. **The units** are still about 60% of a late frame. A unit's tick is spread over hundreds of small checks; the fighters
   (Spitters and Raptors attack-moving and attacking: half the units' time in this minute) fight and are on screen, so
   they tick every tick. The next steps would change the game more: a fighting unit's target search and pushing apart
   every other tick, or the unit tick's hot parts in C++ (a GDExtension, the web build too).
2. **The Clockwork computer's next-Clocktower search** (`ClockSites.pick` with its `check` of every candidate: enemy
   soldiers near, placement) runs again every 4 s while it saves for a hall: 80-90 ms here, ~450 on the phone. Keeping
   the pick longer changes its choice; making the pick itself cheaper (each cell's walk distances kept between picks)
   is the next step.
3. **The Brood computer's morphs** (`_nb_morphs`: the spots for the next Rootmaw or turtle, `_nb_expand_spot`,
   `RootmawSpots`) up to ~120 ms in one part; `BroodNew.count_of` (a walk over every unit, asked ~150 times a second).
4. **Drawing** on the phone: the HUD's spectator panels and `WorkerLabels` (a walk over every unit each frame while the
   mouse hovers: on a computer).
5. A match log from the phone with this build: the new ai/build parts and the gear draw will show what the phone does.

## Claude's choices (owner to confirm)
1. Calm units tick every other tick in SPEED only (the phone's default), never in LOOKS or online: a phone game plays out
   a little differently from the same seed on a computer, and depends a little on where the camera looks.
2. "Calm" includes attack-moving units with no target and no enemy unit in their blocks of the map (640 px): an army
   marching across the map off screen ticks at 15 a second until it nears the enemy.
3. The Brood computer thinks in seven parts by default (in every mode): its decisions come a tick or two later.
4. Until a new ring's picture is ready (a frame or two) it is drawn the old code-drawn way, and a new floor plate is not
   drawn: a flicker of a plain ring at most, once per ring size.
5. No balance number and no AI rule changed.

## How to run it
    godot --headless --fixed-fps 60 --script res://tools/perf_bench.gd -- dune_sea brood clockwork hard \
        seed:158737964 strat0:optimal strat:economy spectate minutes:13 savestate:/abs/late13.json
    godot --headless --fixed-fps 60 --script res://tools/perf_bench.gd -- resume:/abs/late13.json minutes:14 \
        perfmode:speed kinds spike:80 [perflategears:off perflatebake:off perflatelod:off perflatestages:off] [trace:FILE]
