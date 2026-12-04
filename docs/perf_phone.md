# perf-phone: frames on a phone (0.38.353)

The owner, 2026-12-04 10:50: "It is on the phone, is it possible to get the frames better?" His phone: a Samsung Galaxy
A15 5G (Dimensity 6100+, Mali-G57). The match: computers only, Clockwork (Hard, Balanced) v Crown (Hard, Timing attack),
Cinder Steps, seed 1090362156, 0.38.351, watched with VIEW: Free · all vision, the AI STORY, PRODUCTION and ARMY &
STRUCTURES panels open. Its log: `docs/shots/owner_2026_12_04/match_log_cinder_steps.txt` (copied from branch
crown-wave-guns).

## 1. "Device: computer" on a phone

`Settings.device` is not the hardware: it is the CONTROLS picked on the first page ("Where are you playing? COMPUTER /
MOBILE"), and the match log printed it as `Device:`. The owner's phone was set to COMPUTER controls (mouse and keyboard:
he picked it, or picked it once and kept it). The game did know it was an Android app where it asked the hardware: his log
has `replay/key` lines, i.e. REPLAY RECORDING MIXED, whose default goes by `Settings.phone_device()` (`OS.has_feature
("mobile")`). But nothing else in the game had a phone default for speed, and one thing went by the controls: the match log
asked the renderer to MEASURE every frame's drawing time on "computers" (`Settings.pc()`), the measuring itself a cost
the comment says phones should not pay. His phone paid it.

Changed:
- `Settings.phone_hw()`: the hardware, whatever the controls: the Android/iOS app (`OS.has_feature("mobile")`, OS name)
  or a browser on a phone or tablet (the web build's `web_android` / `web_ios` features). `Settings.hw_text()` says it in
  words. Every new speed default goes by `phone_hw()`, never by `pc()`.
- The match log's line: `Device: phone/tablet (Android app, <model>) · controls: computer · SPEED (auto) · render full`
  (hardware, controls, the speed mode below).
- The render-time measuring is off on phone hardware (was: off only with MOBILE controls).
- The device page says "This is a phone or tablet: MOBILE is made for it." on phone hardware (the choice is still the
  player's).

Both builds were checked in the code: the APK has the `mobile` feature; the web build in a phone's browser has `web`
plus `web_android` / `web_ios` (Godot 4.x web export features), so `phone_hw()` is true there too.

## 2. What was slow

The owner's minute lines (per second of play, on the phone) at 9:00, 116 units, 59 buildings, 19 fps, 1.2 game ticks a
frame (22 ticks a second instead of 30: TickPace slows the game when the ticks are most of a long frame):

| part | phone ms/s | same part, this computer, ms per game tick or frame | phone / computer |
|---|---|---|---|
| units | 314 (14.3 a tick) | 4.2 a tick | 3.4x |
| buildings | 131 (6.0 a tick) | 1.4 a tick | 4.3x |
| AI | 104 (4.7 a tick) | 1.5 a tick | 3.1x |
| game (fog, gears, grid...) | 82 (3.7 a tick) | 1.2 a tick | 3.2x |
| HUD (hud + hud draw) | 94 (4.9 a frame) | 0.96 a frame | 5x |
| silhouettes | 19 | 0.19 a frame | |
| the rest (drawing, the engine) | about 12 ms a frame | | |

So the phone is about 3.5 times slower than this machine (2 cores of a cloud computer) at the same work, and the work is
the simulation: units, buildings, the computers and the game's own tick are ~29 ms of each game tick on the phone. Earlier
jobs (swarm-perf, perf-units, perf-late-game, ai-perf-all) already took the cheap savings out of those: the unit tick is
spread over dozens of small parts (the order 21%, moving 19%, the turning gears 18%, the checks before the order 16%,
animation 15%: measured once with temporary zones, `u/*`, not kept), none of which can be skipped without changing how the
match plays out.

The long freezes (worst frames 500-640 ms, 1% low 6 fps) were not the units:

| freeze on the phone | what | here |
|---|---|---|
| 437, 224, 208, 182, 141 ms | **expansion marks**: the gold marks of every side worked out again when a side's halls changed (watching: every side) | gone in SPEED (below) |
| 640, 300, 299 ms (ai/build) | the Clockwork computer's search for a Regulator that links two gear networks (`AICwLinks.find`: up to 2,500 cells, each asked `placement_problem` and `nets_joined`); a Clocktower site search | faster when a joining spot exists (below); the "stepping stone" case is still a long tick |
| 372 ms (ai/workers) | the Crown computer planning a walled expansion (`AIExpandWall`) | left |

## 3. What changed

All of it keeps the match exactly as it was: the seeded match was played with and without the changes and its trace (every
unit's place, health and order, every building, every side's money and fog, every 5 s: `tools/perf_bench.gd trace:`) is
the same to the byte, in SPEED and in LOOKS (base 0.38.352 in a separate worktree of main v this branch, 10 minutes,
12,616 lines).

### SPEED OR LOOKS (Settings > DISPLAY; `scripts/perf_mode.gd` PerfMode)
AUTO (the default) = SPEED on phone hardware, LOOKS on a computer. `-- perfmode:speed` / `perfmode:looks` for the tools.
LOOKS is the game as it was. SPEED:
- the HUD looks at what it shows 5 times a second in a big game (was 10), and the layers whose numbers change every tick
  (the top bar, the spectator's PRODUCTION, ARMY & STRUCTURES and AI STORY panels, the groups) are drawn again at most
  every 0.4-0.5 s. A click, a key, a touch or the mouse over them still redraws at once (`Hud._urgent`, `_moved_check`).
- the gear rings on the ground are drawn again every other tick (15 times a second; `PerfMode.GEAR_REDRAW_TICKS`), and
  their drawing is now its own counter, `gear draw`.
- the silhouettes of units hidden behind buildings are looked for 5 times a second (was 10).
- every unit steps its pictures 10 times a second (`Game.anim_speed`; LOOKS: 15, 10 only in a big battle on screen).
- the gold expansion marks are not worked out again while watching (they keep the start's rating; a taken spot still goes),
  and while playing only when you are placing a hall (`ExpansionSpots._speed`).
- the powder smoke is LIGHT unless the player chose a level (was THICK by default everywhere).

### For everyone (the same picture, less work)
- `AICwLinks.find`: the cells are asked nearest the middle first and the first that joins both networks is the answer (the
  answer it always was: the nearest, the first in row order among equals); the stepping stones are looked for only when no
  cell joins, as before, reusing what was already asked.
- `GearNet.band_at` / `band_maybe` without a new Rect or an empty Array for every unit near a ring; `GearTurn.tick` carries
  a unit by the band it has already found (`GearNet.carry_on`) instead of looking it up again.
- a Mainspring's coil gauge eases only while in view (out of view the bar draws the exact fill itself).

### RENDER RESOLUTION (Settings > DISPLAY)
FULL (default everywhere) or REDUCED: the root window's content scale mode VIEWPORT instead of CANVAS_ITEMS, so the whole
picture is drawn at the game's own size (1280 x 720 widened to the screen's shape: on a 2340 x 1080 Galaxy A15 about 1560 x
720, ~45% of the pixels) and stretched. For a weak graphics chip; text is a little softer. Left FULL on phones too: the
owner's log shows the processor, not the graphics chip, is what's short (drawing ~4 ms of a 52 ms frame), so it would
soften the text for little.

## 4. Numbers

This machine, headless, the owner's match (`tools/perf_bench.gd -- cinder_steps clockwork crown seed:1090362156
strat0:balanced strat:timing spectate --fixed-fps 60`), base 0.38.352 v this branch in SPEED. Per frame at 60 frames a
second (two frames a game tick); the machine's noise is about ±10% minute to minute (minute 10 below is within it).

| minute | fps base -> SPEED | 1% low | worst frame ms | cpu s a minute | HUD (hud + hud draw) ms/frame | silhouettes | expansion marks |
|---|---|---|---|---|---|---|---|
| 4 | 348 -> 405 | 84 -> 89 | 20 -> 21 | 10.3 -> 8.8 | 0.61 -> 0.42 | 0.08 -> 0.05 | 0 |
| 6 | 234 -> 272 | 46 -> 62 | 95 -> 28 | 15.4 -> 13.2 | 0.76 -> 0.52 | 0.06 -> 0.03 | 0.03 -> 0 |
| 7 | 188 -> 228 | 44 -> 55 | 45 -> 26 | 19.1 -> 15.7 | 0.85 -> 0.56 | 0.10 -> 0.06 | 0 |
| 8 | 166 -> 188 | 31 -> 36 | 228 -> 260 (cwlinks, stepping stone) | 21.5 -> 19.0 | 0.84 -> 0.58 | 0.15 -> 0.09 | 0.01 -> 0 |
| 9 | 143 -> 169 | 25 -> 36 | 139 -> 99 | 25.2 -> 21.4 | 0.96 -> 0.62 | 0.19 -> 0.12 | 0.09 -> 0 |
| 10 | 138 -> 139 | 31 -> 33 | 58 -> 49 | 26.0 -> 25.9 | 0.94 -> 0.71 | 0.10 -> 0.07 | 0.01 -> 0 |

LOOKS (a computer's default) against the base: the same within the noise at every minute (m9 cpu 25.2 -> 26.3, m7 19.1
-> 17.4): not worse on computers. SPEED against LOOKS on this branch (the switch alone, same code):

| minute | fps LOOKS -> SPEED | 1% low | cpu s a minute | gear draw ms/frame | HUD ms/frame | silhouettes |
|---|---|---|---|---|---|---|
| 6 | 238 -> 272 | 53 -> 62 | 15.1 -> 13.2 | 0.06 -> 0.03 | 0.73 -> 0.52 | 0.06 -> 0.03 |
| 7 | 207 -> 228 | 41 -> 55 | 17.4 -> 15.7 | 0.07 -> 0.03 | 0.78 -> 0.56 | 0.09 -> 0.06 |
| 8 | 162 -> 188 | 32 -> 36 | 22.3 -> 19.0 | 0.15 -> 0.07 | 0.87 -> 0.58 | 0.15 -> 0.09 |
| 9 | 137 -> 169 | 24 -> 36 | 26.3 -> 21.4 | 0.25 -> 0.11 | 0.98 -> 0.62 | 0.20 -> 0.12 |
| 10 | 133 -> 139 | 30 -> 33 | 27.0 -> 25.9 | 0.14 -> 0.07 | 0.99 -> 0.71 | 0.11 -> 0.07 |

Data: docs/perf/perf_phone_base.csv (0.38.352), perf_phone_looks.csv, perf_phone_speed.csv (and their .md).

Spikes in the same match (this machine): expansion marks 137 ms at 8:38 and 93 ms at ~5:10 -> none; ai/build (cwlinks,
stepping stone) 228 ms at 7:38 -> unchanged (254-323 ms in the runs: noise); ai/workers (the Crown's walled expansion) 105
ms at 4:06 -> unchanged.

### The phone, estimated
Not measured on a phone (none here). Estimated from the owner's own minute 9 (above) and the measured changes: per frame on
the phone at 1.16 ticks a frame, ticks 33 ms, HUD 4.9, silhouettes 1.0, other drawn parts ~1, the rest ~12.5 = 52.6 ms
(19 fps). With SPEED: the HUD 0.65 of it (3.2 ms), silhouettes 0.6, the units' pictures at 10 Hz (~5% of the units'
tick), the gear rings half as often: about 47-48 ms, **about 21 fps at 9:00-10:00 (was 19), the 1% low no longer set by
the expansion marks' 200-440 ms freezes**; the AI's long ticks (300-640 ms, rare) stay. The 30 fps asked for is NOT
reached: at 22-30 game ticks a second, the simulation alone is 29 ms a tick on that phone, and it can't be cut without
changing how the match plays (or without moving it off GDScript).

## 5. What's left (proposals)
1. **The simulation's cost** (~85% of a frame on the phone late in a big game): what would move it is structural: units
   standing at work ticking less often (a gathering worker 10 times a second; changes the match by a little: needs the
   owner's yes and a measure), the turning gears' carry asked per ring instead of per unit, or the unit tick's hot parts in
   C++ (a GDExtension; the web build too). Each is a job.
2. **The Clockwork's link search** when no single Regulator joins two networks (the stepping stone): a cheap bound (a cell
   too far from both networks for any ring or shaft to reach can't step) would skip most of the 2,500 cells. Needs care
   with the cliff shafts' reach; measured with the trace.
3. **The Crown's walled-expansion plan** (`AIExpandWall`, 105 ms here, 372 on the phone): the same kind of search.
4. **A phone test**: the owner's next match log on the phone has the hardware line and `gear draw`; a log from the same
   match with SPEED and LOOKS would replace the estimate above. RENDER RESOLUTION REDUCED is worth one try (if the
   "drawing: graphics card" part of his slow frames grows on a bigger battle, it helps there).
5. The powder smoke's default on a computer is still THICK (the owner's experiment); unchanged.

## Claude's choices (owner to confirm)
1. SPEED is the default on phone hardware even with COMPUTER controls (the owner's case); the controls are left as picked.
2. The top bar and the spectator panels at 2 updates a second in SPEED (numbers and the panels lag up to half a second).
3. The units' pictures at 10 steps a second in SPEED (a little less smooth walking up close).
4. Watching in SPEED, a side's gold expansion marks keep the start's rating (a new hall elsewhere doesn't move them).
5. RENDER RESOLUTION stays FULL by default on phones (the processor is the limit, not the graphics chip).
6. The powder smoke LIGHT by default in SPEED (a chosen level always wins).

## Tests
- The seeded match's trace (10 minutes, every unit, building, money and fog every 5 s): identical on 0.38.352, this branch
  in LOOKS and this branch in SPEED (`perf_bench.gd ... trace:`).
- tools/test_gear_links.gd: 0 failures (AICwLinks.find's new order).
- tools/test_expansion_spots.gd: ALL OK (one run failed Highmoor's 4-player Clockwork ring, 5 of 8 laid: the test's 4-player
  start layout is random (no seed); the rerun and 0.38.352 pass).
- tools/test_gear_turn.gd: its "the same scene twice gives the same hash" check fails on 0.38.352 too (not from this job).
- tools/test_hud_pass.gd: no script error.
- A rendered run (xvfb, opengl3, SPEED, spectating) for 40 s: no script error.
