# Art: the Springer's raised shooting arm and the full-size Powder Wagon (job art-wagon-springer, 2026-12-09)

The owner approved both sets of ChatGPT art on 2026-12-09 (sheets in `art/redraws/`). Pictures: `docs/shots/art_wagon_springer/`.

## 1. The Springer shoots with its arm raised

Before, the Springer's ground shot (strips `attack_r` / `attack_l`) kept both arms hanging: only the body kicked. Now the
firing arm comes up and points the drill out, fires, and comes back down.

- Importer: `tools/import_springer_shoot.py` (new, beside `tools/import_springer.py`, which still makes every other
  Springer strip; it does not touch these two any more unless run again, so **run import_springer_shoot.py after
  import_springer.py** if both are ever rerun). Sources `art/redraws/springer_shoot_{s,se,e,ne,n}_chatgpt.png`.
- Same cell (108 x 94), same feet (54, 83), same 6 frames at 9 frames a second, the robot as tall as its idle in each
  view, the foot plate on the same spot as every other Springer strip, the Clockwork palette (player colour body and
  shoulders, steel drill and spring) as the other strips.
- Timing: the screw still leaves on frame 1 (the aim is 0.11 s). The sheets' frames are reordered
  (sheet frames 2, 3, 4, 5, 6, then 1): on the sheets' 2nd frame some arms are still on the way up, on the 3rd every arm
  is all the way out, so the screw leaves the drill when it is pointed. The resting frame ends the strip (it is held
  until the next shot).
- The drill tips (where the screw and muzzle flash start) were measured on the new fire frame and written to
  `Defs.SPRINGER_SHOT "tips"` (they are now at shoulder height, 29 to 45 px up, instead of at the hanging hands).
- Which row is which arm: the game fires the robot's right arm, then its left; each sheet row went to the arm on the
  same side of the screen as before (south-east's rows are the other way round on the sheet).

Judging each view (the brief warned about east and north-east):
- **South**: good; both arms point at the viewer (the drill seen end-on).
- **South-east**: the first arm points out to the right, toward where it faces. The other arm (the robot's right, on the
  viewer's left) is raised out to the LEFT, sideways rather than toward the target. It still reads as "arm up, firing";
  the screw leaves from that tip and flies to the target.
- **East**: used. The drift is there but small at game size: a brass ball on the shoulder and a pack on the back show in
  some frames. Both arms point forward.
- **North-east**: used. It is drawn from behind (no clock face), like the other north-east strips, so it fits. One arm
  points up-right (the way it faces), the other up-left (sideways), as in south-east.
- **North**: used; same pattern, one arm to each side.
- No view kept its old strip.

## 2. The Powder Wagon at full size

Before: 60 x 80 cell, the horse half a real horse, 45 px long with its horse, and its "east" was a three-quarter view.
Now: a 114 x 114 cell, anchor (57, 98), the horse a full horse, east a true side view.

- Importer: `tools/import_powder_wagon_big.py` (new; replaces `tools/import_round6.py`'s wagon part, which must not be
  rerun for the wagon: it would put the small wagon back). Then `tools/import_horse_coats.py --only powder_wagon`
  (its "powder_wagon" boxes are new for this art; it needs `art/crown/horse_coats.png`).
- Scale 0.56 of the sheets: the horse is 49 px tall (the riders' and the cannon's horses are 46-47), the canopy's top
  56 px above the ground (target 50-55, a rider's head). **The wagon is 94 px long in the side view, not the 105-115 the
  size study asked**: ChatGPT drew the wagon bed short next to its horse, so a longer wagon would make the horse too big.
  Measured in the game (tools/shot_unit_sizes.gd): see the table at the end.
- Strips per view (s, se, e, ne, n; west mirrored by the game):
  - walk: 8 frames (was 6), as drawn.
  - idle: walk frame 0 and the same with the horse's head a pixel lower (a nod), as before.
  - unload: walk frame 0 with a man holding a keg at the wagon's tail. CODE-ASSEMBLED: the man is cut from the sheet's
    last NORTH unload picture, scaled to a Musketeer's height (33 px), and laid beside the wagon. The sheet's own unload
    pictures were not usable as they are: they turn the wagon to a different view than its walk (south-east looking for
    every row) and unhitch the horse, so the wagon would jump each time it hands out powder.
  - death: 4 frames. South-east, east, north-east use their own rows (the burning wagon, the blast, the wreck).
    The sheet draws every death from the same side (horse up and to the right), so for **south and north** the first
    two frames are that view's own wagon with the row's flames laid over it (the same trick round 6 used), then the
    blast and the wreck as drawn (from the side). The death drawings on that sheet are smaller than the walk sheets:
    they are scaled 1.35 times more to match.
  - The duplicate NORTH row on the unload/death sheet: the second (last) one is used; there is no south-west row (the
    game mirrors south-east, as always).
- Team colour: the driver's coat, the flag and the red trim take the player colour, as before. Horse coats work on the
  new horse (contact sheet `coats_walk.png`).
- Collision radius 16 -> 22 (`Defs.UNITS.powder_wagon`), like the limbered Field Cannon. Its path keeps 14 px from
  walls (the same class as the cannon, `Unit._path_margin`).
- Extra team horses (`Unit.TEAM_LOOK "powder_wagon"`): scale 0.62 -> 1.0 (its own horse is now a full horse), north-east
  has its own place now (it used east's), the hoof spots measured from the new horse masks.
- The campaign carts (Cage cart, Family cart, Gold cart, Spring cart, Drawings cart) have no art of their own: they use
  this wagon and grow with it. The caged creature still rides at the unit's middle, which on the bigger wagon is between
  the bed and the horse (see Claude's choices).

## Measured in the game (tools/shot_unit_sizes.gd ids:musketeer,horse,powder_wagon,cannon,cage_cart + unit_sizes_measure.py)

| unit | east: long x tall | top above the feet | south: wide | south-east: wide |
|---|---|---|---|---|
| Powder Wagon (was 45 x 51) | 94 x 69 (flag included) | 64 (canopy about 51) | 45 | 90 |
| Cage cart (the same art) | 94 x 69 | 64 | 45 | 90 |
| Field Cannon, limbered | 127 x 49 | 49 | 67 | 127 |
| Horse (riderless) | 47 x 44 | 44 | 21 | 48 |
| Musketeer | 19 x 34 | 32 | 16 | 15 |

The wagon's own horse is 49 px tall in its strip (the riderless horse 44-46). Picture: `pair_wagon_v_cannon_after.jpg`
(the size study's pair sheet: Musketeer, horse, wagon, cannon limbered and set, mortar); the numbers in
`unit_sizes_wagon.tsv`.

## Tests run (all pass)

test_springer_arms, test_springer_compat, test_clockwork_springer_timing, test_horses, test_horse_gate,
test_horse_leash, test_horse_deliver, test_horse_vanish, test_horse_care, test_limber_gate, test_kegs,
test_crown_powder, test_reload_command, test_haulers, test_gun_crew_fetch, test_loose_horses, test_breeder_horses,
test_campaign_a05 (cage carts), test_campaign_d02 (family carts). (Godot aborts on quitting after most of them, exit
134, after the results are printed: the engine's teardown, not a test failure.)

## Claude's choices (for the owner to confirm)

1. The wagon's scale follows the HORSE (full size) and the canopy height, so it is 94 px long, short of the 105-115 asked.
   If the owner wants it longer, the bed needs a redraw; scaling it up makes the horse bigger than every other horse.
2. Unload = the walking wagon with a keg man beside it (made in code), not the sheet's unload pictures.
3. South and north deaths start with their own wagon on fire (the sheet only drew deaths from the side).
4. The Springer's south-east, north-east and north second arm points sideways, as ChatGPT drew it; kept rather than
   leaving the arms hanging. A redraw of those three rows with both arms pointing the way the robot faces would be the
   fix.
5. The caged creature on a cage cart still sits at the unit's middle (now nearer the driver's seat than the bed);
   moving it back onto the bed is a small code change in MissionRun._carry_cages if wanted.
