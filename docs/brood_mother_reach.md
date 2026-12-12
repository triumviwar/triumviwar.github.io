# The Brood Mother's reach (hit body)

The owner, 2026-12-12: "the broodmother, it takes too long for it to hit a unit, its too big but the collider is too
small and it needs to walk a long way and it is slow. if we increase the collider size it will not fit anywhere. if we
increase the speed the broodmother will be too op". His pick: **"1+2"**:

1. her attack reach counts from the edge of her drawn body, not from her small walking collider;
2. enemies hit her picture too: a bigger hit body, separate from the walking collider.

## What was wrong

Her walking pictures are about 300 px across (walk/idle strips, the painted pixels: about 150 px either side of her
feet on average over the views, up to 213 in the east view with the tail), but she walks with radius 40
(`BroodNew.BODY_R`, so she fits every ramp) and the old "drawn size" (`BroodNew.drawn_r`) was only 40 / 46 / 52. So a
unit standing against her picture was 100+ px out of her bite (range 50 from the radius-40 body), she stands her ground
against what she picks for herself (so she never bit it), and melee units walked into her drawing to reach her feet.

## The hit body

`Defs.UNITS.brood_mother.hit_body = [150, 72]`: an ellipse centred on her feet, **150 px half-length along her heading,
72 px half-width across it** (stage-1 art px), times her stage's scale (and a campaign role's scale, Linnea):

| stage | scale | along heading | across |
|---|---|---|---|
| 1 | x1.0 | 150 | 72 |
| 2 | x1.15 | 172.5 | 82.8 |
| 3 | x1.3 | 195 | 93.6 |

Measured from her walking pictures (`assets/units/brood_mother*`, all views, the painted pixels' spread: rx ~150 at
every stage's art before its scale; the half-width across matches her rooted footprint's depth, 4 tiles = 64, plus a
little). Long along her heading because the picture is long that way (east view 427 px wide, south view 184 wide and
237 tall). Centred on her feet (not lifted up into the picture) so two mirrored starts measure alike (the brood spot
study's rule): the picture rises above her feet on screen whichever way the map is mirrored.

Walking radius 40, ground body 24 (`GROUND_R`), separation, paths and ramps: **unchanged**. Rooted, her footprint
(9 x 4 tiles) is her body, as before (`has_hit_body` false while she has a footprint).

## Where it is used

- `Unit.edge_distance(p)` (override): walking, the distance to the ellipse's edge (else the box, as before). Every
  range check to her (`_engage`, `_can_get_at`, `_musket_target`, a Dragoon's dismount, grubs bringing food...) uses it,
  so attackers stop and strike at her picture's edge instead of walking into it.
- `Unit._range()`: hers is `range 50 + hit_reach(toward her target) - radius` (was `+ drawn_r - radius`): she bites
  anything within 50 px of her hit body's edge, about where her jaws are drawn (east view: jaws ~175 px from her feet).
- `Game.find_target`: units with a hit body are listed in `Game.hit_bodies` (Unit._ready) and looked at by their edge
  (in reach when the edge is within the search radius; weighed by edge + radius like a plain unit's feet distance), so a
  unit on HOLD beside her picture finds her though her feet are far. `Unit._musket_target` the same.
- Clicks: already the picture (`BroodRoot.body_hit`, unchanged). Her ring, shadow, bars, eggs: `drawn_r`, unchanged.

General: any unit kind may get `"hit_body": [along, across]` (scaled by its `art_scale`). Only the Mother has one.

## Not changed (similar mismatch, left for the owner)

Silhouette half-width (painted pixels, average over views) against the walking radius: Tyrant Sire 83 v 30, Pterodactyl
(flying) 68 v 26, Dilophosaurus 48 v 22, Field Cannon with its team 77 v 22, Storm Challenger 33 v 15. The Clockwork's
code-drawn machines (Great Winder, Pendulum, Ballista) and the Brass Serpent (its own segmented body) were not measured.
A `hit_body` line in Defs is all each would need.

Known limit: a shooter sees her by her feet (`target_seen`, sight in tiles): a Musketeer in range of her edge but with
her feet beyond his sight fires only if his side sees her.

## Test

`tools/test_mother_reach.gd` (rooted = footprint; axes per stage; radius 40 and ground body unchanged; she bites a
Pikeman at her picture's edge without a step; a Pikeman on HOLD at the edge hits her; a Musketeer on HOLD beyond musket
range of her walking body fires on her; a Pikeman sent to ATTACK strikes from ~200 px, not inside her picture).

## The Sires (owner 2026-12-12: "do it for the ones worth it")

Measured again on the new upright pictures (0.38.491 / 0.38.493; walk strips, the painted pixels round the feet):

| unit | side view, nose to tail | front view, across | radius | hit_body |
|---|---|---|---|---|
| Tyrant Sire | -128..+83 (about 210) | -35..+32 (about 68) | 30 | [95, 40] |
| Venom Sire | -55..+33 (about 88) | -31..+31 (about 62) | 22 | [44, 28] |

Both are hit at their picture's edge. The Tyrant Sire (melee, range 40) also bites from it, like the Mother. The Venom Sire
is a shooter (range 140): `Unit._range` adds the hit body only when the unit's range is 60 or less, so his range is
unchanged. Rooted, both use their footprint as before (`has_hit_body` false while rooted).

Left as they are: the Pterodactyl and the Storm Challenger (flyers: melee can't reach them and shooters already aim at
them, so a hit body would change almost nothing) and the Field Cannon with its team (a bigger target and longer reach for
the longest gun in the game would be a balance change, not a fix).
