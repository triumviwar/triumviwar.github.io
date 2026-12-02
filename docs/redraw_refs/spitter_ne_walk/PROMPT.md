# The Spitter's north-east walk (sprite audit: the NE strip stands upright like a man; the E walk is a horizontal raptor)

Attach: spitter_walk_e_x3.png, raptor_walk_ne_x3.png, spitter_walk_n_x3.png (this folder).

> Make a pixel-art walk cycle for a 2D real-time strategy game: SIX frames in one row on a flat dark navy background
> (#001630), evenly spaced, nothing touching. The creature is the Spitter from the first picture (a small olive-green
> dinosaur with a red frilled crest down its back, a long tail, a horizontal raptor body), in exactly its colours and
> pixel style. Draw it walking AWAY from us toward the TOP-RIGHT corner, seen from behind and to its left, exactly the
> angle and body posture of the second picture (a different creature, the Raptor, walking the same way): the body
> stays HORIZONTAL, leaning forward, never upright; the head up at the top right, the red crest along the back we
> see, the tail trailing down to the lower left. The third picture is the Spitter walking straight away from us, for
> its back. The legs step in turn across the six frames (a smooth loop). Same size in every frame. No text.

Import: python3 tools/import_sa_strip.py <sheet> spitter walk ne 6 assets/units/spitter/walk_e.png ... (as the other walks).
