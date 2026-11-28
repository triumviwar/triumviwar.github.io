# Act 3's ground: SAVANNA, MANGROVE, ICE, MONSOON (Act 3 build step 3, the pictures)

The owner asked (2026-11-28) for Act 3's new ground to be made in ChatGPT. This file holds the prompts; Claude runs them
in ChatGPT in the owner's Chrome, one request a picture. The pictures are saved as
`art/redraws/act3_terrain/<name>.png`. The code side (the biomes in scripts/mapgen.gd, an importer like
tools/import_act2_terrain.py, demo maps, the map editor's LAND list, skirmish maps) is a job that comes after.

| biome id | shown as | what it is | missions |
| --- | --- | --- | --- |
| `savanna` | SAVANNA | dry gold grass, red laterite earth, granite outcrops, baobab and acacia | e04, e05, e07 |
| `mangrove` | MANGROVE | grey-green tidal mud, roots, brackish channels | e14, e11 |
| `ice` | ICE | wind-packed snow, blue glacier ice, dark rock, a black polar sea | e15 |
| `monsoon` | MONSOON | wet green grass on red laterite, flooded rice fields, palms | e08, e09, e10 |

References (docs/redraw_refs/act3_terrain/, from Act 2): `ref_ground_style.png`, `ref_cliff_style.png`,
`ref_props_style.png`.

GROUND WORDS (end of every ground prompt): "Seamless tileable texture: the left edge continues the right edge and the
top continues the bottom, no border, no frame, no vignette, no light falling from one side, even light from straight
above. Painted pixel-art style like the reference tiles: soft painted shapes, a limited palette, small crisp details,
seen from straight above. No text. Square, 1024 x 1024."

CLIFF WORDS: "A wide strip, twice as wide as it is tall, 1024 x 512, seen from the front, darker toward the bottom.
Seamless left to right. Painted pixel-art style like the reference cliff faces, no text."

DECORATION WORDS: "One object alone, seen from a high three-quarter angle like the reference decorations (a top-down
strategy game), painted pixel-art style with a thin dark outline, lit from the upper left, on a plain flat light-grey
background, nothing else in the picture, no shadow on the ground, no text."

## Savanna
1. `savanna.png` (ref_ground_style): "Dry African savanna grass in the dry season: short gold and straw-coloured grass
   in soft clumps, a few small bare patches of red earth, a few small stones. Calm enough for soldiers to be seen."
2. `savanna_earth.png` (ref_ground_style): "Trodden red laterite earth of an African road: rusty orange-red dust, small
   dark pebbles, a few dry grass tufts at the edges."
3. `savanna_rock.png` (ref_ground_style): "The flat top of a granite outcrop (a kopje) in the savanna: smooth rounded
   pale grey-pink granite slabs with dark cracks, dry grass in the cracks."
4. `savanna_face.png` (ref_cliff_style): "The side of a granite outcrop: big rounded pale grey-pink boulders stacked
   together, dark gaps between them, a fringe of dry gold grass along the top edge."
5. `baobab.png` (ref_props_style): "A baobab tree: a huge thick grey-brown bottle-shaped trunk and a small crown of
   bare twisting branches with a few green leaves at the tips. Tall, a little narrower than it is tall."
6. `acacia.png` (ref_props_style): "An umbrella thorn acacia of the savanna: a thin dark trunk splitting into branches
   and a wide flat-topped crown of small olive-green leaves. Wider than tall."
7. `termite_mound.png` (ref_props_style): "A tall red-orange termite mound of the savanna, a lumpy tower with a few
   spires, dry grass at its foot."
8. `savanna_grass.png` (ref_props_style): "A clump of tall gold elephant grass, thin dry blades spreading upward."
9. `savanna_boulder.png` (ref_props_style): "A rounded pale grey-pink granite boulder with dry grass at its foot."

## Mangrove
10. `mangrove.png` (ref_ground_style): "A mangrove mud flat at low tide: glossy grey-brown mud with small wet pools,
    many small root tips (pneumatophores) sticking up from it, a few fallen green leaves and tiny crab holes."
11. `mangrove_sand.png` (ref_ground_style): "Damp tropical beach sand at the edge of a mangrove: pale grey-beige wet
    sand with ripple marks, a few shells and bits of seaweed."
12. `mangrove_water.png` (ref_ground_style): "Calm brackish water of a mangrove channel: murky green-brown, glossy, with
    soft light ripples and a few floating leaves. It must read clearly as WATER, lighter and glossier than the mud."
13. `mangrove_face.png` (ref_cliff_style): "The bank of a mangrove island: a tangle of arching grey mangrove roots over
    dark mud, green leaves along the top edge."
14. `mangrove_tree.png` (ref_props_style): "A red mangrove tree standing on tall arching stilt roots over shallow
    water, a dense rounded crown of glossy dark-green leaves."
15. `nipa_palm.png` (ref_props_style): "A nipa palm: long feathery green fronds rising straight out of mud, no trunk."
16. `mangrove_roots.png` (ref_props_style): "A low tangle of arching grey mangrove roots with a few green shoots, wider
    than tall."
17. `driftwood.png` (ref_props_style): "A bleached grey driftwood log lying on its side, a broken root ball at one end,
    wider than tall."

## Ice
18. `ice.png` (ref_ground_style): "Wind-packed Antarctic snow: white and very pale blue snow crust with soft wind ridges
    (sastrugi) and faint blue shadows in the hollows. Not plain white: soft bluish shading so soldiers stand out."
19. `ice_blue.png` (ref_ground_style): "Old blue glacier ice seen from above: smooth pale turquoise-blue ice with thin
    white cracks and a little drifted snow."
20. `ice_rock.png` (ref_ground_style): "Flat dark volcanic rock of an Antarctic plateau, dark grey-brown, with patches
    and streaks of snow in its hollows."
21. `ice_face.png` (ref_cliff_style): "The face of an ice cliff: upright walls of pale blue glacier ice with deeper blue
    cracks and icicles, a thin cap of white snow along the top edge."
22. `polar_water.png` (ref_ground_style): "The cold dark polar sea: deep blue-black water with small white ice floes and
    a few gentle ripples. It must read clearly as WATER."
23. `ice_spire.png` (ref_props_style): "A jagged spire of pale blue ice sticking up out of snow, sharp edges."
24. `ice_boulder.png` (ref_props_style): "A dark volcanic boulder half buried in snow, snow on its top."
25. `snow_drift.png` (ref_props_style): "A low wind-shaped drift of white snow with blue shadows, wider than tall."

## Monsoon
26. `monsoon.png` (ref_ground_style): "Lush wet grass of India in the monsoon: bright deep green grass, small puddles of
    rain water, a few patches of wet red earth showing through."
27. `monsoon_earth.png` (ref_ground_style): "Wet red laterite earth of a monsoon road: dark rusty-red mud, shining wet
    patches, puddles reflecting the sky, a few green sprouts."
28. `paddy.png` (ref_ground_style): "A flooded rice paddy seen from straight above: shallow silvery-brown water with
    rows of young bright-green rice shoots. It must read as WATER with plants in it."
29. `monsoon_face.png` (ref_cliff_style): "A bank of red laterite earth: dark rusty-red layered earth with roots and
    ferns hanging down, wet and shining, green grass along the top edge."
30. `coconut_palm.png` (ref_props_style): "A coconut palm with a slightly curved grey trunk and a crown of long green
    fronds with a few coconuts under them."
31. `banyan.png` (ref_props_style): "A banyan tree: a broad dark-green crown with many aerial roots hanging down to the
    ground round a thick trunk. Wider than tall."
32. `banana_plant.png` (ref_props_style): "A banana plant: a green stem and a few huge torn bright-green leaves."
