class_name CwBuildBoxData
## Data for the Clockwork build box (scripts/cw_build_box.gd, docs/clockwork_build_box.md).
## PAINTED is written by tools/clockwork/import_build_box.py: the kinds whose stage files came from a real painted sheet
## with the crate's brass arms painted in (the code then draws only sparks and steam, not its own arms).

const PAINTED := ["clocktower", "cog_press", "cuckoo_house", "escapement", "heavy_works", "mainspring", "movement_works", "ratchet_turret", "regulator"]

## What each building's arms lift into place, its particular detail: [part, colour key]. Parts drawn in code
## (CwBuildArms._part): gear, face (a clock face), piston, coil, girder, roof, bob (a pendulum bob), barrel, plate.
const DETAIL := {
	"clocktower": ["face", "ivory"],
	"regulator": ["bob", "brass"],
	"cog_press": ["piston", "iron"],
	"mainspring": ["coil", "steel"],
	"movement_works": ["gear", "brass"],
	"ratchet_turret": ["barrel", "iron"],
	"escapement": ["gear", "steel"],
	"heavy_works": ["girder", "red"],
	"cuckoo_house": ["roof", "red"],
	"spring_tower": ["coil", "brass"],
	"boiler": ["barrel", "copper"],
	"ore_crusher": ["gear", "iron"],
	"ore_drill": ["piston", "steel"],
	"charging_pylon": ["coil", "copper"],
	"assembly_works": ["girder", "brass"],
	"engine_hall": ["girder", "red"],
	"capacitor_works": ["plate", "copper"],
	"pressure_relay": ["gear", "brass"],
}

const COLOURS := {
	"brass": Color(0.86, 0.66, 0.3), "iron": Color(0.42, 0.42, 0.46), "steel": Color(0.66, 0.7, 0.76),
	"copper": Color(0.78, 0.46, 0.26), "red": Color(0.66, 0.16, 0.14), "ivory": Color(0.95, 0.9, 0.78),
}
