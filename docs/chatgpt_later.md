# ChatGPT work saved for later

Art requests the owner approved, to make in ChatGPT when he does the next art round. Each request stands alone
(at most 3 reference pictures).

## Sprite fixes from the owner's look (2026-12-09), TO DO

Each is a redraw of one strip (the "diagonally down" view = south-east, `_se`; the game mirrors it for south-west).
Write each request to stand alone, with the strip itself and at most two other references (the unit's south or east
strip of the same animation to keep the design).

1. **Grub walk, south-east** (`assets/units/grub/walk_se.png`, 6 frames of 42 x 29): the legs hardly move, so it
   slides rather than walks; and the head is too wide in this view (wider than in walk_s / walk_e). Redraw with a
   clear leg cycle (the legs on each side stepping in turn) and the head as narrow as in the other views.
2. **Tyrant Challenger walk, south-east** (`assets/units/tyrant_challenger/walk_se.png`, 6 frames of 88 x 64): the
   legs are hallucinated (extra or merged toes and shins that change from frame to frame). Redraw with two clean
   legs in a run cycle, the same body, crest and colours as the strip.
3. **Pendulum attack, south-east** (`assets/units/pendulum/attack_r_se.png` and `attack_l_se.png`, 6 frames of
   130 x 91): during the swing (frames 2 to 5) it shows THREE arms: the swinging arm is added while both resting
   arms stay drawn. It has only two arms: the arm that swings must leave its resting place. The high swing
   (`attack_hi_r_se` / `attack_hi_l_se`) is drawn right and can be the reference for how the swinging arm leaves.

After each comes back: import it over the strip (the unit's importer in tools/, same frame size and feet), look at
it in the animation viewer, and cross the item off here.

4. **Brood Mother laying, the rearing-up pose**: DONE WITHOUT CHATGPT (0.38.431, owner 2026-12-09: "the only image I
   don't like is when she is rearing up the moment she pops an egg; I like when she is just laying down"). Her stage 1
   laying strip (`assets/units/brood_mother/lay_se.png` and `glow_lay_se.png`) now plays frames 0, 1, 1, 4, 4, 5 of the
   old strip: the two rearing frames are gone, she stays down and the egg simply appears. Stages 2 and 3 only lift the
   head a little and were left alone. Only if a real "pop" pose is wanted later: redraw from scratch, without the old
   strip as a reference.

## The Naturalist's world map as FIELD NOTES (owner 2026-12-03 10:50: "Good idea... save it for the chatgpt work later") DONE: drawn as the Naturalist's five ink maps (art/campaign/warmap_skins/ink_*), already in the game.

Why: the Brood's world war map (campaign/warmap_art/painted_chart_world.jpg) looks too close to the Crown's map. It
should look like a scientist's working notebook, not a royal chart.

Reference pictures to attach (3): campaign/warmap_art/painted_chart_world.jpg (the coastlines to keep),
campaign/warmap_art/painted_world.jpg (to show what it must NOT look like), one Brood creature picture
(assets/units/raptor or the Brood Mother portrait) for the margin sketches.

Prompt:

> Redraw this world map as two facing pages of an 18th-century naturalist's field notebook. Keep the same coastlines,
> the same flat projection and the same framing, so places sit where they are on the first picture. Style: brown iron
> gall ink and pencil on worn, stained cream paper; coasts drawn in fine ink with pencil shading on the land; no gold,
> no royal cartouche, no ships, no compass rose like the second picture. In the margins and in the empty seas: pencil
> and ink sketches of reptilian creatures like the third picture (a head study, a skeleton of a clawed foot, an egg
> clutch measured with a ruler, a raptor running), with small handwritten-looking scribbles that are NOT readable
> words, arrows pointing at the sketches, a pressed leaf taped in a corner, a coffee ring, a few drops of ink. A thin
> stitched spine down the middle. Muted sepia colours only, with a little faded green watercolour on the jungles.
> Wide landscape picture, same size as the first picture.

After it comes back: put it in art/campaign/warmap_skins/, then fit it like the other painted sheets
(tools/campaign/fit_warmap_paintings.py; check the places land on the right coasts with `--check`), and in code give
the Brood's view pencil cross-hatched regions and pinned specimen labels for armies (WWMap / WarMap skins).
