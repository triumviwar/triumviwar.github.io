# Late-game lag and stutter (perf-late-game)

The owner, 2026-11-30: "the game stuttering a lot, the lag of many units in the game specially with the zoomed out
vision, do you think there is a solution for this?"

His log: docs/playtest_reports/2026-11-30/frostfang_match_log.txt (v0.38.286, Frostfang, seed 1606252240, a Hard Crown on
SIEGE PUSH against a Hard Brood on SPITTER TIMING, watched on his desktop computer, mostly zoomed out).

## The short answer

- Yes, there is a solution for the stutter, and it is in. The worst of it was not the units being slow. It was what the
  game did when it fell behind.
- The game works out its battle 30 times a second, in steps called ticks. When one picture took a quarter of a second, the
  engine ran up to 8 ticks in the next picture to catch up. That picture took even longer, so the next one ran 8 ticks
  again. His log shows exactly that: 6.8 ticks a picture at 12:00, so 4 pictures a second, each one a frozen quarter
  second.
- Now a picture runs at most 2 ticks, and only 1 while the computer is overwhelmed. When a battle is more than the
  computer can work out in real time, the game now runs a little slower than the clock, and the picture keeps coming
  smoothly. On a computer like his (simulated here) that is about 13 pictures a second instead of 2 or 3, and the longest
  freeze is about a quarter of what it was.
- It is a setting: Settings > GAMEPLAY > WHEN THE GAME IS BUSY. SLOW DOWN is the new default. KEEP UP plays as before.
- The work itself is also a little lighter: units hacking at walls, the look under the mouse, the tooltips, the
  silhouettes of hidden units, and the interface's own checks. Together about 5 percent of the processor time in a late
  battle, and the interface's share is about a third smaller.
- The matches play out exactly the same, unit for unit. That was checked on a whole 11-minute match, on the late battle,
  and on three of the big stress battles.
- What it does not do: it does not make a 300-unit battle run at full speed and 30 pictures a second on his computer. The
  units' own work is still most of the time, spread over hundreds of small checks. That needs bigger changes, listed at
  the end for the owner to choose.

## What his log showed

- Minutes 1 to 7: 47 to 60 pictures a second.
- Minute 8: 30. Minute 10: 24. Minute 11: 9. Minutes 12 and 13: 4 to 5. After that about 18.
- At 12:00 there were about 250 to 300 units on the map.
- Each second of the game, the units' own work took about 560 milliseconds on his computer. The two computer players
  about 130. The rest of the game about 70. The fog, the unit grid, the interface, the silhouettes and the replay about
  20 to 30 each.
- So the game needed about 900 milliseconds of work for every second of play. Only 100 milliseconds were left for
  drawing. That is why it fell into the catch-up spiral.
- Drawing itself was small: about 3 milliseconds a picture.

## How it was measured

- The same match was played again here: Frostfang, the same seed, the same sides and plans, both sides played by Hard
  computers (tools/perf_bench.gd). It does not play out exactly as his did, because his game ran with sound and music,
  which go by the wall clock. But it grows the same way: 302 units at 13:00, with a big fight in the 14th minute.
- A save at 13:00 is the late battle in one minute of play, so every change was measured on the same minute, 13:00 to
  14:00, about 300 units, with the camera zoomed all the way out (zoom 0.55), as he watches.
- This cloud computer runs the game's code about twice as fast as his. The previous jobs measured that too
  (docs/perf_late_brood.md).
- New in tools/perf_bench.gd:
  - zoom:Z holds the camera at a zoom.
  - slow:K makes every game tick take K times as long, to stand in for a slower computer. slow:2 is about his computer.
  - render:MS adds that many milliseconds to every picture, for the drawing a graphics card does.
  - cap:N forces the most ticks in one picture. cap:auto uses the new rule even in a test run. cap:0 is the old rule.
  - Without --fixed-fps the run goes in real time, as when playing, and a "PERF pace" line each minute says how many
    pictures a second, how many ticks a picture, and how fast the game went against the clock.
  - linger:S keeps the program running S seconds after the report, for the script profiler
    (tools/gd_script_profiler.py).

## The numbers

### His computer, simulated (slow:2 and 15 ms of drawing a picture, real time, zoomed out, 13:00 to 14:00)

| | before | after |
|---|---|---|
| pictures a second | 2.4 | 13.9 |
| 1% low (the worst moments) | 1.2 | 5.8 |
| the longest picture | 966 ms | 242 ms |
| game ticks in one picture | 8 | 1 (2 at most) |
| how fast the game went | 64% of real time | 48% of real time |

- The game goes slower than real time either way: his computer cannot work out this battle at full speed. Before, it got
  there in frozen jumps. Now it goes a little slower and keeps moving.
- With at most 2 ticks a picture all the time (cap:2), it was 8 pictures a second at 53% speed. Letting it drop to 1 tick
  a picture while overwhelmed is better: the same speed, nearly twice the pictures.

### This computer, about a normal desktop (render:10, real time, zoomed out, 13:00 to 14:00)

| | before | after |
|---|---|---|
| pictures a second | 18.9 | 23.9 to 25.7 (two runs) |
| 1% low | 5.1 | 9.1 to 9.2 |
| the longest picture | 334 ms | 140 to 163 ms |
| game ticks in one picture | 1.6 (8 at most) | 1.0 to 1.1 (2 at most) |
| how fast the game went | 100% | 87 to 89% |

- Even on a fast computer the old rule made the late battle stutter: pictures with 8 ticks in them, a third of a second
  long.
- 24 to 26 pictures a second, not 30. Closer, but not there. (A real-time run differs a little each time: the battle
  itself plays out differently when the game slows, so two runs are shown.)

### A phone, simulated (slow:4, 30 ms of drawing)

Here "before" is this job's code with the old rule (cap:0): the difference is only the rule.

| | old rule | new rule |
|---|---|---|
| pictures a second | 1.1 | 7.2 |
| 1% low | 0.7 | 3.0 |
| the longest picture | 1,571 ms | 495 ms |
| game ticks in one picture | 8 | 1 |
| how fast the game went | 30% of real time | 24% of real time |

- A phone cannot play a 300-unit battle well either way. But it goes from a slideshow with second-and-a-half freezes to
  a slow, steady picture.

### The game's own work, one minute (13:00 to 14:00, a fixed 60 pictures a second, no drawing)

Zoomed all the way out (zoom 0.55):

| | before | after |
|---|---|---|
| processor time for the minute | 52.4 s | 49.8 s |
| units, ms a picture | 7.42 | 7.14 |
| the game's tick, ms (average) | 23.2 | 22.6 |
| the interface (HUD), ms a picture | 0.50 | 0.36 |
| its looks (hud/look), ms a picture | 0.33 | 0.19 |
| the tooltip check, ms a picture | 0.13 | 0.06 |
| silhouettes, ms a picture | 0.41 | 0.25 |

At the normal zoom (1.5):

| | before | after |
|---|---|---|
| processor time for the minute | 47.0 s | 45.1 s |
| units, ms a picture | 6.68 | 6.50 |

- These are small, 3 to 5 percent, and the measuring noise is about 2 percent. The big change is the first one, the
  ticks a picture.
- Zoomed out costs more than zoomed in: 52 seconds of work against 47 for the same minute. Every unit is on screen, so
  every unit's picture is stepped and its bars are checked. That is the "zoomed out" lag he noticed.

## What was done

1. WHEN THE GAME IS BUSY (new: scripts/tick_pace.gd, Settings.busy_slow, Settings.steps_cap). Every picture, the game
   looks at how long the last picture took and how much of it was the game's ticks.
   - Normally a picture may run 2 ticks (more at a faster game speed), so a short hitch is caught up at once.
   - When the last picture took over 50 ms and the ticks were most of it, the computer is overwhelmed: 1 tick a picture.
   - When a picture is slow because of the drawing (a slow graphics chip), it keeps 2 ticks, so the game keeps its pace.
   - Never on a program with no screen: the ranked match server and the study tools keep the engine's own rule.
   - A tick is always 1/30 of a second of game time, so the match itself is the same. Only how many come in a picture
     changes.
   - Online, the host's game is the one that slows; everyone sees the same match.
2. Units hacking at a walled base (Game.blocking_wall). Every melee unit asks twice a second "is an enemy wall in my
   way?". It looked at every building on the map. Now the walls and gates are listed once a tick with their places, and
   the far ones are passed over at once. The same wall is found.
3. "Can I walk there?" (Unit._walk_reaches_point). A crowd at a wall asked the pathfinder the same question for the same
   cells many times a tick, a third of a millisecond each. The answer for a side, from a cell to a cell, is now kept for
   the rest of that tick, while the pathfinder's map stays the same.
4. What is under the mouse (Game.entity_at): the cheap test first, so most units are passed over without working out how
   high their body is drawn, and buildings are tested for the click before anything else. The same pick.
5. Tooltips (the HUD's tooltip check): what lies under a mouse that stays put over the map, with the camera still, is
   looked up again 5 times a second, not 20. The interface's own buttons and panels under the mouse are still looked at
   every time.
6. The interface's own looks (the counters, the panels, the command card's timed rebuild): 10 times a second, not 20,
   once there are 160 units on the map. A click, a key or a touch is still answered at once, and a moving mouse still
   moves the highlights every picture.
7. Silhouettes of hidden units (the outline drawn over a building that hides your unit): half as often when zoomed far
   out, and not looked for at all when you watch computers with no unit selected (there is nothing to find then).
8. Each unit's bars and ring (Unit draw key): on screen, half the units check them on one tick and half on the next. A
   bar follows a thirtieth of a second later. Zoomed out, every unit is on screen, so this halves that check.

## The game plays out the same

- tools/perf_bench.gd trace:FILE (every unit, building and resource every 5 seconds):
  - the whole match from the start to 11:00 (Frostfang, the owner's seed): identical before and after;
  - the late battle, 13:00 to 14:00, zoomed out: identical (2.6 MB of state).
- tools/stress_swarm.gd trace:FILE, before and after: melee (200 Raptors a side), grubs (600 units) and muskets: all three
  identical.
- One thing found on the way, not changed: the camera's zoom changes how a match plays out. The same save played zoomed in
  and zoomed out ended with different armies. Most likely some effects drawn only on screen take a random number from the
  game's own stream (an overloaded Clockwork unit's sparks do), so what is on screen shifts the dice. That is older than
  this job and was not chased down here. It does not matter for a player,
  but a study must keep the zoom the same to compare two versions.

## Tests

- New: tools/test_tick_pace.gd, the rule for ticks a picture (11 checks): PASS.
- The game boots with no SCRIPT ERROR.
- Pass: test_settings_tabs (the new row in GAMEPLAY), test_hud_pass, test_worker_labels, test_egg_tooltips,
  test_flyer_pick, test_mount_select, test_cursor_sets, test_wall_stuck, test_wall_diag, test_sire_reach,
  test_ai_expand_wall.
- test_pathing (9 checks), test_limber_gate, test_ai_wall_vs_rush ("Barracks and Powder Mill by 75 s", 2 checks): run
  with --fixed-fps 30 as they ask. test_limber_gate passes; test_pathing's 9 failing lines are word for word the same on
  origin/main; test_ai_wall_vs_rush's failure is a known one on main (CLAUDE.md, perf_late_brood).
- Fail the same way before and after (run on origin/main too): test_settings_tabs "achievements expected" (2 checks),
  test_fog_ghosts (3 Brood checks), test_brood_controls ("a grub behind a Crown Town Hall too").

## What is left

- The units are still most of the work: about 15 of the 23 milliseconds of a late tick here, and about twice that on his
  computer. It is spread over hundreds of small checks (moving, pushing neighbours apart, looking for targets, the Brood's
  own needs, the pictures). The script profiler showed no single big piece left. Three previous jobs reached the same
  place.
- So 30 pictures a second at full speed in a 300-unit battle on his computer needs the units' work cut to about a third.
  That means changing what the game does, so matches would no longer play out exactly as before. Options for the owner:
  - A lighter tick for units that only stand: rooted Mound Turtles and Rootmaws, idle soldiers far from any enemy. They
    would think every second or third tick instead of every tick.
  - Pushing neighbours apart less often in a big crowd (every fourth tick instead of every second).
  - A lower tick rate for the whole game in a huge battle (20 a second instead of 30).
  - Each of these would be measured and switched like the AI changes, and kept only if the games still feel the same.
- The two computer players are about a sixth of a late tick (about 4 ms here, the Brood computer the most). Another job
  works on the Crown computer at the same time, so it was left alone here.
- The gold expansion marks still make a pause of about 80 ms here when a Crown hall is built or lost
  (ExpansionSpots, CrownSites.pick). Once or twice a minute.
- The replay recorder (FULL) takes about 20 ms a second on his computer. REPLAY RECORDING MIXED is much lighter.

## How to run it

    godot --headless --fixed-fps 60 --script res://tools/perf_bench.gd -- frostfang crown brood hard strat0:siege \
        strat:spitter seed:1606252240 minutes:13 savestate:/abs/late13.json
    godot --headless --fixed-fps 60 --script res://tools/perf_bench.gd -- resume:/abs/late13.json minutes:14 zoom:0.55 \
        [trace:FILE]
    godot --headless --script res://tools/perf_bench.gd -- resume:/abs/late13.json minutes:14 zoom:0.55 slow:2 \
        render:15 cap:auto        (his computer; cap:0 for the old rule)
