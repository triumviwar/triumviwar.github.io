extends SceneTree
## The Crown's and the Clockwork's computers' big searches timed on a saved game (ai-perf-all, docs/ai_perf_all.md):
##
##   godot --headless --fixed-fps 60 --script res://tools/bench_ai_spots.gd -- resume:/abs/save.json [reps:3] [dump:/abs/out.txt]
##
## The save is one written by tools/perf_bench.gd savestate:FILE. After a few frames, for every side: the next hall's
## spot (ClockSites.pick as the Clockwork computer and the expansion marks ask it; CrownSites.pick), a building's spot
## (AI._find_spot_free), the Heavy Works' spot, the walled hall's plan (AIExpandWall.plan_for) and the ramp wall's plan
## (AI.plan_cottage_wall) are run REPS times each and their times printed. dump: writes every answer (two versions of
## the code must write the same file).

var main: Node
var _n := 0
var _save := ""
var _reps := 3
var _dump := ""
var _only := ""
var _out: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	Settings.load_all()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("resume:"):
			_save = a.substr(7)
		elif a.begins_with("reps:"):
			_reps = int(a.substr(5))
		elif a.begins_with("dump:"):
			_dump = a.substr(5)
		elif a.begins_with("only:"):
			_only = a.substr(5)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	_n += 1
	if _n == 2:
		var sv = JSON.parse_string(FileAccess.get_file_as_string(_save))
		var rcfg: Dictionary = (sv["cfg"] as Dictionary).duplicate(true)
		rcfg["resume"] = sv
		for sl in rcfg["slots"]:
			if String(sl["who"]) == "you":
				sl["who"] = "hard"          # (every side a computer: their searches are the ones timed)
		seed(int(rcfg.get("seed", 1)))
		CrownSites.warm_cells = 96          # (the Crown's work ahead by a fixed share: the same answers at any speed)
		main.start(rcfg)
	if _n == 8:
		var g: Game = main.game
		for ai in g.ais:
			ai.process_mode = Node.PROCESS_MODE_DISABLED
		for ai in g.ais:
			_bench(g, ai)
		if _dump != "":
			var f := FileAccess.open(_dump, FileAccess.WRITE)
			f.store_string("\n".join(_out) + "\n")
			f.close()
		if FileAccess.file_exists("res://scripts/ai_probe.gd"):
			load("res://scripts/ai_probe.gd").begin()
			load("res://scripts/ai_probe.gd").report()      # (with tools/ai_probe in: the searches' parts)
		print("bench done")
	if _n == 30:
		quit(0)
	return false


var _first_ms := 0.0


func _time(label: String, reps: int, f: Callable) -> Variant:
	if _only != "" and not label.contains(_only):
		return null
	var best := INF
	var tot := 0.0
	var got = null
	for i in reps:
		var t0 := Time.get_ticks_usec()
		got = f.call()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		if i == 0:
			_first_ms = ms
		best = minf(best, ms)
		tot += ms
	print("  %-40s first/avg %.2f / %.2f ms (best %.2f)" % [label, _first_ms, tot / reps, best])
	_out.append("%s: %s" % [label, var_to_str(_plain(got))])
	return got


func _bench(g: Game, ai: AI) -> void:
	var t: int = ai.team
	var fac := g.faction_of(t)
	print("side %d (%s) at %d:%02d: %d units, %d buildings" % [t, fac, int(g.clock) / 60, int(g.clock) % 60, g.units.size(), g.buildings.size()])
	var mids: Array = []
	for h in ai._halls():
		mids.append(h.center() / float(Defs.TILE))
	var hall: String = g.faction_hall(t)
	var check := func(c: Vector2i) -> bool: return g.placement_problem(t, hall, c, true) == ""
	if fac == "clockwork":
		_time("t%d ClockSites.pick n2 (the marks)" % t, _reps, func(): return ClockSites.pick(g, t, mids, 2, [], {}, check, ClockSites.rings_of(g)))
		_time("t%d _safe_hall_spot" % t, _reps, func():
			ai._ck_key = ""
			return ai._safe_hall_spot())
		_time("t%d _heavy_spot" % t, _reps, func(): return ai._heavy_spot())
		for k in ["regulator", "movement_works", "cog_press"]:
			_time("t%d _find_spot_free %s" % [t, k], _reps, func(): return ai._find_spot_free(k))
	elif fac == "crown":
		_time("t%d CrownSites.pick n2 (the marks)" % t, _reps, func(): return CrownSites.pick(g, t, mids, 2))
		_time("t%d _safe_hall_spot" % t, _reps, func(): return ai._safe_hall_spot())
		_time("t%d plan_cottage_wall" % t, _reps, func(): return ai.plan_cottage_wall())
		for h in ai._halls():
			_time("t%d xw.plan_for %s" % [t, str(h.cell)], _reps, func(): return ai.xw.plan_for(h.cell, h))
		for k in ["barracks", "cottage", "farm"]:
			_time("t%d _find_spot_free %s" % [t, k], _reps, func(): return ai._find_spot_free(k))
	_time("t%d _foe x1000" % t, 1, func():
		var r := 0
		for i in 1000:
			r += ai._foe()
		return r)


## The answer as plain data (a building as its kind and cell), for the dump.
func _plain(v):
	if v is Object:
		return ("%s@%s" % [v.kind, str(v.cell)]) if is_instance_valid(v) and v is Building else str(v)
	if v is Array:
		return v.map(func(x): return _plain(x))
	if v is Dictionary:
		var d := {}
		for k in v:
			d[_plain(k)] = _plain(v[k])
		return d
	return v
