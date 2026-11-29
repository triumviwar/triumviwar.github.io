class_name TerrainAct3
## Act 3's ground looks (SAVANNA, MONSOON, MANGROVE, ICE): written by
## tools/import_act3_terrain.py from the owner's pictures (docs/act3_terrain_art.md).
## Read beside TerrainData / TerrainData2 / TerrainAct2 / PropData.

## Ground sets and how many variants each has (the plain grounds are 64 x 64, laid
## over 2 x 2 cells; faces 32 x 32).
const COUNTS := {
	"sav_grass": 6,
	"sav_earth": 6,
	"sav_rock": 6,
	"mon_grass": 6,
	"mon_earth": 6,
	"mon_paddy": 6,
	"mgv_mud": 6,
	"mgv_sand": 6,
	"mgv_water": 6,
	"polar_snow": 6,
	"polar_ice": 6,
	"polar_rock": 6,
	"polar_sea": 6,
	"sav_face": 2,
	"mon_face": 2,
	"mgv_face": 2,
	"polar_face": 2,
}

## The variants that tile best, best first.
const GOOD := {
	"sav_grass": [2, 0, 3, 1, 4, 5],
	"sav_earth": [3, 2, 1, 0, 5, 4],
	"sav_rock": [1, 0, 5, 2, 3, 4],
	"mon_grass": [2, 0, 1, 3, 5, 4],
	"mon_earth": [1, 0, 3, 2, 5, 4],
	"mon_paddy": [4, 5, 1, 3, 0, 2],
	"mgv_mud": [4, 1, 3, 5, 0, 2],
	"mgv_sand": [4, 0, 2, 5, 3, 1],
	"mgv_water": [1, 2, 0, 3, 4, 5],
	"polar_snow": [1, 5, 0, 2, 4, 3],
	"polar_ice": [1, 5, 3, 0, 2, 4],
	"polar_rock": [2, 0, 3, 1, 5, 4],
	"polar_sea": [3, 1, 0, 2, 4, 5],
	"sav_face": [0, 1],
	"mon_face": [0, 1],
	"mgv_face": [0, 1],
	"polar_face": [0, 1],
}

## Average colour of each ground set (minimap, lobby preview).
const COLOURS := {
	"sav_grass": Color(0.628, 0.471, 0.248),
	"sav_earth": Color(0.514, 0.310, 0.210),
	"sav_rock": Color(0.596, 0.497, 0.421),
	"mon_grass": Color(0.223, 0.337, 0.123),
	"mon_earth": Color(0.420, 0.235, 0.165),
	"mon_paddy": Color(0.387, 0.424, 0.308),
	"mgv_mud": Color(0.378, 0.329, 0.262),
	"mgv_sand": Color(0.501, 0.451, 0.370),
	"mgv_water": Color(0.216, 0.307, 0.259),
	"polar_snow": Color(0.774, 0.828, 0.895),
	"polar_ice": Color(0.564, 0.704, 0.742),
	"polar_rock": Color(0.346, 0.323, 0.340),
	"polar_sea": Color(0.102, 0.227, 0.328),
}

## The decorations: [width px, height px, cells their foot blocks (0 = walked through)].
const PROPS := {
	"acacia": [88, 54, 1],
	"baobab": [64, 90, 1],
	"termite_mound": [27, 38, 1],
	"savanna_grass": [20, 24, 0],
	"savanna_boulder": [36, 28, 1],
	"coconut_palm": [64, 84, 1],
	"banyan": [90, 62, 1],
	"banana_plant": [32, 32, 0],
	"mangrove_tree": [71, 78, 1],
	"nipa_palm": [37, 34, 0],
	"mangrove_roots": [30, 18, 0],
	"driftwood": [25, 14, 0],
	"ice_spire": [26, 42, 1],
	"ice_boulder": [32, 28, 1],
	"snow_drift": [35, 13, 0],
}

## The map editor's palette group of each decoration.
const KIND := {
	"acacia": "trees",
	"baobab": "trees",
	"termite_mound": "rocks",
	"savanna_grass": "plants",
	"savanna_boulder": "rocks",
	"coconut_palm": "trees",
	"banyan": "trees",
	"banana_plant": "plants",
	"mangrove_tree": "trees",
	"nipa_palm": "plants",
	"mangrove_roots": "plants",
	"driftwood": "plants",
	"ice_spire": "rocks",
	"ice_boulder": "rocks",
	"snow_drift": "plants",
}


## A ground set of this file is laid over 2 x 2 cells (its plain grounds, not faces).
static func is_macro(set_name: String) -> bool:
	return COUNTS.has(set_name) and not set_name.ends_with("_face")
