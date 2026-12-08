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
2. **The grub on post**: once riders are read or seen (the Brood's own rider read, `_riders_on` / `riders_about`), a grub
   from the main leaves work and waits on the spot. Not while an enemy fighter is seen within 12 tiles of the spot, and
   not for 60 s after a posted grub was killed (the first build walked a new grub into the riders every 5 s: 18 lost in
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

Switches: **`rampblock:on`** turns it on (see the verdict: it is OFF by default); `rampblock:nopost` (no grub waits on the
ramp: the nearest grub in the main runs there when riders are seen); `rampblock:early` (post a grub v the Crown from 2:00
even before a rider is read); `rampblock:keep` (keep the turtle's 100 food from 3:00 while the grub waits).

## 3. Measured

`tools/study/brood_ramp_block.py`: Hard OPTIMAL v Hard OPTIMAL to 10:00 on the six parity maps, the Brood on spot A and B
in turn, every game played twice (with and without the ramp block). 10 games v the Crown (which opens its Horseman rush v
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

### Without the grub on post (`rampblock:nopost`)

FILLED BELOW.

## 4. The verdict

FILLED BELOW.

## 5. Tests and pictures

- `tools/test_brood_ramp_block.gd` (`godot --headless --fixed-fps 30 --script res://tools/test_brood_ramp_block.gd`):
  [spot] the gate spot is found; [post] a grub waits on it; [shut] riders come: the grub turns into a turtle and the 9
  cells are solid; [blocked] riders sent to the Mother don't get onto the main; [pocket] the shut main is no pocket;
  [open] riders gone, a Raptor sent out: the turtle gets up and the Raptor gets out; the turtle stands by its spot;
  [reshut] riders again: it roots at once; [off] switched off: nothing. All 12 pass.
- `tools/probe_ramp_spots.gd`: the gate spot of both starts of every map.
- `tools/shot_brood_ramp_block.gd` (under xvfb): pictures in `docs/shots/brood_ramp_block/`.

## 6. Claude's choices (for the owner to confirm)

FILLED BELOW.
