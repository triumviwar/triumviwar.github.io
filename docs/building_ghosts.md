# Building ghosts: a placed building is only a PLAN until its builder starts it

The owner, 2026-12-06 (CLAUDE.md backlog "BUILDING GHOSTS"): a placed building that no builder has reached yet is only a
PLAN: draw it as a see-through ghost of the FINISHED building (not the under-construction picture), with no collider
(units walk through it, it blocks nothing). Only when the builder arrives and starts does it become a real building
site: solid, with colliders, drawn in its first stage of construction.

## What was already there

Most of the RULES already existed (Building.ghost, since the Crown "ghost sites" work, Game._add_building /
_solidify / try_start_site / site_failed / sweep_ghosts):

- A placed site was already a ghost: its cells were NOT marked solid (Game._reserve_ghost keeps them in
  `ghost_cells` only), so units and pathing went through it.
- It could not be hurt, shot at, targeted or splashed (Building.untouchable, Entity.take_damage), gave no sight, did not
  keep its player alive, and only its own side (and allies) saw it (Game.hidden_ghost; enemy plans `visible = false`,
  so they are not on the enemy's minimap either; online snapshots and the fog filter already skip ghosts).
- Another building could not be planned over it (placement checks `side_ghost_at`); units are not pushed off a plan.
- When the builder got there, Game.try_start_site told allied units standing on it to step aside (the existing SITES
  KEEP CLEAR rule: Game.step_aside, spot_outside, site_keepout), waited up to GHOST_WAIT 5 s, then made it solid
  (Game._solidify, which also pushes out anyone left) or gave it up with a full refund.
- Palisades and gates laid as a line: every piece is its own ghost until its Labourer starts that piece.
- Saves ("ghost" per building), mixed and full replays (keyframes are saves; full replays only show what the game
  shows) and online snapshots (NetSnapshot BLD_PROPS "ghost") already carry the plan state. BUT a save keeps no unit
  orders, so after a load nobody was coming to a plan and Game.sweep_ghosts dropped it at once (refunded): a FAULT,
  fixed below.

What was WRONG was the picture: a plan was drawn with the CONSTRUCTION picture (scaffold) at 55% alpha, the same as a
site just begun, so a plan looked like a building site and players treated it as one.

## What changed (0.38.x, branch building-ghosts)

- `Building.plan_look()` (= ghost, not built, not dead) and `_update_sprite`: a plan shows the FINISHED picture
  (`<kind>_built.png`; walls their joined built piece and extras; a vertical gate its own built picture; a Farm its
  built body; the Powder Mill its built yard) tinted `Building.PLAN_TINT` (a light blue-white at 55% alpha). If a kind
  has no finished picture on file it falls back to the old construction picture.
- On a plan: the Farm's sails stand still, the Mill has no horse, the Ratchet Turret shows its head (tinted, not
  turning, never firing: RatchetTurret.tick only works once built).
- A started site (no longer a ghost) is drawn with the construction picture at `Building.SITE_ALPHA` 0.85 rising to
  full as it is built (it was 0.55 rising), so "started" reads clearly as solid against the faint plan.
- The sprite key includes `ghost`, so the picture switches the moment the site starts.
- The Clockwork: a site whose crate is still on its way was already shown as the full plan at 30% alpha; now it is the
  finished building with the plan tint. Once the crate lands (or a Winder starts it by hand) its build box / rise
  takes over as before.

- SAVES keep a worker's building jobs (SaveGame, unit field "bw": the site he is going to, his Shift-queued sites and
  the wall pieces still to do, as building numbers); on load he is given them again (the first as his order, the rest
  Shift-queued), so a plan keeps its builder over a load instead of being dropped. A save without "bw" loads as before.

No rule, number or AI changed.

## Claude's choices (for the owner to confirm)

1. **Plans can't be attacked and the enemy never sees them** (kept as it was). They are not a target, take no splash,
   are hidden in the enemy's view, minimap and online snapshots. Scouting a plan would leak the build too early.
2. **When the price is paid** (kept as it was): the whole price (gold, and Tension for the Clockwork) is paid when the
   plan is placed. A plan that never starts (the builder sent elsewhere, killed or stopped, the spot blocked for 5 s or
   unreachable) goes and gives ALL of it back; cancelling a plan gives all of it back; a started site cancelled gives
   75% back, as before.
3. **The look**: the finished building, see-through (55%) and a little blue-white, so it reads as "not there yet" on
   every ground. A started site is nearly opaque (85% at once, rising to 100%). Numbers in Building.PLAN_TINT and
   Building.SITE_ALPHA.
4. **Nothing moves on a plan**: no turning sails, no mill horse, no smoke; the turret head is shown but does not turn.
5. **Units on the footprint**: the existing rule. When the builder arrives, your units standing on the plan are told to
   step just outside it (and carry on with their order afterwards); after 5 s still blocked the plan is dropped and
   refunded. Enemy units on it are not moved: the plan waits for them, then is dropped.
6. **The Brood is left alone**: it has no buildings. Its ROOT order already shows a see-through ghost of the rooted
   creature only while placing, and a grub that morphs is a unit until it turns; nothing there is a plan on the ground.
7. **Saves**: a plan saves as a plan (it reloads see-through and walk-through) and its builder gets his building jobs
   back, in order. A started site saves as a site. A save without a "ghost" field loads every site as a started site;
   one without "bw" loads as before (its plans, with no builder coming, are dropped and refunded). Other orders (a
   move, an attack) are still not saved, as before.
8. **Computers**: unchanged. Their wall-off, adopt_site and layout code already counted placed ghosts the way it does
   now (reserved for placement, not solid), so nothing there needed changing.

## Tests and pictures

- `tools/test_building_ghosts.gd` (new): a placed Barracks is a plan (price paid, finished picture, see-through,
  passable for both sides, nothing plannable over it, untouchable and hidden from the enemy); a Musketeer walks
  straight through it; an enemy beside it finds nothing to attack and an attack order does nothing; saved and loaded
  with a soldier standing on it (still a plan, still passable, the soldier not pushed out, the Labourer still on his
  way); the Labourer arrives: the soldier is moved off, the cells turn solid, the construction picture, nearly opaque,
  now attackable, a save keeps it a site; a palisade of 8: every piece a plan, the first started piece solid while the
  rest stay plans, a Musketeer crosses the planned part.
- `tools/shot_building_ghosts.gd` (writes PNGs; kept as JPEG): `docs/shots/building_ghosts/bg_1_plan.jpg` (a Crown
  Barracks plan, Musketeers walking through it), `bg_2_started.jpg` (the Labourer has started it: scaffold, solid),
  `bg_3_clockwork_plan.jpg` (a Light Works plan, Clock Soldiers walking through it), `bg_4_clockwork_started.jpg`
  (the crate landed: its first build stage).
- The test ran with the plan at 42% opacity; after the first pictures it was raised to 55% (faint on bright grass).
  Its check is "under 60%", so it still holds.
- Existing tests on the branch (one at a time; every run on this machine ends with exit code 134 at engine shutdown,
  after its verdict, on main too): test_crown_ghosts, test_ai_abandoned_site, test_gate_on_wall_plan,
  test_wall_cancel_part, test_wall_diag, test_wall_drag, test_wall_gaps, test_wall_stuck, test_clockwork_build_box,
  test_ai_placement (all 33 maps) PASS. test_ai_wall_vs_rush: 11 of 12 pass, 1 fails ("Barracks and Powder Mill are
  laid by 75 s": the Mill at 100 s); the branch point's code fails it the same way with the same numbers (the
  backlog lists this test as failing before). Not run (too slow on the shared machine, and they only test the
  computer's wall planning, which this change does not touch): test_cottage_wall_plan, test_xwall_plan.
