# Smoke blink (branch smoke-blink)

The owner, 2026-12-06: "the firearms, cannons, any gunpowder smoke get blinky and choppy like lagging. Mostly it starts
blinking like the sprite is coming in and out." Later, from a phone video of his PC (60 frames a second): it shows mostly
when a puff is fading out: it gets fainter, then brighter and bigger again.

## The short answer

- It was NOT "too many frames" and not the computer being slow. The smoke costs 0.1 to 0.6 ms a frame.
- The main cause: the project has **physics interpolation on** (30 ticks a second), and the haze's MultiMeshInstance2D
  inherited it. The renderer then drew the haze halfway between the last two buffers, instance by instance. But the
  puffs are packed into the buffer in order, so when one puff dies (or is born), every puff after it moves one place:
  instance 40 is one puff in one buffer and another puff in the next. The renderer blended two unrelated puffs, or showed
  one buffer's puff one frame and the other's the next. Whole puffs jumped, faded and came back, came in and went out.
  This happens every time a puff ends, which is why it shows "when a puff is finishing", and on any frame rate
  (60 on his PC, 15 to 30 on the phone).
  Fix: the haze's two MultiMeshInstance2D nodes have physics interpolation OFF (they draw exactly the buffer they get).
  The smoke is the only MultiMesh in the game.
- Four smaller causes, also fixed:
  1. A shot's quick puff (the muzzle flash, then three painted puffs) was flipped frame by frame. On a phone at 15 frames a
     second each painting showed for one frame and the puff was removed while still a third visible. Now each painting
     blends into the next and the last one fades over 0.2 s more.
  2. The haze's density thinning changed every puff's strength all its life: a volley's new (still invisible) puffs
     thinned the old ones at once, then they thickened again. Now a puff's thinning is set once, when it is made.
  3. The alpha rate the shader carries a puff on with between ticks looked BACK a tick: fading puffs overshot and
     snapped back at the next tick. Now it looks forward (where the puff will be at the next tick). Puffs also grow on
     between ticks now (they grew in steps 12 to 20 times a second).
  4. A new puff waited for the ring's next slot: one long-lived puff there stopped every shot's smoke in a big battle
     while other slots were free, then it came all at once. Now any free slot is used, and the draw order of puffs never
     changes during their lives. Near the cap every puff ages a little faster, smoothly (was: "the oldest", a set that
     changed every tick).

Lives (2.3 to 4.1 s), levels, caps, sizes and how thick the cloud is are unchanged (the volley test's thickest square
5.1, was 5.7). The game's random numbers are untouched (test_powder_smoke's hash matches still pass).

## How it was measured

- tools/smoke_blink_probe.gd: 24 Musketeers, 3 Field Cannons and 2 Mortars a side firing for 30 s, filmed with a real
  renderer (xvfb, opengl3) at a fixed frame rate (15, 24, 30: `--fixed-fps` makes each frame that much game time, as on a
  slow phone). Every rendered frame: each haze puff's drawn alpha and spot, each quick puff's alpha, and the screen itself:
  a pixel that brightens then darkens (or the other way) in three frames is a flicker. `legacy` runs the old rules,
  `legacy interp` the old rules with only the interpolation fix.
- tools/test_smoke_blink.gd (the regression test): the haze stepped by hand at 60, 24, 15 frames a second (no puff
  steps over a limit in a frame, no dips, no flickering squares), a big battle on LIGHT (shots make smoke while there is
  room), quick puffs at each speed, and with a display two filmed checks: one cannon's puffs (never a step forward and
  back) and a busy cloud with puffs fading out and being born every frame (no puffs coming in and going out).
  Headless: `godot --headless --script res://tools/test_smoke_blink.gd`.
  Filmed: `xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 --script res://tools/test_smoke_blink.gd`.
  With `-- legacy` it fails (20 checks).

## Numbers

Screen flicker (per 1000 pixels a second; the same fight with the smoke OFF is about 41 to 48):

| | before | only interpolation off | after |
|---|---|---|---|
| THICK, 24 fps | 692 | 44 | 41 |
| LIGHT (the phone's), 24 fps | 263 | 42 | 42 |
| THICK, 30 fps | 104 | | 48 |
| FULL, 30 fps | 94 | | 48 |
| LIGHT, 15 fps | 94 | | 49 |
| THICK, 15 fps | 59 | | 47 |

Filmed fight in the test (a busy cloud, puffs ending every frame), brightness reversals a pixel in 45 frames:
60 fps (his PC) 4.3 before, 0.0 after; 24 fps 10.6 before, 0.0 after.
One cannon's puffs at 30 fps: 25 steps back in 30 frames before, 0 after.

Per puff (30 s firefight): puffs that faded and came back by over 0.03: 221 to 430 before (up to 0.27 alpha), 0 after.
Biggest step of a puff's alpha in one frame on LIGHT at 15 fps: 0.196 before, 0.102 after.
Quick puffs removed while still more than 0.1 visible: 384 of ~520 at 15 fps and 436 at 24 fps before, 0 after.
Big battle on LIGHT (80 shots a second over the field): 94 of 1,597 shots made no smoke while the cap had room before, 0 after.

Cost (the smoke's own work a frame, this machine): THICK 0.20 ms at 60 fps (was ~0.48), the same or less at every
level and frame rate. A quick puff now has a second sprite while it blends (about 15 at once in a fight).

## Pictures (docs/shots/smoke_blink/)

- haze_24fps_8_frames_before_top_after_bottom.png: 8 frames in a row of the same firefight; before, the puff at the
  top left comes and goes; after, it stays and drifts.
- flicker_map_24fps_before_left_after_right.png: magenta where pixels flickered over 45 frames (3.46 a pixel before,
  0.20 after).
- quick_puff_15fps_before_top_after_bottom.png: one shot's quick puff as a phone at 15 fps draws it: before four hard
  paintings and gone at 0.35; after blended and faded to nothing.

## Files

scripts/powder_smoke.gd (interpolation off, thinning set at birth, forward alpha rate, growth in the shader, free slots,
smooth ageing near the cap; `legacy` / `interp_fix` only for the tools), scripts/effect.gd (the quick puff blends:
Effect.BLEND, FADE_TAIL), tools/smoke_blink_probe.gd, tools/test_smoke_blink.gd, tools/test_powder_smoke.gd (reads the
newest puff by `last`).

## For the owner to check

1. The quick puff now lingers 0.2 s longer while it fades (it used to vanish). Say if it should be shorter.
2. Physics interpolation is on for the whole game; the smoke was the only MultiMesh, so nothing else had this problem.
