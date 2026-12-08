# Unit sizes: every unit against a man and a horse

The owner's backlog item "UNIT SIZES" (2026-12-06): the Powder Wagon looks too small next to other units (with its horse
it is about one horse's size, smaller than a Field Cannon's team). This is the audit of every unit of the three factions
and the campaign's people, measured as the game draws them. **Nothing in the game was changed**: this is a list for the
owner to decide on.

## How it was measured

- `tools/shot_unit_sizes.gd` (run under xvfb, the command is at the top of the file) starts a match on Kingsfield and, on
  an empty flat patch of grass, puts each unit down alone, facing east, then south, then south-east. For each it takes a
  picture without the unit and one with it, and saves both.
- `tools/unit_sizes_measure.py` finds the pixels that changed: that is what the unit draws. Its shadow (pixels that only
  got darker) is left out, and so are rings drawn round it (the musicians' band ring, the Brood Mother's ring). Numbers
  are in **game pixels** (what the game calls px at zoom 1), measured from the unit's feet. The biggest units were
  measured again at a lower zoom so they fit the picture.
- The same tool then draws the contact sheets (`only:sheets`): rows of units facing south-east at one scale, every row
  starting with the Musketeer and a horse, a ruler every 10 px, a yellow line at 33 px (a man, helmet to soles), the
  name and height under each unit. Rows with a Brood Mother or the Tyrant Sire are drawn smaller (zoom 1.25 instead of 2)
  so they fit: the ruler still says the size.
- Data: `docs/unit_sizes/unit_sizes.tsv` and `unit_sizes.json` (every view, every number, the sprite's own size and the
  unit's collision radius).

Pictures (docs/shots/unit_sizes/):

- `crown_1.jpg` .. `crown_3.jpg`, `clockwork_1.jpg`, `clockwork_2.jpg`, `brood_1.jpg` .. `brood_6.jpg`,
  `campaign_1.jpg`, `campaign_2.jpg`: every unit by faction.
- `pair_wagon_v_cannon.jpg`: Musketeer, horse, Powder Wagon, Field Cannon limbered and set, Mortar.
- `pair_men.jpg`: Musketeer, Clock Soldier, Winder, Labourer, Tyrant Challenger, Raptors.
- `pair_riders.jpg`: Musketeer, horse, Horseman, Brute, Pendulum, Netter.
- `pair_big.jpg`: Great Winder, Brass Serpent, Spring Ballista, Tyrant Sire.
- `pair_mothers.jpg` (the Brood Mother at stages 1, 2, 3) and `pair_fathers.jpg` (Rootmaw, Mound Turtle, the three Sires).

## The two yardsticks

- **A man** is 33 px, helmet to soles: Musketeer 34, Officer 33, Guardsman 34, Labourer 35, Gun Crewman 31, the three
  musicians 35, rebel militia 31, Varenne 31. The men agree with each other within a few pixels: good.
- **A horse** stands 47 px to the top of its head and is 48 px long (its walking strip; its idle side view is shorter
  because it lowers its head). That is 1.4 men tall to the ears. A real horse's head is about 1.25 men up, so the horse is
  a touch big, but every rider (Horseman 53, Cuirassier 51, Dragoon 54, Messenger 51 to 59) sits on the same horse, so
  they all agree.
- Scale from these: **1 metre is about 19 game px**.

## Out of scale (worst first)

1. **Powder Wagon** (and every cart made from it in the campaign: the Cage cart, Family cart, Gold cart, Spring cart,
   Drawings cart). Measured: 45 px long in its side view with its horse, 51 px tall to the canopy top (66 with the flag in
   the front view). It is drawn at **about half the game's scale**: the horse in its harness is about 24 px long, half a
   real horse (48); the driver is about half a man. The whole wagon with its horse is as long as one Horseman, and about a
   third of a limbered Field Cannon (127 px). Also its "east" row is not a side view: it is the same three-quarter view as
   south-east, so the wagon never shows its length.
   - **Should be**: the horse at full size (47 tall, 48 long), the wagon bed behind it about 1.3 horse-lengths (a
     covered ammunition wagon is about 3.5 m: some 65 px), so **105 to 115 px long** in the side view, about the limbered
     cannon's length; the canopy top about level with a rider's head (**50 to 55 px**), the flag above that.
   - **A code rescale is not enough.** Scaling it up 1.8 times brings the horse to size but makes the canopy about 90 px
     tall (taller than any rider by far) and the east view stays three-quarter. **It needs a ChatGPT redraw** (prompts
     below). If the owner wants a stop-gap until then: `art_scale` 1.5 in Defs.UNITS.powder_wagon (the horse at 0.75 of a
     horse, canopy about 75 px) and its radius 16 -> 22 like the cannon's.
2. **Raptors**: 24 px tall, 41 long (two-thirds of a man tall). A raptor the size of the game's design (a Deinonychus is
   about 3.4 m long, 0.9 m at the hip) would be about 60 px long. It reads as a small, fast swarm creature, which is its
   job, so this is the owner's taste: **leave**, or a code rescale (art_scale 1.2) if it should look more dangerous. No
   redraw needed either way.
3. **Clock Soldier**: 40 px body (43 with the wind-up key on its back) = 1.2 to 1.3 men. It is a machine, so a little
   bigger than a man is fine, and it was already set to this height on purpose (the Jack and the Catapult's payload were
   scaled to it). **Leave**, or art_scale 0.85 if it should stand man-high. Code only.
4. **Observation Balloon**: 152 px tall from the basket to the top of the envelope (4.6 men). A real one is 15 to 20 m
   tall (some 300 px), so it is half scale, but bigger would hide the battle under it. **Leave.**
5. **Tyrant Sire**: 135 px tall, 227 long. The length matches a real Tyrannosaur (12 m = 227 px); the height is about
   1.8 times a real one (the raised head and the crest of spines). It is a fantasy beast and the biggest walking creature
   after the Mother: **leave**. The Venom Sire (76 tall, 125 long) is the same: the length is right for a 7 m animal.
6. **Missionary**: 37 px, 12% taller than the other men (his hat). Small; **leave**.

Everything else is in scale with itself and with the two yardsticks: the riders, the Field Cannon (limbered 127 x 51,
set 65 x 49), the Mortar (limbered 51 x 38 with a full-size horse; set 42 x 45), the Clockwork machines (Winder 44,
Springer 54, Netter 50, Pendulum 108 with its 1.3 scale, Great Winder 63, Spring Ballista 84 tall and 147 long, the flyers
35 to 48), the Brood (Grub 25, Spitters 46, the Challengers 57 to 63, Brute 77 tall and 112 long, Mist Toad 51, Rootmaw
50, Mound Turtle 60, the Brood Mother 237 / 305 / 330 px tall at her three stages). The Brass Serpent is drawn as a
column of gears trailing up the screen behind its head (129 px of body) and has no "height" as such.

The campaign's scaled stand-ins (Linnea 0.3, the young Mothers 0.42-0.5, the young Sire 0.55) are drawn at the size their
role asks; when their own art is drawn, draw it at the size shown on `campaign_1.jpg` / `campaign_2.jpg`.

## Collision radius against the drawn size

The last column of the table is half the unit's widest drawn view divided by its radius. Around 1 is normal for men
and riders; up to about 2 is normal for long animals and machines seen from the side. Where it is far off:

- **Brood Mother** (radius 40, drawn about 190 px either side of her feet: ratio 4): by design, her walking body is capped
  (BroodNew.BODY_R) and her drawn size is used for her ring and bars (BroodNew.drawn_r). Units walk under her picture.
  The campaign's smaller Mothers have the same ratio (radius scaled with the picture, min 8).
- **Field Cannon limbered** (radius 22, team 127 px long: ratio 2.9): by design, only the barrel is the unit and the
  horses fold in (Unit, "THE TEAM FOLDS IN").
- **Tyrant Sire** (radius 30, 227 px long: a ratio of 3.8 in its side view) and **Venom Sire** (22, 125 long): men walk
  into the picture of the head and tail before they touch it. A radius of 40 for the Tyrant Sire and 28 for the Venom Sire
  would be closer; that changes pathing and fights, so it is a balance question, not an art one.
- **Spring Ballista** (radius 24, 147 px long: 2.4 front-on, 3 in the side view): the same; 32 would fit it.
- **Raptors** (radius 7, 41 px long: 2.5): a pack of them overlaps on screen. Fine for a swarm.
- **Springer** (12, 57 px wide in the front view: 2.4) and **Clock Soldier** (10, 43 px wide in the front view with the
  shield: 2.1): mildly wide; they crowd together on screen. Leave.
- The flyers (Swift, Ticking Owl, Storm Challenger, Storm Sire) have wide wings over a small radius: flyers don't push
  each other much, so it doesn't matter.
- **Powder Wagon**: radius 16 is about right for today's small picture, but if it is redrawn at full size it should go
  to about 22, like the cannon.

## ChatGPT prompts: the Powder Wagon at the right size

Three requests, each standing alone (a fresh account each). Save the answers in `art/redraws/` with the names given;
then a short import (like tools/import_horse_coats.py's powder_wagon part) cuts them into assets/units/powder_wagon/
and the cell in ArtData grows (about 150 x 100 instead of 60 x 80). The horse coat code (tools/import_horse_coats.py,
NATIVE "dark") needs its horse painted dark brown/black like the cannon's.

### Request 1: side views (east and south-east)

Attach 3 images:
1. `assets/units/powder_wagon/walk_se.png` (the wagon's design today)
2. `assets/units/cannon/walk_e.png` (the scale and the horse to match)
3. `assets/units/horse/walk_e.png` (a horse at game size)

> Pixel art sprite sheet for a real-time strategy game, three-quarter top-down view like a classic RTS, painted soft
> shading, dark outline, hard pixel edges, no anti-aliasing, flat dark navy background, direction names down the left,
> frames well apart. The first image is a covered powder wagon pulled by one dark horse, but it is drawn far too small.
> Redraw the SAME wagon (the same canvas cover, red trim, small red flag, wooden wheels, a driver in a red coat and
> black tricorn on the bench) at the scale of the second image: the horse must be exactly as big as the horse pulling the
> cannon in the second image and the horse in the third image, and the driver as big as the gunners walking beside the
> cannon. The wagon bed is about one and a third horse-lengths long, the top of the canvas cover about level with a
> rider's head, the whole wagon with its horse about as long as the cannon with its horse. Draw two rows: EAST (a true
> side view, the horse on the right, pulling to the right, the whole length of the wagon visible) and SOUTH-EAST (coming
> down and to the right, seen from the front and the right). Each row: WALK 6 frames (the horse's legs in a walk cycle,
> the wheels turning, the wagon steady) then IDLE 2 frames (the horse standing, a small head movement). The same pixel
> scale and palette as the second image.

Save as `art/redraws/powder_wagon_big_side_chatgpt.png`.

### Request 2: front, back and north-east views

Attach 3 images:
1. `art/redraws/powder_wagon_big_side_chatgpt.png` (the answer to request 1; if it is not there yet,
   `assets/units/powder_wagon/walk_s.png` instead)
2. `assets/units/cannon/walk_e.png` (the scale)
3. `assets/units/powder_wagon/walk_n.png` (how it looks from behind today)

> Pixel art sprite sheet for a real-time strategy game, three-quarter top-down view like a classic RTS, painted soft
> shading, dark outline, hard pixel edges, no anti-aliasing, flat dark navy background, direction names down the left,
> frames well apart. The first image is a covered powder wagon pulled by one dark horse, at the right size (the horse as
> big as the horse pulling the cannon in the second image). Draw the same wagon, same size, in three more directions:
> SOUTH (coming straight at us: the horse in front, the wagon's front and the driver behind it), NORTH (going straight
> away: the back of the wagon with its canvas cover and tailboard, the horse mostly hidden in front) and NORTH-EAST (going
> up and to the right, seen from behind and the right). Each row: WALK 6 frames then IDLE 2 frames. Keep the red trim and
> the small red flag on the cover. The same pixel scale and palette as the first image.

Save as `art/redraws/powder_wagon_big_sn_chatgpt.png`.

### Request 3: unload and death

Attach 3 images:
1. `art/redraws/powder_wagon_big_side_chatgpt.png` (the answer to request 1; if it is not there yet,
   `assets/units/powder_wagon/walk_se.png` instead)
2. `assets/units/powder_wagon/death_se.png` (today's death, to keep its idea)
3. `assets/units/cannon/walk_e.png` (the scale)

> Pixel art sprite sheet for a real-time strategy game, three-quarter top-down view like a classic RTS, painted soft
> shading, dark outline, hard pixel edges, no anti-aliasing, flat dark navy background, direction names down the left,
> frames well apart. The first image is a covered powder wagon pulled by one dark horse, at the right size (the horse as
> big as the horse pulling the cannon in the third image). For each of five directions (SOUTH, SOUTH-EAST, EAST,
> NORTH-EAST, NORTH) draw: UNLOAD 1 frame (the wagon standing, the tailboard down, the driver on the ground handing out a
> small powder keg) and DEATH 4 frames like the second image but at the new size (the wagon blows up: a burst of fire and
> smoke, the cover torn, the wreck burning, then a black smoking wreck with a broken wheel; the horse bolts out of the
> picture in the first frame). The same pixel scale and palette as the first image.

Save as `art/redraws/powder_wagon_big_unload_death_chatgpt.png`.

## What the owner should decide

1. The Powder Wagon: redraw with the prompts above (recommended), and in the meantime a stop-gap art_scale 1.5 or
   leave it until the art comes.
2. Raptors: leave at 24 px, or art_scale 1.2.
3. Clock Soldier: leave at 1.2-1.3 men (a machine), or art_scale 0.85.
4. Collision radius: leave everything (recommended for now: it is balance, not art), or widen the Tyrant Sire (30 -> 40),
   Venom Sire (22 -> 28) and Spring Ballista (24 -> 32) so men don't walk into their pictures.
5. The balloon, the Sires, the Missionary's hat and the horse being a touch tall: Claude's choice is to leave them.

## The table

Height: the tallest of the side and front views, from the feet (for a flyer: its body only, not its height in the air).
Lengths and widths in game px. Radius: the unit's collision radius. Last column: half its widest drawn view / radius.

### Crown

| Unit | Height | Side-view length | Front-view width | x a man (33) | Radius | Half-width / radius |
|---|---|---|---|---|---|---|
| Gun Crewman | 31 | 17 | 16 | 0.94 | 9 | 0.9 |
| Officer | 33 | 17 | 16 | 1.00 | 10 | 0.9 |
| Guardsman | 34 | 26 | 18 | 1.03 | 10 | 0.9 |
| Musketeer | 34 | 19 | 16 | 1.03 | 10 | 0.8 |
| Drummer | 35 | 19 | 19 | 1.06 | 10 | 0.9 |
| Fifer | 35 | 17 | 16 | 1.06 | 10 | 0.9 |
| Piper | 35 | 20 | 18 | 1.06 | 10 | 1.0 |
| Labourer | 35 | 17 | 19 | 1.07 | 9 | 1.0 |
| Missionary | 37 | 15 | 16 | 1.12 | 10 | 0.8 |
| Mortar (limbered) | 38 | 51 | 43 | 1.15 | 18 | 2.0 |
| Mortar (set) | 45 | 42 | 39 | 1.36 | 18 | 1.1 |
| Horse | 47 | 34 | 21 | 1.43 | 11 | 1.5 |
| Field Cannon (set) | 49 | 65 | 67 | 1.49 | 22 | 1.7 |
| Field Cannon (limbered) | 51 | 127 | 67 | 1.55 | 22 | 2.9 |
| Cuirassier | 51 | 44 | 21 | 1.55 | 15 | 0.9 |
| Horseman | 53 | 45 | 23 | 1.61 | 15 | 1.1 |
| Dragoon | 54 | 38 | 26 | 1.64 | 14 | 1.1 |
| Mounted Missionary | 56 | 36 | 25 | 1.70 | 13 | 1.0 |
| Messenger | 59 | 45 | 25 | 1.79 | 13 | 1.2 |
| Powder Wagon | 66 | 45 | 33 | 2.00 | 16 | 1.0 |
| Observation Balloon | 152 (flyer: body only) | 87 | 84 | 4.62 | 22 | 1.9 |

### Clockwork

| Unit | Height | Side-view length | Front-view width | x a man (33) | Radius | Half-width / radius |
|---|---|---|---|---|---|---|
| Swift | 35 (flyer: body only) | 40 | 61 | 1.07 | 13 | 2.4 |
| Clock Soldier | 43 | 31 | 43 | 1.30 | 10 | 2.1 |
| Winder | 44 | 34 | 33 | 1.32 | 12 | 1.4 |
| Ticking Owl | 48 (flyer: body only) | 56 | 84 | 1.46 | 18 | 2.3 |
| Netter | 50 | 67 | 50 | 1.51 | 16 | 1.7 |
| Springer | 54 | 51 | 57 | 1.64 | 12 | 2.4 |
| Great Winder | 63 | 83 | 63 | 1.91 | 26 | 1.6 |
| Spring Ballista | 84 | 147 | 95 | 2.54 | 24 | 2.4 |
| Pendulum | 108 | 44 | 71 | 3.26 | 20 | 1.8 |
| Brass Serpent | 129 | 46 | 24 | 3.92 | 12 | 1.6 |

### Brood

| Unit | Height | Side-view length | Front-view width | x a man (33) | Radius | Half-width / radius |
|---|---|---|---|---|---|---|
| Food Pile | gone before it could be measured (it vanishes without a Brood to eat it) | | | | | |
| Hatchlings | 23 (flyer: body only) | 26 | 27 | 0.70 | 8 | 1.7 |
| Egg | 23 | 21 | 21 | 0.70 | 9 | 1.2 |
| Raptors | 24 | 41 | 15 | 0.73 | 7 | 2.5 |
| Grub | 25 | 17 | 20 | 0.76 | 8 | 1.3 |
| Skywing | 31 (flyer: body only) | 29 | 27 | 0.93 | 13 | 1.2 |
| Spitters | 46 | 44 | 21 | 1.39 | 12 | 1.7 |
| Rootmaw | 50 | 85 | 31 | 1.51 | 22 | 1.9 |
| Storm Challenger | 51 (flyer: body only) | 74 | 76 | 1.55 | 15 | 2.5 |
| Mist Toad | 51 | 57 | 50 | 1.55 | 14 | 1.8 |
| Tyrant Challenger | 57 | 61 | 33 | 1.73 | 14 | 1.8 |
| Mound Turtle | 60 | 73 | 73 | 1.82 | 26 | 1.4 |
| Venom Challenger | 63 | 54 | 23 | 1.91 | 13 | 2.0 |
| Venom Sire | 76 | 125 | 65 | 2.31 | 22 | 2.5 |
| Brute | 77 | 112 | 68 | 2.32 | 24 | 1.4 |
| Tyrant Sire | 135 | 227 | 83 | 4.10 | 30 | 2.4 |
| Storm Sire | 167 (flyer: body only) | 192 | 180 | 5.05 | 26 | 3.5 |
| Brood Mother st.1 | 237 | 427 | 184 | 7.19 | 40 | 3.9 |
| Brood Mother st.2 | 305 | 491 | 187 | 9.24 | 40 | 4.0 |
| Brood Mother st.3 | 330 | 524 | 206 | 10.01 | 40 | 4.3 |

### Campaign people

| Unit | Height | Side-view length | Front-view width | x a man (33) | Radius | Half-width / radius |
|---|---|---|---|---|---|---|
| Rebel militia | 31 | 28 | 15 | 0.94 | 10 | 0.9 |
| Varenne | 31 | 12 | 14 | 0.94 | 10 | 0.7 |
| Torch-bearer | 40 | 19 | 25 | 1.20 | 9 | 1.4 |
| Rebel pikeman | 52 | 14 | 15 | 1.57 | 10 | 0.8 |
| Pikeman | 62 | 17 | 17 | 1.88 | 10 | 0.9 |
| Cage cart | 66 | 45 | 33 | 2.00 | 16 | 1.0 |
| Linnea (x0.3) | 71 | 128 | 55 | 2.16 | 12 | 3.9 |
| Young Sire (x0.55) | 74 | 125 | 54 | 2.25 | 16 | 2.4 |
| Grown Mother (x0.5) | 118 | 214 | 92 | 3.59 | 20 | 3.9 |
