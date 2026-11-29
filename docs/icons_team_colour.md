# The icons take the team colour

Job icons-team-colour, the owner on 2026-11-29: "make the icons adaptive". Branch `icons-team-colour`.

## What was wrong

The pictures of units and buildings (the portraits in the selection card, the train and build buttons, the production
queues) were always red: the Musketeer's coat, the Raptor's crest, the Barracks' banner. On the map the same units wear
their owner's colour, because the team shader paints the art's key red in that colour. The icons never went through it.

## Why the sprites' swap could not just be reused

The sprites use two flat key reds: pure red and a dark red. A pixel that is exactly one of those becomes the team
colour. The icons are paintings, and their reds are shaded: a Musketeer's coat goes from dark crimson in the folds to
pink in the light. Of 95 portraits, the coat or crest pixels that are exactly the sprites' key red are a handful
(the Musketeer has 19 such pixels of about 400 red ones). So the sprites' swap would only touch a few dots.

## What was built

1. **A mask per portrait.** `tools/icons/team_mask.py` looks at every unit and building portrait and writes beside it
   a small grey picture, `assets/icons/team_mask/<kind>.png`, saying how much of each pixel is the team's red. The
   rule: a red hue (within about 10 degrees of pure red), strongly coloured (saturation 0.8 or more), not black. Soft
   edges, so the colour blends into the outline. 91 of 95 portraits have a mask; the Farm, the Nitre Beds, the Powder
   Wagon and the palisade wall have no team red at all and stay as painted.
2. **The repaint.** `scripts/ui/team_icon.gd` (TeamIcon) paints the masked pixels in a colour, keeping the
   painting's light and shade: a dark fold stays dark, a pink highlight stays pale. It is done once per icon and
   colour, on the processor, and kept (a small picture each). No shader is needed, so it works the same in the web
   build's Compatibility renderer and in the HUD, which draws all its icons on one canvas.
3. **Who decides the colour.**
   - Something with ONE owner takes that owner's colour: your selection, an enemy's selection (the enemy's colour),
     the group portraits, the balloon's passengers, the train and build buttons and the production queue (the
     selection's owner: you, or the side a spectator is looking at), the spectator's and replay's PRODUCTION and
     ARMY panels (each side its own colour), the worker pictures on a card (a Farm's labourers, a Rootmaw's grubs),
     and the campaign's NEW cards (the side the card speaks for).
   - Something with no owner takes the FACTION's colour: the sandbox's list of a faction's units (and the faction
     card's picture, if a faction emblem were ever missing). The faction's colour is its own palette slot: Crown
     PURPLE, Clockwork RED, Brood GREEN.
   - Nobody's (a loose horse, a food pile nobody holds): as painted.
4. **Colour-blind help.** The colour comes from the same place as the sprites' (Game.team_colour, ColourAccess), so
   RED-GREEN and BLUE-YELLOW repaint the icons exactly as they repaint the units. The faction colours follow the
   shown set too (the Clockwork's red slot is orange under RED-GREEN).
5. **A skirmish player's default colour is his faction's** (docs/qa_ui_review.md, proposal 15). A slot left on its
   default colour, FITS MAP, with a faction picked, now gets that faction's colour (Crown purple, Clockwork red,
   Brood green) while nobody else has it. A mirror's second player, or a colour someone already picked, falls back to
   the old pick (a free colour that suits the map). A RANDOM faction keeps a random colour, as does the RANDOM colour.

## Reds that are not the team's

Every portrait was checked on contact sheets (as painted, blue, green). What the rule leaves alone, on purpose:

| Icon | The red | What happens |
| --- | --- | --- |
| Barracks, Town Hall, Church, Powder Mill, Foundry, Farm | the red-brown roof tiles | kept: they are browner and duller (hue about 14 degrees, saturation 0.69) than a team red (0 to 7 degrees, 0.95). The first try painted the roofs; the rule was tightened. Their banners do take the colour. |
| Raptor, Tyrannosaur, Tyrant and Venom Challengers, Brute, Spitter, Hatchlings | the open mouth, the tongue | kept: pinker and darker than the crest |
| Foundry | the forge fire | kept (orange) |
| Heavy Works, Cuckoo House, Regulator, Mainspring | copper and brown bands beside the red | kept: the copper stays copper, so the frames read as coloured panels with brown trim |
| STOP, CANCEL, HOLD FIRE and every command, research and ability icon | a red sign | kept: only unit and building portraits have masks |

Not kept, on purpose (they are the owner's cloth, as on the sprites): the Foundry's awning, the horse's saddle cloth,
the Missionary's stole, the balloon's stripes, the Brass Serpent's and Hydra's enamel (the sprites' enamel takes the
team colour too), the Clockwork's red boilers and plates.

No icon needed a hand fix in the end, but `tools/icons/team_mask_fix.json` has room for them: `"skip"` (an icon left as
painted) and `"keep"` (boxes, in 64-pixel icon units, whose reds stay). Rerun `python3 tools/icons/team_mask.py` after
an icon is redrawn (then `godot --headless --import`); add a new kind to `"kinds"` (the test says which are missing).

## Pictures

`docs/shots/icons_team_colour/`:

- `sheet_<faction>_<off|rg|by>.jpg`: every portrait of the faction as painted, then Blue, Yellow and the faction's own
  colour, for colour-blind help OFF, RED-GREEN and BLUE-YELLOW. Painted in the game (tools/shot_icons_team_colour.gd,
  laid out by tools/icons/team_sheets.py). Under colour-blind help the columns are the same SLOTS shown in that mode's
  colours (under RED-GREEN the Yellow slot shows brown and the Green slot white; that is ColourAccess's set, as on the
  units).
- `hud_<pc|mobile>_<off|rg|by>_<before|after>.jpg`: the bottom of the screen with a group of Musketeers, Labourers,
  a Horseman, a Field Cannon and a Drummer selected (Blue), on a computer (1600 x 900) and a phone held sideways
  (1600 x 720); "before" is the old look (the icons as painted).
- `masks_*.jpg`: the masks themselves (original, mask in red, blue, green) from the mask tool.

## Tests

`tools/test_icons_team_colour.gd` (headless, or under xvfb for the screenshot check):

    xvfb-run -a godot --rendering-driver opengl3 --resolution 1600x900 --fixed-fps 30 --script res://tools/test_icons_team_colour.gd | grep -E "FAIL|PASS|DONE"

It checks: every unit and building portrait is known to the mask tool; a team 0 and a team 1 Musketeer differ in the
coat by exactly the two colours and nowhere else; a command icon is untouched; the faction colours; a Raptor on a
faction page is Brood green; RED-GREEN repaints; the default skirmish colours (and a mirror, a taken colour, RANDOM);
and a real HUD screenshot of team 0's selection has no team red left in the portraits (while the old look had).

## Claude's choices (for the owner to confirm)

1. **A mask made from the colour, not a hand-painted mask per icon.** It needs no new art and follows a redrawn icon
   by rerunning the tool. The cost: a red that is the same hue as a coat is painted too (none found yet).
2. **Only unit and building portraits change.** Command, research and ability icons keep their reds (STOP's red is a
   sign, not a team).
3. **The colour of a faction page is the palette's slot** (Purple #9a4fd6, Red #e03a32, Green #3fae4a), not the
   menus' accent shades: so a page's Brood matches a Brood player in its default colour exactly.
4. **The faction's colour beats the "fits the map" rule.** Green is on the "avoid" list of most maps (green grass), so
   honouring it would have kept the Brood from ever getting its green by default. If the owner prefers readability on
   green maps, the faction pass can skip a colour the map avoids (one line in Main._resolve_colours).
5. **The lobby still calls the default "Fits map"** (its pt/es words unchanged); it now means "the faction's colour
   when free, else one that suits the map". A new name (e.g. AUTO) would need new translations.
6. **The train buttons take the selection's owner's colour**, so a spectator looking at a side's Barracks sees that
   side's colour; with nothing selected, your own.
7. **The battle report and the world war, tournament, how-to-play and animation-viewer pages show no unit icons
   today**, so nothing changed there; any icon added there later should go through `TeamIcon.tinted` (an owner) or
   `TeamIcon.of_faction` (no owner).
8. **A dark team colour is lifted a little** (up to x1.6) so a black or brown team's coat is still the colour, not
   black.
