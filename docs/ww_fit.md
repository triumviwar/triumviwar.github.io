# The World War's regions on the painted world (ww-fit)

Owner, 2026-12-06, on a screenshot of the Crown's World War map: "The territories are not well placed, are they? It
looks like it's escaping from the map." Rome and Naples sat out in the sea south of the painted Italy, Andalusia's
outline ran into Africa, Lisbon stood in the Atlantic.

## The cause

The World War map (scripts/worldwar/ww_map.gd) draws the regions of campaign/worldwar/regions.json (real geography,
Natural Earth coasts) on a painted world sheet: the King's painted_world.jpg for the Crown, the brass
painted_brass_world.jpg for the Clockwork, the Naturalist's painted_chart_world.jpg for the Brood. It placed them with
the campaign war map's world fit (WarMapData.painted_px on campaign/warmap.json "paintings" "world"): a quadratic per
hemisphere plus 13 landmarks a hemisphere. That is enough for the campaign's few pins, but not for 60 region outlines:
the painting follows the real coasts only roughly, so between the landmarks whole countries slid off their painted
land (measured on the King's sheet: 14% of the regions' area lay on painted sea, and six towns stood in the sea:
London, Scotland, Canton, Manila, Nagasaki, the Caribbean). The other two sheets are not even drawn on the same
geometry as the King's (their circles sit higher, the chart's Africa is bigger, the brass Italy is stubby), yet they
used the King's fit as it was, so on them everything was further off.

## What changed

**tools/worldwar/fit_ww_paintings.py** fits the regions onto each sheet offline and writes
**campaign/worldwar/painted_regions.json** (100 KB): per sheet prefix ("", "brass_", "chart_") every region's polygons
and town in the sheet's own pixels, plus a lon/lat fit in WarMapData.painted_px's format (a quadratic per hemisphere
and the residuals of ~250 anchors) for anything else placed by lon/lat.

1. **The King's sheet.** Its land is read by colour (green or ochre and saturated; the sea pale grey-blue; snow peaks
   inside the land count as land, painted lakes and inland seas do not). A two-hemisphere azimuthal projection is
   fitted to it (centre longitude and latitude, scale, a radial bend, position: the best overlap of the real land with
   the painted land), then five or six passes of dense optical flow (Farneback, smoothed) pull every real coast onto
   the painted coast near it. The real coasts end up overlapping the painted land at 0.93 IoU.
2. **The brass and the chart sheets.** Each gets its own projection fitted the same way, on land read its own way (the
   chart: the sea flooded from the rim of each disc up to the inked coasts; the brass: the lighter raised land, then
   GrabCut seeded by the first fit). Their first guess is the King's whole fit moved by how their projection differs
   from the King's (they are restyled copies of the King's painting, so its capes and straits carry over), then only
   broad, heavily smoothed flow passes (their land is read less surely; sharp passes there twisted Europe into a fan).
3. **The regions.** Each region's real polygons go through that mapping, then are **snapped** to the painted land:
   painted land next to a region (14 px on the King's sheet, 6 on the others) joins the nearest region, and on the
   King's sheet the parts on painted sea are cut away (a region the painting has no land for keeps its mapped shape).
   Each region is traced, smoothed and simplified into polygons (a 0.3 px overlap closes the seam between
   neighbours). A town that fell into the sea moves to the nearest spot at least 3 px inside its own region.

**WWMap** (scripts/worldwar/ww_map.gd): `sheet_fit(prefix)` reads the file once; `set_skin_for` uses the fitted
regions and the fitted lon/lat fit when the sheet has them (the drawn parchment map and a sheet without fitted
regions work as before). Everything else follows on its own: the stripes, outlines, settlement badges, names, army
banners, sea lanes and routes all hang off each region's polygons and town (`_regions[id]["parts"]` / `["at"]`).

On the King's sheet, measured against its painted land: regions on painted sea 14% of their area before, 2% after
(the rest is snow-white mountains and a pixel of outline); towns in the sea 6 before, none after.

## Checks

tools/test_world_war.gd, new `_painted()`: on every side's sheet every region has fitted polygons that can be filled
and its town inside them; on the King's sheet every town stands on painted land (judged by the painting's colours,
within 3 px) and under 4% of the regions' area is painted sea (now 2.5%); the map's Rome is the fitted Rome and its
`to_map` follows the fit. The whole test passes (0 failures).

## Pictures (docs/shots/ww_fit/)

- `sheets/<sheet>_<before|after>_<area>.jpg`: each sheet (king, brass, chart) at 3x with every region washed in a
  colour, outlined, its town and id: before (the old fit) and after, for the world, Europe, Africa, Asia and the two
  Americas.
- `game_before/` and `game_after/`: the game itself (tools/shot_ww_fit.gd, 1280x720) for each side's sheet: the world,
  Europe, the Mediterranean (Rome), the Caribbean, the Far East (Canton), Brazil (Minas).

## Re-running

    python3 tools/worldwar/fit_ww_paintings.py --check <outdir>      # (FIT_CACHE=<scratch dir> skips the slow fits)
    xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --script res://tools/shot_ww_fit.gd -- <outdir>

Run it again after changing regions.json, land.json or any of the three world paintings (needs numpy, opencv, scipy,
shapely; about 3 minutes).

## Claude's choices (for the owner to confirm)

1. **Region outlines follow the painted coasts, not the real ones.** Where the painting's coast differs from the real
   one, the region takes the painting's (on the King's sheet). Inland borders between regions stay the real ones,
   bent with the land.
2. **The brass and chart sheets are fitted less tightly** than the King's: their land can't be read by colour as
   surely, so their regions are not cut at the painted sea; a region there may lip a few pixels over a coast, mostly in
   Europe on the brass map, whose painted Europe is a loose drawing (stubby Italy, Ireland and Britain run together).
3. **Small painted land left out.** Land the painting shows but no region covers stays uncovered as before (Greenland,
   the Arctic islands, Korea, most of Indonesia, New Zealand): the regions reach only 20 degrees round their towns
   (tools/worldwar/make_regions.py).
4. **The campaign war map is untouched**: it keeps its own fit in campaign/warmap.json (its pins were placed by hand on
   it); only the World War uses the new file.
