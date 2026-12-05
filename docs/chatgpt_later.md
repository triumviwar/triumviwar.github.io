# ChatGPT work saved for later

Art requests the owner approved, to make in ChatGPT when he does the next art round. Each request stands alone
(at most 3 reference pictures).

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
