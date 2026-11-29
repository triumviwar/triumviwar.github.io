# The map pool remake (job map-pool-remake, 0.38.999)

The owner (2026-11-29): "now that you have all terrain and game objects will you remake the maps and make a few more?"

Three steps: Act 3's ground pictures brought into the game as four new lands; every skirmish map dressed anew (same ids,
fair halves kept, the weak sites fixed); six new maps. Campaign maps are not touched. No AI code is touched.

## 1. The four new lands (Act 3's terrain)

The owner's 32 ChatGPT pictures (art/redraws/act3_terrain/, prompts in docs/act3_terrain_art.md) are imported by
`tools/import_act3_terrain.py` (like the Act 2 importer): grounds cut into 6 seamless 64 x 64 variants, cliff strips
into two faces, decorations keyed out of their grey backdrop (also the pockets of backdrop shut inside a crown),
trimmed and shrunk to the game's scale. It writes `scripts/terrain_act3.gd` (TerrainAct3), read beside the older atlases
everywhere they are read (the game's tiles, the map editor's swatches, MapGen's decorations).

The older atlases already had sets called `ice` and `savanna`, so Act 3's sets have their own names
(`sav_*`, `mon_*`, `mgv_*`, `polar_*`; the importer's SOURCE table maps pictures to names).

| land | ground | plateau | water / ford | trees, bushes | scatter | groups |
|---|---|---|---|---|---|---|
| SAVANNA | gold grass, red laterite patches | grass with granite slabs | blue water / shingle | acacia, baobab; elephant grass | grass, boulders, termite mounds | kraal (new), camp, market |
| MONSOON | wet green grass, red mud | grass, some mud | deep water / rice paddy | coconut palm, banyan; banana plant | banana plants, tall grass, wild flowers | palm village (new), shrine, market |
| MANGROVE | tidal mud, sand bars | sand and mud | brackish channel / sand bar | stilt-rooted mangrove, coconut palm; nipa palm, roots | roots, nipa, driftwood | fishers (new), wreck |
| ICE | wind-packed snow, blue glacier ice | snow with dark rock | black polar sea / glacier | ice spires, boulders; snow drifts | drifts, boulders, driftwood | polar camp (new), snow camp |

New in MapGen.BIOMES: a biome may name its own PLATEAU ground (`"plateau"`, read by Game._render_ground and MapThumb;
without it the high ground is the low ground's sets, as before).

What looking at them in the game changed (tools/shot_map_pool.gd; pictures in docs/shots/map_pool_remake/ingame/):
- the pictures come out louder than the game's other grounds: every set is calmed a little (less saturation), the red
  laterite and the blue ice most;
- the mangrove mud was so busy that Raptors vanished on it: mud and sand softened (a small blur that keeps the seams);
  its channel water was the mud's colour and did not read as water: made cooler and darker;
- granite and red mud were too much of the savanna and monsoon: a quarter of the patches now (was a third or half);
- the acacia and banyan were shrunk (their crowns were twice a cell's width wider than the other trees).
- The cliffs are drawn by CliffArt in the game's one wall style, coloured from each face picture's rock (granite grey,
  red laterite, grey roots, glacier blue), as every other land.

The map editor's LAND list has the four (SAVANNA, MONSOON, MANGROVE, ICE; pt SAVANA, MONÇÃO, MANGUE, GELO; es SABANA,
MONZÓN, MANGLAR, HIELO), and each land's team colours to avoid (Defs.BIOME_AVOID).

## 2. The pool remade

Every map keeps its id, its size, its mode and its exact mirror. Three kinds of change:

**A. Dressing only (the six parity maps: Greenhold, Dune Sea, Frostfang, Ashford Crossing, Hollowfen, Cinder Steps).**
Three AI jobs measure on these six maps right now, and every earlier study did. They get only MapGen.DRESS: more
decorations laid last with their own dice, WALK-THROUGH ONLY (a decoration that would block a cell is refused). Their
ground is byte for byte the same: the grids' hashes with and without the dressing are equal (tools/map_pool_check.gd
prints them) and tools/test_terrain_same.gd passes on all six with the hashes recorded before this job.

**B. A new land or new groups (the ground's shape kept: same pieces, same seed).** The trees and rocks are rolled from
the land's own share of trees, so their cells differ a little; each map stays an exact mirror and passes the start,
expansion spot and mirror checks.

| map | was | now |
|---|---|---|
| Highmoor | autumn | highlands (araucaria) + autumn |
| Twin Fords | grass | MONSOON: paddy fords, palms |
| Ashfall | volcanic | volcanic + ashland |
| Mirewood | marsh | marsh + várzea |
| Border March | snow + grass | snow + highlands |
| Red Coast | desert + marsh | SAVANNA + MANGROVE (the red coast at last) |
| Kestrel Rise | steppe | steppe + SAVANNA, a kraal |
| Saltmarsh Isles | coast | MANGROVE + coast (brackish channels, coral fords), a fishers' camp |
| Frostmere | tundra | tundra + ICE (a black polar mere, glacier fords) |
| Jade Wilds | jungle | jungle, a palm village (the monsoon mix moved its Crown spots off the rule: kept as jungle) |
| Shattered Coast | coast | coast + MANGROVE |
| Whitecap Pass | tundra + snow | tundra + ICE |
| Pinewall Marches | pinewood | pinewood + highlands (araucaria among the pines) |

Every map (all 33) has its dressing; the others (Glimmerdeep, Amberfall Vale, Twin Crowns, Ember Reach, Kingsfield,
The Sundered Realm) keep their ground and gain it.

**C. The weak sites fixed (the layout changed).**
- THORNWOOD MAZE: its "maze" was mostly gone: trees within 15 tiles of any hall spot are thinned to one in five, so the
  pine walls near the bases had melted away; the natural had 3 ways in and the open third between the walls 6.
  Rebuilt: ROCK RIDGES (cliffs, never thinned) close the main's corner into a POCKET: the main's ramp and the natural
  share one gap below the ramp (the owner's map variety: a pocket natural). Pine walls make the lanes of the middle,
  away from the hall spots. Thirds: the 6-way one replaced by a room between two ridges (3 ways, a contested base:
  101 steps from home, 109 from the enemy), a new one at (8, 36) (57 steps), one at (30, 60). Natural 20 steps from
  the main (was 20), rush walk 143 steps (was 135).
- REDROCK CANYON: the top-left third had 4 ways in, its twin corner 2: the main's plateau sat a tile off the middle and
  the corner spot touched the scattered rocks of the map's edge. The main's hill is centred on its hall and both
  corner thirds stand 3 tiles in: 3 and 2 ways, 81% and 83% room. Its middle band is now savanna.
- THE 4-PLAYER CLASSIC NATURALS: cramped at 63% room on the old small maps; at 78% since the bigger classic maps
  (0.15.0); the classic maps' layouts are generated each match and were not changed.

## 3. The new maps

All with fixed layouts (MapData.NAMED), turned through their middle (exact mirrors), with an "about" line in English,
Portuguese and Spanish. Map names stay English like the others (no map name is translated in the game).

| map | mode, size | land | what it is |
|---|---|---|---|
| CORNERHOLD | 1v1, 110 x 84 | grass + heath | the owner's queued POCKET VARIANT of Greenhold: the main's ramp runs DOWN toward the map's corner into a corner walled by rock ridges; the natural stands in that pocket and shares its one gap. Kopje hill in the middle, farm and village. |
| BAOBAB KRAAL | 1v1, 112 x 112 | SAVANNA | an open natural; granite kopjes (mesas) scattered as cover and a great kopje with a ramp from each side in the middle; waterholes, acacia groves, a kraal. |
| GLACIER GATE | 1v1, 100 x 124 (tall) | ICE | mains at the top and bottom; a wall of ice across the middle with two gates (left and right of the middle); the black polar sea in coves. Natural in front of the ramp (1 way). |
| MANGROVE REACH | 1v1, 120 x 96 | MANGROVE | a tidal channel corner to corner with three sand-bar fords, a side creek, mangrove thickets, fishers' camps. |
| MALABAR RAINS | 2v2, 164 x 132 | MONSOON | allies side by side on each edge; two rivers with rice-paddy fords; a hill of palms between them. |
| KONGO HIGHVELD | 3v3, 204 x 168 | SAVANNA + MONSOON (middle) | three against three across the high savanna; a green river valley with five fords between; kopjes and acacia. |

New decoration groups (MapGen.KITS): kraal, palm_village, fishers, polar_camp. The world war's FIGHT IT battles may
draw the new 1v1 maps for their kind of land.

## The checks

- tools/map_pool_check.gd (new): every map laid out as the game lays it out, every cell against its twin (walkable,
  high, ramp, ford, water, cliff, trees/rocks/decorations): **33 maps, 0 differences**. It also rates every hall spot
  (room, ways in, walks) and writes the pictures that tools/study/map_pool_sheet.py labels.
- tools/test_start_layout.gd: PASS.
- tools/test_expansion_spots.gd: PASS (Jade Wilds failed with the monsoon mix: its Crown 2nd base fell 25.5 tiles from
  the main; it keeps its jungle).
- tools/test_terrain_same.gd: PASS (the six parity maps' old hashes; the changed maps re-recorded).
- tools/test_map_previews.gd: PASS after the bundled pictures were made again (tools/make_map_previews.gd, then --import).
- tools/test_map_pool_remake.gd (new): every Act 3 set and decoration has its picture and a new name; every biome names
  only real sets, decorations and groups; the editor's LAND list matches MapGen.BIOMES; every map is dressed only with
  walk-through decorations and lays out; an editor map in each new land: PASS.
- The map editor opens your own maps and the examples (not the built-in ones); its LAND list has the four lands.

## The computer study

`tools/study/map_pool_study.py` (data docs/map_pool_remake/data/, every game in docs/map_pool_remake/tables.md): Hard
OPTIMAL v Hard OPTIMAL to 15:00 with tools/qa_match.gd, on the six new maps and the two whose layout changed. On every
map all nine ordered pairings (so each cross pairing from both spots) and three more mirror games (six mirrors a map);
on the 2v2 and 3v3 maps two team games more (mixed factions). 100 games, none failed or hung.

| map | games | decided | spot A won / led | spot B won / led | even | mean end (min) | halls lost a player | stuck units a game |
|---|---|---|---|---|---|---|---|---|
| thornwood_maze | 12 | 2 | 1 / 3 | 1 / 4 | 3 | 14.3 | 0.62 | 0.1 |
| redrock_canyon | 12 | 4 | 1 / 2 | 3 / 4 | 2 | 14.2 | 0.79 | 0.2 |
| cornerhold | 12 | 1 | 0 / 4 | 1 / 4 | 3 | 14.7 | 0.67 | 0.1 |
| baobab_kraal | 12 | 3 | 1 / 2 | 2 / 4 | 3 | 13.8 | 0.83 | 0.1 |
| glacier_gate | 12 | 3 | 2 / 5 | 1 / 3 | 1 | 14.3 | 0.79 | 0.6 |
| mangrove_reach | 12 | 6 | 3 / 4 | 3 / 2 | 0 | 14.2 | 1.08 | 0.1 |
| malabar_rains | 14 | 1 | 1 / 7 | 0 / 5 | 1 | 14.8 | 0.59 | 0.0 |
| kongo_highveld | 14 | 1 | 0 / 5 | 1 / 5 | 3 | 14.9 | 0.31 | 0.5 |

"Won" = the game was decided; "led" = 10% ahead at 15:00 by income + 2 x army (the tournaments' lead rule); "even" = neither.

- SPOT EDGES: none beyond the noise. All eight maps together: spot A won or led 34, spot B 41, 16 even. The largest single
  map gap is Redrock Canyon's 3 v 7 of 12 (a sign test gives p of about 0.34), then Baobab Kraal 3 v 6 and Malabar Rains
  8 v 5. With 12 games a map only a big edge would show; none did, so no map was changed after the study. Worth watching
  in later win-rate studies: Redrock's spot B.
- LENGTH: as on the old maps these computers seldom finish by 15:00: 21 of 100 decided (mean end 13.8-14.9 minutes);
  Mangrove Reach is the most decisive (6 of 12: its fords make the armies meet), the team maps the least (1 of 14 each).
- HALLS LOST: 0.3 to 1.1 a player, the most on Mangrove Reach (open naturals by the channel), the least on Kongo
  Highveld (3v3, 15 minutes is short there).
- STUCK UNITS (a unit that moved under 8 px in 30 s with one order): 0 to 0.6 a game. Glacier Gate's 7 were one crowd of
  Brood creatures fighting round the spot-B natural's hall in one game, two Ticking Owls hovering at their goal and one
  Ballista beside an ice-spire clump; Kongo Highveld's are crowds fighting in the river fords. None is a trap in the ground.
- tools/study/map_mirror_check.gd (a Brood mirror set up on each 1v1 map, every cell within 30 tiles of each start
  compared): 0 differing cells on Thornwood Maze, Redrock Canyon, Cornerhold, Baobab Kraal, Glacier Gate, Mangrove Reach,
  Kestrel Rise, Saltmarsh Isles and Frostmere.

## Pictures

docs/shots/map_pool_remake/: `<map>.jpg` for every map (the lobby picture's colours: white = a main and its player,
cyan = a natural, gold = another hall spot; under each its ways in and room), `all_maps.jpg` (all of them);
`ingame/` the four lands in a real match next to soldiers (base, middle, cliff, close).

## Claude's choices (for the owner)

1. The six PARITY MAPS keep their ground exactly (dressing only), so the AI jobs running now and every earlier study stay
   comparable. Remaking them properly is a later job when no study is running on them.
2. Act 3's sets are named `sav_*`, `mon_*`, `mgv_*`, `polar_*` (the old atlases already had `ice` and `savanna`).
3. The pictures were calmed (less colour) and the mangrove mud softened so soldiers read on them; the mangrove water was
   made bluer to read as water. The originals in art/ are untouched; the importer's GROUND table holds each set's numbers.
4. Thornwood Maze's walls near the bases are ROCK RIDGES, not pines: the game thins trees near hall spots, which had
   erased its maze. Its pocket natural is a deliberate choice (the owner's map variety rule); its one contested third
   (101 steps from home, 109 from the enemy) is the maze's risk.
5. The new maps' names: Cornerhold, Baobab Kraal, Glacier Gate, Mangrove Reach, Malabar Rains, Kongo Highveld. Map
   names stay English in every language, as the old ones.
6. The computer study ran on the new maps and the two maps whose layout changed (Thornwood, Redrock); the maps that
   only changed land or gained groups (B above) got the structural checks, not games (their shape is unchanged).
7. Jade Wilds keeps its jungle (the monsoon mix broke the Crown's expansion rule there); it gets a palm village instead.
8. Mangrove and ice cliffs share CliffArt's one wall style (coloured from the picture), as every land.
