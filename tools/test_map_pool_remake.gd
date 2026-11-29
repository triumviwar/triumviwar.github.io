extends SceneTree
## THE MAP POOL REMAKE (docs/map_pool_remake.md):
##  - Act 3's ground (TerrainAct3, tools/import_act3_terrain.py): every set has its pictures, ranked, a new name (no clash
##    with the older atlases), every decoration its picture, size and palette group;
##  - every biome of MapGen.BIOMES (and the map editor's LAND list, which lists each one) names only tile sets and
##    decorations that exist, its kits only known decorations, its "plateau" no more than 4 sets;
##  - every built-in map lays out (its picture renders) and is an exact mirror (tools/map_pool_check.gd does the full
##    cell-by-cell check), and MapGen.DRESS names only known walk-through decorations of known maps;
##  - a map editor map in each new land lays out (the editor's LAND list).
##   godot --headless --path . --script res://tools/test_map_pool_remake.gd

var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL  ", what)


func _set_ok(s: String) -> bool:
	return TerrainData.COUNTS.has(s) or TerrainData2.COUNTS.has(s) or TerrainAct2.COUNTS.has(s) or TerrainAct3.COUNTS.has(s) \
		or ResourceLoader.exists("res://assets/terrain/%s_0.png" % s)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for s in TerrainAct3.COUNTS:
		var n: int = TerrainAct3.COUNTS[s]
		check(n >= 2, "%s: variants" % s)
		for k in n:
			check(ResourceLoader.exists("res://assets/terrain/%s_%d.png" % [s, k]), "%s_%d: picture" % [s, k])
		check((TerrainAct3.GOOD[s] as Array).size() == n, "%s: every variant ranked" % s)
		check(not TerrainData.COUNTS.has(s) and not TerrainData2.COUNTS.has(s) and not TerrainAct2.COUNTS.has(s), "%s: a new name" % s)
	for nm in TerrainAct3.PROPS:
		check(ResourceLoader.exists("res://assets/props/%s.png" % nm), "decoration %s: picture" % nm)
		check(not PropData.PROPS.has(nm) and not TerrainAct2.PROPS.has(nm), "decoration %s: a new name" % nm)
		check(TerrainAct3.KIND.has(nm) and MapEditor.KIND_ORDER.has(TerrainAct3.KIND[nm]), "decoration %s: in a palette group" % nm)
	for b in MapEditor.BIOME_LIST:
		check(MapGen.BIOMES.has(b), "editor LAND %s: a biome" % b)
	for b in MapGen.BIOMES:
		check(MapEditor.BIOME_LIST.has(b), "biome %s: in the editor's LAND list" % b)
		var d: Dictionary = MapGen.BIOMES[b]
		var sets: Array = (d["low"] as Array) + (d.get("plateau", []) as Array) + [d["base"], d["high"], d["face"], d["ramp"], d["water"], d["ford"]]
		for s in sets:
			check(_set_ok(String(s)), "biome %s: tile set %s" % [b, s])
		check((d.get("plateau", []) as Array).size() <= 4, "biome %s: at most 4 plateau sets" % b)
		for k in ["tree_art", "bush_art", "scatter"]:
			for p in d.get(k, []):
				check(MapGen.has_prop(String(p)), "biome %s: %s %s" % [b, k, p])
		for kit in d.get("kits", []):
			check(MapGen.KITS.has(kit), "biome %s: kit %s" % [b, kit])
	for kit in MapGen.KITS:
		for it in MapGen.KITS[kit]:
			check(MapGen.has_prop(String(it[0])), "kit %s: %s" % [kit, it[0]])
	for id in MapGen.DRESS:
		check(MapGen.all_ids().has(id), "DRESS %s: a built-in map" % id)
		for p in MapGen.DRESS[id][1]:
			check(MapGen.has_prop(String(p)) and MapGen.prop_cells(String(p)) == 0, "DRESS %s: %s walk-through" % [id, p])
	for id in MapGen.all_ids():
		check(MapGen.DRESS.has(id), "map %s: dressed" % id)
		for b in MapGen.biome_of(id).split("+"):
			check(MapGen.BIOMES.has(b), "map %s: biome %s" % [id, b])
		var img := MapThumb.render(id, 2)
		check(img != null and img.get_width() > 0, "map %s: lays out" % id)
		await process_frame
	# an editor map in each new land
	for b in ["savanna", "monsoon", "mangrove", "ice"]:
		Game.W = 64
		Game.H = 64
		var g := Game.new()
		g.factions = ["crown", "crown"]
		g.sides = [0, 1]
		for arr in ["solid", "water", "cliff", "height", "ramp"]:
			var a: PackedByteArray = g.get(arr)
			a.resize(64 * 64)
			g.set(arr, a)
		g.mapgen = MapGen.new(g)
		g.mapgen.apply_custom({"name": "t", "size": [64, 64], "cells": "", "biome": b, "starts": [[6, 6], [53, 54]],
			"props": [["acacia", 30, 30, false], ["nipa_palm", 32, 34, false]]})
		check(g.mapgen.biome_a == b, "editor map in %s: its land" % b)
		g.free()
	print("MAP POOL REMAKE: %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
