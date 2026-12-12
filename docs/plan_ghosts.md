# Plan ghosts: checking the owner's BUILDING GHOSTS request

**Patch note:** New test for building plans (see-through, walk-through, refunds, computers still build); a `planghost:off`
switch brings back the old look of a plan for comparing.

## What the job found

The owner's request (2026-12-06, CLAUDE.md backlog "BUILDING GHOSTS"): a placed building nobody has started is only a
PLAN, drawn as a see-through ghost of the FINISHED building, with no collider; it becomes a real, solid site in its
first construction stage when the builder arrives and starts.

**This is already built and merged**: job building-ghosts, merged as 0.38.410 (docs/building_ghosts.md,
tools/test_building_ghosts.gd). On the current main:

- A placed site is a ghost (`Building.ghost`): its cells are only reserved for placement (`Game.ghost_cells`), never
  marked solid, so pathing and units go through it; it can't be hurt, targeted or seen by the enemy.
- `Building.plan_look()` draws it with the FINISHED picture (`<kind>_built.png`) tinted `PLAN_TINT` (55%, light
  blue-white); Crown and Clockwork alike (a Clockwork site waiting for its crate is a plan too).
- When the builder arrives `Game.try_start_site` asks your units on it to step aside (5 s at most, then the plan is
  dropped and refunded); `Game._solidify` marks the cells solid, pushes out anyone left, and the site shows the
  construction picture at 85% opacity rising.
- ABANDON on a plan gives back the whole price (Tension too); on a started site 75%, as before.
- Overlapping plans are refused (`placement_problem` checks `side_ghost_at`).
- Gear networks ignore plans (`GearNet` lists only `not b.ghost and b.built`; the cliff-shaft and mesh checks skip ghosts).
- Saves keep the "ghost" flag and a worker's building jobs ("bw"); full and mixed replays and online snapshots
  (`NetSnapshot.BLD_PROPS` "ghost") carry it; the guest's sprite key includes `ghost`, so the guest shows the plan look.
- The Brood has no buildings: untouched.

The backlog line in CLAUDE.md was simply never crossed off. The main session may want to mark it done.

## What this job added

- **Switch `planghost:off`** (command line, `-- planghost:off`; `Building.plan_off`): plans keep every rule (no collider,
  untouchable, hidden) but are drawn as before 0.38.410, the construction picture at 55% (`PLAN_OFF_ALPHA`). Only for
  comparing; nothing reads it in a normal game.
- **tools/test_plan_ghosts.gd** (covers what test_building_ghosts does not):
  1. Crown: a Barracks plan is the finished picture, see-through, passable for both sides, a Musketeer walks through
     it; a second plan overlapping it is refused; ABANDON gives the whole price back and frees the footprint; placed
     again, the Labourer starts it: solid, construction picture, nearly opaque; ABANDON then gives 75%.
  2. Clockwork: a Regulator (spring_tower) plan waiting for its crate is the finished picture, see-through, passable,
     untouchable and unseen; when the crate lands it is a solid site.
  3. Two Normal computers, Crown v Clockwork on Greenhold, 4 minutes: Crown 2 -> 12 buildings, Clockwork 2 -> 9;
     every started site is solid (a Farm's crop rows and a Mill's yard are open by design, `Building.field_cells`);
     no plan stood unstarted more than 18 s.

## Claude's choices

1. **No rework of the rules.** The existing behaviour already matches the request, including how units standing on
   the spot are handled (told to step just outside, then pushed out by `_solidify`; enemy units are not moved, the plan
   waits up to 5 s then is dropped and refunded). The choices recorded in docs/building_ghosts.md stand.
2. **The switch changes only the picture**, not the collider rules: the walk-through ghost predates 0.38.410 (the old
   Crown "ghost sites" work), so `planghost:off` reproduces exactly the game before the owner's request.

## Test results (this branch)

- tools/test_plan_ghosts.gd: PASS (23 checks).
- Existing tests on this branch: test_building_ghosts PASS, test_crown_ghosts PASS, test_ai_abandoned_site ALL OK,
  test_clockwork_build_box 0 failures, test_gate_on_wall_plan 0 failures, test_wall_cancel_part 0 failures.
- test_fog_ghosts: 3 Brood checks fail (a rooted Mound Turtle in the fog); main fails the same 3, not from this branch.
- `-- planghost:off` with test_building_ghosts: only its three "finished picture" checks fail (the old construction
  picture shows), every rule check still passes: the switch does what it says.
