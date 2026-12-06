# The war maps up close (job war-map-zoom)

The owner (2026-12-06): "I want the world map both for campaign and world war to be better detailed when we zoom in;
when we zoom in it is too granulated, the pixels get bad."

Only drawing and zoom changed. No rule, number, region, pin or text of the campaign or the World War changed; nothing
a player reads is new, so there is nothing to translate.

## Why it was blocky

1. **The project draws every texture NEAREST** (`project.godot`: `textures/canvas_textures/default_texture_filter=0`,
   right for the pixel-art units). The war maps never asked for anything else, so every stretched picture on them was
   drawn as square blocks: the painted sheets above all, but also the mountains, seals, ships, the rose and the paper.
2. **The painted sheets are small.** Every painting (the King's, the brass map, the specimen chart; world, Europe,
   Virginia, the Amazon, Brazil) is a 1536 x 1024 ChatGPT picture, and the art sources in `art/campaign/` are the same
   size: there is no bigger original. The campaign map zooms to 4x the whole sheet and the World War's map to 9x, so
   one painted pixel became a 4 to 9 screen-pixel square (more on a phone, whose screen is 1.5x the game's pixels).
3. **The drawn map (no painting: Act 3's whole world, and any view whose painting is missing) zooms to 60x**, but its
   land is Natural Earth 1:50m simplified to about 5 km, a coast point every 0.3 degrees on average. Close in, the
   coasts were long straight cuts and the screen was nearly empty paper.

## What changed

### The painted sheets: a sharp layer of their own

`scripts/campaign/sheet_layer.gd` (SheetLayer) draws the sheet on a canvas item of its own, under the map, with
`shaders/painted_sheet.gdshader`. The map's own drawing (territory stripes, flags, seals, names, tokens) stays on the
map and is not touched by the shader. Both maps use it: `WarMap` (every view and skin of the campaign map) and `WWMap`
(the World War's map, each side's sheet).

The shader works out from the screen how much a sheet pixel is stretched, so nothing has to be kept in step with the
camera:

- **zoomed in**: a bicubic (Catmull-Rom) sample from 5 taps instead of one block: edges stay edges, no squares;
  from about 1.5x up a light sharpen (so the brush and the inked coasts stay crisp) and a fine paper grain, finer than
  a painted pixel and fixed to the sheet so it pans with it. Close up the sheet reads as paint on paper instead of a
  stretched photo. Both fade in with the zoom (`detail` = 1; 0 would give plain bicubic);
- **shrunk** (a phone shows the whole sheet smaller than its pixels): 4 taps over the screen pixel, so thin ink
  lines don't shimmer while panning.

The look of each skin is kept: same colours, same paintings; only the way a painted pixel becomes screen pixels.

### Linear filtering everywhere on the maps

Both maps set `texture_filter = LINEAR`, so the mountains, seals, ships, sea serpent, rose, cartouche, the paper and
the World War's parchment are smooth at any size.

### The drawn map gains detail as it zooms

- **A finer land past 12 game pixels a degree** (about 3x the whole world on a computer, 2.7x on a phone): `campaign/warmap_land_fine.bin`
  (Natural Earth 1:10m, public domain, simplified to about 2 km; made by `tools/campaign/make_warmap_fine.py`, the
  commands are in its header). Coasts, the shore band, the engraved lines out to sea, the land wash, lakes (with a
  faint edge) and many more rivers (Natural Earth rank 0-6; the big ones bolder) all come from it, cut into 10-degree
  tiles. Only the tiles on screen are read, 3 ms a frame at most (`scripts/campaign/fine_land.gd`, FineLand); until
  every tile on screen is ready the old land stays, so there is never a hole. Tiles stay built while the game runs
  (at most 160). So it reads like an engraving and not like noise: below 45 pixels a degree the lines use a thinned
  copy (a point every 0.07 degrees), and islets, lakes and rivers too small to see at the zoom are left out (under 3,
  6 and 10 screen pixels); the coast line is a little finer than the old one (1.1 pixels) and its shore band narrower.
- **Finer degree lines**: zoomed in, fainter lines every 5 degrees between the 10-degree ones, and every degree when
  very close, only where they show.
- Lines and text keep their screen size at every zoom (they already did: widths are divided by the zoom).

### The file

`campaign/warmap_land_fine.bin`, 1.1 MB: "WMF1", the tile size, the scale, an index of tiles, then each tile gzip'd
(points as 16-bit steps from the point before, fills already triangulated with their lakes cut out). It is in
`campaign/`, so every export already carries it (the web's code pack grows by 1.1 MB; the paintings already in
`campaign/warmap_art/` are 12 MB).

## Measured

Pictures (1920 x 1080 computer, 2340 x 1080 = the Galaxy A15's screen with phone controls; each skin's world sheet on
Europe and Europe's sheet on the Alps at 1x, 2x, 4x and the most it zooms, the drawn map the same, the World War's three
sheets on Rome): `docs/shots/war_map_zoom/`: `before_<view>.jpg` / `after_<view>.jpg` (scaled to two thirds) and
`crop_<view>_before_after.jpg` (a piece at the screen's own pixels, before on the left, after on the right). The ones
to look at first: `crop_ww_crown_before_after.jpg` (the World War at 9x), `crop_world_before_after.jpg` and
`crop_europe_before_after.jpg` (the campaign at 4x), `crop_drawn_4x_before_after.jpg` (Act 3's drawn map, the finer
land), `crop_phone_world_before_after.jpg` (the A15's screen).
Made by `tools/shot_war_map_zoom.gd` (`-- <outdir> [pc|mobile] [quick] [camp|ww]`).

- **Blocks**: gone in every painted view, every skin, computer and phone sizes.
- **Memory**: the painted sheets take no extra memory (no bigger textures, no mipmaps: the shader does the work). The
  finer land is 1.1 MB in memory plus the tiles built (a screenful close in is a few hundred KB).
- **Frame time**: this machine renders in software (llvmpipe, 300-1300 ms a frame for any map view), so its numbers
  only compare before and after: the painted views are the same within the noise, the drawn map close in is faster
  than before (fewer, culled tiles instead of every coast of the world).
- **Phone (estimate)**: the sheet costs 5 texture reads a pixel instead of 1, about 13 million a frame when the sheet
  fills the A15's screen; its Mali-G57 does that in a few milliseconds. Building the finer land is capped at 3 ms a
  frame. Worth a look on the real phone: if the map ever feels heavy, `SheetLayer.shader_on = false` gives plain smooth
  filtering (no blocks either, just softer).

## Tried and left out

- **An ink overlay on the world painting** (the real coasts and rivers in fine ink, fading in as the World War's map
  zooms): the paintings follow the coasts only roughly (they were fitted by landmarks), so close in the ink drew a
  second coast beside the painted one, many pixels off. Not kept. Picture: `docs/shots/war_map_zoom/rejected_ink_overlay.png`.
- **Crossfading to a regional painting** (Europe's sheet over the world sheet when zoomed on Europe): the two
  paintings disagree on the coasts and their styles differ, and most of the world has no regional sheet.
- **Bigger textures / AI upscaling**: there is no bigger original, and an upscaled copy would cost 4x the memory per
  sheet for what the shader already does.

## Claude's choices (for the owner to confirm)

1. **The paper grain and the light sharpen** on the paintings close up (strength 1). If he prefers the paintings
   exactly as painted, just smooth: `detail` 0 in the shader.
2. **Where the finer land starts** (12 game pixels a degree, about 3x the whole world on a computer, 2.7x on a phone),
   and how much of it shows at the middle zooms (thinned lines, small islets and lakes left out).
3. **Which rivers show close in** (Natural Earth rank 0-6, the great ones bolder).
4. **The World War's sheet still goes to 9x.** It no longer shows blocks, but the world painting has little to show
   that close (a country is a few dozen painted pixels): it is soft, not detailed. The real fix for detail there is
   art: a world painted in parts (each hemisphere, or each quarter, as its own 1536 picture, fitted like the regional
   sheets), which would double or quadruple what a zoom can show. Worth doing if he wants the World War close up to look
   like the Europe sheet does.
5. The drawn map keeps its 60x zoom (the finer land holds up to about there).

## Files touched (rendering and zoom only)

- `scripts/campaign/war_map.gd`: the sheet layer, linear filtering, the finer land (`FINE_AT`, `_fine_tiles`,
  `_fine_items`, `_draw_fine_land`), finer degree lines.
- `scripts/worldwar/ww_map.gd`: the sheet layer and linear filtering only (`_ready`, `_draw`'s first lines,
  `_notification`). Nothing of the World War's rules, regions, tokens or input.
- New: `scripts/campaign/sheet_layer.gd`, `scripts/campaign/fine_land.gd`, `shaders/painted_sheet.gdshader`,
  `campaign/warmap_land_fine.bin`, `tools/campaign/make_warmap_fine.py`, `tools/shot_war_map_zoom.gd`,
  `docs/war_map_zoom.md`, `docs/shots/war_map_zoom/`.

- `tools/test_war_map.gd`: three checks at the end (the shader loads, the finer land's file reads, Europe's tiles build).

`tools/test_war_map.gd` and `tools/test_world_war.gd` pass (0 failures each; both end with the same engine abort at
exit as on main).
