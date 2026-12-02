# Clockwork build box

Owner, 2026-12-02: *"Clockwork buildings come from a box that builds them, so the building process should follow
something along the lines, each building with its particular details but sprites that show the box building the
building. Similar to crown, we see the building being built."*

Job clockwork-build-box. Code: `scripts/cw_build_box.gd` (CwBuildBox), `scripts/cw_build_box_data.gd`
(CwBuildBoxData: the parts each building's arms lift, PAINTED), one hook line in `Building._rise`.
Art: `assets/buildings/build_box/<kind>_<1..3>.png`. Tools: `tools/clockwork/make_build_box_standins.py`,
`tools/clockwork/import_build_box.py`, `tools/clockwork/build_box_sheet.py`. Test `tools/test_clockwork_build_box.gd`,
pictures `tools/shot_clockwork_build_box.gd` -> `docs/shots/clockwork_build_box/`.

## Before

A Winder carries the site's crate there and sets it down; it unfolds (`Building._unfold_tick`,
`assets/effects/crate_unfold_<kind>.png`: lid up, steam, sides folded flat into iron plates, brass arms, a gantry) and
fades into the construction sprite, which then simply RISES from the bottom (`_rise`, 40% of it at the start, all of it
at half the progress). Nothing showed the crate doing the work. The Crown shows its building going up through its
construction sprite with Labourers hammering at it.

## Now: the crate is a little factory

The unfolding is unchanged (it is already the crate opening into a work platform). Then, by the site's progress:

| progress | stage | what shows |
|---|---|---|
| 0-30% | 1 | the crate's iron plates and the building's FRAME (its outline in brass, two upright beams) |
| 30-60% | 2 | the building's lower part standing on the plates, the frame above it |
| 60-85% | 3 | most of the building, the frame's top above it |
| 85-100% | 4 | the whole construction sprite (as before) |
| done | | the built sprite, exactly as before |

Over every stage the crate's **jointed brass arms** (drawn in code, `CwBuildBox.BuildArms`): two on the crate's front
corners, two more behind the building for the big ones (picture 115 px wide and more: Clocktower, Light Works,
Mainspring, Heavy Works, Escapement, Cuckoo House). Each arm swings its claw from the crate up to the stage's WORK LINE
(the top of what stands) and back, carrying that building's own part: the Clocktower a clock face, the Regulator a
pendulum bob, the Cog Press a piston, the Mainspring a coil, the Heavy Works a red girder, the Cuckoo House its red roof,
the Ratchet Turret its barrel, the Light Works and the Escapement a gear (table `CwBuildBoxData.DETAIL`). When the claw
sets the part, yellow sparks; now and then a puff of steam from the crate. Over the last 8% of the progress the arms
fold back down into the crate; when the building is done they are gone and the plates are its foundation (the built
sprites already stand on a plate).

The arms grow out of the crate once its unfolding is over (0.6 s). A site whose crate has not landed (the ghost) still
shows the whole construction sprite, faint, as before.

Cheap to draw: one `_draw` per site for the front arms (and one for the back ones), redrawn 15 times a second and only
while the site is on screen; at most 30 spark lines. No game state is touched: the stage is worked out from `progress`,
which saves, replays and online snapshots already carry, so an old save loads with the right stage and a guest sees the
same stage as the host.

`buildbox:off` on the command line: the old rise. A kind with no stage files also keeps the old rise.

## The stand-in art

`python3 tools/clockwork/make_build_box_standins.py` writes the three stages of every Clockwork building (the 9 of the
live game and the 9 of the shelved Line) from the art the game already has:

- stage 1: frame 4 of the crate's own unfold strip (the iron plates and post stubs) under a dashed brass outline of the
  construction sprite's silhouette and two upright beams;
- stage 2: the plates, the lower 45% of the construction sprite with a bright brass seam where it stops, the frame above;
- stage 3: the lower 80% the same way.

Each stage is exactly the construction sprite's size, so it shares its anchor (`Building.body_offset`). Re-runnable;
kinds imported from real art are skipped (`--force` overrides).

Pictures: `docs/shots/clockwork_build_box/<kind>.png` (each building at 5%, 40%, 70%, 90% and finished, in a game) and
`contact_sheet.png`.

## The real art: ChatGPT, one building at a time

For each building: attach the three reference pictures from `docs/redraw_refs/build_box/` (on navy #001630, enlarged
x3/x4): `<kind>_construction_x3.png`, `<kind>_built_x3.png` and `crate_arms_x4.png` (the crate opening, its arms rising:
frames 1-3 of the Light Works' unfold strip). Paste the prompt. Save the answer as
`art/redraws/build_box/<kind>_stages_chatgpt.png` and import it:

    python3 tools/clockwork/import_build_box.py <kind> art/redraws/build_box/<kind>_stages_chatgpt.png
    godot --headless --import

The import cuts the sheet into its panels (`--panels N` if ChatGPT drew more; a fourth panel is ignored), keys out a
flat background, scales all panels by one factor (the widest to the construction sprite's width) and stands them feet
down on the construction sprite's canvas. A sheet with the arms painted in puts the kind in `CwBuildBoxData.PAINTED`
(then the code draws only the sparks and steam, not its own arms); `--no-arms` keeps the code's arms.

### Clocktower (`clocktower`)

Attach: `docs/redraw_refs/build_box/clocktower_construction_x3.png`, `clocktower_built_x3.png`, `crate_arms_x4.png`.

```
Make a pixel-art sprite sheet for a 2D real-time strategy game: THREE build stages of one building, the Clocktower, being built by a brass clockwork crate.

The building (the Clockwork's hall: a tall stone-and-brass clock tower with a big white clock face, red banners, a spire with a red pennant, gear wheels on its sides and an arched door) is a building of a steampunk clockwork faction: brass, dark iron, red enamel, dark wood, drawn in detailed pixel art with a dark outline, seen from the same high three-quarter view as the attached pictures. The first attached picture is the building UNDER CONSTRUCTION, the second is the FINISHED building: match their style, colours, view angle and scale exactly. The third picture shows how the building's crate opens: its lid flips up, its sides fold down flat into iron floor plates, and jointed BRASS ARMS (thick brass tubes with round joints, like robot arms) rise out of it. Those arms build the building.

Draw three panels side by side, left to right, each the same size, the building's foot at the same spot in each panel:
1. the crate opened flat into iron floor plates; brass corner posts and the first course of the stone base; the arms lift a stone block.
2. the stone base and the arched door finished; the timber-and-brass frame of the tower going up; the arms hold the round clock face up against the frame.
3. the tower nearly whole with its clock face fitted; the spire's frame still bare; the arms lift the spire's top piece.
In every panel the opened crate's iron plates lie flat under and around the building, and two to four of the crate's jointed brass arms stand on the plates' corners, reaching up to the work and holding the part being fitted; a few yellow sparks where a part is set. The arms are the same size in every panel and as tall as needed, never taller than the finished building.

Width of each panel's drawing: the same as the construction picture's building. No text, no labels, no frame, no shadow beyond the building's own. Transparent background (or one flat dark navy colour #001630 everywhere outside the drawings). Keep every pixel crisp; no blur.
```

### Regulator (`regulator`)

Attach: `docs/redraw_refs/build_box/regulator_construction_x3.png`, `regulator_built_x3.png`, `crate_arms_x4.png`.

```
Make a pixel-art sprite sheet for a 2D real-time strategy game: THREE build stages of one building, the Regulator, being built by a brass clockwork crate.

The building (a small upright clock cabinet (the supply building): a narrow case with a clock face, a domed brass top and a pendulum behind a glass door) is a building of a steampunk clockwork faction: brass, dark iron, red enamel, dark wood, drawn in detailed pixel art with a dark outline, seen from the same high three-quarter view as the attached pictures. The first attached picture is the building UNDER CONSTRUCTION, the second is the FINISHED building: match their style, colours, view angle and scale exactly. The third picture shows how the building's crate opens: its lid flips up, its sides fold down flat into iron floor plates, and jointed BRASS ARMS (thick brass tubes with round joints, like robot arms) rise out of it. Those arms build the building.

Draw three panels side by side, left to right, each the same size, the building's foot at the same spot in each panel:
1. plates and the cabinet's plinth; the arms lift the case's back panel.
2. the lower case standing with its glass door frame; the arms swing the pendulum bob into the case.
3. the cabinet whole up to the clock face; the arms set the domed brass top.
In every panel the opened crate's iron plates lie flat under and around the building, and two to four of the crate's jointed brass arms stand on the plates' corners, reaching up to the work and holding the part being fitted; a few yellow sparks where a part is set. The arms are the same size in every panel and as tall as needed, never taller than the finished building.

Width of each panel's drawing: the same as the construction picture's building. No text, no labels, no frame, no shadow beyond the building's own. Transparent background (or one flat dark navy colour #001630 everywhere outside the drawings). Keep every pixel crisp; no blur.
```

### Cog Press (`cog_press`)

Attach: `docs/redraw_refs/build_box/cog_press_construction_x3.png`, `cog_press_built_x3.png`, `crate_arms_x4.png`.

```
Make a pixel-art sprite sheet for a 2D real-time strategy game: THREE build stages of one building, the Cog Press, being built by a brass clockwork crate.

The building (a heavy press that stamps cogs: two red-and-iron columns, a crossbeam and a press head over a hopper of brass cogs, with a crate of finished cogs at its foot) is a building of a steampunk clockwork faction: brass, dark iron, red enamel, dark wood, drawn in detailed pixel art with a dark outline, seen from the same high three-quarter view as the attached pictures. The first attached picture is the building UNDER CONSTRUCTION, the second is the FINISHED building: match their style, colours, view angle and scale exactly. The third picture shows how the building's crate opens: its lid flips up, its sides fold down flat into iron floor plates, and jointed BRASS ARMS (thick brass tubes with round joints, like robot arms) rise out of it. Those arms build the building.

Draw three panels side by side, left to right, each the same size, the building's foot at the same spot in each panel:
1. plates, the press bed and the cog hopper's frame; the arms lift a column section.
2. both columns half up, the hopper full of cogs; the arms hold the press head between the columns.
3. the columns and crossbeam up, the press head hung; the arms fit the last bolts at the top.
In every panel the opened crate's iron plates lie flat under and around the building, and two to four of the crate's jointed brass arms stand on the plates' corners, reaching up to the work and holding the part being fitted; a few yellow sparks where a part is set. The arms are the same size in every panel and as tall as needed, never taller than the finished building.

Width of each panel's drawing: the same as the construction picture's building. No text, no labels, no frame, no shadow beyond the building's own. Transparent background (or one flat dark navy colour #001630 everywhere outside the drawings). Keep every pixel crisp; no blur.
```

### Mainspring (`mainspring`)

Attach: `docs/redraw_refs/build_box/mainspring_construction_x3.png`, `mainspring_built_x3.png`, `crate_arms_x4.png`.

```
Make a pixel-art sprite sheet for a 2D real-time strategy game: THREE build stages of one building, the Mainspring, being built by a brass clockwork crate.

The building (a squat barrel-shaped spring house of brass and dark iron with a big round porthole showing a coiled steel spring, a small gauge and crank handles) is a building of a steampunk clockwork faction: brass, dark iron, red enamel, dark wood, drawn in detailed pixel art with a dark outline, seen from the same high three-quarter view as the attached pictures. The first attached picture is the building UNDER CONSTRUCTION, the second is the FINISHED building: match their style, colours, view angle and scale exactly. The third picture shows how the building's crate opens: its lid flips up, its sides fold down flat into iron floor plates, and jointed BRASS ARMS (thick brass tubes with round joints, like robot arms) rise out of it. Those arms build the building.

Draw three panels side by side, left to right, each the same size, the building's foot at the same spot in each panel:
1. plates and the round iron base ring; the arms lift the coiled spring out of the crate.
2. the barrel walls half up around the coiled spring; the arms hold the porthole ring.
3. the barrel whole with its porthole; the arms set the domed top and its winding cap.
In every panel the opened crate's iron plates lie flat under and around the building, and two to four of the crate's jointed brass arms stand on the plates' corners, reaching up to the work and holding the part being fitted; a few yellow sparks where a part is set. The arms are the same size in every panel and as tall as needed, never taller than the finished building.

Width of each panel's drawing: the same as the construction picture's building. No text, no labels, no frame, no shadow beyond the building's own. Transparent background (or one flat dark navy colour #001630 everywhere outside the drawings). Keep every pixel crisp; no blur.
```

### Light Works (`movement_works`)

Attach: `docs/redraw_refs/build_box/movement_works_construction_x3.png`, `movement_works_built_x3.png`, `crate_arms_x4.png`.

```
Make a pixel-art sprite sheet for a 2D real-time strategy game: THREE build stages of one building, the Light Works, being built by a brass clockwork crate.

The building (a barracks-like works hall for clockwork soldiers: a red-and-iron gantry with a hoist chain over a stone floor, a small clock booth with a wind-up key on one side) is a building of a steampunk clockwork faction: brass, dark iron, red enamel, dark wood, drawn in detailed pixel art with a dark outline, seen from the same high three-quarter view as the attached pictures. The first attached picture is the building UNDER CONSTRUCTION, the second is the FINISHED building: match their style, colours, view angle and scale exactly. The third picture shows how the building's crate opens: its lid flips up, its sides fold down flat into iron floor plates, and jointed BRASS ARMS (thick brass tubes with round joints, like robot arms) rise out of it. Those arms build the building.

Draw three panels side by side, left to right, each the same size, the building's foot at the same spot in each panel:
1. plates and the stone floor; the arms lift a gantry leg.
2. the gantry legs standing, the clock booth's lower half; the arms carry a cog to the booth.
3. the gantry and crossbeam up, the hoist chain hung; the arms set the wind-up key on the booth's roof.
In every panel the opened crate's iron plates lie flat under and around the building, and two to four of the crate's jointed brass arms stand on the plates' corners, reaching up to the work and holding the part being fitted; a few yellow sparks where a part is set. The arms are the same size in every panel and as tall as needed, never taller than the finished building.

Width of each panel's drawing: the same as the construction picture's building. No text, no labels, no frame, no shadow beyond the building's own. Transparent background (or one flat dark navy colour #001630 everywhere outside the drawings). Keep every pixel crisp; no blur.
```

### Ratchet Turret (`ratchet_turret`)

Attach: `docs/redraw_refs/build_box/ratchet_turret_construction_x3.png`, `ratchet_turret_built_x3.png`, `crate_arms_x4.png`.

```
Make a pixel-art sprite sheet for a 2D real-time strategy game: THREE build stages of one building, the Ratchet Turret, being built by a brass clockwork crate.

The building (a small brass defence turret: a round armoured base with a ratchet ring and a short iron gun barrel on top) is a building of a steampunk clockwork faction: brass, dark iron, red enamel, dark wood, drawn in detailed pixel art with a dark outline, seen from the same high three-quarter view as the attached pictures. The first attached picture is the building UNDER CONSTRUCTION, the second is the FINISHED building: match their style, colours, view angle and scale exactly. The third picture shows how the building's crate opens: its lid flips up, its sides fold down flat into iron floor plates, and jointed BRASS ARMS (thick brass tubes with round joints, like robot arms) rise out of it. Those arms build the building.

Draw three panels side by side, left to right, each the same size, the building's foot at the same spot in each panel:
1. plates and the turret's round base ring; the arms lift a ratchet segment.
2. the armoured base and ratchet ring done; the arms lower the turret head.
3. the head on its ring; the arms slide the iron barrel in.
In every panel the opened crate's iron plates lie flat under and around the building, and two to four of the crate's jointed brass arms stand on the plates' corners, reaching up to the work and holding the part being fitted; a few yellow sparks where a part is set. The arms are the same size in every panel and as tall as needed, never taller than the finished building.

Width of each panel's drawing: the same as the construction picture's building. No text, no labels, no frame, no shadow beyond the building's own. Transparent background (or one flat dark navy colour #001630 everywhere outside the drawings). Keep every pixel crisp; no blur.
```

### Escapement (`escapement`)

Attach: `docs/redraw_refs/build_box/escapement_construction_x3.png`, `escapement_built_x3.png`, `crate_arms_x4.png`.

```
Make a pixel-art sprite sheet for a 2D real-time strategy game: THREE build stages of one building, the Escapement, being built by a brass clockwork crate.

The building (the tech building: a tall brass-and-dark cabinet with an escapement wheel and anchor mechanism visible behind glass, brass floor plate, small clock face) is a building of a steampunk clockwork faction: brass, dark iron, red enamel, dark wood, drawn in detailed pixel art with a dark outline, seen from the same high three-quarter view as the attached pictures. The first attached picture is the building UNDER CONSTRUCTION, the second is the FINISHED building: match their style, colours, view angle and scale exactly. The third picture shows how the building's crate opens: its lid flips up, its sides fold down flat into iron floor plates, and jointed BRASS ARMS (thick brass tubes with round joints, like robot arms) rise out of it. Those arms build the building.

Draw three panels side by side, left to right, each the same size, the building's foot at the same spot in each panel:
1. plates and the brass floor plate; the arms lift the escapement wheel.
2. the cabinet's lower half with the escapement wheel inside; the arms hold the anchor piece.
3. the cabinet nearly whole; the arms set its roof and clock face.
In every panel the opened crate's iron plates lie flat under and around the building, and two to four of the crate's jointed brass arms stand on the plates' corners, reaching up to the work and holding the part being fitted; a few yellow sparks where a part is set. The arms are the same size in every panel and as tall as needed, never taller than the finished building.

Width of each panel's drawing: the same as the construction picture's building. No text, no labels, no frame, no shadow beyond the building's own. Transparent background (or one flat dark navy colour #001630 everywhere outside the drawings). Keep every pixel crisp; no blur.
```

### Heavy Works (`heavy_works`)

Attach: `docs/redraw_refs/build_box/heavy_works_construction_x3.png`, `heavy_works_built_x3.png`, `crate_arms_x4.png`.

```
Make a pixel-art sprite sheet for a 2D real-time strategy game: THREE build stages of one building, the Heavy Works, being built by a brass clockwork crate.

The building (a large open yard for heavy machines: a big red-and-iron gantry over a deep bay with a stone floor, a hoist with chains, a small control booth with a wind-up key) is a building of a steampunk clockwork faction: brass, dark iron, red enamel, dark wood, drawn in detailed pixel art with a dark outline, seen from the same high three-quarter view as the attached pictures. The first attached picture is the building UNDER CONSTRUCTION, the second is the FINISHED building: match their style, colours, view angle and scale exactly. The third picture shows how the building's crate opens: its lid flips up, its sides fold down flat into iron floor plates, and jointed BRASS ARMS (thick brass tubes with round joints, like robot arms) rise out of it. Those arms build the building.

Draw three panels side by side, left to right, each the same size, the building's foot at the same spot in each panel:
1. plates and the bay's stone floor and rails; the arms lift a red girder.
2. the gantry's legs and half the bay's walls; the arms swing a long girder across.
3. the gantry whole with its crossbeam; the arms hang the hoist chains.
In every panel the opened crate's iron plates lie flat under and around the building, and two to four of the crate's jointed brass arms stand on the plates' corners, reaching up to the work and holding the part being fitted; a few yellow sparks where a part is set. The arms are the same size in every panel and as tall as needed, never taller than the finished building.

Width of each panel's drawing: the same as the construction picture's building. No text, no labels, no frame, no shadow beyond the building's own. Transparent background (or one flat dark navy colour #001630 everywhere outside the drawings). Keep every pixel crisp; no blur.
```

### Clock Aviary (Cuckoo House) (`cuckoo_house`)

Attach: `docs/redraw_refs/build_box/cuckoo_house_construction_x3.png`, `cuckoo_house_built_x3.png`, `crate_arms_x4.png`.

```
Make a pixel-art sprite sheet for a 2D real-time strategy game: THREE build stages of one building, the Clock Aviary (Cuckoo House), being built by a brass clockwork crate.

The building (a tall clock-house for mechanical birds: a dark wooden cuckoo-clock tower with a pitched red roof, a clock face and a little door for the birds) is a building of a steampunk clockwork faction: brass, dark iron, red enamel, dark wood, drawn in detailed pixel art with a dark outline, seen from the same high three-quarter view as the attached pictures. The first attached picture is the building UNDER CONSTRUCTION, the second is the FINISHED building: match their style, colours, view angle and scale exactly. The third picture shows how the building's crate opens: its lid flips up, its sides fold down flat into iron floor plates, and jointed BRASS ARMS (thick brass tubes with round joints, like robot arms) rise out of it. Those arms build the building.

Draw three panels side by side, left to right, each the same size, the building's foot at the same spot in each panel:
1. plates and the house's wooden base; the arms lift a wall panel.
2. the lower walls up with the birds' door; the arms hold the clock face.
3. the house whole to the eaves; the arms set the pitched red roof.
In every panel the opened crate's iron plates lie flat under and around the building, and two to four of the crate's jointed brass arms stand on the plates' corners, reaching up to the work and holding the part being fitted; a few yellow sparks where a part is set. The arms are the same size in every panel and as tall as needed, never taller than the finished building.

Width of each panel's drawing: the same as the construction picture's building. No text, no labels, no frame, no shadow beyond the building's own. Transparent background (or one flat dark navy colour #001630 everywhere outside the drawings). Keep every pixel crisp; no blur.
```

### The shelved Line's buildings

Spring Tower (`spring_tower`), Boiler (`boiler`), Ore Crusher (`ore_crusher`), Ore Drill (`ore_drill`), Charging Pylon (`charging_pylon`), Assembly Works (`assembly_works`), Engine Hall (`engine_hall`), Capacitor Works (`capacitor_works`), Pressure Relay (`pressure_relay`) have stand-in stages too (references made the same way). They
are not in the live game (gear mode), so no prompts yet: the Clocktower's prompt with the building's own description
fits them if they come back.

### Walls and gates

The Clockwork has no wall or gate of its own in the live game (gear mode): the palisade and gate are the Crown's. If the
Clockwork gets walls, a wall piece is too small for arms: proposed, its crate unfolds into the piece's plates and one arm
on the near end lays it (stage art per wall axis like `wall_<axis>_construction.png`).

## Tests

`godot --headless --fixed-fps 30 --script res://tools/test_clockwork_build_box.gd`: stage_of's thresholds; for each of
the 9 live buildings: it has its stages, a site shows stages 1, 2, 3 then the construction sprite as it builds, drawn
whole on the construction sprite's anchor, its arms up; a save and load mid-build shows the same stage with its arms;
finished: the built sprite, whole, the arms gone; a ghost not landed: the whole construction sprite and no arms;
`buildbox:off`: the old rise. RESULT: 0 failures.

## Claude's choices (for the owner to confirm)

1. **Four stages, at 0 / 30 / 60 / 85% of the progress**, the fourth being the existing construction sprite (so a
   real sheet only needs three new pictures a building). Even steps would show the finished-looking scaffold for a
   quarter of the time; 85% leaves it for the last stretch, where the arms fold away.
2. **The arms are drawn in code, not painted**, for every building until its painted sheet comes: one shape (the
   crate's own jointed brass arm from its unfold strip) that fits every building, animates freely (the claw travels
   crate -> work line -> crate, ~5 s a lift) and costs no art. A painted sheet that includes the arms switches the code
   arms off for that building (PAINTED), keeping the sparks and steam.
3. **Two arms on the front corners, two more behind the big buildings** (picture 115 px wide and more); the back ones
   are drawn behind the building's body.
4. **Each building's "particular detail" is the part its arms carry** (clock face, coil, piston, girder, roof, bob,
   barrel, gear) plus its own stage pictures; the stand-ins cannot show more than its own sprite cut down, the painted
   sheets will (the prompts ask for each building's own pieces stage by stage).
5. **The unfolding is kept as it is** (it already is the crate opening into a work platform); the arms climb out once
   it ends. The faint look of a young site (55% opacity growing to full) is kept too.
6. **The stand-in stage 1 is the crate's plates and a dashed brass outline of the building**: "the frame" before
   anything stands. The outline is faint at game zoom; the painted sheets should replace it with a real timber/brass
   frame.
7. **Nothing changes in the game's rules or numbers**: build times, hp while building, the crate, the Winder.
8. **The shelved Line's buildings got stand-ins too** (cheap, the same script), no prompts.
9. **A switch `buildbox:off`** (command line) brings back the old rise, as the other visual jobs have.

## The existing Clockwork tests on this branch (2026-12-02)

Run in the cloud container with `art/`, `assets/music`, `assets/voice*`, `campaign/voice` and `campaign/stills` kept out
of the Godot import (the disk was full; local `.gdignore` files, not committed), so sounds and music fail to load there.

- PASS: test_clockwork_build_box, test_clockwork_army, test_clockwork_builds_a, test_clockwork_eco, test_clockwork_home
  (with "get_length on null" script errors from the missing music), test_clockwork_owls, test_gear_ai, test_gear_econ,
  test_gear_graph, test_gear_levels, test_gear_mesh, test_gear_placement, test_gear_press, test_gear_rules,
  test_gear_save, test_gear_turn_match, test_gear_unlinked, test_gear_winddown; test_gear_turn passed on its second run
  (the first failed "STAYS on it", a run with `buildbox:off` failed "the same scene twice gives the same hash": flaky).
- FAIL, not from this job: test_clockwork_sounds (the voice files were not imported here); test_clockwork_builds_b
  ("the push goes out by 9:00": with `buildbox:off` the computer's first push was still not out at 9:42) and
  test_clockwork_springer_timing ("the Springers leap up onto the enemy main by 7:00"): computer-timing checks; the build
  box changes nothing the computer reads (it only swaps the site's picture and draws arms), and the comparison runs with
  `buildbox:off` aborted in this container at ~10:00 game time, so they want a rerun on a machine with the full import.
