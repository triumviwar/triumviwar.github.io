# The Great Winder facing north-east

Job great-winder-ne, 2 December 2026. The owner said the north-east view was worth the long job before release.

## What was wrong

ChatGPT's direction sheet for the Great Winder (`art/redraws/great_winder_dirs.png`) has five rows: south,
south-east, east, north-east and north. Its north-east row was a second south-east row. It showed the front of the
machine: the clock face and the brush rollers toward us. A machine driving north-east cannot show us its front.
So in the game, turning from south-east to north-east hardly changed anything, and turning from north-east to north
flipped the whole machine round. This was item 42 of the sprite audit (`docs/sprite_hallucination_audit.md`).

## What a north-east view shows

A machine going up and to the right shows us its back and its right side.

- Nearest to us, low on the left: the back. That is the hopper (the big bowl) and the riveted back plate under it,
  as in the north view.
- Running away up to the right: the right side, as in the east view, but shorter, because we see it at an angle.
- At the far end, up on the right: the brush housing, seen from behind. The end cap of the rollers is on that side.
- The big wind-up key stands on top, in the middle.
- No clock face. The clock is on the front and on the right side's drum. On the side it is now covered.

## How it was made

ChatGPT could not be reached from this job, so the new row is built from the sheet's own paint. Nothing is drawn
by hand. The tool is `tools/great_winder_guide/ne_row.py`.

1. The right side comes from the east row. It is squashed to three quarters of its length and slanted so it runs
   up to the right. It is darkened a little, because it faces away from the painting's light, which comes from the
   top left.
2. The clock face on that side is covered by a bolted hatch. The hatch is the bolted plate cut from the north row's
   back panel, set inside the clock's own brass ring.
3. The back plate comes from the north row. It is squashed and slanted the other way, so its far edge, on the left,
   sits higher. It stands a little above the ground, as it does in the north row, because the brushes in front are
   what touch the floor.
4. The hopper and the top key come from the east row. They are laid on without slanting, because a round bowl looks
   the same from any side. The key is squashed a little, as a key turned partly away from us would be.
5. The winding arm with its key, for the second column, is the sheet's own north-east arm. It already pointed up
   and to the right, which is correct. It is moved ten pixels so it leaves the top of the new body.

The painted sheet itself is not changed. The new row is saved as `art/redraws/great_winder_ne.png`, with a small
note beside it, `art/redraws/great_winder_ne.json`. `tools/great_winder_guide/anim.py` lays that row over the
sheet's own north-east row when it loads.

## The tables set again for the new row

All of these are in `tools/great_winder_guide/anim.py`, and only the north-east entries changed.

- `ROWS`: the new row has no painted legs. Its ground is given directly (the `rest` value) instead of being
  measured from stubby painted feet.
- `WHEEL_AT` and `HIPS`: the near wheels, on the right side, go from the back corner up to the right. The front
  wheel is higher, because it is further away. The far wheels, on the left side, sit behind the back plate, up and
  to the left. Before, it was the other way round, copied from the south-east view.
- The unit's point on the ground is under the middle of the machine (`ax` in `HIPS`).
- `ARM`: the arm's root, tip and key bow, moved with the arm.
- `BRUSH`: the end of the rollers is on the right side now, seen at an angle. It turns as a squashed disc, and its
  painted end cap is squashed the same way.
- `THROW`: the scraps the sweep throws fly from the far brushes back into the hopper.

The game's cell for the Great Winder did not change: 182 by 103, with the ground at 91, 89. The new view fits inside
it with room to spare.

## What changed in the game

Only the five north-east strips were rebuilt: `assets/units/great_winder/walk_ne.png`, `wind_ne.png`,
`sweep_ne.png`, `idle_ne.png` and `death_ne.png`. The west views mirror the east ones, so north-west is fixed too.
The other twenty strips are pixel for pixel the same. The importer now leaves a strip's file alone when its pixels
did not change, so they do not even show as changed files.

The pictures are in `docs/shots/great_winder_ne/`:

- `turn_before.png` and `turn_after.png`: the machine standing, in all five views, south to north.
- `ne_before.png` and `ne_after.png`: every north-east strip.
- `sheet_row_before.png` and `sheet_row_after.png`: the sheet's north-east row, before and as the importer now reads it.

`python3 tools/great_winder_guide/ne_shots.py` makes them again. It reads the "before" pictures from git.

## To use a ChatGPT repaint later

The derived row is clean, but it is a collage. A real painting would be better. When the owner has one:

1. Save ChatGPT's picture as `art/redraws/great_winder_ne_chatgpt.png`.
2. Run `python3 tools/great_winder_guide/ne_row.py`.

The script finds the two machines in the picture, left and right. It scales them so they are as tall as the derived
body, and stands them where the derived body stands, so the wheels still fit. It measures the arm and its key on
the right-hand machine by itself. Then it rebuilds the game's strips. Check `docs/shots/great_winder_ne/` after it,
with `python3 tools/great_winder_guide/ne_shots.py`.

To go back to the derived row, delete the ChatGPT picture and run the script again, or run it with `--derived`.

This path was tried with a stand-in picture. It fitted, measured the arm within a few pixels of the hand-set one,
and rendered every strip.

### The prompt to send

Attach these three pictures, in this order:

1. `docs/redraw_refs/gw_ne_layout.png`: the derived north-east row. This is the pose, size and layout to keep.
2. `docs/redraw_refs/gw_ne_style.png`: the sheet's east view and north view. These are the parts and the style.
3. `docs/redraw_refs/gw_ne_wrong.png`: the sheet's current north-east row, marked as wrong.

Then send this text:

> Repaint the first picture as one clean painting, in exactly the style of the second picture: the same painted
> pixel-art look, the same brass, iron, red bands and blue balls, the same light from the top left, on the same flat
> dark navy background (RGB 0, 22, 48).
>
> It is a clockwork machine seen from the back-right, driving away from us toward the top right of the picture.
> Keep the layout of the first picture: two copies of the same machine side by side, the same size, standing on the
> same line, with plenty of navy around each. Left copy: the winding arm folded away. Right copy: the long winding arm
> reaching out to the top right, with the wind-up key at its end, exactly as in the first picture.
>
> What we see, nearest first: on the lower left, the BACK of the machine: the big round iron hopper bowl on top, and
> under it the riveted dark back plate between two red bands, as in the north view of the second picture. Running away
> up to the right: the machine's RIGHT SIDE, as in the east view, but seen at an angle so it looks shorter. Up at the
> far right end: the brush roller housing, seen from behind, so the blue bristles barely show. The big wind-up key
> stands on top in the middle.
>
> Do not paint a clock face anywhere. The clock is on the front, and we cannot see the front. On the side drum, where
> the east view has a small clock, paint a round bolted iron hatch in a brass ring instead.
>
> Do not paint any legs or wheels: the machine's underside ends just above the ground line. Wheels are added
> separately.
>
> The third picture is wrong: it shows the front of the machine. Do not copy it.

## Choices Claude made, for the owner to check

1. The north-east row is built from the sheet's own paint rather than drawn. Its paint is ChatGPT's, but the way it
   is put together is code. It is listed in `docs/art_style_inconsistency.md`.
2. The clock on the right side's drum is covered by a bolted hatch, so no clock face shows from behind, as asked.
   The east view still shows its clock.
3. The right side is darkened to 84 percent, because it faces away from the light.
4. The machine is shorter from back to front than in the east view: only the front part of the east side is used,
   and the rest is hidden behind the back plate.
5. In the sweep, the end of the rollers turns on the right side, small and at an angle.
6. The anchor, the unit's point on the ground, is under the middle of the machine. It does not jump when the machine
   turns from east to north.
7. The new row lives in its own file, and the painted sheet is left as it was.

## Checked

- The game boots with no script error.
- Only the five north-east strips changed. The other strips and the two button icons are the same.
- The walk, wind, sweep, idle and death strips were looked at frame by frame. The wheels turn, the key turns at the
  end of the arm, the scraps fly into the hopper, and the wreck settles.
