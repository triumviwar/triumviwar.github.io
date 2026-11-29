extends SceneTree
## (map-pool-remake, docs/map_pool_remake.md) A quick look at built-in maps without starting a match: each map is laid out
## as the game lays it out (MapGen on a Game never put in the tree, like MapThumb), then
##  - MIRROR: every cell compared with its twin (the map's own symmetry: turned through the middle for the named maps and
##    the 2-player classic maps' Game._mirror): walkable, high, ramp, ford, water, cliff, a tree / rock / decoration.
##    Any difference is printed (0 = an exact mirror).
##  - SITES: every hall spot rated like ExpansionSpots.rate_all (room 0..1 on its own level, ways in, open front in
##    cells, walk from its owner's main, walk from the nearest enemy main, its owner).
##  - a picture <out>/<id>.png (the lobby picture's colours, 4 pixels a cell) and <out>/<id>.json (the sites), which
##    tools/study/map_pool_sheet.py turns into labelled contact sheets.
##   godot --headless --path . --script res://tools/map_pool_check.gd -- [out:/abs/dir] [players:N] [ids...]

var out := ""
var players := 2


func _initialize() -> void:
	_run.call_deferred(OS.get_cmdline_user_args())


func _run(args: Array) -> void:
	var ids: Array = []
	for a in args:
		if String(a).begins_with("out:"):
			out = String(a).substr(4)
		elif String(a).begins_with("players:"):
			players = int(String(a).substr(8))
		else:
			ids.append(a)
	if ids.is_empty():
		ids = MapGen.all_ids()
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	var bad := 0
	for id in ids:
		bad += _one(String(id))
		await process_frame
	print("MAP POOL CHECK: %d maps, %d with mirror differences" % [ids.size(), bad])
	quit(1 if bad > 0 else 0)


func _make(map_id: String, n: int) -> Game:
	var msz := MapGen.size_of(map_id)
	Game.W = msz.x
	Game.H = msz.y
	var g := Game.new()
	g.map_id = map_id
	g.rng.seed = 7
	var facs: Array = []
	var sides: Array = []
	for i in n:
		facs.append("crown")
		sides.append(i % 2 if MapGen.MAPS.has(map_id) else (0 if i < n / 2 else 1))
	g.factions = facs
	g.sides = sides
	var cells := msz.x * msz.y
	for arr in ["solid", "water", "cliff", "height", "ramp"]:
		var a: PackedByteArray = g.get(arr)
		a.resize(cells)
		g.set(arr, a)
	g.mapgen = MapGen.new(g)
	g.mapgen.generate(map_id)
	return g


func _twin(g: Game, c: Vector2i, named: bool) -> Vector2i:
	if named:
		return Vector2i(Game.W - 1 - c.x, Game.H - 1 - c.y)
	return g._mirror(c, Vector2i.ONE)


func _one(map_id: String) -> int:
	var named := MapData.NAMED.has(map_id)
	var n := MapGen.max_players(map_id) if named else players
	var g := _make(map_id, n)
	var W := Game.W
	var H := Game.H
	var mg: MapGen = g.mapgen
	var diffs := {}
	var ex: Array = []
	for y in H:
		for x in W:
			var c := Vector2i(x, y)
			var t := _twin(g, c, named or n <= 2)
			var i := g.idx(c)
			var j := g.idx(t)
			for k in ["solid", "water", "height", "ramp", "cliff"]:
				var a: PackedByteArray = g.get(k)
				if a[i] != a[j]:
					diffs[k] = int(diffs.get(k, 0)) + 1
					if ex.size() < 4:
						ex.append("%s %s/%s" % [k, c, t])
			if mg.ford[i] != mg.ford[j]:
				diffs["ford"] = int(diffs.get("ford", 0)) + 1
			var ka := String(g._terrain_kind.get(i, ""))
			var kb := String(g._terrain_kind.get(j, ""))
			if (ka == "") != (kb == ""):
				diffs["kind"] = int(diffs.get("kind", 0)) + 1
	# the sites, rated as the game rates them
	var rated: Array = ExpansionSpots.rate_all(g)
	var site_list: Array = []
	var starts: Array = g.starts.slice(0, n)
	for st in g.base_sites:
		var row := {"c": [st.x, st.y], "kind": "third"}
		if starts.has(st):
			row["kind"] = "main"
			row["player"] = starts.find(st)
		elif g.expansions.slice(0, n).has(st):
			row["kind"] = "nat"
			row["player"] = g.expansions.slice(0, n).find(st)
		for r in rated:
			if r["c"] == st:
				row["team"] = int(r["team"])
				row["room"] = snappedf(float(r["room"]), 0.01)
				row["ways"] = int(r["ways"])
				row["gap"] = int(r["gap"])
				row["home"] = snappedf(float(r["home"]), 0.1)
				row["foe"] = snappedf(float(r["foe"]), 0.1) if float(r["foe"]) < 1e9 else -1.0
		site_list.append(row)
	var gh := hash([g.solid, g.water, g.height, g.ramp, g.cliff, mg.ford, g.base_sites])
	var line := "%-18s %4dx%-4d %d pl  ground %08x  mirror %s" % [map_id, W, H, n, gh, "ok" if diffs.is_empty() else "DIFF %s %s" % [diffs, ex]]
	print(line)
	for s in site_list:
		if s["kind"] != "main":
			print("    %-5s %-10s room %.2f ways %d gap %d home %.0f foe %.0f" % [s["kind"], str(s["c"]), float(s.get("room", 0)),
				int(s.get("ways", 0)), int(s.get("gap", 0)), float(s.get("home", 0)), float(s.get("foe", 0))])
	if out != "":
		var img := MapThumb._paint(g)
		img.resize(W * 4, H * 4, Image.INTERPOLATE_NEAREST)
		img.save_png("%s/%s.png" % [out, map_id])
		var f := FileAccess.open("%s/%s.json" % [out, map_id], FileAccess.WRITE)
		f.store_string(JSON.stringify({"id": map_id, "name": MapGen.display_name(map_id), "size": [W, H],
			"mode": MapGen.mode_of(map_id), "biome": MapGen.biome_of(map_id), "mirror": diffs, "sites": site_list}))
	g.free()
	return 0 if diffs.is_empty() else 1
