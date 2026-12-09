# Brood ramp block (job brood-ramp-block)

The owner's idea (2026-12-06, from his 13-minute game v a Hard OPTIMAL Brood on Border March, where his Horsemen rode up
into the Brood's main at 4-6 min and killed 24 grubs and creatures for one loss): the Brood has no buildings, but some
creatures ROOT. Let the Brood computer narrow its main's ramp with a rooted creature, keep a grub there, and the moment it
sees Horsemen coming the grub roots or morphs into something that closes the last gap, locking the riders off the high
ground (a Zerg or Protoss wall-off). It opens again when the riders are gone, so its own army can leave.

## 1. Can a rooted creature close a ramp?

Yes, and nothing new was needed.

- A rooted Brood creature is a building on the grid: its footprint's cells turn solid (`BroodRoot.footprint_on`); no
  enemy walks through them (only its own side's creatures may walk out through them when they are boxed in).
- The **Mound Turtle** is the one creature allowed to root on a ramp (`BroodRoot._place_problem`: "only a Mound Turtle
  roots across one"), and its footprint is 3 x 3 tiles, "wide enough to close a 3-wide ramp either way" (Defs.NB "fp").
  Every ramp in the map pool is 3 tiles wide.
- A grub turning into a turtle closes the ramp **at once**: the cocoon takes the footprint the moment it is laid
  (`BroodRoot.cocoon`), not when it opens 25 s later. A turtle that is already walking closes it at once too: when it
  starts to root its footprint is taken immediately (`BroodNew.on_root`).
- Price: 100 food (a turtle), affordable by 3:00. Rooted it also gives its usual 12 supply.

So the owner's two-piece wall (a creature narrowing the ramp to one tile, a grub closing the last tile) is one piece
here: one turtle covers the whole ramp. The "narrowed ramp" is the grub (later the walking turtle) standing on the spot
while it is open: a unit, so it blocks no path.

**Which maps:** every map in the pool. `tools/probe_ramp_spots.gd` looks for the one 3 x 3 turtle footprint that cuts each
main off from its ramp's foot (a flood fill from the main's side with that footprint taken out, 46 tiles round the hall):
all 19 two-player maps have one, for both starts, the whole footprint on the ramp (9 ramp cells). A main with a second
way up or a wider ramp would simply get no ramp block (the code checks every game).

## 2. What the computer does (scripts/ai_brood_ramp_block.gd)

Normal and up, skirmish only (no campaign mission, no benchmark player). Hooked into the Brood computer's think
(`AIBroodNew._nb_think_stage` part 1, `rbk().tick`).

1. **The gate spot**, found once a game (`static_spot`).
2. **The grub** (three ways were built and measured, section 3). As switched on now (`rampblock:on`): nothing waits;
   when riders are seen coming (step 3) the nearest grub in the main runs to the spot and turns into the turtle there.
   The owner's own version (`rampblock:post`): once riders are read or seen (the Brood's own rider read, `_riders_on` /
   `riders_about`), a grub from the main leaves work and waits on the spot, and turns into the turtle the moment they are
   seen. Not while an enemy fighter is seen within 12 tiles of the spot, and
   not for 60 s after a posted grub or the gate turtle was killed (the first build walked a new grub into the riders every 5 s: 18 lost in
   one game).
3. **Shut**: riders seen within 40 tiles of the ramp, the Brood's warriors at home worth less than 1.25 times those
   riders, and no enemy army (fighters that are not riders) at the ramp: the grub turns into a Mound Turtle on the spot.
4. **While shut**: its own fighters by the gate going for an enemy outside are pulled back toward the Mother (in the first
   build they stood at their own turtle and were cut down or shot from below: 30 Raptors lost there in one game). The
   shut main is not a "pocket" for `BroodLayout` (otherwise its creatures would be walked out through the turtle, and
   the turtle uprooted to free them).
5. **Open** (the turtle uproots, 2.5 s, and stands on its spot, walking): no rider seen near for 25 s and one of its own
   wants through (a wave, or a creature inside sent out / outside sent in); or its warriors at home are worth 2 times the
   riders; or an enemy army is at the ramp (the Brood's creatures can't fight over their own turtle: a wall an enemy army
   stands under helps the army).
6. **Shut again**: riders again, the walking gate turtle roots where it stands, at once.

The grub and the gate turtle are `held` (`AIBroodNew.held`): the rest of the computer leaves them alone (the morph
picker, the grubs-against-riders runs, the harass, the supply turtles, the layout's unstick).

Switches: **`rampblock:on`** turns it on (it is OFF by default: see the verdict); with it, `rampblock:post` (the grub
waits on the ramp: the owner's version), `rampblock:ready` (the turtle grown across the ramp as soon as riders are read,
before they come), `rampblock:early` (post the grub v the Crown from 2:00 even before a rider is read), `rampblock:keep`
(keep the turtle's 100 food from 3:00 while the grub waits).

**Two engine fixes** came out of the pictures and are ON for everyone (`scripts/game.gd`, `scripts/unit.gd`): a unit
standing where a building or a rooted creature is put down is moved to the nearest free cell it can WALK to without
crossing a cliff (`Game.nearest_free_reach`; before, the nearest free cell anywhere, so a unit at a ramp's foot could land
up on the main); and a unit "squeezing" out of a small pocket (`Game.escape_point`, the last resort for a unit shut in)
never squeezes through another side's rooted Brood creature (in a staged test Horsemen shut in between the gate turtle and
another turtle squeezed through the gate onto the main). The second means a unit shut in by enemy creatures stays shut in
until it breaks one (it can attack them).

## 3. Measured

`tools/study/brood_ramp_block.py`: Hard OPTIMAL v Hard OPTIMAL to 10:00 on the six parity maps, the Brood on spot A and B
in turn, every game played in every arm (the same seeds). 10 games v the Crown (which opens its Horseman rush v
the Brood), 4 v the Clockwork. Data in `docs/brood_ramp_block/data/`. Score as the earlier studies: income + 2 x army; g =
log of the Brood's score over the enemy's.

### With the grub on post (the owner's version)

| v | games | the Brood's g, on minus off | better / worse | won or led (off / on) | grubs lost to riders (off / on) | everything lost to riders (off / on) | income 6:00 / 8:00 (on / off) |
|---|---|---|---|---|---|---|---|
| Crown | 10 | -0.21 (t -3.2) | 1 / 7 | 2 / 0 | 51 / 48 | 140 / 86 | 0.93 / 0.85 |
| Clockwork | 4 | -0.05 | 0 / 1 | 0 / 0 | 0 / 0 | 0 / 0 | 1.03 / 1.01 |

- **It works as a wall**: it shut in 8 of 10 games v the Crown (first shut 6:36 to 9:30), 1 to 5 times a game, 27 to 84 s
  in all; **no rider was ever inside when it shut** (the 23 riders it saw coming were all shut out), and the Brood lost 40% fewer
  creatures to riders (86 against 140).
- **But the Brood did worse**: 7 games of 10 worse, none won or led (2 without), income 15% lower at 8:00. The grub on
  post leaves work from the rider read (~3:00) for the rest of the game, and the Brood's economy at 3:00-4:00 is small:
  one grub of 17 at 4:00, compounding (workers at 4:00 / 6:00 / 8:00: 16.9 / 28.0 / 43.8 with it, 17.8 / 30.9 / 48.0
  without). The turtle's 100 food goes too, and opening drops its 12 supply.
- **Grubs lost to riders did not change** (51 against 48): the grubs the Crown computer's riders kill are out at the
  natural and the new ground, outside the main; and the Brood computer already guards its grubs at home against the
  computer's riders (since brood-anti-riders: Raptors by 3:00, its warriors guard the grubs, no chase). The gate only
  closes when those warriors are too few, which is seldom.
- V the Clockwork nothing happens (no riders: no post, no shut); the four games came out the same.

### The three ways, v the Crown (10 games each, the same games without it as the baseline)

| arm | the Brood's g, on minus off | better / worse | won or led (off 2) | grubs lost to riders (off 51) | everything lost to riders (off 140) | workers 4:00 / 6:00 / 8:00 (off 17.8 / 30.9 / 48.0) | income 8:00 / off | games it shut | riders shut out / up already |
|---|---|---|---|---|---|---|---|---|---|
| grub on post (`post`) | -0.21 (t -3.2) | 1 / 7 | 0 | 48 | 86 | 16.9 / 28.0 / 43.8 | 0.85 | 8 | 23 / 0 |
| nearest grub runs (`on`) | 0.00 (t 0.0) | 3 / 4 | 2 | 41 | 132 | 17.7 / 30.1 / 47.5 | 0.97 | 8 | 16 / 0 |
| turtle grown on the read (`ready`) | -0.29 (t -3.3) | 0 / 9 | 0 | 47 | 101 | 17.0 / 22.0 / 39.3 | 0.79 | 10 | 57 / 2 |

- **The nearest grub runs**: no cost and no gain we can measure: as good as without it (3 better, 4 worse, mean 0.00),
  fewer grubs to riders (41 against 51) but about as many creatures in all (132 against 140). It shut in 8 games, from
  5:55 to 8:56, 27 to 60 s; all 16 riders it saw coming were shut out.
- **The turtle grown on the read**: the worst. It shuts the main from the read (3:10 to 4:20) to the riders' coming and again
  and again after (2 to 8 shuts a game, 38 to 126 s), so the Brood's own grubs on their way out to new ground and its
  first waves wait at their own wall: workers at 6:00 22 against 31.
- In the two arms with a grub waiting or a turtle grown early, the Brood keeps its grubs safer but loses more by its own
  wall than the riders take. (The `ready` arm also ran with the two engine fixes above, the others without: they touch
  only units in pockets and units under a new footprint.)
- **Why it gains so little v the Crown COMPUTER**: the grubs its riders kill are out at the natural and the new ground,
  outside the main, and the Brood computer already guards its grubs at home against riders (brood-anti-riders, Raptors by
  3:00, its warriors guard, no chase): with 10-17 warriors at home it seldom needs the wall (`strong`: 2 to 12 times a game
  the riders came and its warriors were enough), and the riders seldom ride up into the main at all. The owner's game was
  different: a human's riders go where the grubs are, and the 24 he killed at 4-6 min were in the main.
- **A weakness of the turtle as a last-moment wall**: a grub's cocoon starts at 15% health (90 hp of 600) and grows 20 hp
  a second. Riders already at the ramp kill it in a few seconds and ride up (`staged_greenhold_3_cocoon_killed.png`). In
  the real games it held (shut in time: riders seen 40 tiles out), but against a human rushing straight up the ramp it
  would not. A walking turtle rooting is a full 600 hp at once, but keeping one ready means the `ready` way's cost.

## 4. The verdict

- **Built, measured, left OFF** (`rampblock:on` turns it on). The wall works (riders shut out every time it shut in time),
  but against the Crown computer it does not pay: the best way (the nearest grub runs) is a wash, the owner's way (a grub
  waiting on the ramp) and the early turtle cost the Brood more than the riders take.
- Against a human it may be worth more (a human's riders go up into the main for the grubs). The owner can try it with
  `-- rampblock:on` in a skirmish against the Hard Brood and his own Horseman rush; if it should be on, it is one line
  (`AIBroodRampBlock.on`).
- If the owner wants the Brood to have a real last-moment wall: the smallest design change would be a gate cocoon that is
  hard from the start (say a turtle's cocoon laid ON A RAMP starts at full armour or half health), so a grub can close a
  ramp under the riders' noses. Not built (a balance change: the owner's call).

## 5. Tests and pictures

- `tools/test_brood_ramp_block.gd` (`godot --headless --fixed-fps 30 --script res://tools/test_brood_ramp_block.gd`; since rampblock-scout also [scout] a grub watches the Crown's road, [warn] riders leaving are warned of, the ramp shuts 10+ s before they reach it, they find a grown cocoon, none gets up, [lost] a lost scout is counted and not replaced at once):
  [spot] the gate spot is found; [post] a grub waits on it; [shut] riders come: the grub turns into a turtle and the 9
  cells are solid; [blocked] riders sent to the Mother don't get onto the main; [pocket] the shut main is no pocket;
  [open] riders gone, a Raptor sent out: the turtle gets up and the Raptor gets out; the turtle stands by its spot;
  [reshut] riders again: it roots at once; [off] by default: nothing; [nopost] on: no grub waits, riders come, a grub runs
  to the ramp and shuts it. All 14 pass.
- `tools/probe_ramp_spots.gd`: the gate spot of both starts of every map.
- `tools/shot_brood_ramp_block.gd` (under xvfb): pictures in `docs/shots/brood_ramp_block/`, Greenhold, the Brood's
  main at the top of each picture:
  - `ready_greenhold_1_ready.png`: the gate turtle grown across the ramp; `ready_greenhold_2_shut.png`: four Horsemen at
    the foot of the shut ramp, 12 s after they came (none got up; the turtle at 544 of 600); `ready_greenhold_3_open.png`:
    the riders gone, a Raptor sent out: the turtle got up and stands on the ramp, the Raptor walked out past it;
    `ready_greenhold_4_reshut.png`: riders again, it roots at once.
  - `staged_greenhold_1_post.png`: the grub on post on the ramp (`post`); `2_shut`: riders come, its cocoon shuts the
    ramp; `3_cocoon_killed`: the riders killed the 90-hp cocoon and rode up (the weakness above); `4_open`, `5_reshut`.
- Existing Brood tests (the ramp block off by default, so only the two engine fixes touch them), this branch against
  main (0.38.411): `test_brood_v_riders` 10 pass / 1 fail on both (the same check: "most grubs survive the raid", 6 of
  13 lost); `test_brood_new_defence` the same one fail on both (muskets, rooted Mother); `test_ai_brood` 13 pass on main,
  12 + its stage-3 timing on the first run here and 13 on the second (that check is known to be flaky).

## 6. Claude's choices (for the owner to confirm)

1. **One Mound Turtle is the whole wall.** The owner pictured a creature narrowing the ramp to one tile and a grub closing
   the last tile; here one turtle's 3 x 3 footprint closes the whole 3-wide ramp and only a turtle may root on a ramp, so
   there is no second piece. The "narrowed ramp" is the grub (or the walking turtle) standing on it while it is open.
2. **OFF by default** (the measure), with the "nearest grub runs" way as what `rampblock:on` plays (no cost); the owner's
   own way behind `rampblock:post`.
3. **It shuts only while its warriors at home are too few** (under 1.25 times the riders) and opens when they are twice the
   riders: a wall that keeps its own army in was worse than none in the first build (its Raptors stood at their own turtle
   and were cut down from below).
4. **It opens for an enemy army at the ramp** (muskets, guns): the Brood can't fight over its own turtle; a wall an army
   stands under helps the army.
5. **It opens only when its own want through** (a wave, a creature sent out or in) after 25 s with no rider near; while
   nobody needs out it stays shut (the turtle is a supply turtle then: 12 supply).
6. **Riders "seen coming" = within 40 tiles of the ramp and seen** (a rider covers 3.5 tiles a second; at 26 tiles the shut
   came too late).
7. **No food is kept for it** (`rampblock:keep` keeps 100 from 3:00: it held the eggs back).
8. **The two engine fixes are on for everyone** (no pushing across a cliff, no squeezing through an enemy's rooted creature).
   Both are rules any wall needs; a unit shut in by enemy creatures now has to break one to get out.
9. **Only Normal and up, skirmish only**; Easy never walls.


## 7. The scout at the Crown's ramp (job rampblock-scout, 2026-12-09)

The owner's answer to the weak cocoon (2026-12-09): no tougher cocoon; "a grub should be scouting the base of crown ramp
and see the riders coming giving enough time for walling."

### What was built (all behind switches, OFF by default)

- **`rampblock:scout`** (with `rampblock:on`): while riders are expected (v the Crown from 2:30, or once riders are read or
  seen against anyone) a grub WATCHES the road below the enemy's ramp: its post is 9 tiles along the walking path from
  the foot of the enemy's ramp toward ours, 2.5 tiles to the side away from the enemy's main (a grub sees 6 tiles, so
  riders pass inside its sight). The Brood's own watching grub (the owner's build, `_nb_watch_scout`) counts as the scout
  when it is on watch there: no second grub then. An enemy fighter within 5 tiles: it backs off 9 tiles toward home,
  then comes back. Killed: a new one after 45 s, at most 3 lost a game.
- **THE WARNING**: any rider its side sees (fog rules: only what it sees) that has left the enemy's main and come 2 tiles
  nearer our ramp while seen is "coming"; the warning lasts its ride at its pace plus 20 s. The warned riders count as
  riders at the ramp: the nearest grub in the main runs to the gate spot and turns into the turtle at once, a ride ahead
  (the old trigger was riders within 40 tiles of our ramp).
- **`rampblock:late`**: the warning only sends a grub to STAND BY on the gate spot; it shuts when the warned riders are
  20 s away (a cocoon's head start: 90 + 20 hp a second) or seen near.
- **`rampblock:watch`**: the scout is posted but its warnings never shut anything (what the scout alone costs).

The staged test (Greenhold, 4 Horsemen leaving the Crown's main for the Mother): warned 21 s before they reached the ramp's
foot, the ramp shut at the warning, the riders found a 450-hp cocoon (not 90), none got up.

### Measured (0.38.419, the same seeds in every arm)

Hard OPTIMAL Brood to 10:00 on the six parity maps, the Brood on spot A and B in turn: 12 games v the Crown OPTIMAL, 6 v
the harass practice player (a Crown that raids the workers like a person, docs/bench_harass.md). Every arm was played on
this version again (the old data was from before the fog rules). Data `docs/brood_ramp_block/scout_data/`, tables
`python3 tools/study/brood_ramp_block.py table <arm> --fresh`.

| arm, against | the Brood's g, arm minus off | better / worse | won or led (off / arm) | grubs lost to riders (off / arm) | income 8:00, arm / off |
|---|---|---|---|---|---|
| nearest grub runs (`on`), Crown | +0.01 (t 0.3) | 5 / 3 | 3 / 1 | 62 / 60 | 1.03 |
| nearest grub runs (`on`), harass | +0.08 (t 0.8) | 3 / 2 | 6 / 5 | 25 / 23 | 0.97 |
| scout + shut on the warning (`scout`), Crown | -0.40 (t -5.8) | 1 / 11 | 3 / 0 | 62 / 100 | 0.78 |
| scout + shut on the warning, harass | -0.47 (t -5.0) | 0 / 6 | 6 / 3 | 25 / 43 | 0.83 |
| scout + stand by, shut late (`late`), Crown | -0.30 (t -3.0) | 1 / 8 | 3 / 0 | 62 / 88 | 0.77 |
| scout + stand by, shut late, harass | -0.65 (t -5.2) | 0 / 6 | 6 / 2 | 25 / 40 | 0.76 |
| scout only, never shuts (`watch`), Crown | -0.17 (t -2.3) | 3 / 9 | 3 / 0 | 62 / 97 | 0.84 |

| scout + stand by, shut late (`late`), Clockwork (4) | -0.04 (t -0.1) | 2 / 2 | 0 / 0 | 0 / 0 | 1.04 |
| scout + stand by, shut late (`late`), Brood mirror (4, both Broods with it) | +0.13 (t 1.1) | 2 / 0 | 0 / 1 | 0 / 0 | 1.00 |

What happened in the games:

- **The scout always dies.** Against the Crown computer 36 of 36 scouts were killed (3 a game, the cap, mostly by 6:00);
  against the harass player 18 of 18. The Crown computer hunts a lone scout at its base (scout-deny, 0.38.62) and its
  Horsemen ride straight over the road the scout watches; a grub (68 speed, 46 hp) can't outrun a rider (112). The extra
  grubs lost to riders in the scout arms (+35 to +38 against the Crown) are almost exactly those 36 scouts.
- **That alone costs more than the wall saves.** The scout that never shuts (`watch`) already leaves the Brood 16% poorer
  at 8:00: three grubs lost between 3:00 and 6:00, plus a grub off work while it watches, compound.
- **The warning works, but shuts too often.** 175 warnings in 12 games v the Crown; with them the ramp shut from about
  4:10 (was 7:30) and stood shut 105 s a game (was 22 s), 3 to 9 times a game, while the Crown's riders mostly went for
  the natural and the new ground, not up the ramp. No rider was ever inside when it shut. Standing by instead of shutting
  (`late`) shut no less often (the riders do come within 20 s of the ramp; they ride on to the natural).
- **The Brood's warriors were enough anyway** 120 to 145 times (the existing rule: no shut while its home army is worth
  1.25 times the riders): against the computer's riders the main seldom needs a wall.

- **Against the Clockwork and in the mirror nothing happens**: no riders, so no scout goes out (one grub posted once in 8
  games) and nothing shuts; the small differences are the noise of the same seeds played twice. (One error line in the
  harass `off` game g21, `ai_expand_wall.gd:472` "previously freed instance", is the Crown computer's and not from this
  job.)

### Verdict

- **Leave it OFF.** No form of the scout helps the Brood against the Crown computer or the harass player; every one is
  clearly worse (t -2.3 to -5.8), because a grub on the enemy's road is a dead grub and the warning shuts the Brood in
  for nothing more often than it shuts a raid out. The plain ramp block (`rampblock:on`, the nearest grub runs when riders
  are seen within 40 tiles) is still a wash (+0.01 v the Crown, +0.08 v the harass player).
- Kept in the code for the owner to try: `-- rampblock:on rampblock:scout` (or `+ rampblock:late`). Against a human whose
  riders do ride up into the main it may still be worth trying in his own games.
- What might make a scout pay (not built): a scout that sees without standing on the road (a Brood flyer high over it, or a
  rooted creature with long sight off the path), or a warning only for riders already past our natural.

### Tests

`tools/test_brood_ramp_block.gd`: all 20 pass (the 14 old + [scout], [warn] x4, [lost]). `tools/test_ai_brood`: 13 pass.
`tools/test_ai_fog`: its "no order at an unseen enemy" check failed once (Crown v Crown, where the ramp block never runs)
and passed on three more runs, with this branch and with main's ramp block: flaky, not from this job.

### Claude's choices (for the owner to confirm)

10. **The post is by the road, not at the foot itself**: 9 tiles along the path from the foot of the Crown's ramp, to the
    side; at the foot (as the watching grub stands) it saw riders only after they had turned away (first test: warned 7 s
    before they arrived).
11. **"Coming" = out of their main and 2 tiles nearer our ramp while seen**; riders at a picket before their own base,
    standing, warn nothing.
12. **At most 3 scouts lost a game, 45 s between them**; the watching grub, when on watch, is the scout (no second grub).
13. **The warned riders count like riders at the ramp for every other rule** (its warriors at home weigh against them; an
    enemy army at the ramp still opens it).
14. **Default unchanged: OFF**, for all of it (measured clearly worse, not flipped).
