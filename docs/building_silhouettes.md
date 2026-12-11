# Buildings behind buildings

The owner, 2026-12-11: "When we have a structure behind a structure we need it highlighted like the units get."

## What you see now

A building tucked behind a taller building now shows through it.
The hidden part is drawn over the building in front as a silhouette.
It is the same look units already get: a see-through fill in the side's colour, with a brighter rim.
Only the covered part is drawn. The part you can already see stays as it is.

A click on the silhouette selects the hidden building, not the one in front.
So a Cottage or a Farm behind a Town Hall can be seen and picked.

Rooted Brood creatures count as buildings here.
A Rootmaw behind the rooted Brood Mother shows through her, and she shows through a taller one in front.
Clicking a rooted creature's body already picked it before, so nothing changed for their clicks.

## Pictures

In docs/shots/building_silhouettes/.

- before.jpg: a Cottage behind your Town Hall. Its roof and the hall's tower blend together.
- after.jpg: the same, with the Cottage's hidden part in blue over the hall's tower.
- after_selected.jpg: the Cottage selected by clicking its silhouette.
- enemy_seen.jpg: an enemy Cottage behind the enemy hall, in red, once it is in sight.

## Who gets one

Every building on show to you: yours, an ally's, and an enemy's while you can see it.
An enemy building in the fog is hidden by the fog, so it never gets a silhouette.
A spectator sees what the fog of the side he watches shows.

Left out:
- plans that nobody has started (ghost sites), because they are already see-through;
- palisades and gates, the one-tile pieces, because a walled base would fill with slivers;
- slivers: at least 15% of the building's picture must be covered.

A hidden building is covered by one building at most. If two cover it, the one that covers most is used.

## How it works

It reuses the units' silhouette code (scripts/occluded_look.gd).
A building counts as behind another when it is drawn earlier, that is, its base is higher on the screen.
The hidden building's solid pixels must lie under the front building's solid pixels.
Both are looked up in the same one-bit alpha masks the units use.

Cheap:
- buildings are looked for every second unit look: 5 times a second on a computer, 2 and a half on a phone (SPEED mode);
- only buildings on screen are looked at;
- one look over a crowded base of 36 Cottages took 0.22 ms on this machine;
- at most 24 building silhouettes are drawn.

There is no new setting. Units' silhouettes have none, so buildings follow the same rule.

## Files

- scripts/occluded_look.gd: scan_buildings, building_at, the building silhouettes (drawn under the units' ones).
- scripts/game.gd: entity_at asks building_at before it picks the building in front.
- tools/test_building_silhouettes.gd: the test and the pictures.

Test: godot --headless --fixed-fps 30 --script res://tools/test_building_silhouettes.gd
Pictures: add -- docs/shots/building_silhouettes and run under xvfb-run.

## Choices for the owner

1. The fill is 45% see-through, a little stronger than a unit's 42%. At 30% a red Cottage behind a red-roofed hall could not be seen.
2. Enemy buildings in sight get one too, in their colour. Units only show your own or selected ones. Say if enemy buildings should be left out.
3. Palisades and gates never get one, and never cause one.
4. A building needs 15% of its picture covered before it shows. Lower makes busy bases noisy; higher misses small corners.
5. Rooted Brood creatures are included, both as hidden ones and as the ones in front. Walking big creatures (a Pendulum, a walking Mother) do not hide buildings here.
6. The silhouette draws over everything in front of the building, units too, like the units' silhouettes do.
